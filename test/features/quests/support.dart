import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/quests/quest_book.dart';
import 'package:night_inn/features/quests/quest_master.dart';
import 'package:night_inn/features/quests/quest_providers.dart';
import 'package:night_inn/features/quests/quests.dart';

import '../../data/telemetry/fake_telemetry_service.dart';
import '../../domain/support.dart';
import '../../support/app_harness.dart';
import '../economy/support.dart' show readCatalog;

QuestBook readQuestBook() => QuestBook.parse(
  File('assets/content/quests/quests.json').readAsStringSync(),
);

/// Moves only when a test says so.
class TestClock {
  new(this.now);

  DateTime now;

  DateTime call() => now;
}

/// Noon of 2 June 2026. The night before it is `plannedNight()`, and the one
/// that ends the day is `plannedNight(1)`.
DateTime noon() => DateTime.utc(2026, 6, 2, 12);

/// The app with an inn and usual bedtimes, and nothing started yet.
Future<ProviderContainer> questContainer(
  TestClock clock, {
  bool hasBedtime = true,
  AppDatabase? database,
  FakeTelemetryService<AnalyticsEvent>? analytics,
  QuestBook Function()? book,
  Map<String, Object> preferences = const {},
}) async {
  final container = await createTestContainer(
    now: clock.call,
    database: database,
    preferences: {'telemetry.usage': analytics != null, ...preferences},
    startup: const [],
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const SizedBox(),
        routes: [
          questsRoute,
          for (final path in ['build', 'guests', 'night', 'bedtimes'])
            GoRoute(
              path: path,
              builder: (_, _) => SizedBox(key: Key(path)),
              routes: [
                GoRoute(path: ':id', builder: (_, _) => const SizedBox()),
              ],
            ),
        ],
      ),
    ],
    overrides: [
      timeZoneProvider.overrideWithValue(utcZone),
      questBookProvider.overrideWith((_) => (book ?? readQuestBook)()),
      decorationCatalogProvider.overrideWith((_) => readCatalog()),
      if (analytics != null)
        analyticsServiceProvider.overrideWithValue(analytics),
    ],
  );
  if (hasBedtime) {
    await container
        .read(scheduleRepositoryProvider)
        .save(SleepSchedule.everyDay(usualPlan));
  }
  await container.read(innRepositoryProvider).create(newInn());
  return container;
}

extension QuestContainer on ProviderContainer {
  QuestMaster get master => read(questMasterProvider);

  Future<QuestDay?> update() =>
      master.update(readQuestBook(), cheapestDecoration: 20);

  /// The quests of a day after 1 June 2026.
  Future<List<DailyQuest>> questsOf(int day) =>
      read(questRepositoryProvider).loadDay(plannedNight(day).date);

  Future<DailyQuest> questOf(int day, QuestKind kind) async =>
      (await questsOf(day)).singleWhere((quest) => quest.kind == kind);

  /// Hands out exactly this quest, instead of whatever chance would bring.
  Future<void> give(QuestKind kind, {int day = 1, int target = 1}) =>
      read(questRepositoryProvider).addAll([
        DailyQuest(
          id: '${plannedNight(day).date}-${kind.name}',
          date: plannedNight(day).date,
          kind: kind,
          target: target,
          reward: 6,
        ),
      ]);

  Future<void> meet(List<String> guests) =>
      read(guestBookRepositoryProvider).change(
        (book) => GuestBook([
          ...book.entries.values,
          for (final id in guests)
            GuestEntry(
              guestId: id,
              firstVisit: plannedNight().date,
              lastVisit: plannedNight().date,
              visits: 1,
            ),
        ]),
      );

  Future<void> earn(int coins) => read(walletRepositoryProvider).pay(
    CoinEntry(
      id: 'gift-$coins',
      amount: coins,
      reason: CoinReason.gift,
      at: plannedNight().bedtime,
    ),
  );

  Future<int> coins() async =>
      (await read(walletRepositoryProvider).load()).coins;

  Future<void> wreck(AreaId area) =>
      read(innRepositoryProvider).change((inn) => inn.hurt(area, 20));

  /// Saves a finished night and settles it.
  Future<void> settle(Night night) async {
    final nights = read(nightRepositoryProvider);
    await nights.open(
      Night.open(id: night.id, plan: night.plan, at: night.openedAt),
    );
    await nights.change(night.id, (_) => night);
    await read(gameRepositoryProvider).settle(
      night.id,
      now: night.plan.wakeTime,
      catalog: catalog,
      activeEventIds: const {},
    );
  }
}
