import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:night_inn/data/db/converters.dart';
import 'package:night_inn/data/db/tables/entitlement_tables.dart';
import 'package:night_inn/data/db/tables/inn_tables.dart';
import 'package:night_inn/data/db/tables/night_tables.dart';
import 'package:night_inn/data/db/tables/outbox_tables.dart';
import 'package:night_inn/data/db/tables/progress_tables.dart';
import 'package:night_inn/data/db/tables/recording_tables.dart';
import 'package:night_inn/data/db/tables/schedule_tables.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/domain/time/local_date.dart';

part 'app_database.g.dart';

/// Everything the app keeps on the phone, apart from the recordings themselves.
///
/// After changing a table, follow README.md in this folder.
@DriftDatabase(
  tables: [
    SleepPlans,
    Nights,
    OpenStretches,
    NightEvents,
    MonsterAttacks,
    NightResults,
    Arrivals,
    Inns,
    Areas,
    OwnedDecorations,
    CoinEntries,
    Streaks,
    GuestEntries,
    DailyQuests,
    SoundClips,
    StoreChecks,
    OwnedPacks,
    OutboxEntries,
  ],
)
class AppDatabase extends _$AppDatabase {
  new(super.e);

  /// Opens the database in [file] on a background isolate, so that slow storage
  /// never blocks a frame. Creates it when it does not exist.
  factory open(File file) =>
      AppDatabase(NativeDatabase.createInBackground(file));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // Android has no folder for temporary files that SQLite can find.
      await customStatement('PRAGMA temp_store = MEMORY');
      // Overwrites deleted rows, so a deleted transcript is really gone.
      await customStatement('PRAGMA secure_delete = ON');
      await customStatement('PRAGMA journal_mode = WAL');
      await emptyLog();
    },
  );

  /// Empties the write-ahead log, which still holds what was just deleted.
  ///
  /// Also runs at every start, in case the app was killed before it could.
  Future<void> emptyLog() =>
      customSelect('PRAGMA wal_checkpoint(TRUNCATE)').get();

  /// Loads something from several [tables], now and after each change to them.
  Stream<T> watchTables<T>(
    List<TableInfo<Table, Object?>> tables,
    Future<T> Function() load,
  ) {
    // Drift shares streams that have the same SQL, whatever they read from, so
    // the names of the tables must be part of it.
    final names = tables.map((table) => table.actualTableName).join(', ');
    return customSelect('SELECT 1 /* $names */', readsFrom: {...tables})
        .watch()
        // In a transaction, so no change can slip in between two queries.
        .asyncMap((_) => transaction(load))
        .distinct();
  }
}
