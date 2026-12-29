import 'package:flutter_test/flutter_test.dart';
import 'package:ni_health/ni_health.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/health/night_session.dart';
import 'package:night_inn/features/health/other_sleep.dart';

import '../../domain/support.dart';

void main() {
  group('sessionOf', () {
    final plan = plannedNight();
    DateTime at(int hours, [int minutes = 0]) =>
        plan.bedtime.add(Duration(hours: hours, minutes: minutes));
    Night night(List<OpenStretch> stretches) =>
        Night(id: 'night-1', plan: plan, stretches: stretches);

    test('keeps the time, the id and the offsets of the night', () {
      final harvest = SleepSchedule.everyDay(usualPlan)
          .nightOf(LocalDate(2026, 10, 31), TestZone.fallBack);
      final session = sessionOf(finishedNight(plan: harvest))!;

      expect(session.id, 'night-2026-10-31');
      expect(session.start, harvest.bedtime);
      expect(session.end, harvest.wakeTime);
      expect(session.startOffset, const Duration(hours: -4));
      expect(session.endOffset, const Duration(hours: -5));
      expect(session.awake, isEmpty);
      expect(session.asleep, const Duration(hours: 9));
    });

    test('turns the time between two stretches into a break', () {
      final broken = night([
        OpenStretch(at(0), at(2)),
        // Opened again at once, so this is no break.
        OpenStretch(at(2), at(3)),
        OpenStretch(at(4), at(8)),
      ]);
      final session = sessionOf(broken)!;

      expect(session.awake, [(start: at(3), end: at(4))]);
      expect(session.asleep, broken.timeAsleep);
    });

    test('counts no more sleep than the night does', () {
      for (final odd in [
        night([OpenStretch(at(-5), at(8))]),
        night([OpenStretch(at(0), at(500))]),
        night([OpenStretch(at(-5), at(-4)), OpenStretch(at(1), at(8))]),
        night([
          OpenStretch(at(0), at(3)),
          OpenStretch(at(4), at(4)),
          OpenStretch(at(5), at(8)),
        ]),
        night([OpenStretch(at(0), at(3)), OpenStretch(at(100), at(101))]),
      ]) {
        final session = sessionOf(odd)!;
        expect(session.asleep, odd.timeAsleep);
        expect(
          session.end.difference(session.start),
          lessThan(const Duration(hours: 24)),
        );
      }
    });

    test('time in unlocked apps is a break', () {
      final unlocked = Night.open(id: 'night-1', plan: plan, at: at(0))
          .withEvent(EmergencyUnlocked(at(1)))
          .close(at(8))
          .withAppUse([(from: at(2), to: at(3))]);
      final session = sessionOf(unlocked)!;
      expect(session.awake, [(start: at(2), end: at(3))]);
      expect(session.asleep, unlocked.timeAsleep);
    });

    test('a night without sleep or that is not over has no session', () {
      expect(sessionOf(night([OpenStretch(at(0))])), isNull);
      expect(sessionOf(night([OpenStretch(at(0), at(0))])), isNull);
      expect(sessionOf(night([OpenStretch(at(-9), at(-8))])), isNull);
    });
  });

  group('sleepOfOthers', () {
    HealthSleepSession session(
      String id,
      int from,
      int to, {
      bool own = false,
      int awake = 0,
    }) {
      final day = DateTime.utc(2026, 12, 28);
      return HealthSleepSession(
        id: id,
        start: day.add(Duration(hours: from)),
        end: day.add(Duration(hours: to)),
        fromNightInn: own,
        awake: [
          if (awake > 0)
            (
              start: day.add(Duration(hours: from)),
              end: day.add(Duration(hours: from + awake)),
            ),
        ],
      );
    }

    test('keeps one session of those that overlap, newest first', () {
      final kept = sleepOfOthers([
        session('phone', 0, 8, awake: 4),
        session('watch', 1, 7),
        session('nap', 8, 9),
        session('own', 20, 30, own: true),
        session('next night', 24, 32),
      ]);
      expect(kept.map((it) => it.id), ['next night', 'nap', 'watch']);
    });
  });
}
