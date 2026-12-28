import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/game/game_repository.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/progress/progress.dart';

import '../../domain/support.dart';
import '../../support/app_harness.dart';

/// Moves only when a test says so. 1 June 2026, the first [plannedNight], is a
/// Monday.
class TestClock {
  new(this.now);

  DateTime now;

  DateTime call() => now;
}

Future<ProviderContainer> progressContainer(TestClock clock) async {
  final container = await createTestContainer(
    now: clock.call,
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const SizedBox(),
        routes: [
          progressRoute,
          GoRoute(
            path: 'morning/:night',
            builder: (_, _) => const SizedBox(key: Key('morning')),
          ),
        ],
      ),
    ],
    startup: const [],
    overrides: [timeZoneProvider.overrideWithValue(utcZone)],
  );
  await container
      .read(scheduleRepositoryProvider)
      .save(SleepSchedule.everyDay(usualPlan));
  await container.read(innRepositoryProvider).create(newInn());
  return container;
}

extension ProgressContainer on ProviderContainer {
  String get location => read(routerProvider).state.uri.path;

  /// Saves a night that is over, but not settled.
  Future<void> addNight(Night night) async {
    final nights = read(nightRepositoryProvider);
    await nights.open(
      Night.open(id: night.id, plan: night.plan, at: night.openedAt),
    );
    await nights.change(night.id, (_) => night);
  }

  Future<void> settle(Night night) async {
    await addNight(night);
    await settleSaved(night.id, now: night.plan.wakeTime);
  }

  Future<SettleOutcome> settleSaved(String id, {required DateTime now}) =>
      read(gameRepositoryProvider)
          .settle(id, now: now, catalog: catalog, activeEventIds: const {});
}

/// Lets queries answer and shows what follows from them.
Future<void> settleScreen(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump();
  }
}
