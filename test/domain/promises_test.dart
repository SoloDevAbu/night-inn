import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/morning/morning_rules.dart';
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

  test('hold for 300 random players over 90 nights', () {
    for (var seed = 0; seed < 300; seed++) {
      final random = SeededRandom(seed);
      // From someone who never slips to someone who nearly always does.
      final carelessness = random.nextInt(101);
      var state = start(seed);

      for (var day = 0; day < 90; day++) {
        final reason = 'player $seed, night $day';
        final before = state;
        if (random.chance(carelessness ~/ 3)) continue; // Did not play.
        if (random.chance(10)) {
          final area = AreaId.values[random.nextInt(AreaId.values.length)];
          state = GameState(
            inn: state.inn.unlock(area),
            wallet: state.wallet,
            streak: state.streak,
            book: state.book,
          );
        }

        final careless = random.chance(carelessness);
        final night = finishedNight(
          plan: plannedNight(day),
          late: Duration(minutes: careless ? random.nextInt(300) : 0),
          asleep: Duration(minutes: careless ? random.nextInt(480) : 480),
          slips: careless ? random.nextInt(12) : 0,
        );
        final attacks = AttackRules.pending(
          inn: state.inn,
          night: night,
          earlier: [],
        );
        final attacked = GameState(
          inn: AttackRules.apply(state.inn, attacks),
          wallet: state.wallet,
          streak: state.streak,
          book: state.book,
        );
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
        // Progress never drops to zero.
        expect(
          state.wallet.coins,
          greaterThan(before.wallet.coins),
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
