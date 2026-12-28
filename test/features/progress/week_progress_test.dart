import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/progress/week_progress.dart';

import '../../domain/support.dart';

void main() {
  final monday = LocalDate(2026, 6, 1);

  NightSummary summary(
    int day, {
    int minutes = 480,
    NightGrade grade = NightGrade.good,
    bool isOnTime = true,
    String? id,
  }) => NightSummary(
    id: id ?? 'night-$day',
    date: monday.addDays(day),
    asleep: Duration(minutes: minutes),
    planned: const Duration(hours: 8),
    grade: grade,
    isOnTime: isOnTime,
  );

  test('a week starts on Monday, also across a new year', () {
    expect(weekOf(monday), monday);
    expect(weekOf(monday.addDays(6)), monday);
    expect(weekOf(monday.addDays(7)), monday.addDays(7));
    expect(weekOf(LocalDate(2027, 1, 1)), LocalDate(2026, 12, 28));
  });

  test('sums up only its own nights', () {
    final week = WeekProgress(monday, [
      summary(-1),
      summary(0, minutes: 400),
      summary(1, minutes: 500, grade: NightGrade.rough, isOnTime: false),
      summary(6, minutes: 450, grade: NightGrade.wonderful),
      summary(7),
    ]);
    expect(week.nights, hasLength(3));
    expect(week.averageSleep, const Duration(minutes: 450));
    expect((week.goodDays, week.days, week.onTimeNights), (2, 3, 2));
    expect(week.nightOn(DateTime.sunday)?.id, 'night-6');
    expect(week.nightOn(DateTime.wednesday), isNull);
  });

  test('an empty week has no average', () {
    expect(WeekProgress(monday, const []).averageSleep, isNull);
  });

  test('a date that comes twice after a flight west is one day', () {
    final week = WeekProgress(monday, [
      summary(0, id: 'tokyo', minutes: 470),
      summary(0, id: 'honolulu', minutes: 200),
    ]);
    expect(week.nights, hasLength(2));
    expect((week.goodDays, week.days), (1, 1));
    expect(week.nightOn(DateTime.monday)?.id, 'tokyo');
  });

  group('a night', () {
    final plan = plannedNight();

    test('counts once it is over', () {
      final open = Night.open(id: 'night', plan: plan, at: plan.bedtime);
      expect(NightSummary.of(NightRecord(open, null), plan.wakeTime), isNull);

      final closed = open.close(plan.bedtime.add(const Duration(hours: 3)));
      final record = NightRecord(closed, null);
      // The user may still go back to sleep.
      expect(NightSummary.of(record, closed.closedAt!), isNull);
      expect(
        NightSummary.of(record, plan.wakeTime)?.asleep,
        const Duration(hours: 3),
      );
    });

    test('keeps the grade it was settled with', () {
      final night = finishedNight();
      final result = NightResult(
        score: NightScore.of(night),
        total: 50,
        grade: NightGrade.rough,
        guestIds: const [],
        coins: 5,
        settledAt: plan.wakeTime,
      );
      expect(
        NightSummary.of(NightRecord(night, result), plan.wakeTime)?.grade,
        NightGrade.rough,
      );
      expect(
        NightSummary.of(NightRecord(night, null), plan.wakeTime)?.grade,
        NightGrade.wonderful,
      );
    });

    test('is on time within the grace period', () {
      bool isOnTime(int minutes) => NightSummary.of(
        NightRecord(finishedNight(late: Duration(minutes: minutes)), null),
        plan.wakeTime,
      )!.isOnTime;
      expect(isOnTime(15), isTrue);
      expect(isOnTime(16), isFalse);
    });
  });
}
