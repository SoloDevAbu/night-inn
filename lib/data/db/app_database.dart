import 'dart:async';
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
import 'package:sqlite3/sqlite3.dart' show Database;

part 'app_database.g.dart';

/// The database was last used by a newer version of the app. It is fine, and
/// this version must leave it alone.
final class DatabaseTooNew implements Exception {
  const new();
}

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
  factory open(File file) => AppDatabase(
    NativeDatabase.createInBackground(file, setup: waitForOthers),
  );

  /// Makes [db] wait up to two seconds while another connection is writing. The
  /// copy for repairs is made through a second one, and SQLite would fail at
  /// once if the two met.
  ///
  /// `PRAGMA busy_timeout` does not do: the SQLite that comes with the app cuts
  /// its pauses short, and gives up after 33 milliseconds instead of 2000.
  static void waitForOthers(Database db) {
    db.busyHandler = (count) {
      sleep(const Duration(milliseconds: 10));
      return count < 200;
    };
  }

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (_, from, to) async {
      if (from > to) throw const DatabaseTooNew();
      throw StateError('There is no step from version $from to $to');
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // Android has no folder for temporary files that SQLite can find.
      await customStatement('PRAGMA temp_store = MEMORY');
      // Overwrites deleted rows, so a deleted transcript is really gone.
      await customStatement('PRAGMA secure_delete = ON');
      await customStatement('PRAGMA journal_mode = WAL');
      await _emptyLog();
    },
  );

  /// Empties the write-ahead log, which still holds what was just deleted.
  ///
  /// Also runs at every start, in case the app was killed before it could.
  Future<void> emptyLog() async {
    if (!await _emptyLog()) unawaited(_emptyLogLater());
  }

  /// Returns false if another connection is reading, such as the one that makes
  /// the copy for repairs. SQLite does not call that an error.
  Future<bool> _emptyLog() async {
    final result = await customSelect('PRAGMA wal_checkpoint(TRUNCATE)').get();
    return result.single.read<int>('busy') == 0;
  }

  Future<void> _emptyLogLater() async {
    try {
      for (var i = 0; i < 20; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (await _emptyLog()) return;
      }
    } on Object {
      // Closed in the meantime, which empties it, or else the next start does.
    }
  }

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
