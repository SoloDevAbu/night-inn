import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/app_folders.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/entitlement/entitlement_repository.dart';
import 'package:night_inn/data/game/game_repository.dart';
import 'package:night_inn/data/guest/guest_book_repository.dart';
import 'package:night_inn/data/inn/decoration_repository.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/quest/quest_repository.dart';
import 'package:night_inn/data/recording/recording_repository.dart';
import 'package:night_inn/data/schedule/schedule_repository.dart';
import 'package:night_inn/data/streak/streak_repository.dart';
import 'package:night_inn/data/sync/outbox_repository.dart';
import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:uuid/uuid.dart';

/// The only place that reads the phone's clock.
final clockProvider = Provider<UtcClock>(
  (_) =>
      () => DateTime.now().toUtc(),
);

final timeZoneProvider = Provider<LocalTimeZone>((_) => const DeviceTimeZone());

/// Makes an id that no other phone will ever make.
final newIdProvider = Provider<String Function()>((_) => const Uuid().v4);

/// Makes a seed for the game's own random numbers.
final newSeedProvider = Provider<int Function()>(
  (_) =>
      () => Random.secure().nextInt(1 << 32),
);

/// Set at startup.
final appFoldersProvider = Provider<AppFolders>(
  (_) => throw StateError('Override appFoldersProvider'),
);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open(ref.watch(appFoldersProvider).database);
  ref.onDispose(db.close);
  return db;
});

final decorationRepositoryProvider = Provider<DecorationRepository>(
  (ref) => DecorationRepository(ref.watch(databaseProvider)),
);
final entitlementRepositoryProvider = Provider<EntitlementRepository>(
  (ref) => EntitlementRepository(ref.watch(databaseProvider)),
);
final gameRepositoryProvider = Provider<GameRepository>(
  (ref) => GameRepository(ref.watch(databaseProvider)),
);
final guestBookRepositoryProvider = Provider<GuestBookRepository>(
  (ref) => GuestBookRepository(ref.watch(databaseProvider)),
);
final innRepositoryProvider = Provider<InnRepository>(
  (ref) => InnRepository(ref.watch(databaseProvider)),
);
final nightRepositoryProvider = Provider<NightRepository>(
  (ref) => NightRepository(ref.watch(databaseProvider)),
);
final outboxRepositoryProvider = Provider<OutboxRepository>(
  (ref) => OutboxRepository(ref.watch(databaseProvider)),
);
final questRepositoryProvider = Provider<QuestRepository>(
  (ref) => QuestRepository(ref.watch(databaseProvider)),
);
final recordingRepositoryProvider = Provider<RecordingRepository>(
  (ref) => RecordingRepository(
    ref.watch(databaseProvider),
    ref.watch(appFoldersProvider).recordings,
  ),
);
final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => ScheduleRepository(ref.watch(databaseProvider)),
);
final streakRepositoryProvider = Provider<StreakRepository>(
  (ref) => StreakRepository(ref.watch(databaseProvider)),
);
final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => WalletRepository(ref.watch(databaseProvider)),
);

/// The user's inn. Null for a moment when the app starts for the first time.
final innProvider = StreamProvider<Inn?>(
  (ref) => ref.watch(innRepositoryProvider).watch(),
);

/// How many nights are settled. For whatever has to happen after each one.
final settledNightsProvider = StreamProvider<int>((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchTables([
    db.nightResults,
  ], () async => (await db.select(db.nightResults).get()).length).distinct();
});
