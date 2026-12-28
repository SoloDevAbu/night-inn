import 'package:flutter_test/flutter_test.dart';
import 'package:ni_health/ni_health.dart';
import 'package:ni_health/ni_health_fake.dart';
import 'package:ni_health/src/messages.g.dart';

/// Runs the same expectations against the fake and against the native client,
/// whose Android side is played by the fake. So the two cannot drift apart, and
/// everything that crosses to Android and back is checked.
void main() {
  group('fake', () => _contract((phone) => phone));
  group('native', () => _contract((phone) => NativeSleepHealth(_Host(phone))));
}

void _contract(SleepHealth Function(FakeSleepHealth phone) create) {
  late FakeSleepHealth phone;
  late SleepHealth health;

  final day = DateTime.utc(2026, 12, 28);
  final from = day.add(const Duration(hours: 12));
  final to = day.add(const Duration(hours: 36));

  HealthSleepSession night({
    String id = 'night-1',
    int startHour = 17,
    int endHour = 25,
    List<AwakeTime> awake = const [],
    bool fromNightInn = true,
  }) => HealthSleepSession(
    id: id,
    start: day.add(Duration(hours: startHour)),
    end: day.add(Duration(hours: endHour)),
    startOffset: const Duration(hours: 5, minutes: 30),
    endOffset: const Duration(hours: -3),
    awake: awake,
    fromNightInn: fromNightInn,
  );

  Future<List<HealthSleepSession>> read() async =>
      ((await health.readSleep(from, to)) as HealthSleep).sessions;

  setUp(() {
    phone = FakeSleepHealth()..granted.addAll(HealthPermission.values);
    health = create(phone);
  });

  test('keeps every detail of a night', () async {
    AwakeTime pause(int hour) => (
      start: day.add(Duration(hours: hour)),
      end: day.add(Duration(hours: hour, minutes: 30)),
    );
    final broken = night(awake: [pause(19), pause(22)]);
    expect(await health.writeSleep(broken), isNull);
    expect(await read(), [broken]);
    expect(broken.asleep, const Duration(hours: 7));
    expect(broken, isNot(night()));
  });

  test('saving a night again replaces it', () async {
    await health.writeSleep(night());
    await health.writeSleep(night(endHour: 26));
    expect(await read(), [night(endHour: 26)]);
  });

  test('never touches the sleep of another app', () async {
    final other = night(startHour: 16, fromNightInn: false);
    phone.sessions.add(other);
    await health.writeSleep(night());
    await health.writeSleep(night(id: 'night-2', startHour: 26, endHour: 30));
    expect(await read(), hasLength(3));
    expect(await health.deleteAllSleep(), isNull);
    expect(await read(), [other]);
  });

  test('reads only sleep that overlaps, oldest first', () async {
    await health.writeSleep(night(id: 'late', startHour: 30, endHour: 40));
    await health.writeSleep(night(id: 'early', startHour: 5, endHour: 13));
    await health.writeSleep(night(id: 'before', startHour: 2, endHour: 12));
    await health.writeSleep(night(id: 'after', startHour: 36, endHour: 40));
    expect((await read()).map((session) => session.id), ['early', 'late']);
  });

  test('asks before it reads or writes', () async {
    phone
      ..granted.clear()
      ..grantsWhenAsked = {HealthPermission.writeSleep};
    expect(await health.grantedPermissions(), _granted({}));
    expect(await health.writeSleep(night()), HealthProblem.permissionMissing);
    expect(
      await health.requestPermissions({HealthPermission.readSleep}),
      _granted({}),
    );
    expect(
      await health.requestPermissions({...HealthPermission.values}),
      _granted({HealthPermission.writeSleep}),
    );
    expect(await health.openSettings(), isTrue);
    expect(await health.writeSleep(night()), isNull);
    expect(
      await health.readSleep(from, to),
      isA<HealthReadFailed>().having(
        (result) => result.problem,
        'problem',
        HealthProblem.permissionMissing,
      ),
    );
  });

  test('says when Health Connect is missing', () async {
    phone.available = HealthAvailability.needsInstall;
    expect(await health.availability(), HealthAvailability.needsInstall);
    expect(
      await health.requestPermissions({...HealthPermission.values}),
      _grantsFailed(HealthProblem.unavailable),
    );
    expect(await health.openInstallPage(), isTrue);
    expect(await health.openSettings(), isFalse);
    expect(await health.writeSleep(night()), HealthProblem.unavailable);
    expect(await health.deleteAllSleep(), HealthProblem.unavailable);
    expect(await health.readSleep(from, to), isA<HealthReadFailed>());
  });

  test('passes on an error', () async {
    phone.problem = HealthProblem.failed;
    expect(await health.writeSleep(night()), HealthProblem.failed);
    expect(
      await health.grantedPermissions(),
      _grantsFailed(HealthProblem.failed),
    );
  });
}

Matcher _granted(Set<HealthPermission> permissions) => isA<HealthGranted>()
    .having((it) => it.permissions, 'permissions', permissions);

Matcher _grantsFailed(HealthProblem problem) =>
    isA<HealthGrantsFailed>().having((it) => it.problem, 'problem', problem);

class _Host extends HealthHostApi {
  new(this._phone);

  final FakeSleepHealth _phone;

  @override
  Future<HealthAvailability> availability() => _phone.availability();

  @override
  Future<bool> openInstallPage() => _phone.openInstallPage();

  @override
  Future<PermissionsMessage> grantedPermissions() async =>
      _message(await _phone.grantedPermissions());

  @override
  Future<PermissionsMessage> requestPermissions(
    List<HealthPermission> permissions,
  ) async => _message(await _phone.requestPermissions(permissions.toSet()));

  PermissionsMessage _message(HealthGrants grants) => switch (grants) {
    HealthGranted(:final permissions) => PermissionsMessage(
      granted: permissions.toList(),
    ),
    HealthGrantsFailed(:final problem) => PermissionsMessage(
      granted: [],
      problem: problem,
    ),
  };

  @override
  Future<bool> openSettings() => _phone.openSettings();

  @override
  Future<ReadMessage> readSleep(int fromMs, int toMs) async =>
      switch (await _phone.readSleep(_instant(fromMs), _instant(toMs))) {
        HealthReadFailed(:final problem) => ReadMessage(
          sessions: [],
          problem: problem,
        ),
        HealthSleep(:final sessions) => ReadMessage(
          sessions: [
            for (final session in sessions)
              SessionMessage(
                id: session.id,
                startMs: session.start.millisecondsSinceEpoch,
                endMs: session.end.millisecondsSinceEpoch,
                startOffsetMinutes: session.startOffset?.inMinutes,
                endOffsetMinutes: session.endOffset?.inMinutes,
                awake: [
                  for (final pause in session.awake)
                    AwakeMessage(
                      startMs: pause.start.millisecondsSinceEpoch,
                      endMs: pause.end.millisecondsSinceEpoch,
                    ),
                ],
                fromNightInn: session.fromNightInn,
              ),
          ],
        ),
      };

  @override
  Future<HealthProblem?> writeSleep(SessionMessage session) =>
      _phone.writeSleep(
        HealthSleepSession(
          id: session.id,
          start: _instant(session.startMs),
          end: _instant(session.endMs),
          startOffset: Duration(minutes: session.startOffsetMinutes!),
          endOffset: Duration(minutes: session.endOffsetMinutes!),
          awake: [
            for (final pause in session.awake)
              (start: _instant(pause.startMs), end: _instant(pause.endMs)),
          ],
        ),
      );

  @override
  Future<HealthProblem?> deleteAllSleep() => _phone.deleteAllSleep();

  DateTime _instant(int ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
}
