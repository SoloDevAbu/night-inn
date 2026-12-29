import 'package:drift/drift.dart' show Table, TableInfo;
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/game/game_repository.dart';
import 'package:night_inn/data/guest/guest_book_repository.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/streak/streak_repository.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/repair_rules.dart';
import 'package:night_inn/domain/morning/morning_rules.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/streak/streak.dart';

import '../domain/support.dart';
import 'support.dart';

void main() {
  late AppDatabase db;
  late NightRepository nights;
  late GameRepository game;
  setUp(() async {
    db = memoryDatabase();
    nights = NightRepository(db);
    game = GameRepository(db);
    await InnRepository(db).create(newInn());
  });

  Future<GameState> state() async => GameState(
    inn: (await InnRepository(db).load())!,
    wallet: await WalletRepository(db).load(),
    streak: await StreakRepository(db).load(),
    book: await GuestBookRepository(db).load(),
  );
  Future<SettleOutcome> settle(Night night) => game.settle(
    night.id,
    now: night.plan.wakeTime,
    catalog: catalog,
    activeEventIds: const {},
  );

  group('settle', () {
    test('saves exactly what the rules decide', () async {
      final night = finishedNight();
      await nights.open(night);
      final expected = MorningRules.settle(
        night: night,
        state: await state(),
        catalog: catalog,
        activeEventIds: const {},
      )!;

      final outcome = await settle(night) as NightSettled;

      expect(outcome.morning, expected);
      expect(expected.arrivals, isNotEmpty);
      expect(await state(), expected.state);
      final result = (await nights.load(night.id))!.result!;
      expect(result.score, expected.score);
      expect(result.total, expected.score.total);
      expect(result.grade, expected.score.grade);
      expect(result.coins, expected.coins);
      expect(result.guestIds, [
        for (final guest in expected.arrivals) guest.id,
      ]);
      expect(await nights.loadUnsettled(), isEmpty);
    });

    test('the last arrivals are those of the last night with any', () async {
      Future<List<String>> last() => nights.watchLastArrivals().first;
      expect(await last(), isEmpty);
      final bad = finishedNight(plan: plannedNight(2), slips: 20);
      for (final night in [
        finishedNight(),
        finishedNight(plan: plannedNight(1)),
      ]) {
        await nights.open(night);
        final outcome = await settle(night) as NightSettled;
        expect(await last(), [
          for (final guest in outcome.morning.arrivals) guest.id,
        ]);
      }
      final before = await last();
      expect(before, hasLength(2));
      await nights.open(bad);
      await settle(bad);
      expect(await last(), before);
    });

    test('pays once when it is called many times at once', () async {
      final night = finishedNight();
      await nights.open(night);
      final outcomes = await Future.wait([
        for (var i = 0; i < 5; i++) settle(night),
      ]);
      final paid = outcomes.whereType<NightSettled>().single;
      expect(outcomes.whereType<AlreadySettled>(), hasLength(4));
      expect(await state(), paid.morning.state);
      expect(await WalletRepository(db).loadHistory(), hasLength(1));
    });

    test('saves all or nothing, wherever it fails', () async {
      final night = finishedNight(slips: 1);
      await nights.open(night);
      final before = await dump(db);
      final written = <TableInfo<Table, Object?>>[
        db.monsterAttacks,
        db.areas,
        db.nightResults,
        db.arrivals,
        db.coinEntries,
        db.streaks,
        db.guestEntries,
      ];
      for (final table in written) {
        final name = table.actualTableName;
        for (final change in ['INSERT', 'UPDATE']) {
          await db.customStatement(
            'CREATE TRIGGER fail_$change BEFORE $change ON $name '
            "BEGIN SELECT RAISE(ABORT, 'disk full'); END",
          );
        }
        await expectLater(settle(night), throwsA(anything), reason: name);
        expect(await dump(db), before, reason: name);
        await db.customStatement('DROP TRIGGER fail_INSERT');
        await db.customStatement('DROP TRIGGER fail_UPDATE');
      }
      expect(await settle(night), isA<NightSettled>());
    });

    test('shows the grade that was saved, not a new one', () async {
      final night = finishedNight();
      await nights.open(night);
      await settle(night);
      // As if the game had been balanced differently on that morning.
      await db.customStatement(
        "UPDATE night_results SET total = 50, grade = 'rough'",
      );
      final result = (await nights.load(night.id))!.result!;
      expect((result.total, result.grade), (50, NightGrade.rough));
    });

    test('waits until the night is over', () async {
      final plan = plannedNight();
      final night = Night.open(id: 'a', plan: plan, at: plan.bedtime);
      await nights.open(night);
      expect(await settle(night), isA<TooEarlyToSettle>());
      expect((await nights.load('a'))!.result, isNull);
    });

    test('takes nights in order, so that none loses its pay', () async {
      final first = finishedNight();
      final second = finishedNight(plan: plannedNight(1));
      await nights.open(second);
      await nights.open(first);

      final outcome = await settle(second) as EarlierNightWaiting;
      expect(outcome.night, first);
      expect(await settle(first), isA<NightSettled>());
      expect(await settle(second), isA<NightSettled>());
      expect((await state()).streak.current, 2);
    });

    test('a night that the streak covers is kept but not paid', () async {
      final night = finishedNight();
      await nights.open(night);
      await StreakRepository(db).change((streak) => streak.excuse(night.plan));
      final before = await state();

      final outcome = await settle(night) as NightNotCounted;
      expect(outcome.result.coins, 0);
      expect(outcome.result.score.total, 100);
      expect(await state(), before);
      expect(await nights.loadUnsettled(), isEmpty);
    });

    group('a clock that was weeks behind for a night', () {
      Future<Streak> streakAfter(List<Night> later) async {
        for (var i = 0; i < 20; i++) {
          final night = finishedNight(plan: plannedNight(i));
          await nights.open(night);
          await settle(night);
        }
        for (final night in [
          finishedNight(plan: plannedNight(-30)),
          ...later,
        ]) {
          await nights.open(night);
          expect(await settle(night), isA<NightSettled>());
        }
        return await StreakRepository(db).load();
      }

      test('does not break the streak', () async {
        final streak = await streakAfter([
          finishedNight(plan: plannedNight(20)),
        ]);
        expect(streak.current, 21);
        expect(streak.candles, 2);
        expect(streak.lastNight, plannedNight(20));
      });

      test('still lets nights that were really missed count', () async {
        final streak = await streakAfter([
          finishedNight(plan: plannedNight(23)),
        ]);
        // Three missed nights: two candles, then half of the streak.
        expect(streak.current, 11);
        expect(streak.candles, 0);
      });
    });

    test(
      'a clock that was ahead for a night does not freeze the streak',
      () async {
        for (final days in [0, 1, 300, 2, 3]) {
          final night = finishedNight(plan: plannedNight(days));
          await nights.open(night);
          await settle(night);
        }
        final streak = await StreakRepository(db).load();
        expect(streak.lastNight, plannedNight(3));
        // Counts again from the second night after the clock was right.
        expect(streak.current, greaterThanOrEqualTo(2));
      },
    );

    test('a settled night cannot change or be discarded', () async {
      final night = finishedNight();
      await nights.open(night);
      await settle(night);
      await expectLater(
        nights.change(night.id, (night) => night.reopen(night.plan.wakeTime)),
        throwsStateError,
      );
      await expectLater(nights.discard(night.id), throwsStateError);
    });

    test('many nights in a row match the rules alone', () async {
      var expected = await state();
      for (var day = 0; day < 20; day++) {
        final night = finishedNight(plan: plannedNight(day), slips: day % 6);
        await nights.open(night);
        final attacks = AttackRules.pending(
          inn: expected.inn,
          night: night,
          earlier: const [],
        );
        expected = MorningRules.settle(
          night: night,
          state: GameState(
            inn: AttackRules.apply(expected.inn, attacks),
            wallet: expected.wallet,
            streak: expected.streak,
            book: expected.book,
          ),
          catalog: catalog,
          activeEventIds: const {},
        )!.state;
        await settle(night);
        expect(await state(), expected);
        expect(await nights.loadAttacks(night.id), attacks);
      }
    });
  });

  group('sendMonsters', () {
    test('each slip does its damage once', () async {
      final plan = plannedNight();
      await nights.open(Night.open(id: 'a', plan: plan, at: plan.bedtime));
      final all = <MonsterAttack>[];
      for (var i = 1; i <= 3; i++) {
        await nights.change(
          'a',
          (night) => night.withEvent(
            BlockedAppOpened(plan.bedtime.add(Duration(minutes: 5 * i))),
          ),
        );
        final results = await Future.wait([
          game.sendMonsters('a'),
          game.sendMonsters('a'),
        ]);
        expect(results.first, hasLength(1));
        expect(results.last, isEmpty);
        all.addAll(results.first);
      }
      expect(await nights.loadAttacks('a'), all);
      expect((await state()).inn, AttackRules.apply(newInn(), all));
    });

    test('settling sends the monsters that are still missing', () async {
      final night = finishedNight(slips: 2);
      await nights.open(night);
      await settle(night);
      expect(await nights.loadAttacks(night.id), hasLength(2));
      expect(await game.sendMonsters(night.id), isEmpty);
    });
  });

  group('repair', () {
    final at = DateTime.utc(2026, 6);
    setUp(() async {
      await InnRepository(db).change((inn) => inn.hurt(AreaId.lobby, 30));
    });

    test('takes the coins and mends the area together', () async {
      await WalletRepository(
        db,
      ).pay(CoinEntry(id: 'gift', amount: 20, reason: CoinReason.gift, at: at));
      final result = await game.repair(AreaId.lobby, id: 'r1', at: at);
      expect((result as Repaired).points, 20);
      expect((await state()).wallet, Wallet());
      expect((await state()).inn, result.inn);

      final again = await game.repair(AreaId.lobby, id: 'r2', at: at);
      expect((again as RepairRefused).problem, RepairProblem.notEnoughCoins);
    });

    test('refuses an id that was used before and mends nothing', () async {
      await WalletRepository(
        db,
      ).pay(CoinEntry(id: 'used', amount: 20, reason: CoinReason.gift, at: at));
      final before = await dump(db);
      await expectLater(
        game.repair(AreaId.lobby, id: 'used', at: at),
        throwsArgumentError,
      );
      expect(await dump(db), before);
    });
  });

  test('the guest book and streak come back as they were saved', () async {
    final book = GuestBook()
        .welcome('a', plannedNight().date)
        .welcome('a', plannedNight(4).date)
        .welcome('b', plannedNight(1).date);
    await GuestBookRepository(db).change((_) => book);
    expect(await GuestBookRepository(db).load(), book);

    final streak = Streak(
      current: 8,
      best: 12,
      candles: 1,
      lastNight: plannedNight(3),
    );
    await StreakRepository(db).change((_) => streak);
    expect(await StreakRepository(db).load(), streak);
  });
}
