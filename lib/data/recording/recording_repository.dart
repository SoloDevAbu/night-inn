import 'dart:io';

import 'package:drift/drift.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';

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
  Future<void> add(SoundClip clip) => _db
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

  /// Does nothing if the clip was deleted in the meantime.
  Future<void> saveTranscript(String id, String transcript) =>
      (_db.update(_db.soundClips)..where((row) => row.id.equals(id))).write(
        SoundClipsCompanion(transcript: Value(transcript)),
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
    await _forgetDeletedRows();
    return true;
  }

  /// Deletes every clip, and any file that lost its row in a crash.
  ///
  /// Returns false if the phone refused to delete some of the files. Their
  /// clips stay in the list.
  Future<bool> deleteAll() async {
    // Only these rows. A clip that is added from here on keeps its row, so that
    // its file can still be found.
    final clips = await loadAll();
    final deletedIds = <String>[];
    for (final clip in clips) {
      if (await _deleteFile(fileOf(clip))) deletedIds.add(clip.id);
    }
    await _db.batch((batch) {
      for (final id in deletedIds) {
        batch.deleteWhere(_db.soundClips, (row) => row.id.equals(id));
      }
    });
    await _forgetDeletedRows();

    var allGone = deletedIds.length == clips.length;
    if (folder.existsSync()) {
      await for (final entity in folder.list(followLinks: false)) {
        if (!await _deleteFile(entity)) allGone = false;
      }
    }
    return allGone;
  }

  /// Empties the write-ahead log, which still holds the deleted transcripts.
  Future<void> _forgetDeletedRows() =>
      _db.customSelect('PRAGMA wal_checkpoint(TRUNCATE)').get();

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
