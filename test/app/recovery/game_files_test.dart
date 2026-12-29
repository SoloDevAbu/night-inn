import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/app/recovery/copy_keeper.dart';
import 'package:night_inn/app/recovery/game_files.dart';
import 'package:night_inn/app/recovery/start_log.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/game/game_repository.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/recording/recording_repository.dart';
import 'package:night_inn/data/sync/outbox_repository.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../support/app_harness.dart';
import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  File copyOf(TestPhone phone) =>
      File('${phone.folder.path}/night_inn.copy.sqlite');

  test('a copy has the whole inn, but no recordings and no outbox', () async {
    final phone = TestPhone();
    await phone.live();
    await phone.withDatabase((db) async {
      await OutboxRepository(db)
          .add(topic: 'inn', key: 'me', payload: {}, at: evening);
      // The app keeps using it.
      await GameFiles(phone.folders).copy();
      expect((await WalletRepository(db).load()).coins, 90);
    });

    final bytes = latin1.decode(copyOf(phone).readAsBytesSync());
    expect(bytes, isNot(contains(TestPhone.secret)));
    final copy = sqlite3.open(copyOf(phone).path);
    addTearDown(copy.close);
    expect(copy.select('SELECT name FROM inns').single['name'], 'Bat Towers');
    expect(copy.select('SELECT id FROM nights'), hasLength(1));
    expect(copy.select('SELECT id FROM sound_clips'), isEmpty);
    expect(bytes, isNot(contains('clip.wav')));
    expect(copy.select('SELECT id FROM outbox_entries'), isEmpty);
    // Nothing half done stays behind.
    expect(File('${copyOf(phone).path}.new').existsSync(), isFalse);
  });

  test('the app waits when something else is using the database', () async {
    final phone = TestPhone();
    await phone.live();
    await phone.withDatabase((db) async {
      // Opens it, so that only the write meets the other one.
      await InnRepository(db).load();
      final other = sqlite3.open(phone.folders.database.path);
      addTearDown(other.close);
      other.execute('BEGIN IMMEDIATE');
      final write = OutboxRepository(db)
          .add(topic: 'inn', key: 'me', payload: {}, at: evening);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      other.execute('COMMIT');
      await write;
    });
  });

  test('deleted words go as soon as nothing reads any more', () async {
    final phone = TestPhone();
    await phone.live();
    await phone.withDatabase((db) async {
      final clips = RecordingRepository(db, phone.folders.recordings);
      await clips.saveTranscript('clip', 'zebra words');
      final other = sqlite3.open(phone.folders.database.path)
        ..execute('BEGIN')
        ..select('SELECT * FROM inns');
      await clips.deleteAll();
      expect(phone.filesWith('zebra words'), isNotEmpty);
      other
        ..execute('COMMIT')
        ..close();
      for (var i = 0; i < 100; i++) {
        if (phone.filesWith('zebra words').isEmpty) return;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      fail('The words are still there');
    });
  });

  test('a damaged inn never replaces a good copy', () async {
    final phone = TestPhone();
    await phone.live();
    final files = GameFiles(phone.folders);
    await files.copy();
    final before = copyOf(phone).readAsBytesSync();
    phone.damage();

    await expectLater(files.copy(), throwsA(isA<DatabaseDamaged>()));
    expect(copyOf(phone).readAsBytesSync(), before);
  });

  test('a damaged copy never replaces the inn', () async {
    final phone = TestPhone();
    await phone.live();
    final files = GameFiles(phone.folders);
    copyOf(phone).writeAsStringSync('no database ' * 100);
    final before = phone.folders.database.readAsBytesSync();

    await expectLater(files.bringBackCopy(), throwsA(isA<DatabaseDamaged>()));
    expect(phone.folders.database.readAsBytesSync(), before);
  });

  test('every settled night brings a new copy', () async {
    final phone = TestPhone();
    await phone.live();
    final db = AppDatabase.open(phone.folders.database);
    final container = await createTestContainer(
      now: () => phone.now,
      database: db,
      startup: [innCopyKeeperProvider],
      folders: phone.folders,
    );
    Future<void> waitForCopy({required int nights}) async {
      for (var i = 0; i < 100; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        if (!copyOf(phone).existsSync()) continue;
        final copy = sqlite3.open(copyOf(phone).path);
        final count = copy.select('SELECT * FROM night_results').length;
        copy.close();
        if (count == nights) return;
      }
      fail('No copy');
    }

    await container.read(settledNightsProvider.future);
    expect(copyOf(phone).existsSync(), isFalse);

    phone.now = wakeTime.add(const Duration(hours: 1));
    final nights = container.read(nightRepositoryProvider);
    await nights.change('night-1', (night) => night.close(wakeTime));
    await container
        .read(gameRepositoryProvider)
        .settle(
          'night-1',
          now: phone.now,
          catalog: const [],
          activeEventIds: const {},
        );
    await waitForCopy(nights: 1);

    // One that turns out to be damaged is looked at by the next start.
    expect(StartLog(phone.folder).isSuspect, isFalse);
  });

  test('a night that does not fit on the phone is not half paid', () async {
    final phone = TestPhone();
    await phone.live();
    phone.now = wakeTime.add(const Duration(hours: 1));
    await phone.withDatabase((db) async {
      final nights = NightRepository(db);
      await nights.change('night-1', (night) => night.close(wakeTime));
      Future<void> settle() => GameRepository(db).settle(
        'night-1',
        now: phone.now,
        catalog: const [],
        activeEventIds: const {},
      );
      Future<List<Object>> everything() async => [
        await InnRepository(db).load() ?? 'no inn',
        await WalletRepository(db).load(),
        await (db.select(
          db.nightResults,
        )..orderBy([(row) => OrderingTerm.asc(row.nightId)])).get(),
      ];
      final before = await everything();

      // SQLite answers the same as on a full disk once it has no pages left.
      await db.customStatement('PRAGMA max_page_count = 1');
      await _fillPages(db);
      await expectLater(settle(), throwsA(anything));
      expect(await everything(), before);

      await db.customStatement('PRAGMA max_page_count = 100000');
      await settle();
      expect((await nights.load('night-1'))!.result, isNotNull);
    });
    expect(await GameFiles(phone.folders).isDamaged(), isFalse);
  });
}

/// Uses up the room that is left in the pages the database already has.
Future<void> _fillPages(AppDatabase db) async {
  var size = 3000;
  for (var i = 0; size > 0; i++) {
    try {
      await db.customStatement(
        'INSERT INTO coin_entries (id, amount, reason, at) '
        "VALUES ('$i' || hex(zeroblob($size)), 0, 'quest', 0)",
      );
    } on Object {
      size ~/= 2;
    }
  }
}
