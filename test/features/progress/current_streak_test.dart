import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/game/game_repository.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/streak/streak.dart';
import 'package:night_inn/features/progress/progress_providers.dart';

import '../../domain/support.dart';
import 'support.dart';

void main() {
  /// Settles the first [settled] nights, then lets [more] happen.
  Future<Streak> streakAt(
    DateTime now, {
    required int settled,
    List<Night> more = const [],
    Night? open,
  }) async {
    final container = await progressContainer(TestClock(now));
    for (var i = 0; i < settled; i++) {
      await container.settle(finishedNight(plan: plannedNight(i)));
    }
    for (final night in more) {
      await container.addNight(night);
    }
    if (open != null) await container.read(nightRepositoryProvider).open(open);
    final listening = container.listen(currentStreakProvider, (_, _) {});
    addTearDown(listening.close);
    return await container.read(currentStreakProvider.future);
  }

  Night openNight(int day) {
    final plan = plannedNight(day);
    return Night.open(id: 'open', plan: plan, at: plan.bedtime);
  }

  DateTime june(int day, int hour) => DateTime.utc(2026, 6, day, hour);

  test('is empty before the first night', () async {
    expect(await streakAt(june(1, 12), settled: 0), Streak());
  });

  // The last of eight settled nights ended on 9 June at 7:00.
  for (final (moment, now, current, candles) in [
    ('on the same day', june(9, 12), 8, 1),
    ('while the next night can still be opened', june(10, 6), 8, 1),
    ('after one missed night', june(10, 8), 8, 0),
    ('after two missed nights', june(11, 8), 4, 0),
  ]) {
    test('shows what is left $moment', () async {
      final streak = await streakAt(now, settled: 8);
      expect((streak.current, streak.candles), (current, candles));
      expect(streak.best, 8);
    });
  }

  test('counts a night that is over but not settled yet', () async {
    final streak = await streakAt(
      june(4, 12),
      settled: 2,
      more: [finishedNight(plan: plannedNight(2))],
    );
    expect(streak.current, 3);
  });

  for (final (moment, now, current) in [
    ('not before it is over', june(5, 12), 4),
    ('once it is over', june(6, 12), 2),
  ]) {
    test('counts a haunted night that is not settled, $moment', () async {
      final streak = await streakAt(
        now,
        settled: 4,
        more: [finishedNight(plan: plannedNight(4), slips: 9)],
      );
      expect(streak.current, current);
    });
  }

  test('a night that is still open is not missed, even after waking', () async {
    final streak = await streakAt(june(6, 9), settled: 4, open: openNight(4));
    expect(streak.current, 4);
  });

  test('a night that was closed too soon is not missed', () async {
    final streak = await streakAt(
      june(6, 3),
      settled: 4,
      more: [
        finishedNight(plan: plannedNight(4), asleep: const Duration(hours: 1)),
      ],
    );
    expect(streak.current, 4);
  });

  test('a clock that was weeks behind for a night does not show', () async {
    final clock = TestClock(june(11, 12));
    final container = await progressContainer(clock);
    for (var i = 0; i < 10; i++) {
      await container.settle(finishedNight(plan: plannedNight(i)));
    }
    await container.settle(finishedNight(plan: plannedNight(-30)));
    final listening = container.listen(currentStreakProvider, (_, _) {});
    addTearDown(listening.close);
    final streak = await container.read(currentStreakProvider.future);
    expect((streak.current, streak.candles), (10, 1));
  });

  test('a clock that was behind does not harm unsettled nights', () async {
    final container = await progressContainer(TestClock(june(12, 12)));
    for (var i = 0; i < 10; i++) {
      await container.settle(finishedNight(plan: plannedNight(i)));
    }
    await container.settle(finishedNight(plan: plannedNight(-30)));
    await container.addNight(finishedNight(plan: plannedNight(10)));
    final listening = container.listen(currentStreakProvider, (_, _) {});
    addTearDown(listening.close);
    final streak = await container.read(currentStreakProvider.future);
    expect((streak.current, streak.candles), (11, 1));
  });

  test('follows a night that ends while the screen is open', () async {
    final container = await progressContainer(TestClock(june(6, 9)));
    for (var i = 0; i < 4; i++) {
      await container.settle(finishedNight(plan: plannedNight(i)));
    }
    final nights = container.read(nightRepositoryProvider);
    await nights.open(openNight(4));
    final listening = container.listen(currentStreakProvider, (_, _) {});
    addTearDown(listening.close);
    expect((await container.read(currentStreakProvider.future)).current, 4);

    await nights.change('open', (night) => night.close(june(6, 7)));
    await pumpEventQueue();
    expect((await container.read(currentStreakProvider.future)).current, 5);
  });

  // The provider repeats the steps of GameRepository.settle, so settling must
  // never change what it shows.
  for (var seed = 0; seed < 20; seed++) {
    test('agrees with really settling the nights, history $seed', () async {
      final random = Random(seed);
      const days = 20;
      final container = await progressContainer(
        TestClock(plannedNight(days).wakeTime.add(const Duration(hours: 5))),
      );
      final unsettledFrom = days - random.nextInt(6);
      final unsettled = <Night>[];
      for (var day = 0; day <= days; day++) {
        if (random.nextInt(6) == 0) continue;
        final night = finishedNight(
          plan: plannedNight(day),
          slips: random.nextInt(4) == 0 ? 9 : 0,
        );
        if (day < unsettledFrom) {
          await container.settle(night);
        } else {
          unsettled.add(night);
        }
        if (day < unsettledFrom && random.nextInt(8) == 0) {
          await container.settle(finishedNight(plan: plannedNight(day - 40)));
        }
      }
      for (final night in unsettled) {
        await container.addNight(night);
      }
      final listening = container.listen(currentStreakProvider, (_, _) {});
      addTearDown(listening.close);
      final shown = await container.read(currentStreakProvider.future);

      for (final night in unsettled) {
        expect(
          await container.settleSaved(
            night.id,
            now: container.read(clockProvider)(),
          ),
          isA<NightSettled>(),
        );
      }
      container.invalidate(currentStreakProvider);
      expect(await container.read(currentStreakProvider.future), shown);
    });
  }

  test('a night opened under a wrong clock does not count', () async {
    final streak = await streakAt(
      june(5, 12),
      settled: 4,
      open: openNight(300),
    );
    expect(streak.current, 4);
  });
}
