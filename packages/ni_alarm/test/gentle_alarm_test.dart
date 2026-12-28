import 'package:flutter_test/flutter_test.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:ni_alarm/ni_alarm_fake.dart';
import 'package:ni_alarm/src/messages.g.dart';

/// Runs the same expectations against the fake and against the native client,
/// whose Android side is played by the fake. So the two cannot drift apart, and
/// everything that crosses to Android and back is checked.
void main() {
  group('fake', () => _contract((phone) => phone));
  group('native', () => _contract((phone) => NativeGentleAlarm(_Host(phone))));

  test('a wall time is written the way Android reads it', () {
    expect(const WallTime(2027, 1, 2, 3, 4).toIso8601(), '2027-01-02T03:04');
  });

  test('the fake reads a wall time in the zone of this computer', () async {
    final alarm = FakeGentleAlarm(now: () => DateTime.utc(2026));
    await alarm.schedule(_plan());
    expect(
      (await alarm.statuses().first).nextRing,
      DateTime(2026, 12, 29, 7).toUtc(),
    );
  });
}

AlarmPlan _plan({String nightId = 'night-1', int hour = 7}) => AlarmPlan(
  nightId: nightId,
  wakeAt: WallTime(2026, 12, 29, hour, 0),
  text: AlarmText(
    title: 'Good morning',
    stopLabel: 'Stop',
    snoozeLabel: 'Snooze',
  ),
  ramp: const Duration(seconds: 90),
  snooze: const Duration(minutes: 5),
  maxSnoozes: 2,
);

void _contract(GentleAlarm Function(FakeGentleAlarm phone) create) {
  late DateTime now;
  late Duration zone;
  late FakeGentleAlarm phone;
  late GentleAlarm alarm;

  final ringAt = DateTime.utc(2026, 12, 29, 1, 30);

  setUp(() {
    now = DateTime.utc(2026, 12, 28, 17);
    zone = const Duration(hours: 5, minutes: 30);
    phone = FakeGentleAlarm(
      now: () => now,
      toInstant: (time) => DateTime.utc(
        time.year,
        time.month,
        time.day,
        time.hour,
        time.minute,
      ).subtract(zone),
    );
    alarm = create(phone);
  });

  Future<AlarmStatus> status() => alarm.statuses().first;

  Future<void> ring() async {
    await alarm.schedule(_plan());
    now = ringAt;
    phone.tick();
  }

  test('rings at the wall time and notes when it was stopped', () async {
    final statuses = <AlarmStatus>[];
    final subscription = alarm.statuses().listen(statuses.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    expect(await alarm.schedule(_plan()), AlarmScheduling.scheduled);
    now = ringAt;
    phone.tick();
    now = ringAt.add(const Duration(minutes: 1));
    await alarm.stop();
    await pumpEventQueue();

    expect(statuses, [
      const AlarmStatus(phase: AlarmPhase.none),
      AlarmStatus(
        phase: AlarmPhase.scheduled,
        nightId: 'night-1',
        nextRing: ringAt,
      ),
      const AlarmStatus(phase: AlarmPhase.ringing, nightId: 'night-1'),
      AlarmStatus(
        phase: AlarmPhase.none,
        nightId: 'night-1',
        stoppedAt: ringAt.add(const Duration(minutes: 1)),
      ),
    ]);
  });

  test('keeps the wall time when the time zone changes', () async {
    await alarm.schedule(_plan());
    zone = Duration.zero;
    expect((await status()).nextRing, DateTime.utc(2026, 12, 29, 7));
  });

  test('snoozes only while ringing, and only so often', () async {
    await alarm.schedule(_plan());
    expect(await alarm.snooze(), isFalse);
    now = ringAt;
    for (var i = 0; i < 2; i++) {
      expect(await alarm.snooze(), isTrue);
      final snoozed = await status();
      expect(snoozed.phase, AlarmPhase.snoozed);
      expect(snoozed.nextRing, now.add(const Duration(minutes: 5)));
      now = snoozed.nextRing!;
    }
    expect(await alarm.snooze(), isFalse);
    expect((await status()).phase, AlarmPhase.ringing);
  });

  test('can be stopped while snoozed', () async {
    await ring();
    await alarm.snooze();
    await alarm.stop();
    expect((await status()).phase, AlarmPhase.none);
    expect((await status()).stoppedAt, now);
  });

  test('stopping does nothing before it rings', () async {
    await alarm.schedule(_plan());
    await alarm.stop();
    expect((await status()).phase, AlarmPhase.scheduled);
  });

  test('cancelling forgets the alarm', () async {
    await alarm.schedule(_plan());
    await alarm.cancel();
    expect(await status(), const AlarmStatus(phase: AlarmPhase.none));
    now = ringAt;
    phone.tick();
    expect((await status()).phase, AlarmPhase.none);
  });

  test('cancelling keeps when the last alarm was stopped', () async {
    await ring();
    await alarm.stop();
    await alarm.cancel();
    expect((await status()).stoppedAt, ringAt);
  });

  test('a new alarm replaces the old one and has all its snoozes', () async {
    await ring();
    await alarm.snooze();
    await alarm.snooze();
    now = DateTime.utc(2026, 12, 28, 17);
    await alarm.schedule(_plan(nightId: 'night-2'));
    now = ringAt;
    expect(await alarm.snooze(), isTrue);
    expect((await status()).nightId, 'night-2');
  });

  test('refuses an alarm that cannot ring and keeps the old one', () async {
    await alarm.schedule(_plan());
    final before = await status();

    now = DateTime.utc(2026, 12, 29);
    expect(
      await alarm.schedule(_plan(nightId: 'night-2', hour: 5)),
      AlarmScheduling.alreadyPassed,
    );
    phone.granted.remove(AlarmPermission.exactAlarms);
    expect(
      await alarm.schedule(_plan(nightId: 'night-2')),
      AlarmScheduling.permissionMissing,
    );
    phone.scheduleProblem = AlarmScheduling.unsupported;
    expect(
      await alarm.schedule(_plan(nightId: 'night-2')),
      AlarmScheduling.unsupported,
    );
    expect(await status(), before);
  });

  test('needs exact alarms only', () async {
    phone.granted.clear();
    expect(await alarm.missingPermissions(), AlarmPermission.values.toSet());
    expect(await alarm.requestPermission(AlarmPermission.exactAlarms), isTrue);
    expect(await alarm.schedule(_plan()), AlarmScheduling.scheduled);
    expect(await alarm.missingPermissions(), {
      AlarmPermission.notifications,
      AlarmPermission.fullScreen,
    });
  });
}

class _Host extends AlarmHostApi {
  new(this._phone);

  final FakeGentleAlarm _phone;

  @override
  Future<List<AlarmPermission>> missingPermissions() async =>
      (await _phone.missingPermissions()).toList();

  @override
  Future<bool> requestPermission(AlarmPermission permission) =>
      _phone.requestPermission(permission);

  @override
  Future<AlarmScheduling> schedule(PlanMessage plan) {
    final time = DateTime.parse(plan.localTime);
    // The fake has no use for the volume ramp, so it is checked here.
    expect(plan.rampMs, 90000);
    return _phone.schedule(
      AlarmPlan(
        nightId: plan.nightId,
        wakeAt: WallTime(
          time.year,
          time.month,
          time.day,
          time.hour,
          time.minute,
        ),
        text: plan.text,
        snooze: Duration(milliseconds: plan.snoozeMs),
        maxSnoozes: plan.maxSnoozes,
      ),
    );
  }

  @override
  Future<void> cancel() => _phone.cancel();

  @override
  Future<bool> snooze() => _phone.snooze();

  @override
  Future<void> stop() => _phone.stop();

  @override
  Stream<StatusMessage> statuses() => _phone.statuses().map(
    (status) => StatusMessage(
      phase: status.phase,
      nightId: status.nightId,
      nextRingMs: status.nextRing?.millisecondsSinceEpoch,
      stoppedMs: status.stoppedAt?.millisecondsSinceEpoch,
    ),
  );
}
