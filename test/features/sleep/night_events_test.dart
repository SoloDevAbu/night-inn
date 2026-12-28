import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_alarm/ni_alarm.dart' as alarm;
import 'package:ni_alarm/ni_alarm_fake.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/recording/recording.dart';
import 'package:night_inn/features/sleep/sleep.dart';

import '../../data/telemetry/fake_telemetry_service.dart';
import 'support.dart';

DateTime june(int day, int hour, [int minute = 0]) =>
    DateTime.utc(2026, 6, day, hour, minute);

/// What the nights tell the analytics service.
void main() {
  late TestClock clock;
  late FakeTelemetryService<AnalyticsEvent> analytics;
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    clock = TestClock();
    analytics = FakeTelemetryService();
  });

  Future<ProviderContainer> sharing({Night? night}) async {
    final container = await sleepContainer(
      clock,
      schedule: usualSchedule,
      night: night,
      overrides: [analyticsServiceProvider.overrideWithValue(analytics)],
    );
    await container.read(shareUsageProvider.notifier).set(true);
    container.listen(telemetryProvider, (_, _) {});
    return container;
  }

  Future<NightKeeper> start(ProviderContainer container) async {
    // Listens like the app does, because a provider without listeners rests.
    final keeper = container.listen(nightKeeperProvider, (_, _) {}).read();
    await pumpEventQueue();
    await keeper.tend();
    return keeper;
  }

  Future<void> expectSent(List<AnalyticsEvent> events) async {
    await pumpEventQueue();
    expect(analytics.sent, [const AnalyticsEvent.appOpened(), ...events]);
  }

  final usualStart = AnalyticsEvent.nightStarted(
    blocking: false,
    recording: false,
    alarm: true,
  );

  test('a new night says what is turned on for it, once', () async {
    final container = await sharing();
    await container.read(chosenAppsProvider.notifier).set(['com.example.app']);
    await container.read(recordingEnabledProvider.notifier).set(true);
    await container.read(alarmOnProvider.notifier).set(false);
    final keeper = await start(container);
    await keeper.open();
    await keeper.open();
    await expectSent([
      AnalyticsEvent.nightStarted(
        blocking: true,
        recording: true,
        alarm: false,
      ),
    ]);
  });

  test('a break in the night is neither an end nor a start', () async {
    final container = await sharing();
    final keeper = await start(container);
    clock.now = june(1, 23);
    final night = await keeper.open();
    clock.now = june(2, 3);
    await keeper.close(night.id);
    clock.now = june(2, 3, 10);
    expect((await keeper.open()).id, night.id);
    await expectSent([usualStart]);

    clock.now = june(2, 7);
    await keeper.close(night.id);
    await keeper.close(night.id);
    await expectSent([usualStart, AnalyticsEvent.nightFinished(NightEnd.user)]);
  });

  test('a night that was given up has a start and no finish', () async {
    final container = await sharing();
    final keeper = await start(container);
    clock.now = june(1, 23);
    final night = await keeper.open();
    clock.now = june(2, 3);
    await keeper.close(night.id);
    clock.now = june(2, 12);
    await keeper.tend();
    await expectSent([usualStart]);
  });

  test(
    'a night that replaces one from a wrong clock is not a second start',
    () async {
      final container = await sharing();
      final keeper = await start(container);
      clock.now = june(1, 23).add(const Duration(days: 300));
      final wrong = await keeper.open();
      clock.now = june(1, 23);
      await keeper.tend();
      expect(await container.savedNight(wrong.id), isNull);
      final night = await keeper.open();
      clock.now = june(2, 7);
      await keeper.close(night.id);
      await expectSent([
        usualStart,
        AnalyticsEvent.nightFinished(NightEnd.user),
      ]);
    },
  );

  test('going back to sleep after the morning ends the night once', () async {
    final container = await sharing(night: openNight());
    final keeper = await start(container);
    clock.now = june(2, 6, 45);
    await keeper.close('night');
    clock.now = june(2, 6, 50);
    expect((await keeper.open()).id, 'night');
    clock.now = june(2, 7);
    await keeper.close('night');
    await expectSent([AnalyticsEvent.nightFinished(NightEnd.user)]);
  });

  test('a forgotten night was ended by the app', () async {
    final container = await sharing(night: openNight());
    clock.now = june(2, 11);
    await start(container);
    await expectSent([AnalyticsEvent.nightFinished(NightEnd.recovered)]);
  });

  test('a forgotten night that the user closes was, too', () async {
    final container = await sharing(night: openNight());
    final keeper = await start(container);
    clock.now = june(2, 11);
    await keeper.close('night');
    await expectSent([AnalyticsEvent.nightFinished(NightEnd.recovered)]);
  });

  for (final isAppOpen in [true, false]) {
    test('the alarm ends the night, app ${isAppOpen ? 'open' : 'closed'}, '
        'once', () async {
      final container = await sharing(night: openNight());
      final fake = container.read(gentleAlarmProvider) as FakeGentleAlarm;
      await fake.schedule(
        alarm.AlarmPlan(
          nightId: 'night',
          wakeAt: alarm.WallTime(2026, 6, 2, 7, 0),
          text: alarm.AlarmText(
            title: 'Wake up',
            stopLabel: 'Stop',
            snoozeLabel: 'Snooze',
          ),
        ),
      );
      if (isAppOpen) await start(container);
      clock.now = june(2, 7, 3);
      await fake.stop();
      if (!isAppOpen) clock.now = june(2, 11);
      await start(container);
      await expectSent([AnalyticsEvent.nightFinished(NightEnd.alarm)]);
    });
  }

  test('nothing is sent once the user stops sharing', () async {
    final container = await sharing();
    await container.read(shareUsageProvider.notifier).set(false);
    final keeper = await start(container);
    final night = await keeper.open();
    clock.now = june(2, 7);
    await keeper.close(night.id);
    await pumpEventQueue();
    expect(analytics.sent, isEmpty);
  });
}
