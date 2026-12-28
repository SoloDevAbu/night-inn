import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/streak/streak.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';

import 'support.dart';

void main() {
  const good = NightGrade.good;

  Streak goodNights(int count) {
    var streak = Streak();
    for (var i = 0; i < count; i++) {
      streak = streak.record(plannedNight(i), good);
    }
    return streak;
  }

  test('good nights in a row add up and earn candles', () {
    expect(goodNights(6).candles, 0);
    final week = goodNights(7);
    expect((week.current, week.best, week.candles), (7, 7, 1));
    expect(goodNights(30).candles, 2);
  });

  test('a rough night changes nothing', () {
    final streak = goodNights(3).record(plannedNight(3), NightGrade.rough);
    expect((streak.current, streak.best), (3, 3));
  });

  test('a haunted night burns a candle, then halves the streak', () {
    var streak = goodNights(7).record(plannedNight(7), NightGrade.haunted);
    expect((streak.current, streak.candles), (7, 0));
    streak = streak.record(plannedNight(8), NightGrade.haunted);
    expect((streak.current, streak.best), (3, 7));
  });

  test('missed nights count like haunted ones, but never reach zero', () {
    final streak = goodNights(7);
    expect(streak.asOf(plannedNight(7)).current, 7);
    expect(streak.asOf(plannedNight(8)).candles, 0);
    expect(streak.asOf(plannedNight(9)).current, 3);
    // A gap counts as at most three nights, so returning users keep some.
    expect(streak.asOf(plannedNight(10)).current, 1);
    expect(streak.asOf(plannedNight(5000)), streak.asOf(plannedNight(10)));
    expect(streak.record(plannedNight(9), good).current, 4);
  });

  test('a new user has nothing to lose', () {
    final streak = Streak().record(plannedNight(), NightGrade.haunted);
    expect(streak.current, 0);
    expect(streak.asOf(plannedNight(9)).current, 0);
  });

  test('the same night counts once', () {
    final streak = goodNights(3);
    expect(streak.record(plannedNight(2), good), streak);
    expect(streak.record(plannedNight(1), NightGrade.haunted), streak);
  });

  group('when travelling', () {
    final schedule = SleepSchedule.everyDay(usualPlan);
    final monday = LocalDate(2026, 6, 1);

    test('a date skipped by flying east is not a missed night', () {
      final honolulu = schedule.nightOf(monday, const TestZone(-10));
      final tokyo = schedule.nightOf(monday.addDays(2), const TestZone(9));
      final streak = Streak(
        current: 5,
        best: 5,
      ).record(honolulu, good).record(tokyo, good);
      expect(streak.current, 7);
    });

    test('a date repeated by flying west neither adds nor breaks', () {
      final tokyo = schedule.nightOf(monday, const TestZone(9));
      final honolulu = schedule.nightOf(monday, const TestZone(-10));
      final next = schedule.nightOf(monday.addDays(1), const TestZone(-10));
      final streak = Streak().record(tokyo, good).record(honolulu, good);
      expect(streak.current, 1);
      expect(streak.lastNight, honolulu);
      expect(streak.record(next, good).current, 2);
    });
  });

  test('recovers after the clock was years ahead', () {
    var streak = goodNights(6).record(plannedNight(2000), good);
    expect(streak.best, 6);
    final kept = streak.current;
    streak = streak.record(plannedNight(6), good);
    expect(streak.lastNight, plannedNight(6));
    expect(streak.record(plannedNight(7), good).current, kept + 1);
  });

  test('a clock that was years behind costs little', () {
    var streak = Streak(
      current: 30,
      best: 30,
      candles: 2,
      lastNight: plannedNight(),
    );
    streak = streak.record(plannedNight(-2000), good);
    expect((streak.current, streak.candles), (30, 2));
    streak = streak.record(plannedNight(1), good);
    expect((streak.current, streak.best), (16, 30));
  });

  test('goes on from a later night, never from an earlier one', () {
    final streak = Streak(current: 5, best: 9, lastNight: plannedNight(3));
    final resumed = streak.resumedFrom(plannedNight(6));
    expect(resumed.lastNight, plannedNight(6));
    expect((resumed.current, resumed.best), (5, 9));
    expect(streak.resumedFrom(plannedNight(3)), streak);
    expect(streak.resumedFrom(plannedNight(1)), streak);
    expect(Streak().resumedFrom(plannedNight()), Streak());
  });

  test('an excused night counts neither way', () {
    final streak = goodNights(3).excuse(plannedNight(3));
    expect((streak.current, streak.candles), (3, 0));
    expect(streak.record(plannedNight(4), good).current, 4);
    expect(streak.excuse(plannedNight(3)), streak);
  });

  test('a night lost to a clock that was ahead costs nothing', () {
    final schedule = SleepSchedule.everyDay(usualPlan);
    final before = Streak(
      current: 30,
      best: 30,
      candles: 2,
      lastNight: plannedNight(),
    );
    final evening = plannedNight(1).bedtime;
    for (final daysAhead in [1, 2, 1700]) {
      final wrongNow = evening.add(Duration(days: daysAhead));
      final wrong = Night.open(
        id: 'n',
        plan: schedule.currentOrNext(
          wrongNow,
          utcZone,
          lastSettled: before.lastNight,
        ),
        at: wrongNow,
      );

      // The clock is right again the next morning, after the real night.
      final now = plannedNight(1).wakeTime;
      expect(wrong.isFromWrongClock(now), isTrue);
      final passed = schedule.nightOf(plannedNight(1).date, utcZone);
      final next = schedule.currentOrNext(now, utcZone, lastSettled: passed);
      final streak = before.excuse(passed).record(next, good);
      expect(next, plannedNight(2));
      expect((streak.current, streak.candles), (31, 2), reason: '$daysAhead');
    }
  });

  test('loads candles saved under a higher limit', () {
    final streak = Streak(current: 6, best: 6, candles: 9);
    expect(streak.record(plannedNight(), good).candles, 9);
  });

  test('refuses impossible values', () {
    expect(() => Streak(current: 2, best: 1), throwsRangeError);
    expect(() => Streak(candles: -1), throwsRangeError);
  });
}
