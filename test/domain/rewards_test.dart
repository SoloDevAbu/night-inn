import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/economy/coin_rules.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/domain/event/seasonal_event.dart';
import 'package:night_inn/domain/guest/arrival_rules.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/morning/morning_rules.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/streak/streak.dart';
import 'package:night_inn/domain/time/local_date.dart';

import 'support.dart';

void main() {
  group('ArrivalRules', () {
    final random = SeededRandom(5);
    List<Guest> arrivals({
      NightGrade grade = NightGrade.wonderful,
      int streak = 0,
      List<Guest>? guests,
      GuestBook? book,
      Set<AreaId> areas = const {AreaId.lobby},
      Set<String> events = const {},
    }) => ArrivalRules.arrivals(
      grade: grade,
      streak: streak,
      catalog: guests ?? catalog,
      book: book ?? GuestBook(),
      openAreas: areas,
      activeEventIds: events,
      random: random,
    );

    test('better nights bring more guests', () {
      for (var i = 0; i < 50; i++) {
        final pair = arrivals();
        expect(pair, hasLength(2));
        expect(pair.toSet(), hasLength(2));
        expect(arrivals(grade: NightGrade.good), hasLength(1));
        expect(arrivals(grade: NightGrade.haunted), isEmpty);
      }
      final rough = [
        for (var i = 0; i < 5000; i++) arrivals(grade: NightGrade.rough).length,
      ];
      expect(rough.reduce((a, b) => a + b), closeTo(2000, 150));
    });

    test('guests wait for their area and event', () {
      Set<String> seen({
        Set<AreaId> areas = const {AreaId.lobby},
        Set<String> events = const {},
      }) => {
        for (var i = 0; i < 3000; i++)
          for (final guest in arrivals(areas: areas, events: events)) guest.id,
      };
      final plain = seen();
      expect(plain, isNot(contains('common-0')));
      expect(plain, isNot(contains('common-1')));
      expect(seen(areas: {AreaId.lobby, AreaId.tower}), contains('common-0'));
      expect(seen(events: {'harvest'}), contains('common-1'));
    });

    test('rarer guests come less often, and more often on a streak', () {
      Map<Rarity, int> count(int streak) {
        final counts = {for (final rarity in Rarity.values) rarity: 0};
        for (var i = 0; i < 20000; i++) {
          final guest = arrivals(grade: NightGrade.good, streak: streak).single;
          counts[guest.rarity] = counts[guest.rarity]! + 1;
        }
        return counts;
      }

      final fresh = count(0);
      expect(fresh[Rarity.common], closeTo(12000, 400));
      expect(fresh[Rarity.uncommon], closeTo(5000, 300));
      expect(fresh[Rarity.rare], closeTo(2200, 200));
      expect(fresh[Rarity.epic], closeTo(660, 120));
      expect(fresh[Rarity.legendary], closeTo(140, 60));
      final loyal = count(30);
      expect(loyal[Rarity.legendary], greaterThan(fresh[Rarity.legendary]!));
      expect(loyal[Rarity.common], lessThan(fresh[Rarity.common]!));
      expect(
        ArrivalRules.rarityWeight(Rarity.epic, streak: 31),
        ArrivalRules.rarityWeight(Rarity.epic, streak: 30),
      );
    });

    test('prefers guests the user has not met', () {
      final two = catalog
          .where((guest) => guest.area == null && guest.eventId == null)
          .take(2)
          .toList();
      final book = GuestBook().welcome(two.first.id, LocalDate(2026, 1, 1));
      var fresh = 0;
      for (var i = 0; i < 4000; i++) {
        final guest = arrivals(
          grade: NightGrade.good,
          guests: two,
          book: book,
        ).single;
        if (guest == two.last) fresh++;
      }
      expect(fresh, closeTo(4000 * 2 / 3, 150));
    });

    test('about every third arrival belongs to the event that is on', () {
      const nights = 6000;
      var seasonal = 0;
      for (var i = 0; i < nights; i++) {
        final guest = arrivals(
          grade: NightGrade.good,
          events: {'harvest'},
        ).single;
        if (guest.eventId != null) seasonal++;
      }
      // 35 in 100, and a few who come up among everyone else.
      expect(seasonal / nights, inInclusiveRange(0.35, 0.45));
    });

    test('events change nothing while none is on', () {
      List<String> arrive(int seed, Set<String> events) => [
        for (final guest in ArrivalRules.arrivals(
          grade: NightGrade.wonderful,
          streak: 3,
          catalog: catalog,
          book: GuestBook(),
          openAreas: const {AreaId.lobby},
          activeEventIds: events,
          random: SeededRandom(seed),
        ))
          guest.id,
      ];
      // Written down before there were events. One random number more would
      // change them.
      const before = [
        ['uncommon-2', 'common-11'],
        ['uncommon-5', 'common-7'],
        ['uncommon-2', 'common-2'],
        ['rare-5', 'common-2'],
        ['uncommon-9', 'common-8'],
        ['common-2', 'uncommon-4'],
      ];
      for (final (index, guests) in before.indexed) {
        expect(arrive(index + 1, const {}), guests);
        expect(arrive(index + 1, const {'other'}), guests);
      }
    });

    test('everyone else still comes once the event has no one left', () {
      final guests = [
        catalog.firstWhere((guest) => guest.eventId != null),
        catalog[5],
      ];
      for (var i = 0; i < 50; i++) {
        expect(
          arrivals(guests: guests, events: {'harvest'}),
          unorderedEquals(guests),
        );
      }
    });

    test('an event whose guests are all met makes way for the others', () {
      final seasonal = [
        for (final guest in catalog)
          if (guest.eventId != null) guest,
      ];
      int came(GuestBook book) => [
        for (var i = 0; i < 1000; i++)
          ...arrivals(
            book: book,
            events: {'harvest'},
          ).where((guest) => guest.eventId != null),
      ].length;
      final met = seasonal.fold(
        GuestBook(),
        (book, guest) => book.welcome(guest.id, LocalDate(2026, 6, 1)),
      );
      expect(came(GuestBook()), greaterThan(600));
      expect(came(met), lessThan(200));
    });

    test('copes with too few guests', () {
      expect(arrivals(guests: []), isEmpty);
      expect(arrivals(guests: [catalog[5]]), [catalog[5]]);
    });
  });

  test('GuestBook counts visits and keeps the first and last date', () {
    final date = LocalDate(2026, 6, 1);
    final book = GuestBook()
        .welcome('a', date)
        .welcome('b', date)
        .welcome('a', date.addDays(3))
        .welcome('a', date.addDays(-1));
    final entry = book.entries['a']!;
    expect(entry.visits, 3);
    expect(entry.firstVisit, date.addDays(-1));
    expect(entry.lastVisit, date.addDays(3));
    expect(book.hasMet('b'), isTrue);
  });

  group('coins', () {
    test('a wallet never goes below zero', () {
      expect(Wallet(5).spend(5), Wallet());
      expect(Wallet(5).spend(6), isNull);
      expect(Wallet(5).earn(3).coins, 8);
      expect(() => Wallet(5).spend(-1), throwsRangeError);
      expect(() => Wallet(5).earn(-1), throwsRangeError);
      expect(() => Wallet(-1), throwsRangeError);
    });

    test('a night pays for its score, streak and guests', () {
      final score = NightScore.of(finishedNight());
      int pay(int streak, List<Guest> arrivals) => CoinRules.forNight(
        score: score,
        streak: streak,
        arrivals: arrivals,
        inn: newInn(),
      );
      expect(pay(0, []), 50);
      expect(pay(10, []), 60);
      expect(pay(500, []), 80);
      expect(pay(0, [catalog.first, catalog.last]), 155);
    });

    test('the worst night still pays a little, without a streak bonus', () {
      final score = NightScore.of(
        finishedNight(
          late: const Duration(hours: 5),
          asleep: Duration.zero,
          slips: 9,
        ),
      );
      expect(score.total, 0);
      expect(
        CoinRules.forNight(
          score: score,
          streak: 20,
          arrivals: [],
          inn: newInn().levelUp(AreaId.lobby),
        ),
        15,
      );
    });

    test('every upgrade pays a coin on a good night, and only then', () {
      final upgraded = newInn()
          .levelUp(AreaId.lobby)
          .levelUp(AreaId.lobby)
          .unlock(AreaId.garden)
          .levelUp(AreaId.garden);
      expect(CoinRules.comfort(newInn()), 0);
      expect(CoinRules.comfort(upgraded), 3);

      int extra(Night night) {
        int coins(Inn inn) => MorningRules.settle(
          night: night,
          state: GameState(
            inn: inn,
            wallet: Wallet(),
            streak: Streak(),
            book: GuestBook(),
          ),
          catalog: const [],
          activeEventIds: const {},
        )!.coins;
        return coins(upgraded) - coins(newInn().unlock(AreaId.garden));
      }

      final rough = finishedNight(asleep: const Duration(hours: 4));
      expect(NightScore.of(finishedNight()).grade, NightGrade.wonderful);
      expect(extra(finishedNight()), 3);
      final good = finishedNight(asleep: const Duration(hours: 6));
      expect(NightScore.of(good).grade, NightGrade.good);
      expect(extra(good), 3);
      expect(NightScore.of(rough).grade, NightGrade.rough);
      expect(extra(rough), 0);
    });
  });

  group('DailyQuest', () {
    final now = DateTime.utc(2026, 6);
    final quest = DailyQuest(
      id: 'q',
      date: LocalDate(2026, 6, 1),
      kind: QuestKind.repairDamage,
      target: 10,
      reward: 20,
    );

    test('pays once, and only when complete', () {
      expect(quest.claim(now), isNull);
      final done = quest.advance(4).advance(50);
      expect(done.progress, 10);
      final claimed = done.claim(now)!;
      expect(claimed.isClaimed, isTrue);
      expect(claimed.claim(now), isNull);
      expect(claimed.advance(1).isClaimed, isTrue);
    });

    test('progress never goes back', () {
      expect(() => quest.advance(-1), throwsRangeError);
    });
  });

  group('SeasonalEvent', () {
    SeasonalEvent event(MonthDay first, MonthDay last) =>
        SeasonalEvent(id: 'e', name: 'E', firstDay: first, lastDay: last);

    test('includes its first and last day', () {
      final harvest = event(MonthDay(10, 20), MonthDay(11, 2));
      expect(harvest.isActiveOn(LocalDate(2026, 10, 19)), isFalse);
      expect(harvest.isActiveOn(LocalDate(2026, 10, 20)), isTrue);
      expect(harvest.isActiveOn(LocalDate(2027, 11, 2)), isTrue);
      expect(harvest.isActiveOn(LocalDate(2026, 11, 3)), isFalse);
    });

    test('can run over New Year', () {
      final frost = event(MonthDay(12, 20), MonthDay(1, 6));
      expect(frost.isActiveOn(LocalDate(2026, 12, 31)), isTrue);
      expect(frost.isActiveOn(LocalDate(2027, 1, 6)), isTrue);
      expect(frost.isActiveOn(LocalDate(2027, 1, 7)), isFalse);
      expect(frost.isActiveOn(LocalDate(2026, 12, 19)), isFalse);
    });

    test('refuses days that do not exist', () {
      expect(MonthDay(2, 29).day, 29);
      expect(() => MonthDay(2, 30), throwsArgumentError);
    });
  });

  group('Entitlements', () {
    final end = DateTime.utc(2026, 6, 30);
    Entitlements checked(DateTime at) => Entitlements(
      checkedAt: at,
      subscription: Subscription(kind: PlanKind.monthly, expiresAt: end),
      packIds: const {'cozy'},
    );
    const day = Duration(days: 1);

    test('a plan works until it ends, plus a grace period offline', () {
      final offline = checked(end.subtract(day));
      expect(offline.isPremiumAt(end.subtract(day)), isTrue);
      expect(offline.isPremiumAt(end.add(day * 2)), isTrue);
      expect(offline.isPremiumAt(end.add(day * 3)), isFalse);
    });

    test('there is no grace once the store says that the plan ended', () {
      expect(checked(end.add(day)).isPremiumAt(end.add(day)), isFalse);
    });

    test('packs stay after the plan ends', () {
      expect(checked(end).ownsPack('cozy'), isTrue);
      expect(checked(end).ownsPack('other'), isFalse);
      expect(Entitlements(checkedAt: end).isPremiumAt(end), isFalse);
    });
  });
}
