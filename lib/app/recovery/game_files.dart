import 'dart:io';
import 'dart:isolate';

import 'package:night_inn/data/app_folders.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:sqlite3/sqlite3.dart';

/// The database file is damaged, so nothing in it can be trusted.
final class DatabaseDamaged implements Exception {
  const new();
}

/// The database as a file: finding out whether it is damaged, keeping a copy,
/// and putting that copy or an empty inn in its place.
///
/// Bringing back a copy and starting over need a closed database.
final class GameFiles {
  new(AppFolders folders)
    : _main = folders.database,
      _copy = File('${folders.root.path}/night_inn.copy.sqlite');

  final File _main;

  /// How the inn was on some earlier day. Holds nothing about the recordings,
  /// or deleting them would leave that in here. The recorder still knows them.
  final File _copy;

  File get _next => File('${_copy.path}.new');

  /// Null if there is no copy.
  DateTime? get copyMadeAt =>
      _copy.existsSync() ? _copy.lastModifiedSync().toUtc() : null;

  /// Whether the inn is gone although there was one. SQLite takes a missing or
  /// empty file for a new database, so it would not complain.
  bool get isLost =>
      _copy.existsSync() && (!_main.existsSync() || _main.lengthSync() == 0);

  /// Whether there is a database file at all. False in tests without one.
  bool get exists => _main.existsSync();

  /// Reads the whole database and says whether it is damaged.
  Future<bool> isDamaged() => _isDamaged(_main.path);

  static Future<bool> _isDamaged(String path) => Isolate.run(() {
    try {
      // Not read-only, because the write-ahead log needs a file next to it.
      final db = sqlite3.open(path, mode: OpenMode.readWrite);
      try {
        AppDatabase.waitForOthers(db);
        return !_isSound(db);
      } finally {
        db.close();
      }
    } on SqliteException catch (error) {
      if (isDamageCode(error.resultCode)) return true;
      rethrow;
    }
  });

  static bool _isSound(Database db) =>
      db.select('PRAGMA quick_check(1)').single.values.single == 'ok';

  /// Whether SQLite says with [code] that a file is damaged or no database.
  static bool isDamageCode(int code) =>
      code == SqlError.SQLITE_CORRUPT || code == SqlError.SQLITE_NOTADB;

  /// Replaces the copy with the inn as it is now. The database may be in use.
  ///
  /// Throws [DatabaseDamaged] instead of replacing a good copy with a bad one.
  Future<void> copy() {
    final (from, to, next) = (_main.path, _copy.path, _next.path);
    return Isolate.run(() async {
      final main = sqlite3.open(from, mode: OpenMode.readWrite);
      AppDatabase.waitForOthers(main);
      // In memory, so that no transcript is ever written to a second file.
      final copy = sqlite3.openInMemory();
      try {
        await main.backup(copy, nPage: -1).drain<void>();
        if (!_isSound(copy)) throw const DatabaseDamaged();
        copy
          // Android has no folder for temporary files that SQLite can find.
          ..execute('PRAGMA temp_store = MEMORY')
          ..execute('DELETE FROM sound_clips')
          // The server may have these already by the time they come back.
          ..execute('DELETE FROM outbox_entries');
        _deleteIfThere(next);
        copy.execute('VACUUM INTO ?', [next]);
        _flush(next);
        File(next).renameSync(to);
      } on SqliteException catch (error) {
        if (isDamageCode(error.resultCode)) throw const DatabaseDamaged();
        rethrow;
      } finally {
        copy.close();
        main.close();
        _deleteIfThere(next);
      }
    });
  }

  /// Puts the copy in place of the database, and keeps the copy too.
  ///
  /// The database is not touched before a whole new one is ready next to it.
  /// Throws [DatabaseDamaged] if the copy is no better.
  Future<void> bringBackCopy() async {
    if (await _isDamaged(_copy.path)) throw const DatabaseDamaged();
    try {
      _copy.copySync(_next.path);
      _flush(_next.path);
      _deleteLogs();
      _next.renameSync(_main.path);
    } finally {
      _deleteIfThere(_next.path);
    }
  }

  /// Deletes the database, so that the next start makes an empty one.
  void startOver() {
    _deleteLogs();
    _deleteIfThere(_main.path);
  }

  /// Every night that the database or its copy knows, as far as they can still
  /// be read. The recorder is asked for the clips of each.
  Future<Set<String>> nights() async => {
    for (final file in [_main, _copy])
      if (file.existsSync()) ...await _nightsIn(file.path),
  };

  static Future<Set<String>> _nightsIn(String path) => Isolate.run(() {
    final nights = <String>{};
    try {
      final db = sqlite3.open(path, mode: OpenMode.readWrite);
      try {
        AppDatabase.waitForOthers(db);
        // One by one, because one of the tables may be fine. A clip can belong
        // to a night that was discarded.
        for (final query in const [
          'SELECT DISTINCT night_id FROM sound_clips',
          'SELECT id FROM nights',
        ]) {
          try {
            for (final row in db.select(query)) {
              nights.add(row.values.first! as String);
            }
          } on SqliteException {
            // Damaged there. The other one is still worth a try.
          }
        }
      } finally {
        db.close();
      }
    } on SqliteException {
      // Not even a database any more.
    }
    return nights;
  });

  /// What belongs to the old database would spoil a new one.
  void _deleteLogs() {
    _deleteIfThere('${_main.path}-wal');
    _deleteIfThere('${_main.path}-shm');
  }

  static void _deleteIfThere(String path) {
    final file = File(path);
    if (file.existsSync()) file.deleteSync();
  }

  /// Or the file could be empty after the phone loses power.
  static void _flush(String path) {
    final file = File(path).openSync(mode: FileMode.append);
    try {
      file.flushSync();
    } finally {
      file.closeSync();
    }
  }
}
