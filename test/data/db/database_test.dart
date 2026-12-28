import 'dart:io';

import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/domain/economy/wallet.dart';

import '../../domain/support.dart';
import '../support.dart';
import 'app/generated/schema.dart';

void main() {
  group('schema', () {
    late SchemaVerifier verifier;
    setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

    test('has an exported file for the current version', () {
      final db = memoryDatabase();
      expect(GeneratedHelper.versions.last, db.schemaVersion);
      for (final version in GeneratedHelper.versions) {
        expect(
          File('lib/data/db/schemas/app/drift_schema_v$version.json')
              .existsSync(),
          isTrue,
        );
      }
    });

    // Fails if a table changes without a new version, which would break the app
    // on every phone that already has the old one.
    test('every version upgrades to the current one', () async {
      for (final version in GeneratedHelper.versions) {
        final db = AppDatabase(await verifier.startAt(version));
        await verifier.migrateAndValidate(db, db.schemaVersion);
        await db.close();
      }
    });

    test('a new database matches the exported schema', () async {
      final db = memoryDatabase();
      await db.customSelect('SELECT 1').get();
      await db.validateDatabaseSchema();
    });
  });

  test('keeps everything when the app restarts', () async {
    final file = File('${tempFolder().path}/inn.sqlite');
    final first = AppDatabase.open(file);
    await InnRepository(first).create(newInn());
    await first.close();

    final second = AppDatabase.open(file);
    addTearDown(second.close);
    expect(await InnRepository(second).load(), newInn());
  });

  test('checks foreign keys', () async {
    final db = memoryDatabase();
    await expectLater(
      db
          .into(db.arrivals)
          .insert(
            ArrivalsCompanion.insert(
              nightId: 'missing',
              position: 0,
              guestId: 'guest',
            ),
          ),
      throwsA(isA<Exception>()),
    );
  });

  group('watchTables', () {
    test('streams of different tables do not get mixed up', () async {
      final db = memoryDatabase();
      final inns = <Object?>[];
      final wallets = <Wallet>[];
      final watches = [
        InnRepository(db).watch().listen(inns.add),
        WalletRepository(db).watch().listen(wallets.add),
      ];
      await pumpEventQueue();
      await WalletRepository(db).pay(_coins('a', 5));
      await pumpEventQueue();
      expect(wallets, [Wallet(), Wallet(5)]);
      await InnRepository(db).create(newInn());
      await pumpEventQueue();

      expect(inns, [null, newInn()]);
      for (final watch in watches) {
        await watch.cancel();
      }
    });

    test('ends on the latest state after many quick changes', () async {
      final db = memoryDatabase();
      final wallet = WalletRepository(db);
      final seen = <Wallet>[];
      final watch = wallet.watch().listen(seen.add);
      await Future.wait([
        for (var i = 0; i < 50; i++) wallet.pay(_coins('entry-$i', 1)),
      ]);
      await pumpEventQueue();
      expect(seen.last, Wallet(50));
      await watch.cancel();
    });
  });
}

CoinEntry _coins(String id, int amount) => CoinEntry(
  id: id,
  amount: amount,
  reason: CoinReason.gift,
  at: DateTime.utc(2026, 6),
);
