import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/schedule/schedule_repository.dart';
import 'package:night_inn/data/streak/streak_repository.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';

import '../domain/support.dart';
import 'support.dart';

void main() {
  late AppDatabase db;
  late NightRepository nights;
  setUp(() {
    db = memoryDatabase();
    nights = NightRepository(db);
  });

  test('the schedule comes back as it was saved', () async {
    final repository = ScheduleRepository(db);
    expect(await repository.load(), isNull);
    final schedule = SleepSchedule.everyDay(usualPlan).withPlan(
      DateTime.friday,
      SleepPlan(bedtime: WallTime(0, 30), wakeTime: WallTime(9, 15)),
    );
    await repository.save(SleepSchedule.everyDay(usualPlan));
    await repository.save(schedule);
    expect(await repository.load(), schedule);
  });

  test('a night comes back exactly as it was saved', () async {
    // The clocks change in this night, so its two offsets differ.
    final plan = SleepSchedule.everyDay(usualPlan)
        .nightOf(LocalDate(2026, 3, 7), TestZone.springForward);
    expect(plan.bedtimeOffset, isNot(plan.wakeOffset));
    final opened = plan.bedtime.add(const Duration(microseconds: 123457));
    final night = Night.open(id: 'a', plan: plan, at: opened)
        .withEvent(BlockedAppOpened(opened.add(const Duration(hours: 1))))
        // The phone's clock was turned back in between.
        .withEvent(EmergencyUnlocked(opened.add(const Duration(minutes: 1))))
        .withEvent(BlockedAppOpened(opened.add(const Duration(hours: 2))))
        .close(opened.add(const Duration(hours: 3)))
        .reopen(opened.add(const Duration(hours: 4)))
        .close(plan.wakeTime)
        .withAppUse([
          for (final hours in [2, 5])
            (
              from: opened.add(Duration(hours: hours)),
              to: opened.add(Duration(hours: hours, minutes: 30)),
            ),
        ]);
    expect(night.events.whereType<AppsUsed>(), hasLength(2));

    await nights.open(night);
    expect(await nights.load('a'), NightRecord(night, null));
  });

  test('opening twice keeps the first night', () async {
    final first = Night.open(
      id: 'a',
      plan: plannedNight(),
      at: plannedNight().bedtime,
    );
    final second = Night.open(
      id: 'b',
      plan: plannedNight(),
      at: plannedNight().bedtime,
    );
    final results = await Future.wait([
      nights.open(first),
      nights.open(second),
    ]);
    expect(results, [first, first]);
    expect(await nights.load('b'), isNull);
    expect(await nights.loadOpen(), first);
  });

  group('the same night', () {
    final plan = plannedNight();
    // Closed after four hours. Then the wake time moves by five minutes.
    final closed = Night.open(
      id: 'a',
      plan: plan,
      at: plan.bedtime,
    ).close(plan.bedtime.add(const Duration(hours: 4)));
    final again = Night.open(
      id: 'b',
      plan: PlannedNight(
        date: plan.date,
        bedtime: plan.bedtime,
        wakeTime: plan.wakeTime.add(const Duration(minutes: 5)),
        bedtimeOffset: plan.bedtimeOffset,
        wakeOffset: plan.wakeOffset,
      ),
      at: plan.bedtime.add(const Duration(hours: 5)),
    );

    test('is reopened, not opened as a second one', () async {
      await nights.open(closed);
      expect(await nights.open(again), closed.reopen(again.openedAt));
      expect(await nights.loadUnsettled(), [closed.reopen(again.openedAt)]);
    });

    test('is reopened even if a wrong clock left another one open', () async {
      final future = plannedNight(300);
      await nights.open(closed);
      await nights.open(
        Night.open(id: 'wrong', plan: future, at: future.bedtime),
      );
      expect(await nights.open(again), closed.reopen(again.openedAt));
      expect(await nights.loadUnsettled(), [closed.reopen(again.openedAt)]);
    });

    test('cannot be opened again once it is settled', () async {
      await StreakRepository(db)
          .change((streak) => streak.record(plan, NightGrade.good));
      await expectLater(nights.open(again), throwsStateError);
      expect(await nights.loadUnsettled(), isEmpty);
    });

    test('can be real again after a flight west', () async {
      await nights.open(closed);
      const day = Duration(hours: 12);
      final second = Night.open(
        id: 'b',
        plan: PlannedNight(
          date: plan.date,
          bedtime: plan.bedtime.add(day),
          wakeTime: plan.wakeTime.add(day),
          bedtimeOffset: -day,
          wakeOffset: -day,
        ),
        at: plan.bedtime.add(day),
      );
      expect(await nights.open(second), second);
    });
  });

  test('a night from a wrong clock does not block the real one', () async {
    final future = plannedNight(300);
    final wrong = Night.open(id: 'wrong', plan: future, at: future.bedtime);
    await nights.open(wrong);
    await StreakRepository(db).change((streak) => streak.excuse(future));
    final real = Night.open(
      id: 'real',
      plan: plannedNight(),
      at: plannedNight().bedtime,
    );
    expect(await nights.open(real), real);
    expect(await nights.loadUnsettled(), [real]);
  });

  test('reopening is refused while another night is open', () async {
    final first = finishedNight();
    final plan = plannedNight(1);
    final second = Night.open(id: 'b', plan: plan, at: plan.bedtime);
    await nights.open(first);
    await nights.open(second);
    await expectLater(
      nights.change(first.id, (night) => night.reopen(plan.bedtime)),
      throwsStateError,
    );
    expect(await nights.load(first.id), NightRecord(first, null));
    expect(await nights.loadOpen(), second);
  });

  test('changes at the same time do not undo each other', () async {
    final plan = plannedNight();
    await nights.open(Night.open(id: 'a', plan: plan, at: plan.bedtime));
    await Future.wait([
      for (var i = 0; i < 10; i++)
        nights.change(
          'a',
          (night) => night.withEvent(
            BlockedAppOpened(plan.bedtime.add(Duration(minutes: i))),
          ),
        ),
    ]);
    expect((await nights.load('a'))!.night.events, hasLength(10));
  });

  test('a forgotten night is closed once it is overdue', () async {
    final plan = plannedNight();
    final night = Night.open(id: 'a', plan: plan, at: plan.bedtime);
    await nights.open(night);
    Future<Night> closeAt(DateTime now) =>
        nights.change('a', (night) => night.closeIfOverdue(now));

    expect(await closeAt(plan.wakeTime), night);
    expect(await nights.loadOpen(), night);
    await closeAt(plan.wakeTime.add(Night.lateWake));
    expect(await nights.loadOpen(), isNull);
    expect(await nights.loadUnsettled(), [night.close(plan.wakeTime)]);
  });

  test('a change cannot turn a night into another one', () async {
    await nights.open(finishedNight());
    await expectLater(
      nights.change(
        finishedNight().id,
        (_) => finishedNight(plan: plannedNight(1)),
      ),
      throwsArgumentError,
    );
    await expectLater(nights.change('x', (night) => night), throwsStateError);
  });

  test('discarding removes the night and all its parts', () async {
    final empty = await dump(db);
    final night = finishedNight(slips: 3);
    await nights.open(night);
    await nights.discard(night.id);
    expect(await dump(db), empty);
  });

  test('history covers whole days, oldest first', () async {
    for (final day in [3, 1, 0, 2]) {
      await nights.open(finishedNight(plan: plannedNight(day), slips: day));
    }
    final first = plannedNight(1).date;
    final last = plannedNight(2).date;
    final expected = [
      for (final day in [1, 2])
        NightRecord(finishedNight(plan: plannedNight(day), slips: day), null),
    ];
    expect(await nights.loadHistory(first, last), expected);
    expect(await nights.watchHistory(first, last).first, expected);
  });

  test('watching the open night follows it', () async {
    final plan = plannedNight();
    final night = Night.open(id: 'a', plan: plan, at: plan.bedtime);
    final seen = <Night?>[];
    final watch = nights.watchOpen().listen(seen.add);
    await pumpEventQueue();
    await nights.open(night);
    await pumpEventQueue();
    await nights.change('a', (night) => night.close(plan.wakeTime));
    await pumpEventQueue();
    expect(seen, [null, night, null]);
    await watch.cancel();
  });
}
