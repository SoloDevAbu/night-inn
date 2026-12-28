import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/recording/recording_repository.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:path/path.dart' show basename;

import 'support.dart';

const _secret = 'the purple sandwich knows my name';

SoundClip _clip(String id, {String nightId = 'night', String? transcript}) =>
    SoundClip(
      id: id,
      nightId: nightId,
      kind: SoundKind.sleepTalk,
      startedAt: DateTime.utc(2026, 6, 2, 3),
      length: const Duration(milliseconds: 4200),
      fileName: '$id.m4a',
      transcript: transcript,
    );

void main() {
  late AppDatabase db;
  late RecordingRepository recordings;
  setUp(() {
    db = memoryDatabase();
    recordings = RecordingRepository(db, tempFolder());
  });

  Future<SoundClip> record(SoundClip clip) async {
    recordings.fileOf(clip).writeAsStringSync('audio');
    await recordings.add(clip);
    return clip;
  }

  List<String> files() => [
    for (final file in recordings.folder.listSync()) basename(file.path),
  ];

  test('clips come back as they were saved', () async {
    final a = await record(_clip('a'));
    final b = await record(_clip('b', nightId: 'other'));
    await recordings.saveTranscript('a', _secret);
    expect(await recordings.loadNight('night'), [a.withTranscript(_secret)]);
    expect(await recordings.loadAll(), [a.withTranscript(_secret), b]);
  });

  test('deleting a clip removes its row and its file only', () async {
    final a = await record(_clip('a'));
    final b = await record(_clip('b'));
    expect(await recordings.delete(a), isTrue);
    expect(await recordings.loadAll(), [b]);
    expect(files(), ['b.m4a']);
    await recordings.saveTranscript('a', _secret);
    expect(await recordings.loadAll(), [b]);
  });

  test('a clip whose file is already gone can be deleted', () async {
    final clip = await record(_clip('a'));
    recordings.fileOf(clip).deleteSync();
    expect(await recordings.delete(clip), isTrue);
    expect(await recordings.loadAll(), isEmpty);
  });

  test('a clip stays in the list if its file cannot be deleted', () async {
    final stuck = _clip('stuck');
    await record(_clip('a'));
    // A folder that is not empty refuses to go.
    File('${recordings.fileOf(stuck).path}/x').createSync(recursive: true);
    await recordings.add(stuck);

    expect(await recordings.delete(stuck), isFalse);
    expect(await recordings.deleteAll(), isFalse);
    expect(await recordings.loadAll(), [stuck]);
    expect(files(), ['stuck.m4a']);
  });

  test('deleting all also removes files without a row', () async {
    await record(_clip('a'));
    await record(_clip('b'));
    File('${recordings.folder.path}/lost.m4a').writeAsStringSync('audio');
    expect(await recordings.deleteAll(), isTrue);
    expect(await recordings.loadAll(), isEmpty);
    expect(files(), isEmpty);
  });

  test('deleting all works before anything was recorded', () async {
    final missing = Directory('${recordings.folder.path}/missing');
    expect(await RecordingRepository(db, missing).deleteAll(), isTrue);
  });

  test('a deleted transcript is gone from the database files', () async {
    final folder = tempFolder();
    final file = File('${folder.path}/inn.sqlite');
    final onDisk = AppDatabase.open(file);
    addTearDown(onDisk.close);
    final repository = RecordingRepository(onDisk, tempFolder());
    bool isOnDisk() => folder.listSync().whereType<File>().any(
      (file) => latin1.decode(file.readAsBytesSync()).contains(_secret),
    );

    for (final delete in [
      () => repository.delete(_clip('a')),
      repository.deleteAll,
    ]) {
      final clip = _clip('a', transcript: _secret);
      repository.fileOf(clip).writeAsStringSync('audio');
      await repository.add(clip);
      expect(isOnDisk(), isTrue);
      expect(await delete(), isTrue);
      expect(isOnDisk(), isFalse);
    }
  });

  test('a kill right after deleting leaves no transcript for long', () async {
    final folder = tempFolder();
    final db = AppDatabase.open(File('${folder.path}/inn.sqlite'));
    addTearDown(db.close);
    final repository = RecordingRepository(db, tempFolder());
    final clip = _clip('a', transcript: _secret);
    repository.fileOf(clip).writeAsStringSync('audio');
    await repository.add(clip);
    await db.delete(db.soundClips).go();

    // The files as a killed app would leave them.
    final killed = tempFolder();
    for (final file in folder.listSync().whereType<File>()) {
      file.copySync('${killed.path}/${basename(file.path)}');
    }
    bool isOnDisk() => killed.listSync().whereType<File>().any(
      (file) => latin1.decode(file.readAsBytesSync()).contains(_secret),
    );
    expect(isOnDisk(), isTrue);

    final restarted = AppDatabase.open(File('${killed.path}/inn.sqlite'));
    addTearDown(restarted.close);
    await restarted.customSelect('SELECT 1').get();
    expect(isOnDisk(), isFalse);
  });

  test('a clip whose file is gone is not added', () async {
    expect(await recordings.add(_clip('a')), isFalse);
    expect(await recordings.loadAll(), isEmpty);
  });

  test('clips added while deleting all never lose only their file', () async {
    for (var delay = 0; delay < 40; delay++) {
      for (var i = 0; i < 5; i++) {
        await record(_clip('old-$i'));
      }
      Future<void> addLate() async {
        for (var i = 0; i < delay; i++) {
          await Future<void>.delayed(Duration.zero);
        }
        final clip = _clip('late', transcript: _secret);
        recordings.fileOf(clip).writeAsStringSync('audio');
        await Future<void>.delayed(Duration.zero);
        await recordings.add(clip);
      }

      await Future.wait([recordings.deleteAll(), addLate()]);
      for (final clip in await recordings.loadAll()) {
        expect(clip.id, 'late');
        expect(recordings.fileOf(clip).existsSync(), isTrue, reason: '$delay');
      }
      expect(await recordings.deleteAll(), isTrue);
      expect(await recordings.loadAll(), isEmpty);
      expect(files(), isEmpty);
    }
  });

  test('errors never quote a transcript', () async {
    final onDisk = AppDatabase.open(File('${tempFolder().path}/inn.sqlite'));
    addTearDown(onDisk.close);
    for (final database in [db, onDisk]) {
      final repository = RecordingRepository(database, tempFolder());
      repository.fileOf(_clip('a')).writeAsStringSync('audio');
      repository.fileOf(_clip('b')).writeAsStringSync('audio');
      await repository.add(_clip('a'));
      for (final change in ['INSERT', 'UPDATE']) {
        await database.customStatement(
          'CREATE TRIGGER fail_$change BEFORE $change ON sound_clips '
          "BEGIN SELECT RAISE(ABORT, 'disk full'); END",
        );
      }
      final isSafe = throwsA(
        isA<RecordingNotSaved>()
            .having((error) => error.sqliteCode, 'code', 19)
            .having((error) => '$error', 'text', isNot(contains(_secret))),
      );
      await expectLater(repository.saveTranscript('a', _secret), isSafe);
      await expectLater(
        repository.add(_clip('b', transcript: _secret)),
        isSafe,
      );
    }
  });
}
