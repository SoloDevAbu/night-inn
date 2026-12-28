import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';

import 'support.dart';

void main() {
  group('LocalDate', () {
    test('counts days across months, years and leap days', () {
      expect(LocalDate(2026, 12, 31).addDays(1), LocalDate(2027, 1, 1));
      expect(LocalDate(2028, 2, 28).addDays(1), LocalDate(2028, 2, 29));
      expect(LocalDate(2026, 3, 1).addDays(-1), LocalDate(2026, 2, 28));
      expect(LocalDate(2027, 1, 1).daysSince(LocalDate(2026, 1, 1)), 365);
      expect(LocalDate(2026, 12, 28).weekday, DateTime.monday);
    });

    test('refuses dates that do not exist', () {
      expect(() => LocalDate(2026, 2, 29), throwsArgumentError);
      expect(() => LocalDate(2026, 13, 1), throwsArgumentError);
    });

    test('reads what it writes', () {
      final date = LocalDate(2026, 6, 1);
      expect('$date', '2026-06-01');
      expect(LocalDate.parse('$date'), date);
      expect(() => LocalDate.parse('1 June'), throwsFormatException);
      expect(() => LocalDate.parse('2026-02-30'), throwsArgumentError);
    });
  });

  group('WallTime', () {
    test('measures across midnight', () {
      expect(WallTime(23, 0).until(WallTime(7, 0)), const Duration(hours: 8));
      expect(WallTime(7, 0).until(WallTime(7, 0)), Duration.zero);
      expect(WallTime.fromMinutes(90), WallTime(1, 30));
      expect(() => WallTime(24, 0), throwsRangeError);
      expect(() => WallTime.fromMinutes(-1), throwsRangeError);
    });
  });

  group('LocalTimeZone', () {
    test('a skipped time moves forward with the clocks', () {
      final instant = TestZone.springForward.instantOf(
        LocalDate(2026, 3, 8),
        WallTime(2, 30),
      );
      // 03:30 in the new offset.
      expect(instant, DateTime.utc(2026, 3, 8, 7, 30));
    });

    test('a repeated time is the first of the two', () {
      final instant = TestZone.fallBack.instantOf(
        LocalDate(2026, 11, 1),
        WallTime(1, 30),
      );
      expect(instant, DateTime.utc(2026, 11, 1, 5, 30));
    });

    test('handles offsets that are not whole hours', () {
      const kolkata = TestZone(5.5);
      expect(
        kolkata.instantOf(LocalDate(2026, 6, 1), WallTime(2, 0)),
        DateTime.utc(2026, 5, 31, 20, 30),
      );
      expect(
        kolkata.dateAt(DateTime.utc(2026, 5, 31, 18, 30)),
        LocalDate(2026, 6, 1),
      );
    });

    test('the device zone agrees with the platform', () {
      const zone = DeviceTimeZone();
      for (var month = 1; month <= 12; month++) {
        final local = DateTime(2026, month, 15, 22, 45);
        final date = LocalDate(2026, month, 15);
        expect(zone.instantOf(date, WallTime(22, 45)), local.toUtc());
        expect(zone.dateAt(local.toUtc()), date);
      }
    });

    test('refuses local instants', () {
      expect(() => utcZone.dateAt(DateTime(2026)), throwsArgumentError);
    });
  });

  group('SleepPlan', () {
    test('says why a choice is refused', () {
      SleepPlanProblem? check(int bed, int wake) => SleepPlan.check(
        bedtime: WallTime(bed, 0),
        wakeTime: WallTime(wake, 0),
      );
      expect(check(23, 7), isNull);
      expect(check(23, 1), SleepPlanProblem.tooShort);
      expect(check(23, 23), SleepPlanProblem.tooShort);
      expect(check(20, 11), SleepPlanProblem.tooLong);
      expect(
        () => SleepPlan(bedtime: WallTime(23, 0), wakeTime: WallTime(1, 0)),
        throwsArgumentError,
      );
    });
  });

  group('SleepSchedule', () {
    final schedule = SleepSchedule.everyDay(usualPlan);
    SleepSchedule daily(int bed, int wake) => SleepSchedule.everyDay(
      SleepPlan(bedtime: WallTime(bed, 0), wakeTime: WallTime(wake, 0)),
    );
    final monday = LocalDate(2026, 6, 1);

    test('needs all seven days', () {
      expect(() => SleepSchedule({1: usualPlan}), throwsArgumentError);
      expect(
        () => SleepSchedule({...schedule.plans, 8: usualPlan}),
        throwsArgumentError,
      );
    });

    test('a bedtime after midnight still belongs to the evening before', () {
      final night = daily(1, 9).nightOf(monday, utcZone);
      expect(night.date, monday);
      expect(night.bedtime, DateTime.utc(2026, 6, 2, 1));
      expect(night.wakeTime, DateTime.utc(2026, 6, 2, 9));
    });

    test('works for people who sleep in the day', () {
      final afternoon = daily(13, 21).nightOf(monday, utcZone);
      expect(afternoon.bedtime, DateTime.utc(2026, 6, 1, 13));
      expect(afternoon.wakeTime, DateTime.utc(2026, 6, 1, 21));
      final morning = daily(8, 16);
      // At 14:00 they are still asleep in the night of the day before.
      final now = DateTime.utc(2026, 6, 2, 14);
      expect(morning.currentOrNext(now, utcZone).date, monday);
    });

    test('uses the plan of the evening, not of the morning', () {
      final lateFriday = SleepPlan(
        bedtime: WallTime(0, 30),
        wakeTime: WallTime(9, 0),
      );
      final weekend = schedule.withPlan(DateTime.friday, lateFriday);
      final friday = weekend.nightOf(LocalDate(2026, 6, 5), utcZone);
      expect(friday.bedtime, DateTime.utc(2026, 6, 6, 0, 30));
      final saturday = weekend.nightOf(LocalDate(2026, 6, 6), utcZone);
      expect(saturday.bedtime, DateTime.utc(2026, 6, 6, 23));
    });

    test('clock changes make the night an hour shorter or longer', () {
      final spring = schedule.nightOf(
        LocalDate(2026, 3, 7),
        TestZone.springForward,
      );
      expect(spring.length, const Duration(hours: 7));
      final fall = schedule.nightOf(LocalDate(2026, 10, 31), TestZone.fallBack);
      expect(fall.length, const Duration(hours: 9));
      expect(fall.bedtimeOffset, const Duration(hours: -4));
      expect(fall.wakeOffset, const Duration(hours: -5));
      for (final night in [spring, fall]) {
        expect(night.localBedtime, WallTime(23, 0));
        expect(night.localWakeTime, WallTime(7, 0));
      }
    });

    test('a night remembers its local times wherever it is shown', () {
      final night = schedule.nightOf(monday, const TestZone(5.5));
      expect(night.bedtime, DateTime.utc(2026, 6, 1, 17, 30));
      expect(night.localBedtime, WallTime(23, 0));
      expect(night.localWakeTime, WallTime(7, 0));
    });

    test('finds the night under way, or else the next one', () {
      LocalDate at(int day, int hour) => schedule
          .currentOrNext(DateTime.utc(2026, 6, day, hour), utcZone)
          .date;
      expect(at(2, 6), monday);
      expect(at(2, 7), LocalDate(2026, 6, 2));
      expect(at(2, 22), LocalDate(2026, 6, 2));
    });

    test('does not offer a settled night again', () {
      final settled = schedule.nightOf(monday, utcZone);
      final early = DateTime.utc(2026, 6, 2, 6);
      expect(
        schedule.currentOrNext(early, utcZone, lastSettled: settled).date,
        LocalDate(2026, 6, 2),
      );
      // Not even if the user then moves the wake time later.
      expect(
        daily(23, 9).currentOrNext(early, utcZone, lastSettled: settled).date,
        LocalDate(2026, 6, 2),
      );
    });

    test('offers the same date again after a flight west', () {
      final tokyo = schedule.nightOf(monday, const TestZone(9));
      final landed = DateTime.utc(2026, 6, 2, 6); // 20:00 on Monday.
      final honolulu = schedule.currentOrNext(
        landed,
        const TestZone(-10),
        lastSettled: tokyo,
      );
      expect(honolulu.date, monday);
      expect(honolulu.bedtime, DateTime.utc(2026, 6, 2, 9));
    });

    test('ignores a night settled while the clock was years ahead', () {
      final wrong = schedule.nightOf(LocalDate(2031, 1, 1), utcZone);
      final now = DateTime.utc(2026, 6, 1, 20);
      expect(
        schedule.currentOrNext(now, utcZone, lastSettled: wrong).date,
        monday,
      );
    });
  });
}
