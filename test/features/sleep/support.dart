import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_alarm/ni_alarm_fake.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/sleep/sleep.dart';

import '../../domain/support.dart';
import '../../support/app_harness.dart';

/// Moves only when a test says so. Starts on 1 June 2026, an hour before the
/// bedtime of [usualPlan].
class TestClock {
  DateTime now = DateTime.utc(2026, 6, 1, 22);

  DateTime call() => now;
}

/// Only the screens of this feature, so that no other one changes these tests.
final sleepRoutes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const SizedBox(key: Key('home')),
    routes: [nightRoute, bedtimesRoute, morningRoute(const [])],
  ),
];

/// The app with [schedule] saved, but not yet started. Reading
/// [nightKeeperProvider] starts it.
Future<ProviderContainer> sleepContainer(
  TestClock clock, {
  SleepSchedule? schedule,
  LocalTimeZone zone = utcZone,
  Night? night,
  List<Override> overrides = const [],
}) async {
  final container = await createTestContainer(
    now: clock.call,
    routes: sleepRoutes,
    startup: const [],
    overrides: [timeZoneProvider.overrideWithValue(zone), ...overrides],
  );
  // The phone is in [zone] as well, wherever these tests run.
  (container.read(gentleAlarmProvider) as FakeGentleAlarm).toInstant = (time) {
    final wall = DateTime.utc(
      time.year,
      time.month,
      time.day,
      time.hour,
      time.minute,
    );
    return wall.subtract(zone.offsetAt(wall));
  };
  if (schedule != null) {
    await container.read(scheduleRepositoryProvider).save(schedule);
  }
  if (night != null) await container.read(nightRepositoryProvider).open(night);
  return container;
}

SleepSchedule get usualSchedule => SleepSchedule.everyDay(usualPlan);

Night openNight({DateTime? at, PlannedNight? plan, String id = 'night'}) {
  final planned = plan ?? plannedNight();
  return Night.open(id: id, plan: planned, at: at ?? planned.bedtime);
}

extension SleepContainer on ProviderContainer {
  String get location => read(routerProvider).state.uri.path;

  Future<Night?> savedNight(String id) async =>
      (await read(nightRepositoryProvider).load(id))?.night;
}

/// Lets queries answer and shows what follows from them.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump();
  }
}
