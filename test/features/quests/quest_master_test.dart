import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/quest/quest_rules.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/economy/economy.dart';

import '../../domain/support.dart';
import 'support.dart';

DateTime _june(int day, int hour, [int minute = 0]) =>
    DateTime.utc(2026, 6, day, hour, minute);

void main() {
  late TestClock clock;
  setUp(() => clock = TestClock(noon()));

  test('waits for a bedtime', () async {
    final container = await questContainer(clock, hasBedtime: false);
    expect(await container.update(), isNull);
    expect(await container.questsOf(1), isEmpty);
  });

  test(
    'hands out quests once a day, and more when there is more to do',
    () async {
      final container = await questContainer(clock);
      await container.update();
      final first = await container.questsOf(1);
      expect(QuestRules.isForNight(first.single.kind), isTrue);

      await container.meet(['common-1']);
      await container.update();
      final more = await container.questsOf(1);
      expect(more, hasLength(2));
      expect(more, contains(first.single));

      await container.earn(500);
      await container.update();
      expect(await container.questsOf(1), hasLength(3));
      await container.wreck(AreaId.lobby);
      await container.update();
      expect(await container.questsOf(1), hasLength(3));
    },
  );

  group('a day', () {
    test('does not end at midnight, but when the night is over', () async {
      final container = await questContainer(clock);
      for (final (now, day, isDaytime) in [
        (_june(2, 7), 1, true),
        (_june(2, 22, 59), 1, true),
        (_june(2, 23), 1, false),
        (_june(3, 0, 1), 1, false),
        (_june(3, 6, 59), 1, false),
        (_june(3, 7), 2, true),
      ]) {
        clock.now = now;
        final loaded = (await container.update())!;
        expect(loaded.date, plannedNight(day).date, reason: '$now');
        expect(loaded.isDaytime, isDaytime, reason: '$now');
      }
    });

    test('begins as soon as the night before is settled', () async {
      final container = await questContainer(clock);
      final night = finishedNight(plan: plannedNight(1));
      await container.settle(night);
      clock.now = _june(3, 6);
      final day = (await container.update())!;
      expect(day.date, plannedNight(2).date);
      expect(day.isDaytime, isTrue);
    });

    test('rests while the inn is open, even before bedtime', () async {
      final container = await questContainer(clock);
      clock.now = _june(2, 22, 30);
      await container
          .read(nightRepositoryProvider)
          .open(Night.open(id: 'n', plan: plannedNight(1), at: clock.now));
      expect((await container.update())!.isDaytime, isFalse);
    });
  });

  group('changing the bedtimes at night', () {
    SleepSchedule every(int bedtime, int wakeTime) => SleepSchedule.everyDay(
      SleepPlan(bedtime: WallTime(bedtime, 0), wakeTime: WallTime(wakeTime, 0)),
    );

    for (final isRestarted in [false, true]) {
      for (final (name, now, schedule) in [
        ('later', _june(2, 23, 30), every(1, 9)),
        ('to an earlier morning', _june(3, 2), every(23, 2)),
      ]) {
        test('$name brings nothing back'
            '${isRestarted ? ', nor does a restart' : ''}', () async {
          var container = await questContainer(clock);
          await container.give(QuestKind.readGuestStory);
          await container.meet(['common-1']);
          // The last time that the app looks before bedtime.
          await container.update();
          final quest = await container.questOf(1, QuestKind.readGuestStory);
          await container.read(questRepositoryProvider).advance(quest.id, 1);

          clock.now = now;
          await container.read(scheduleRepositoryProvider).save(schedule);
          if (isRestarted) {
            container = await questContainer(
              clock,
              hasBedtime: false,
              database: container.read(databaseProvider),
              preferences: {
                'quests.last_day': container
                    .read(settingsStoreProvider)
                    .read('quests.last_day')!,
              },
            );
          }
          final day = (await container.update())!;
          expect(day.date, plannedNight(1).date);
          expect(day.isDaytime, isFalse);
          expect(await container.master.collect(quest), isFalse);
          expect(await container.questsOf(2), isEmpty);
        });
      }
    }

    test('does not count a repair of that night in the morning', () async {
      final container = await questContainer(clock);
      await container.earn(500);
      await container.wreck(AreaId.lobby);
      await container.update();
      clock.now = _june(3, 2);
      await container.read(scheduleRepositoryProvider).save(every(23, 2));
      await container.update();
      await container.read(innBuilderProvider).repair(AreaId.lobby);
      clock.now = _june(3, 7);
      await container.give(QuestKind.repairDamage, day: 2);
      expect((await container.update())!.date, plannedNight(2).date);
      expect((await container.questOf(2, QuestKind.repairDamage)).progress, 0);
    });

    test('works at once in the daytime', () async {
      final container = await questContainer(clock);
      await container.update();
      await container.read(scheduleRepositoryProvider).save(every(22, 6));
      await container.update();
      clock.now = _june(2, 22);
      expect((await container.update())!.isDaytime, isFalse);
      clock.now = _june(3, 6);
      expect((await container.update())!.date, plannedNight(2).date);
    });
  });

  test(
    'the night quest can be to open on time while the inn is open',
    () async {
      final container = await questContainer(clock);
      await container
          .read(nightRepositoryProvider)
          .open(
            Night.open(
              id: 'n',
              plan: plannedNight(1),
              at: plannedNight(1).bedtime,
            ),
          );
      clock.now = _june(3, 7, 1);
      final day = (await container.update())!;
      expect(day.date, plannedNight(2).date);
      expect(day.isDaytime, isFalse);
      expect(day.canOpenOnTime, isTrue);

      clock.now = _june(3, 0);
      expect((await container.master.loadDay())!.canOpenOnTime, isFalse);
    },
  );

  group('reading', () {
    test('counts every guest once, and no strangers', () async {
      final container = await questContainer(clock);
      await container.give(QuestKind.readGuestStory, target: 2);
      await container.meet(['common-1', 'common-2']);
      for (final (guest, progress) in [
        ('common-3', 0),
        ('common-1', 1),
        ('common-1', 1),
        ('common-2', 2),
      ]) {
        await container.master.noteGuestPage(guest);
        await container.update();
        final quest = await container.questOf(1, QuestKind.readGuestStory);
        expect(quest.progress, progress);
      }
    });

    test('does not count at night', () async {
      final container = await questContainer(clock);
      await container.give(QuestKind.readGuestStory);
      await container.meet(['common-1']);
      clock.now = _june(3, 1);
      await container.master.noteGuestPage('common-1');
      await container.update();
      expect(
        (await container.questOf(1, QuestKind.readGuestStory)).progress,
        0,
      );
    });

    test('starts over on the next day', () async {
      final container = await questContainer(clock);
      await container.meet(['common-1']);
      await container.master.noteGuestPage('common-1');
      clock.now = _june(3, 12);
      await container.give(QuestKind.readGuestStory, day: 2);
      await container.update();
      expect(
        (await container.questOf(2, QuestKind.readGuestStory)).progress,
        0,
      );
    });
  });

  group('decorating', () {
    const stored = OwnedDecoration(id: 'a', decorationId: 'rug');
    const spot = Placement(area: AreaId.lobby, x: 1, y: 1);
    final placed = stored.placeAt(spot);

    Future<int> progressAfter(
      List<OwnedDecoration> before,
      List<OwnedDecoration> now,
    ) async {
      final container = await questContainer(clock);
      await container.give(QuestKind.placeDecoration);
      await container.master.noteDecorations(before, now);
      await container.update();
      return (await container.questOf(1, QuestKind.placeDecoration)).progress;
    }

    test('counts placing and moving', () async {
      expect(await progressAfter([stored], [placed]), 1);
      expect(
        await progressAfter(
          [placed],
          [stored.placeAt(const Placement(area: AreaId.lobby, x: 2, y: 1))],
        ),
        1,
      );
    });

    test('does not count buying, storing or a backup', () async {
      expect(await progressAfter([], [stored]), 0);
      expect(await progressAfter([placed], [stored]), 0);
      expect(await progressAfter([], [placed]), 0);
      expect(await progressAfter([placed], [placed]), 0);
      const other = OwnedDecoration(id: 'b', decorationId: 'rug');
      expect(
        await progressAfter(
          [stored, other],
          [
            placed,
            other.placeAt(const Placement(area: AreaId.lobby, x: 5, y: 1)),
          ],
        ),
        0,
      );
    });

    test('needs two pieces if it asks for two', () async {
      final container = await questContainer(clock);
      await container.give(QuestKind.placeDecoration, target: 2);
      final moved = stored.placeAt(
        const Placement(area: AreaId.lobby, x: 2, y: 1),
      );
      await container.master.noteDecorations([stored], [placed]);
      await container.master.noteDecorations([placed], [moved]);
      await container.update();
      expect(
        (await container.questOf(1, QuestKind.placeDecoration)).progress,
        1,
      );
    });
  });

  test('a repair counts on its own day', () async {
    final container = await questContainer(clock);
    await container.earn(500);
    Future<int> repairAt(DateTime time) async {
      clock.now = time;
      await container.wreck(AreaId.lobby);
      await container.read(innBuilderProvider).repair(AreaId.lobby);
      await container.update();
      return (await container.questOf(1, QuestKind.repairDamage)).progress;
    }

    await container.give(QuestKind.repairDamage);
    // Yesterday, then after bedtime.
    expect(await repairAt(_june(1, 20)), 0);
    expect(await repairAt(_june(2, 23, 30)), 0);
    expect(await repairAt(_june(2, 8)), 1);
  });

  group('a night', () {
    test('finishes its quest when it is settled', () async {
      final container = await questContainer(clock);
      await container.give(QuestKind.sleepMinutes, target: 430);
      clock.now = _june(3, 8);
      await container.update();
      expect((await container.questOf(1, QuestKind.sleepMinutes)).progress, 0);

      await container.settle(finishedNight(plan: plannedNight(1)));
      await container.update();
      expect(
        (await container.questOf(1, QuestKind.sleepMinutes)).isComplete,
        isTrue,
      );
    });

    test('is judged by the plan it was slept by', () async {
      final container = await questContainer(clock);
      await container.give(QuestKind.sleepMinutes, target: 430);
      final schedule = SleepSchedule.everyDay(
        SleepPlan(bedtime: WallTime(23, 0), wakeTime: WallTime(5, 0)),
      );
      await container.read(scheduleRepositoryProvider).save(schedule);
      await container.settle(
        finishedNight(plan: schedule.nightOf(plannedNight(1).date, utcZone)),
      );
      clock.now = _june(3, 8);
      await container.update();
      expect(
        (await container.questOf(1, QuestKind.sleepMinutes)).isComplete,
        isTrue,
      );
    });

    test('that did not count finishes no quest', () async {
      final container = await questContainer(clock);
      await container.give(QuestKind.sleepMinutes, target: 430);
      // The streak covers the later night first.
      await container.settle(finishedNight(plan: plannedNight(2)));
      await container.settle(finishedNight(plan: plannedNight(1)));
      final night = await container
          .read(nightRepositoryProvider)
          .load('night-${plannedNight(1).date}');
      expect(night!.result!.coins, 0);
      await container.update();
      expect((await container.questOf(1, QuestKind.sleepMinutes)).progress, 0);
    });

    test('leaves the quest alone if the user stayed up', () async {
      final container = await questContainer(clock);
      await container.give(QuestKind.openInnOnTime);
      await container.settle(
        finishedNight(
          plan: plannedNight(1),
          asleep: const Duration(minutes: 2),
        ),
      );
      clock.now = _june(3, 8);
      await container.update();
      expect((await container.questOf(1, QuestKind.openInnOnTime)).progress, 0);
    });
  });

  group('the reward', () {
    test('is paid once', () async {
      final container = await questContainer(clock);
      await container.give(QuestKind.readGuestStory);
      final quest = await container.questOf(1, QuestKind.readGuestStory);
      expect(await container.master.collect(quest), isFalse);

      await container.read(questRepositoryProvider).advance(quest.id, 1);
      expect(
        await Future.wait([
          container.master.collect(quest),
          container.master.collect(quest),
        ]),
        unorderedEquals([true, false]),
      );
      expect(await container.coins(), 6);
    });

    test('waits for the morning, and for days after it', () async {
      final container = await questContainer(clock);
      await container.give(QuestKind.readGuestStory);
      final quest = await container.questOf(1, QuestKind.readGuestStory);
      await container.read(questRepositoryProvider).advance(quest.id, 1);
      clock.now = _june(3, 2);
      expect(await container.master.collect(quest), isFalse);
      expect(await container.coins(), 0);

      clock.now = _june(6, 12);
      expect(await container.master.collect(quest), isTrue);
      expect(await container.coins(), 6);
    });
  });
}
