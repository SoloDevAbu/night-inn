import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:drift/native.dart' show SqliteException;
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';

/// The database could not save a clip or its transcript.
final class RecordingNotSaved implements Exception {
  const new(this.sqliteCode);

  /// What went wrong, as numbered by SQLite. 13 means that storage is full.
  final int? sqliteCode;

  @override
  String toString() => 'RecordingNotSaved(SQLite code $sqliteCode)';
}

/// The recordings and what is known about them. Both stay on the phone.
final class RecordingRepository {
  /// [folder] is the app's private recordings folder, which holds nothing else.
  const new(this._db, this.folder);

  final AppDatabase _db;
  final Directory folder;

  File fileOf(SoundClip clip) => File('${folder.path}/${clip.fileName}');

  /// Every clip, oldest first.
  Future<List<SoundClip>> loadAll() => _load(_db.select(_db.soundClips));

  Stream<List<SoundClip>> watchAll() =>
      _db.watchTables([_db.soundClips], loadAll);

  Future<List<SoundClip>> loadNight(String nightId) => _load(
    _db.select(_db.soundClips)..where((row) => row.nightId.equals(nightId)),
  );

  Stream<List<SoundClip>> watchNight(String nightId) =>
      _db.watchTables([_db.soundClips], () => loadNight(nightId));

  /// Adds a clip whose file is already in [folder].
  ///
  /// Returns false if the file is gone, because the user deleted everything in
  /// the meantime.
  Future<bool> add(SoundClip clip) => _withoutDetails(
    // In a transaction, so that it is either before or after the one in
    // deleteAll, never in the middle of it.
    () => _db.transaction(() async {
      if (_isGone(fileOf(clip))) return false;
      await _db
          .into(_db.soundClips)
          .insert(
            SoundClipsCompanion.insert(
              id: clip.id,
              nightId: clip.nightId,
              kind: clip.kind,
              startedAt: clip.startedAt,
              length: clip.length,
              fileName: clip.fileName,
              transcript: Value(clip.transcript),
            ),
          );
      return true;
    }),
  );

  /// Does nothing if the clip was deleted in the meantime.
  Future<void> saveTranscript(String id, String transcript) => _withoutDetails(
    () => (_db.update(_db.soundClips)..where((row) => row.id.equals(id))).write(
      SoundClipsCompanion(transcript: Value(transcript)),
    ),
  );

  /// Deletes a clip with its file and transcript.
  ///
  /// Returns false if the phone refused to delete the file. The clip then stays
  /// in the list, so the user can see it and try again.
  Future<bool> delete(SoundClip clip) async {
    // The file goes first. The other way round, being killed in between would
    // leave a recording that nobody can see.
    if (!await _deleteFile(fileOf(clip))) return false;
    await (_db.delete(
      _db.soundClips,
    )..where((row) => row.id.equals(clip.id))).go();
    await _db.emptyLog();
    return true;
  }

  /// Deletes every clip, and any file that lost its row in a crash.
  ///
  /// Returns false if the phone refused to delete some of the files. Their
  /// clips stay in the list.
  Future<bool> deleteAll() async {
    var allGone = true;
    if (folder.existsSync()) {
      await for (final entity in folder.list(followLinks: false)) {
        if (!await _deleteFile(entity)) allGone = false;
      }
    }
    // Looks at the rows only now, to include clips that were added while the
    // files were being deleted.
    await _db.transaction(() async {
      for (final clip in await loadAll()) {
        if (!_isGone(fileOf(clip))) continue;
        await (_db.delete(
          _db.soundClips,
        )..where((row) => row.id.equals(clip.id))).go();
      }
    });
    await _db.emptyLog();
    return allGone;
  }

  /// Runs a write that contains a transcript. The database's own errors quote
  /// what was being written, and an error may end up in a crash report.
  static Future<T> _withoutDetails<T>(Future<T> Function() write) async {
    try {
      return await write();
    } on Exception catch (error, stackTrace) {
      final cause = error is DriftRemoteException ? error.remoteCause : error;
      Error.throwWithStackTrace(
        RecordingNotSaved(cause is SqliteException ? cause.resultCode : null),
        stackTrace,
      );
    }
  }

  static bool _isGone(File file) =>
      FileSystemEntity.typeSync(file.path, followLinks: false) ==
      FileSystemEntityType.notFound;

  static Future<bool> _deleteFile(FileSystemEntity entity) async {
    try {
      await entity.delete();
      return true;
    } on PathNotFoundException {
      return true;
    } on FileSystemException {
      return false;
    }
  }

  Future<List<SoundClip>> _load(
    SimpleSelectStatement<$SoundClipsTable, SoundClipRow> query,
  ) async {
    final rows =
        await (query..orderBy([
              (row) => OrderingTerm.asc(row.startedAt),
              (row) => OrderingTerm.asc(row.id),
            ]))
            .get();
    return [
      for (final row in rows)
        SoundClip(
          id: row.id,
          nightId: row.nightId,
          kind: row.kind,
          startedAt: row.startedAt,
          length: row.length,
          fileName: row.fileName,
          transcript: row.transcript,
        ),
    ];
  }
}
