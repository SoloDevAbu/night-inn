import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:ni_blocking/ni_blocking_fake.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/data/remote/saved_game_repository.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/streak/streak.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/arrivals/arrivals.dart';
import 'package:night_inn/features/blocking/block_screen_content.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/native/native.dart';

import '../../data/support.dart';
import '../../data/telemetry/fake_telemetry_service.dart';
import '../../domain/support.dart';
import '../events/support.dart';
import '../guests/support.dart';
import 'support.dart';

void main() {
  late DateTime now;
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    now = morningOf();
  });

  /// What goes wrong from here on, instead of failing the test.
  List<Object> collectErrors() {
    final errors = <Object>[];
    final before = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details.exception);
    addTearDown(() => FlutterError.onError = before);
    return errors;
  }

  test('closing the inn in the morning brings guests and coins', () async {
    final analytics = FakeTelemetryService<AnalyticsEvent>();
    final plan = plannedNight();
    final night = Night.open(id: 'night', plan: plan, at: plan.bedtime);
    final container = await arrivalsContainer(
      now: () => now,
      nights: [night],
      analytics: analytics,
    );
    final settler = container.startSettler();
    await catchUp(settler);
    expect(await container.result(night), isNull, reason: 'the inn is open');

    await container
        .read(nightRepositoryProvider)
        .change(night.id, (night) => night.close(now));
    await pumpEventQueue();

    final result = (await container.result(night))!;
    expect(result.grade, NightGrade.wonderful);
    expect(result.guestIds, isNotEmpty);
    expect(result.settledAt, now);
    final game = await container.game();
    expect(game.wallet, Wallet(result.coins));
    expect(game.book.entries.keys, unorderedEquals(result.guestIds));
    expect(container.read(nightSettlerProvider), Settling.fine);
    expect(analytics.sent.where((event) => event.name == 'guest_arrived'), [
      for (final id in result.guestIds)
        AnalyticsEvent.guestArrived(testCatalog[id]!.guest.rarity),
    ]);
  });

  test('a night pays once, however often the app starts', () async {
    final night = finishedNight();
    final first = await arrivalsContainer(now: () => now, nights: [night]);
    final settler = first.startSettler();
    await Future.wait([for (var i = 0; i < 5; i++) settler.settle()]);
    await catchUp(settler);
    final paid = await first.game();
    expect(paid.payments, 1);

    final database = first.read(databaseProvider);
    first.dispose();
    final analytics = FakeTelemetryService<AnalyticsEvent>();
    final second = await arrivalsContainer(
      now: () => now,
      database: database,
      analytics: analytics,
    );
    await catchUp(second.startSettler());
    expect(await second.game(), paid);
    expect(
      analytics.sent.where((event) => event.name == 'guest_arrived'),
      isEmpty,
    );
  });

  test('killed at any moment, it pays once and the same', () async {
    AppDatabase open(Directory folder) => AppDatabase(
      DatabaseConnection(NativeDatabase(File('${folder.path}/inn.sqlite'))),
    );
    final folder = tempFolder();
    final night = finishedNight(slips: 1);
    final container = await arrivalsContainer(
      now: () => now,
      nights: [night],
      database: open(folder),
    );
    final settler = container.startSettler();

    // What a killed app leaves behind is what is in its files right then.
    final copies = <Directory>[];
    void copy() {
      final copy = tempFolder();
      for (final file in folder.listSync().cast<File>()) {
        file.copySync('${copy.path}/${file.uri.pathSegments.last}');
      }
      copies.add(copy);
    }

    var isDone = false;
    final done = pumpEventQueue()
        .then((_) => settler.settle())
        .whenComplete(() => isDone = true);
    while (!isDone) {
      copy();
      await Future<void>.delayed(Duration.zero);
    }
    await done;
    final paid = await container.game();
    expect(paid.payments, 1);

    var settledBefore = 0;
    for (final copy in copies) {
      final restarted = await arrivalsContainer(
        now: () => now,
        database: open(copy),
      );
      if (await restarted.result(night) != null) settledBefore++;
      await catchUp(restarted.startSettler());
      expect(await restarted.game(), paid);
      final database = restarted.read(databaseProvider);
      restarted.dispose();
      await database.close();
    }
    expect(settledBefore, inExclusiveRange(0, copies.length));
  });

  test('counts slips from before the app started', () async {
    const reels = 'com.example.reels';
    final plan = plannedNight();
    final night = Night.open(id: 'night', plan: plan, at: plan.bedtime);
    now = plan.bedtime;
    final container = await arrivalsContainer(now: () => now, nights: [night]);
    final phone = container.read(appBlockerProvider) as FakeAppBlocker;
    await phone.start(
      BlockingPlan(
        nightId: night.id,
        appIds: const {reels},
        until: plan.wakeTime,
        screen: blockScreenOf(plan.date),
        notice: blockingNotice,
      ),
    );
    now = plan.bedtime.add(const Duration(hours: 2));
    phone.openApp(reels);
    now = plan.wakeTime;
    await container
        .read(nightRepositoryProvider)
        .change(night.id, (night) => night.close(now));

    await catchUp(container.startSettler());
    expect((await container.result(night))!.score.slips, 1);
  });

  test('forgets which apps were blocked in a settled night', () async {
    const key = 'blocking.nights';
    final night = finishedNight();
    now = night.closedAt!;
    final container = await arrivalsContainer(now: () => now, nights: [night]);
    final settings = container.read(settingsStoreProvider);
    await settings.write(key, ['${night.id} com.example.reels']);
    await catchUp(container.startSettler());
    expect(await container.result(night), isNotNull);
    expect(settings.read(key), isEmpty);
  });

  test('settles all nights that wait, oldest first', () async {
    now = morningOf(2);
    final nights = [
      for (var day = 0; day < 3; day++) finishedNight(plan: plannedNight(day)),
    ];
    final container = await arrivalsContainer(
      now: () => now,
      nights: nights.reversed.toList(),
    );
    await catchUp(container.startSettler());
    for (final night in nights) {
      expect((await container.result(night))!.coins, isPositive);
    }
    final streak = await container.read(streakRepositoryProvider).load();
    expect(streak.current, 3);
  });

  group('a night closed too early', () {
    final plan = plannedNight();
    final night = Night.open(
      id: 'night',
      plan: plan,
      at: plan.bedtime,
    ).close(plan.wakeTime.subtract(const Duration(hours: 3)));

    testWidgets('is settled as soon as it can be', (tester) async {
      now = night.closedAt!;
      final container = await arrivalsContainer(
        now: () => now,
        nights: [night],
      );
      container.startSettler();
      Future<void> pass(Duration time) async {
        now = now.add(time);
        await tester.pump(time);
        for (var i = 0; i < 10; i++) {
          await tester.pump();
        }
      }

      await pass(Duration.zero);
      await pass(const Duration(minutes: 89));
      expect(await container.result(night), isNull);
      await pass(const Duration(minutes: 1));
      expect(await container.result(night), isNotNull);
    });

    testWidgets('sets no timer if it closes while the app is hidden', (
      tester,
    ) async {
      now = plan.bedtime;
      final container = await arrivalsContainer(
        now: () => now,
        nights: [Night.open(id: 'night', plan: plan, at: plan.bedtime)],
      );
      container.startSettler();
      Future<void> settle() async {
        for (var i = 0; i < 10; i++) {
          await tester.pump();
        }
      }

      await settle();
      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      now = night.closedAt!;
      await container
          .read(nightRepositoryProvider)
          .change(night.id, (night) => night.close(now));
      await settle();
      now = plan.wakeTime;
      await tester.pump(const Duration(hours: 3));
      await settle();
      expect(await container.result(night), isNull);

      // In view is enough, such as next to another app.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await settle();
      expect(await container.result(night), isNotNull);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    testWidgets('is settled when the user comes back', (tester) async {
      now = night.closedAt!;
      final container = await arrivalsContainer(
        now: () => now,
        nights: [night],
      );
      container.startSettler();
      Future<void> move(List<AppLifecycleState> states) async {
        states.forEach(tester.binding.handleAppLifecycleStateChanged);
        for (var i = 0; i < 10; i++) {
          await tester.pump();
        }
      }

      await move([]);
      await move([AppLifecycleState.inactive, AppLifecycleState.hidden]);
      // No timer runs while the app is hidden.
      now = plan.wakeTime;
      await tester.pump(const Duration(hours: 3));
      expect(await container.result(night), isNull);
      await move([AppLifecycleState.inactive, AppLifecycleState.resumed]);
      expect(await container.result(night), isNotNull);
    });
  });

  for (final hasSchedule in [true, false]) {
    test('restoring a backup meanwhile pays no night twice, '
        '${hasSchedule ? 'with' : 'without'} bedtimes', () async {
      now = morningOf(3);
      final nights = [
        for (var day = 0; day < 4; day++)
          finishedNight(plan: plannedNight(day)),
      ];
      final backup = SavedGame(
        inn: newInn(seed: 9),
        decorations: const [],
        book: GuestBook(),
        wallet: Wallet(1000),
        streak: Streak(current: 5, best: 8),
      );
      final paidAfterwards = <int>{};
      // Later each time, until the settler is done before the restore starts.
      // Microtasks, because the settler does all its work within a few turns
      // of the event loop.
      for (var steps = 0; steps < 4000; steps += 100) {
        final container = await arrivalsContainer(
          now: () => now,
          nights: nights,
        );
        if (hasSchedule) {
          await container
              .read(scheduleRepositoryProvider)
              .save(SleepSchedule.everyDay(usualPlan));
        }
        final settler = container.startSettler();
        for (var i = 0; i < steps; i++) {
          await null;
        }
        await SavedGameRepository(container.read(databaseProvider))
            .replaceWith(backup, id: 'backup', at: now, zone: utcZone);
        await catchUp(settler);

        for (final night in nights) {
          expect(await container.result(night), isNotNull);
        }
        final history = await container
            .read(walletRepositoryProvider)
            .loadHistory();
        final paid = {
          for (final entry in history)
            if (entry.reason == CoinReason.night) entry.id: entry.amount,
        };
        var coins = backup.wallet.coins;
        for (final night in nights) {
          final amount = paid.remove('night-${night.id}');
          if (amount == null) continue;
          expect(amount, (await container.result(night))!.coins);
          coins += amount;
        }
        expect(paid, isEmpty);
        expect((await container.game()).wallet, Wallet(coins));
        final after = history.length - 1;
        paidAfterwards.add(after);
        final streak = await container.read(streakRepositoryProvider).load();
        expect(streak.current, backup.streak.current + after);
        expect(streak.best, 8 > 5 + after ? 8 : 5 + after);
        expect(container.read(nightSettlerProvider), Settling.fine);
        final database = container.read(databaseProvider);
        container.dispose();
        await database.close();
      }
      // The restore came before the settler, in between, and after it.
      expect(paidAfterwards, contains(0));
      expect(paidAfterwards, hasLength(hasSchedule ? 2 : greaterThan(2)));
    });
  }

  test('a failure is reported and made good later', () async {
    final errors = collectErrors();
    final night = finishedNight();
    final container = await arrivalsContainer(now: () => now, nights: [night]);
    final db = container.read(databaseProvider);
    await db.customStatement(
      'CREATE TRIGGER full BEFORE INSERT ON coin_entries '
      "BEGIN SELECT RAISE(ABORT, 'disk full'); END",
    );
    final settler = container.startSettler();
    await catchUp(settler);
    expect(errors, isNotEmpty);
    expect(container.read(nightSettlerProvider), Settling.failed);
    expect(await container.result(night), isNull);
    expect((await container.game()).book.entries, isEmpty);

    await db.customStatement('DROP TRIGGER full');
    await settler.settle();
    expect(container.read(nightSettlerProvider), Settling.fine);
    expect((await container.game()).payments, 1);
  });

  test('festival guests go by the evening of the night', () async {
    final catalog = GuestCatalog([testCatalog['flurry']!]);
    Future<List<String>> arrivals(LocalDate evening) async {
      final night = finishedNight(
        plan: plannedNight(evening.daysSince(LocalDate(2026, 6, 1))),
      );
      // Settled only after ten days, when the festival may have come or gone.
      now = night.plan.wakeTime.add(const Duration(days: 10));
      final container = await arrivalsContainer(
        now: () => now,
        nights: [night],
        catalog: () => catalog,
      );
      await catchUp(container.startSettler());
      return (await container.result(night))!.guestIds;
    }

    expect(await arrivals(LocalDate(2026, 12, 14)), isEmpty);
    expect(await arrivals(LocalDate(2026, 12, 15)), ['flurry']);
    // They arrive on the morning of 7 January.
    expect(await arrivals(LocalDate(2027, 1, 6)), ['flurry']);
    expect(await arrivals(LocalDate(2027, 1, 7)), isEmpty);
  });

  test('reads the calendar again if that failed', () async {
    collectErrors();
    var isBroken = true;
    final night = finishedNight();
    final container = await arrivalsContainer(
      now: () => now,
      nights: [night],
      calendar: () =>
          isBroken ? throw const FormatException('broken') : testCalendar,
    );
    final settler = container.startSettler();
    await catchUp(settler);
    expect(container.read(nightSettlerProvider), Settling.failed);
    expect(await container.result(night), isNull);

    isBroken = false;
    await settler.settle();
    expect(await container.result(night), isNotNull);
  });

  test('reads the guests again if that failed', () async {
    collectErrors();
    var isBroken = true;
    final night = finishedNight();
    final container = await arrivalsContainer(
      now: () => now,
      nights: [night],
      catalog: () =>
          isBroken ? throw const FormatException('broken') : testCatalog,
    );
    final settler = container.startSettler();
    await catchUp(settler);
    expect(container.read(nightSettlerProvider), Settling.failed);
    expect(await container.result(night), isNull);

    isBroken = false;
    await settler.settle();
    expect(await container.result(night), isNotNull);
  });
}
