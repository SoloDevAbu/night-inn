import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:ni_health/ni_health.dart';
import 'package:ni_night/ni_night.dart' show RecordingEnd, RecordingReport;
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/arrivals/arrivals.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/recording/recording.dart';
import 'package:night_inn/features/sleep/sleep.dart';

import 'device.dart';
import 'journey.dart';

/// The end of a night with everything on: the phone listens while the user is
/// elsewhere, the real alarm rings, and the morning brings guests, a night in
/// Health Connect and an image to share. Only the start of the night is made
/// up, eight hours ago.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a night ends with the alarm and a morning to share', (
    tester,
  ) async {
    await Device.allowInSettings(['SCHEDULE_EXACT_ALARM']);
    await Device.allow([
      'android.permission.POST_NOTIFICATIONS',
      'android.permission.RECORD_AUDIO',
      'android.permission.health.READ_SLEEP',
      'android.permission.health.WRITE_SLEEP',
    ]);
    final journey = await Journey.start(tester);
    final container = journey.container;

    await journey.goTo('/health');
    await journey.tap(find.text('Save my nights'));
    await journey.goTo('/recording');
    await journey.tap(find.text('Listen at night'));
    await journey.tap(find.text('Turn on'));
    await journey.until(
      'recording is on',
      () => container.read(nightRecordingProvider) == RecordingStatus.ready,
    );

    // The alarm rings on the minute, so in one to two minutes. That leaves time
    // to go elsewhere, also on a slow phone.
    final soon = DateTime.now().add(const Duration(minutes: 2));
    final wakeTime = DateTime(
      soon.year,
      soon.month,
      soon.day,
      soon.hour,
      soon.minute,
    );
    final bedtime = wakeTime.subtract(const Duration(hours: 8));
    final nights = container.read(nightRepositoryProvider);
    await nights.open(
      Night.open(
        id: 'night',
        plan: PlannedNight(
          date: LocalDate(bedtime.year, bedtime.month, bedtime.day),
          bedtime: bedtime.toUtc(),
          wakeTime: wakeTime.toUtc(),
          bedtimeOffset: bedtime.timeZoneOffset,
          wakeOffset: wakeTime.timeZoneOffset,
        ),
        at: bedtime.toUtc(),
      ),
    );
    await journey.goTo(nightLocation);
    // So close to the wake time, getting up ends the night without a question.
    await journey.see(find.text("I'm awake"));
    await journey.until(
      'the phone listens',
      () => container.read(nightRecordingProvider) == RecordingStatus.recording,
    );
    await journey.until(
      'the alarm is set',
      () =>
          container.read(alarmStatusProvider).value?.phase ==
          AlarmPhase.scheduled,
    );

    await Device.shell('input keyevent KEYCODE_HOME');
    await journey.until(
      'the alarm rings',
      () =>
          container.read(alarmStatusProvider).value?.phase ==
          AlarmPhase.ringing,
      patience: const Duration(minutes: 3),
      draws: false,
    );
    expect(DateTime.now().isBefore(wakeTime), isFalse);
    // Nobody opened the app since, so it listened on its own until the end.
    final recorder = container.read(nightRecorderProvider);
    RecordingReport? report;
    for (var i = 0; i < 50 && report?.end == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      report = await recorder.report('night');
    }
    expect(report!.end, RecordingEnd.finished);
    expect(
      report.endedAt!.difference(wakeTime).abs(),
      lessThan(const Duration(seconds: 5)),
    );
    expect(report.missed, lessThan(const Duration(seconds: 5)));
    await Device.open(Device.app);
    await journey.untilInFront();
    await journey.tap(find.text("I'm up"));

    await journey.see(find.text('Good morning'));
    await journey.scrollTo(find.byType(MorningArrivals));
    await journey.scrollTo(find.textContaining('first visit'));
    expect(await nights.loadOpen(), isNull);
    expect(await recorder.activeNight(), isNull);
    expect(
      (await container.read(walletRepositoryProvider).load()).coins,
      isPositive,
    );

    // The night is written once the morning is worked out.
    final health = container.read(sleepHealthProvider);
    var saved = <HealthSleepSession>[];
    for (var i = 0; i < 50 && saved.isEmpty; i++) {
      await journey.wait(const Duration(milliseconds: 200));
      final read = await health.readSleep(
        bedtime.toUtc().subtract(const Duration(hours: 1)),
        DateTime.timestamp().add(const Duration(hours: 1)),
      );
      expect(read, isA<HealthSleep>());
      saved = (read as HealthSleep).sessions;
    }
    expect(saved, hasLength(1));
    expect(saved.single.fromNightInn, isTrue);
    final night = (await nights.load('night'))!.night;
    expect(saved.single.start, bedtime.toUtc());
    expect(saved.single.end.isBefore(wakeTime), isFalse);
    expect(
      saved.single.end.difference(night.closedAt!).abs(),
      lessThan(const Duration(seconds: 1)),
    );

    await journey.scrollTo(find.text('Share this morning'));
    await journey.tap(find.text('Share this morning'));
    await journey.tap(find.text('Image'));
    await journey.scrollTo(find.text('Share'));
    await journey.tap(find.text('Share'));
    // Android's own list of apps to share with.
    await Device.expectInFront('Chooser');
    await Device.shell('input keyevent KEYCODE_BACK');
    await Device.open(Device.app);
    await journey.untilInFront();
    await journey.end();
  });
}
