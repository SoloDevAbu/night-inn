import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/game/game_repository.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/data/remote/saved_game_repository.dart';
import 'package:night_inn/data/schedule/schedule_repository.dart';
import 'package:night_inn/data/streak/streak_repository.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/streak/streak.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';

import '../../domain/support.dart';
import '../support.dart';
import 'support.dart';

/// What the server gives back for [game].
Map<SaveTopic, Map<String, Object?>> sent(SavedGame game) => {
  for (final MapEntry(:key, :value) in game.toPayloads().entries)
    key: jsonDecode(jsonEncode(value)) as Map<String, Object?>,
};

/// The names of all fields in [json], at any depth.
Set<String> fieldsOf(Object? json) => switch (json) {
  final Map<String, Object?> map => {
    ...map.keys,
    for (final value in map.values) ...fieldsOf(value),
  },
  final List<Object?> list => {for (final item in list) ...fieldsOf(item)},
  _ => {},
};

void main() {
  test('comes back from the server as it was', () {
    expect(SavedGame.fromPayloads(sent(savedGame())), savedGame());
  });

  group('sends nothing private:', () {
    test('only these fields leave the phone', () {
      // Think about privacy before adding one: no times, no sleep, no
      // recordings, no names of apps.
      expect(savedGame().toPayloads().map((k, v) => MapEntry(k, fieldsOf(v))), {
        SaveTopic.inn: {
          ...{'version', 'id', 'name', 'seed', 'areas', 'level', 'damage'},
        },
        SaveTopic.decorations: {
          ...{'version', 'decorations', 'id', 'decoration_id'},
          ...{'area', 'x', 'y'},
        },
        SaveTopic.guestBook: {
          ...{'version', 'guests', 'id'},
          ...{'first_visit', 'last_visit', 'visits'},
        },
        SaveTopic.streak: {'version', 'current', 'best', 'candles'},
        SaveTopic.wallet: {'version', 'coins'},
      });
      expect(fieldsOf(savedGame().toInn()), {
        ...{'name', 'areas', 'id', 'level', 'damage', 'guests'},
        ...{'decorations', 'decoration_id', 'area', 'x', 'y'},
      });
    });

    test('the last night of the streak stays behind', () {
      final night = plannedNight();
      final game = SavedGame(
        inn: savedGame().inn,
        decorations: const [],
        book: savedGame().book,
        wallet: Wallet(),
        streak: Streak(current: 2, best: 2, lastNight: night),
      );
      final json = jsonEncode([
        for (final payload in game.toPayloads().values) payload,
        game.toInn(),
      ]);
      expect(game.streak.lastNight, isNull);
      expect(json, isNot(contains('${night.date}')));
      expect(json, isNot(contains('${night.bedtime.microsecondsSinceEpoch}')));
    });
  });

  test('friends see placed decorations and the latest guests', () {
    expect(savedGame().toInn(), {
      'name': 'Bat Towers',
      'areas': [
        {'id': 'lobby', 'level': 3, 'damage': 20},
        {'id': 'bedrooms', 'level': 1, 'damage': 0},
        {'id': 'kitchen', 'level': 2, 'damage': 0},
      ],
      'decorations': [
        {'decoration_id': 'lamp', 'area': 'lobby', 'x': 3, 'y': 0},
      ],
      'guests': ['bat', 'sleepy_ghost'],
    });
  });

  test('refuses a backup that it cannot read', () {
    Matcher unreadable() => throwsFormatException;
    SavedGame read(void Function(Map<SaveTopic, Map<String, Object?>>) break_) {
      final payloads = sent(savedGame());
      break_(payloads);
      return SavedGame.fromPayloads(payloads);
    }

    expect(() => read((all) => all.remove(SaveTopic.inn)), unreadable());
    expect(() => read((all) => all[SaveTopic.inn]!.clear()), unreadable());
    expect(
      () => read((all) => all[SaveTopic.wallet]!['version'] = 2),
      unreadable(),
    );
    expect(
      () => read((all) => all[SaveTopic.wallet]!['coins'] = -1),
      unreadable(),
    );
    expect(
      () => read((all) => all[SaveTopic.inn]!['areas'] = <Object?>[]),
      unreadable(),
    );
    expect(
      () => read(
        (all) => all[SaveTopic.inn]!['areas'] = [
          {'id': 'moon_base', 'level': 1, 'damage': 0},
        ],
      ),
      unreadable(),
    );
    expect(
      () => read(
        (all) => all[SaveTopic.guestBook]!['guests'] = [
          {'id': 'x', 'first_visit': 'soon', 'last_visit': 'x', 'visits': 1},
        ],
      ),
      unreadable(),
    );
    // Killed before everything was sent the first time.
    final early = read(
      (all) => all.removeWhere((topic, _) => topic != SaveTopic.inn),
    );
    expect(early.wallet.coins, 0);
  });

  test('makes names that the server accepts', () {
    expect(cleanName('  Bat Towers '), 'Bat Towers');
    expect(cleanName('Zoë 夜 👩‍🚀'), 'Zoë 夜 👩‍🚀');
    expect(cleanName('a\u0000b\nc\u202ed\u2066e\ufeff'), 'abcde');
    expect(cleanName('👻'.substring(0, 1)), 'Night Inn');
    expect(cleanName('\u200d \u3164\ufe0f'), 'Night Inn');
    expect(cleanName(''), 'Night Inn');
    expect(cleanName('👻' * 300).runes, hasLength(200));
  });

  group('SavedGameRepository', () {
    late AppDatabase db;
    late SavedGameRepository games;
    final at = DateTime.utc(2026, 6, 1, 8);
    setUp(() {
      db = memoryDatabase();
      games = SavedGameRepository(db);
    });

    Future<void> replace(SavedGame game, {String id = '1'}) =>
        games.replaceWith(game, id: id, at: at, zone: utcZone);

    test('has nothing before there is an inn', () async {
      expect(await games.load(), isNull);
    });

    test('replaces all of the game', () async {
      await replace(savedGame());
      expect(await games.load(), savedGame());

      final other = SavedGame(
        inn: Inn.fresh(id: 'inn-new', name: 'New', seed: 1),
        decorations: const [],
        book: savedGame().book,
        wallet: Wallet(3),
        streak: Streak(),
      );
      await replace(other, id: '2');
      expect(await games.load(), other);
    });

    test('an area that is gone again can be bought again', () async {
      await replace(savedGame());
      final wallet = WalletRepository(db);
      CoinEntry kitchen() => CoinEntry(
        id: 'area-kitchen',
        amount: -10,
        reason: CoinReason.area,
        at: at,
      );
      await wallet.pay(kitchen());
      await replace(savedGame(), id: '2');

      expect(await wallet.pay(kitchen()), PaymentResult.saved);
      expect((await wallet.loadHistory()).map((entry) => entry.reason), [
        CoinReason.area,
        CoinReason.restored,
      ]);
    });

    test('rewards of group challenges are not paid again', () async {
      await replace(savedGame());
      final wallet = WalletRepository(db);
      Future<bool> collect(String group) => wallet.payUpTo(
        1,
        CoinEntry(
          id: '${Challenge.rewardIds}2026-06-01-$group',
          amount: 40,
          reason: CoinReason.quest,
          at: at,
        ),
        prefix: '${Challenge.rewardIds}2026-06-01-',
      );
      expect(await collect('a'), isTrue);

      for (final id in ['2', '3']) {
        await replace(savedGame(), id: id);
        expect(await collect('a'), isFalse);
        expect(await collect('b'), isFalse);
        expect(await wallet.load(), savedGame().wallet);
        // A line of no coins would only puzzle the user.
        expect((await wallet.loadHistory()).map((entry) => entry.reason), [
          CoinReason.restored,
        ]);
      }
    });

    test("keeps this phone's last night, so it cannot count twice", () async {
      final streaks = StreakRepository(db);
      await streaks.change(
        (_) => Streak(current: 1, best: 1, lastNight: plannedNight()),
      );
      await replace(savedGame());
      final streak = await streaks.load();
      expect(streak.current, 5);
      expect(streak.includes(plannedNight()), isTrue);
    });

    group('on a phone that was used long before,', () {
      // Its last night was on 1 May, and now it is 1 June.
      final schedule = SleepSchedule.everyDay(usualPlan);
      PlannedNight nightOf(int month, int day) =>
          schedule.nightOf(LocalDate(2026, month, day), utcZone);
      setUp(() async {
        await InnRepository(db)
            .create(Inn.fresh(id: 'inn-new', name: 'New', seed: 1));
        await ScheduleRepository(db).save(schedule);
        await StreakRepository(
          db,
        ).change((_) => Streak(current: 1, best: 1, lastNight: nightOf(5, 1)));
      });

      test('the next good night goes on with the streak', () async {
        await replace(savedGame());
        final streak = await StreakRepository(db).load();
        expect(streak.includes(nightOf(5, 31)), isTrue);
        final after = streak.record(nightOf(6, 1), NightGrade.good);
        expect((after.current, after.candles), (6, 1));
      });

      test('a night that waits to be settled still counts', () async {
        final waiting = nightOf(5, 31);
        await NightRepository(db)
            .open(Night.open(id: 'n', plan: waiting, at: waiting.bedtime));
        await replace(savedGame());
        final streak = await StreakRepository(db).load();
        expect(streak.includes(waiting), isFalse);
        expect(streak.record(waiting, NightGrade.good).current, 6);
      });

      for (final hasStreak in [true, false]) {
        test('an older night that was never settled does not '
            '(with a last night: $hasStreak)', () async {
          if (!hasStreak) await db.delete(db.streaks).go();
          // It was never closed either.
          final old = nightOf(5, 2);
          await NightRepository(db)
              .open(Night.open(id: 'old', plan: old, at: old.bedtime));
          await replace(savedGame());
          expect(await games.load(), savedGame());

          final nights = NightRepository(db);
          expect(await nights.loadUnsettled(), isEmpty);
          expect((await nights.load('old'))!.result, isNotNull);

          final next = nightOf(6, 1);
          await nights.open(
            Night.open(id: 'next', plan: next, at: next.bedtime),
          );
          await nights.change('next', (night) => night.close(next.wakeTime));
          final outcome = await GameRepository(db).settle(
            'next',
            now: next.wakeTime,
            catalog: const [],
            activeEventIds: const {},
          );
          expect(outcome, isA<NightSettled>());
          final after = await StreakRepository(db).load();
          expect((after.current, after.candles), (6, 1));
        });
      }

      test('a night that is still running counts after it', () async {
        final running = nightOf(6, 1);
        await NightRepository(db)
            .open(Night.open(id: 'n', plan: running, at: running.bedtime));
        await SavedGameRepository(db).replaceWith(
          savedGame(),
          id: 'r',
          at: running.bedtime.add(const Duration(hours: 1)),
          zone: utcZone,
        );
        final streak = await StreakRepository(db).load();
        expect(streak.includes(nightOf(5, 31)), isTrue);
        expect(streak.record(running, NightGrade.good).current, 6);
      });
    });

    test('tells about every part that changes', () async {
      await replace(savedGame());
      final seen = <int?>[];
      final sub = games.watch().listen((game) => seen.add(game?.wallet.coins));
      addTearDown(sub.cancel);
      await pumpEventQueue();
      await WalletRepository(db)
          .pay(CoinEntry(id: 'x', amount: 5, reason: CoinReason.gift, at: at));
      await pumpEventQueue();
      expect(seen, [120, 125]);
    });
  });
}
