import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';

import '../../../tool/balance/content.dart';
import '../../../tool/balance/players.dart';
import '../../../tool/balance/simulation.dart';

/// What the numbers in lib/domain/balance/ are meant to achieve. If one of
/// these fails after a change, look at `dart run tool/balance/simulate.dart`.
void main() {
  const days = 90;
  late final content = Content.load();
  late final runs = {
    for (final kind in PlayerKind.values)
      kind: [
        for (var seed = 0; seed < 60; seed++)
          Simulation(kind, content: content, seed: seed)..run(days),
      ],
  };

  /// What a player in the middle gets. Never counts as infinite.
  double median(PlayerKind kind, num? Function(Simulation run) read) {
    final values = [
      for (final run in runs[kind]!) (read(run) ?? double.infinity).toDouble(),
    ]..sort();
    return values[values.length ~/ 2];
  }

  double average(Iterable<num> values) =>
      values.fold<double>(0, (total, value) => total + value) / values.length;
  double coins(PlayerKind kind) => median(kind, (run) => run.total);
  double opened(PlayerKind kind, AreaId area) =>
      median(kind, (run) => run.openedOn[area]);
  int metBy(Simulation run, int day) =>
      run.newGuests.take(day).fold(0, (total, guests) => total + guests);
  int nights(Simulation run, NightGrade grade) => run.grades[grade] ?? 0;

  test('reads what the game really holds', () {
    expect(content.yearRoundGuests, greaterThanOrEqualTo(60));
    expect(content.guests.length, greaterThan(content.yearRoundGuests));
    expect(content.guests.map((guest) => guest.area).toSet(), {
      null,
      ...AreaId.values.skip(2),
    });
    expect(content.decorationPrices, hasLength(greaterThan(30)));
    expect(content.events, isNotEmpty);
    expect(content.quests, isNotEmpty);
  });

  test('the same player always has the same nights', () {
    Simulation again() =>
        Simulation(PlayerKind.typical, content: content, seed: 3)..run(days);
    expect(again().earned, again().earned);
    expect(again().book, again().book);
  });

  test('players sleep the way their names say', () {
    double good(PlayerKind kind) => median(
      kind,
      (run) => nights(run, NightGrade.good) + nights(run, NightGrade.wonderful),
    );
    expect(good(PlayerKind.steady), greaterThan(80));
    expect(good(PlayerKind.typical), inInclusiveRange(45, 75));
    expect(good(PlayerKind.scroller), lessThan(5));
    expect(good(PlayerKind.unlocker), 0);
  });

  group('sleeping better pays more', () {
    test('from one kind of player to the next', () {
      expect(coins(PlayerKind.steady), greaterThan(coins(PlayerKind.typical)));
      expect(
        coins(PlayerKind.typical),
        greaterThan(2 * coins(PlayerKind.unlocker)),
      );
      expect(
        coins(PlayerKind.typical),
        greaterThan(3 * coins(PlayerKind.scroller)),
      );
    });

    test('and learning to sleep shows within weeks', () {
      double of(int from, int to) => median(
        PlayerKind.improver,
        (run) => run.earned[to - 1] - (from == 0 ? 0 : run.earned[from - 1]),
      );
      expect(of(30, 60), greaterThan(2 * of(0, 30)));
    });

    test('scrolling after an emergency unlock costs sleep and no more', () {
      for (final run in runs[PlayerKind.unlocker]!) {
        expect(run.grades.keys, {NightGrade.rough});
        expect(run.damage, everyElement(0));
      }
    });
  });

  group('there is always something ahead', () {
    test('the kitchen opens in the first week', () {
      expect(opened(PlayerKind.steady, AreaId.kitchen), lessThanOrEqualTo(4));
      expect(opened(PlayerKind.typical, AreaId.kitchen), lessThanOrEqualTo(7));
      expect(opened(PlayerKind.casual, AreaId.kitchen), lessThanOrEqualTo(14));
    });

    test('the secret takes weeks, but not forever', () {
      expect(
        opened(PlayerKind.steady, AreaId.basement),
        inInclusiveRange(14, 30),
      );
      expect(
        opened(PlayerKind.typical, AreaId.basement),
        inInclusiveRange(21, 45),
      );
      expect(opened(PlayerKind.casual, AreaId.basement), lessThan(days));
    });

    test('three months of good sleep do not buy everything', () {
      expect(median(PlayerKind.steady, (run) => run.leftToBuy), isPositive);
      expect(
        median(PlayerKind.typical, (run) => run.leftToBuy),
        greaterThan(2000),
      );
    });
  });

  group('guests', () {
    test('come from the first days on, and not all at once', () {
      expect(
        median(PlayerKind.steady, (run) => metBy(run, 7)),
        inInclusiveRange(8, 14),
      );
      expect(
        median(PlayerKind.steady, (run) => metBy(run, 30)),
        inInclusiveRange(30, 45),
      );
      expect(
        median(PlayerKind.typical, (run) => metBy(run, 7)),
        greaterThanOrEqualTo(5),
      );
      expect(
        median(PlayerKind.casual, (run) => metBy(run, 30)),
        greaterThanOrEqualTo(12),
      );
    });

    test('are not all there after three months, even for the best', () {
      for (final kind in [PlayerKind.steady, PlayerKind.social]) {
        expect(
          median(kind, (run) => run.yearRoundGuests),
          lessThan(content.yearRoundGuests),
        );
      }
    });

    test('never stay away for long', () {
      for (final kind in [
        PlayerKind.steady,
        PlayerKind.typical,
        PlayerKind.casual,
      ]) {
        expect(
          median(kind, (run) => run.longestDrought),
          lessThanOrEqualTo(14),
        );
      }
    });

    test('of legend are rare, but do come', () {
      expect(
        median(PlayerKind.steady, (run) => run.metOf(Rarity.legendary)),
        greaterThanOrEqualTo(1),
      );
      expect(
        median(PlayerKind.casual, (run) => run.metOf(Rarity.legendary)),
        lessThanOrEqualTo(1),
      );
    });
  });

  group('damage', () {
    test('is a nuisance for whoever slips now and then', () {
      expect(
        median(PlayerKind.typical, (run) => average(run.damage)),
        lessThan(10),
      );
      expect(
        median(PlayerKind.typical, (run) => run.spentOnRepairs / run.total),
        lessThan(0.2),
      );
    });

    test('hurts whoever scrolls at night, but never holds them down', () {
      const kind = PlayerKind.scroller;
      // More than half of all coins go into repairs.
      expect(
        median(kind, (run) => run.spentOnRepairs / run.total),
        inInclusiveRange(0.5, 0.95),
      );
      expect(
        median(kind, (run) => average(run.damage)),
        lessThan(Balance.maxAreaDamage / 2),
      );
      expect(opened(kind, AreaId.kitchen), lessThanOrEqualTo(60));
      for (final run in runs[kind]!) {
        expect(run.book.entries, isNotEmpty);
        expect(run.damage, everyElement(lessThan(Balance.maxAreaDamage)));
      }
    });

    test('is gone soon after somebody learns to sleep', () {
      expect(
        median(PlayerKind.improver, (run) => average(run.damage.skip(45))),
        lessThan(3),
      );
    });
  });

  group('extras', () {
    test('quests stay a side dish', () {
      for (final kind in PlayerKind.values) {
        expect(
          median(kind, (run) => run.fromQuests / run.total),
          lessThan(0.3),
          reason: kind.name,
        );
      }
    });

    test('friends, groups and Plus help, but sleep pays most', () {
      expect(
        median(PlayerKind.social, (run) => run.fromFriends / run.total),
        inInclusiveRange(0.1, 0.3),
      );
      expect(
        coins(PlayerKind.social),
        lessThan(1.5 * coins(PlayerKind.steady)),
      );
    });
  });
}
