import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/repair_rules.dart';
import 'package:night_inn/domain/morning/morning_rules.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/streak/streak.dart';

import 'support.dart';

/// The promises in docs/CODING_RULES.md, checked on many random players:
/// guests never die, and progress is never fully lost.
void main() {
  GameState start(int seed) => GameState(
    inn: newInn(seed: seed),
    wallet: Wallet(),
    streak: Streak(),
    book: GuestBook(),
  );
  int damage(Inn inn) =>
      inn.areas.values.fold(0, (total, area) => total + area.damage);

  /// A night in which anything may happen: opening late, slips, an emergency
  /// unlock, getting up and coming back, or forgetting to close.
  Night randomNight(SeededRandom random, int day, int carelessness) {
    final plan = plannedNight(day);
    final careless = random.chance(carelessness);
    var now = plan.bedtime.add(
      Duration(minutes: careless ? random.nextInt(300) : -random.nextInt(60)),
    );
    void wait(int most) =>
        now = now.add(Duration(minutes: random.nextInt(most)));
    var night = Night.open(id: 'night-$day', plan: plan, at: now);
    for (var i = careless ? random.nextInt(20) : 0; i > 0; i--) {
      wait(30);
      if (random.chance(20)) {
        night = night.close(now);
        wait(120);
        night = night.reopen(now);
      } else if (random.chance(5)) {
        night = night.withEvent(EmergencyUnlocked(now));
      } else {
        night = night.withEvent(BlockedAppOpened(now));
      }
    }
    if (random.chance(20)) {
      return night.closeIfOverdue(plan.wakeTime.add(Night.lateWake))!;
    }
    wait(480);
    return night.close(careless ? now : plan.wakeTime);
  }

  test('hold for 300 random players over 90 nights', () {
    for (var seed = 0; seed < 300; seed++) {
      final random = SeededRandom(seed);
      // From someone who never slips to someone who nearly always does.
      final carelessness = random.nextInt(101);
      var state = start(seed);
      GameState withInn(Inn inn, {Wallet? wallet}) => GameState(
        inn: inn,
        wallet: wallet ?? state.wallet,
        streak: state.streak,
        book: state.book,
      );

      for (var day = 0; day < 90; day++) {
        final reason = 'player $seed, night $day';
        final before = state;
        if (random.chance(carelessness ~/ 3)) continue; // Did not play.
        if (random.chance(10)) {
          final area = AreaId.values[random.nextInt(AreaId.values.length)];
          state = withInn(state.inn.unlock(area));
        }

        // Spend what was saved, now and then.
        if (random.chance(30)) {
          final area = AreaId.values[random.nextInt(AreaId.values.length)];
          final result = RepairRules.repair(
            inn: state.inn,
            wallet: state.wallet,
            areaId: area,
          );
          if (result case Repaired(:final inn, :final wallet)) {
            expect(damage(inn), lessThan(damage(state.inn)), reason: reason);
            state = withInn(inn, wallet: wallet);
          }
        }
        for (final area in state.inn.areas.values.toList()) {
          if (area.level < Area.maxLevel && random.chance(5)) {
            state = withInn(state.inn.levelUp(area.id));
          }
        }

        final night = randomNight(random, day, carelessness);
        final attacks = AttackRules.pending(
          inn: state.inn,
          night: night,
          earlier: [],
        );
        final attacked = withInn(AttackRules.apply(state.inn, attacks));
        expect(
          damage(attacked.inn) - damage(state.inn),
          lessThanOrEqualTo(Balance.maxNightDamage),
          reason: reason,
        );

        Morning? settle(GameState state) => MorningRules.settle(
          night: night,
          state: state,
          catalog: catalog,
          activeEventIds: const {},
        );
        final morning = settle(attacked)!;
        expect(settle(attacked), morning, reason: reason);
        expect(settle(morning.state), isNull, reason: reason);
        state = morning.state;

        // Guests never die.
        for (final entry in before.book.entries.values) {
          final now = state.book.entries[entry.guestId];
          expect(now, isNotNull, reason: reason);
          expect(now!.visits, greaterThanOrEqualTo(entry.visits));
        }
        // Scrolling all night never helps the streak.
        if (night.slips >= Balance.slipsForRough) {
          expect(
            state.streak.current,
            lessThanOrEqualTo(before.streak.current),
            reason: reason,
          );
        }
        // Progress never drops to zero.
        expect(
          state.wallet.coins,
          greaterThan(attacked.wallet.coins),
          reason: reason,
        );
        expect(state.streak.best, greaterThanOrEqualTo(before.streak.best));
        if (before.streak.current > 0) {
          expect(state.streak.current, greaterThan(0), reason: reason);
        }
        for (final area in before.inn.areas.values) {
          final now = state.inn.areas[area.id]!;
          expect(now.level, greaterThanOrEqualTo(area.level));
          expect(now.damage, lessThan(100), reason: reason);
        }
      }
    }
  });

  test('getting up never scores better than staying in bed', () {
    final random = SeededRandom(9);
    for (var i = 0; i < 3000; i++) {
      final plan = plannedNight();
      final minutes = [for (var j = 0; j < 4; j++) random.nextInt(600)]..sort();
      final [open, close, reopen, end] = [
        for (final minute in minutes)
          plan.bedtime.add(Duration(minutes: minute)),
      ];
      final stayed = Night.open(id: 'n', plan: plan, at: open);
      final gotUp = stayed.close(close).reopen(reopen).close(end);
      final score = NightScore.of(gotUp).total;
      expect(
        score,
        lessThanOrEqualTo(NightScore.of(stayed.close(end)).total),
        reason: '$minutes',
      );

      // Showing up for a moment at bedtime does not rescue a late night.
      final late = plan.bedtime.add(
        Balance.latestUsefulBedtime +
            Duration(minutes: 5 + random.nextInt(300)),
      );
      final trick = Night.open(id: 'n', plan: plan, at: plan.bedtime)
          .close(plan.bedtime.add(const Duration(minutes: 5)))
          .reopen(late)
          .close(late.add(const Duration(hours: 10)));
      expect(NightScore.of(trick).punctuality, 0);
    }
  });

  test('any wrecked inn recovers through good nights alone', () {
    var inn = newInn();
    for (final area in AreaId.values) {
      inn = inn.unlock(area).hurt(area, 100);
    }
    var state = GameState(
      inn: inn,
      wallet: Wallet(),
      streak: Streak(),
      book: GuestBook(),
    );
    var nights = 0;
    while (damage(state.inn) > 0) {
      state = MorningRules.settle(
        night: finishedNight(plan: plannedNight(nights)),
        state: state,
        catalog: catalog,
        activeEventIds: const {},
      )!.state;
      nights++;
      expect(nights, lessThan(60));
    }
    expect(state.book.entries, isNotEmpty);
  });

  test('two inns get different guests on the same nights', () {
    Set<String> guests(int seed) {
      var state = start(seed);
      for (var day = 0; day < 10; day++) {
        state = MorningRules.settle(
          night: finishedNight(plan: plannedNight(day)),
          state: state,
          catalog: catalog,
          activeEventIds: const {},
        )!.state;
      }
      return state.book.entries.keys.toSet();
    }

    expect(guests(1), isNot(guests(2)));
  });
}
