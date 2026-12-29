import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';

import 'support.dart';

void main() {
  final plan = plannedNight();
  Night open([Duration late = Duration.zero]) =>
      Night.open(id: 'n', plan: plan, at: plan.bedtime.add(late));
  DateTime after(int minutes) => plan.bedtime.add(Duration(minutes: minutes));

  group('Night', () {
    test('measures sleep without the time spent up', () {
      final night = open()
          .close(after(120))
          .reopen(after(150))
          .close(plan.wakeTime);
      expect(night.timeAsleep, const Duration(hours: 7, minutes: 30));
      expect(night.lateness, const Duration(minutes: 30));
    });

    test('does not count an evening on the sofa as sleep', () {
      final night = open(const Duration(hours: -5)).close(plan.wakeTime);
      expect(night.timeAsleep, const Duration(hours: 9));
    });

    test('survives a clock that is turned back', () {
      final night = open().close(after(-60));
      expect(night.timeAsleep, Duration.zero);
      final reopened = night.reopen(after(-90));
      expect(reopened.lateness, Duration.zero);
    });

    test('time up before the evening does not shorten the night', () {
      final night = open(const Duration(hours: -5))
          .close(after(-295))
          .reopen(after(0))
          .close(plan.wakeTime);
      expect(night.timeAsleep, const Duration(hours: 8));
      expect(night.lateness, Duration.zero);
      expect(NightScore.of(night).total, 100);
    });

    test('a clock that jumps ahead cannot add years of sleep', () {
      final night = open()
          .close(after(60 * 24 * 1700))
          .reopen(after(200))
          .close(plan.wakeTime);
      expect(night.timeAsleep, const Duration(hours: 8) + Night.lateWake);
    });

    test('refuses stretches that overlap or are missing', () {
      Night build(List<OpenStretch> stretches) =>
          Night(id: 'n', plan: plan, stretches: stretches);
      expect(() => build([]), throwsArgumentError);
      expect(
        () => build([OpenStretch(after(0)), OpenStretch(after(5))]),
        throwsArgumentError,
      );
      expect(
        () => build([OpenStretch(after(0), after(9)), OpenStretch(after(5))]),
        throwsArgumentError,
      );
      expect(() => OpenStretch(after(5), after(0)), throwsArgumentError);
    });

    test('knows when it was opened by a clock that was ahead', () {
      final night = open();
      expect(night.isFromWrongClock(after(-60 * 24 * 1000)), isTrue);
      expect(night.close(after(1)).isFromWrongClock(after(-120)), isTrue);
      expect(night.isFromWrongClock(after(-5)), isFalse);
      expect(night.isFromWrongClock(plan.wakeTime), isFalse);
    });

    test('can only be changed while it is open', () {
      final closed = open().close(plan.wakeTime);
      expect(() => closed.close(plan.wakeTime), throwsStateError);
      expect(
        () => closed.withEvent(BlockedAppOpened(after(1))),
        throwsStateError,
      );
      expect(() => open().reopen(after(1)), throwsStateError);
    });

    test('keeps its events when closed and reopened', () {
      final night = open()
          .withEvent(BlockedAppOpened(after(1)))
          .close(after(10))
          .reopen(after(20));
      expect(night.slips, 1);
    });

    test('closes itself at the wake time when forgotten', () {
      final night = open();
      final limit = plan.wakeTime.add(Night.lateWake);
      const second = Duration(seconds: 1);
      expect(night.closeIfOverdue(limit.subtract(second)), isNull);
      expect(night.closeIfOverdue(limit)!.closedAt, plan.wakeTime);
      expect(night.close(after(5)).closeIfOverdue(limit), isNull);
    });

    test('is not over when closed in the middle of the night', () {
      final night = open().close(after(180));
      expect(night.canSettle(after(180)), isFalse);
      final early = plan.wakeTime.subtract(Night.earlyWake);
      expect(night.canSettle(early), isTrue);
      expect(open().canSettle(plan.wakeTime), isFalse);
    });

    group('after an emergency unlock', () {
      ({DateTime from, DateTime to}) use(int from, int to) =>
          (from: after(from), to: after(to));
      Night unlocked(List<({DateTime from, DateTime to})> uses) => open()
          .withEvent(EmergencyUnlocked(after(10)))
          .close(plan.wakeTime)
          .withAppUse(uses);

      test('time in the apps is no sleep, and nothing else', () {
        final night = unlocked([use(20, 80), use(200, 230)]);
        expect(night.timeInApps, const Duration(minutes: 90));
        expect(night.timeAsleep, const Duration(hours: 6, minutes: 30));
        expect(night.asleep, [
          OpenStretch(after(0), after(20)),
          OpenStretch(after(80), after(200)),
          OpenStretch(after(230), plan.wakeTime),
        ]);
        expect(night.slips, 0);
        expect(night.lateness, Duration.zero);
        final score = NightScore.of(night);
        expect(score.punctuality, 35);
        expect(score.calm, 20);
      });

      test('scrolling all night is no good night', () {
        final score = NightScore.of(unlocked([use(10, 470)]));
        expect(score.sleep, 0);
        expect(score.grade, NightGrade.rough);
      });

      test('the unlock alone and a short look cost nothing', () {
        expect(NightScore.of(unlocked([])).total, 100);
        expect(NightScore.of(unlocked([use(20, 40)])).total, 100);
      });

      test('going from app to app is one use, and a glance is none', () {
        final night = unlocked([
          (from: after(30), to: after(31)),
          (from: after(31).add(const Duration(seconds: 30)), to: after(35)),
          (from: after(100), to: after(100).add(const Duration(seconds: 59))),
        ]);
        expect(night.events.whereType<AppsUsed>(), [
          AppsUsed(after(30), after(35)),
        ]);
      });

      test('counts only what came after the unlock', () {
        expect(unlocked([use(0, 30)]).timeInApps, const Duration(minutes: 20));
        expect(unlocked([use(0, 10)]).timeInApps, Duration.zero);
        final never = open().close(plan.wakeTime);
        expect(never.withAppUse([use(20, 80)]), never);
      });

      test('measuring again takes the place of the first time', () {
        final night = unlocked([use(20, 80)]);
        expect(night.withAppUse([use(20, 80)]), night);
        expect(
          night.withAppUse([use(20, 50)]).timeInApps,
          const Duration(minutes: 30),
        );
      });

      test('time that was no sleep anyway is not taken away twice', () {
        final night = open()
            .withEvent(EmergencyUnlocked(after(10)))
            .close(after(60))
            .reopen(after(120))
            .close(plan.wakeTime)
            .withAppUse([use(50, 130), use(900, 1000)]);
        expect(night.timeAsleep, const Duration(minutes: 50 + 350));
      });

      test('refuses a use that ends before it begins', () {
        expect(() => AppsUsed(after(5), after(5)), throwsArgumentError);
      });
    });

    group('slips', () {
      test('counts a burst of openings once', () {
        var night = open();
        for (final seconds in [0, 10, 59, 60, 70, 200]) {
          night = night.withEvent(
            BlockedAppOpened(plan.bedtime.add(Duration(seconds: seconds))),
          );
        }
        expect(night.slips, 3);
      });

      test('an emergency unlock costs nothing, nor does what follows', () {
        final night = open()
            .withEvent(BlockedAppOpened(after(1)))
            .withEvent(EmergencyUnlocked(after(5)))
            .withEvent(BlockedAppOpened(after(10)))
            .withEvent(BlockedAppOpened(after(20)));
        expect(night.slips, 1);
      });

      test('the opening that led to an emergency unlock costs nothing', () {
        Night unlockedAfter(Duration time) => open()
            .withEvent(BlockedAppOpened(after(1)))
            .withEvent(BlockedAppOpened(after(10)))
            .withEvent(EmergencyUnlocked(after(10).add(time)))
            .withEvent(BlockedAppOpened(after(20)));
        expect(unlockedAfter(Duration.zero).slips, 1);
        expect(unlockedAfter(Night.unlockGrace).slips, 1);
        expect(
          unlockedAfter(Night.unlockGrace + const Duration(seconds: 1)).slips,
          2,
        );

        // An opening half a minute ago has brought its monster already, even if
        // another one of the same slip followed.
        Night burst(List<int> openings, int unlock) => openings
            .fold(
              open(),
              (night, seconds) => night.withEvent(
                BlockedAppOpened(after(1).add(Duration(seconds: seconds))),
              ),
            )
            .withEvent(
              EmergencyUnlocked(after(1).add(Duration(seconds: unlock))),
            );
        expect(burst([0, 50], 55).slips, 1);
        expect(burst([0, 20], 25).slips, 0);

        // The clock was turned back in between.
        expect(burst([3600], 0).slips, 1);

        final first = open()
            .withEvent(BlockedAppOpened(after(1)))
            .withEvent(EmergencyUnlocked(after(1)));
        expect(first.slips, 0);
        expect(open().withEvent(EmergencyUnlocked(after(1))).slips, 0);
      });

      test('new events never lower the count, even if the clock jumps', () {
        var night = open();
        var last = 0;
        for (final minutes in [50, 10, 11, -300, 400, 0]) {
          night = night.withEvent(BlockedAppOpened(after(minutes)));
          expect(night.slips, greaterThanOrEqualTo(last));
          last = night.slips;
        }
        expect(last, 6);
      });
    });
  });

  group('NightScore', () {
    NightScore score({int late = 0, int? asleep, int slips = 0}) =>
        NightScore.of(
          finishedNight(
            late: Duration(minutes: late),
            asleep: asleep == null ? null : Duration(minutes: asleep),
            slips: slips,
          ),
        );

    test('a night on plan is perfect', () {
      expect(score().total, 100);
      expect(score().grade, NightGrade.wonderful);
    });

    test('punctuality fades from 15 minutes to 2 hours late', () {
      expect(score(late: -45).punctuality, 35);
      expect(score(late: 15).punctuality, 35);
      expect(score(late: 16).punctuality, lessThan(35));
      expect(score(late: 60).punctuality, 20);
      expect(score(late: 120).punctuality, 0);
      expect(score(late: 400).punctuality, 0);
    });

    test('sleep pays between 40 and 95 percent of the plan', () {
      expect(score(asleep: 0).sleep, 0);
      expect(score(asleep: 192).sleep, 0);
      expect(score(asleep: 324).sleep, 22);
      expect(score(asleep: 456).sleep, 45);
      expect(score(asleep: 900).sleep, 45);
    });

    test('each slip takes calm away, down to zero', () {
      expect(
        [for (var i = 0; i < 5; i++) score(slips: i).calm],
        [20, 12, 4, 0, 0],
      );
    });

    test('opening the inn and leaving again is not a good night', () {
      expect(score(asleep: 1).grade.isGood, isFalse);
    });

    test('leaving after an on-time opening makes it a late night', () {
      final score = NightScore.of(
        open().close(after(1)).reopen(after(180)).close(plan.wakeTime),
      );
      expect(score.punctuality, 0);
      expect(score.grade.isGood, isFalse);
    });

    test('a short trip out of bed is free', () {
      final score = NightScore.of(
        open().close(after(200)).reopen(after(210)).close(plan.wakeTime),
      );
      expect(score.total, 100);
    });

    test('scrolling all night is never a good night', () {
      expect(score(slips: 1).grade, NightGrade.wonderful);
      expect(score(slips: 2).grade, NightGrade.good);
      expect(score(slips: 3).grade, NightGrade.good);
      expect(score(slips: 4).grade, NightGrade.rough);
      expect(score(slips: 7).grade, NightGrade.rough);
      expect(score(slips: 8).grade, NightGrade.haunted);
      expect(score(slips: 90).grade, NightGrade.haunted);
    });

    test('grades change exactly at their limits', () {
      expect(NightGrade.of(100), NightGrade.wonderful);
      expect(NightGrade.of(85), NightGrade.wonderful);
      expect(NightGrade.of(84), NightGrade.good);
      expect(NightGrade.of(65), NightGrade.good);
      expect(NightGrade.of(64), NightGrade.rough);
      expect(NightGrade.of(40), NightGrade.rough);
      expect(NightGrade.of(39), NightGrade.haunted);
    });

    test('cannot score a night that is not over', () {
      expect(() => NightScore.of(open()), throwsStateError);
    });
  });
}
