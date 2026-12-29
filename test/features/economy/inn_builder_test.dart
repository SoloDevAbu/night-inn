import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/game/game_repository.dart';
import 'package:night_inn/data/inn/decoration_repository.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/repair_rules.dart';
import 'package:night_inn/features/economy/economy.dart';

import '../../data/support.dart';
import '../../domain/support.dart';

final _at = DateTime.utc(2026, 6, 1, 8);

void main() {
  late AppDatabase db;
  late WalletRepository wallet;
  late InnRepository inns;
  late InnBuilder builder;
  setUp(() async {
    db = memoryDatabase();
    wallet = WalletRepository(db);
    inns = InnRepository(db);
    var ids = 0;
    builder = InnBuilder(
      wallet: wallet,
      inns: inns,
      decorations: DecorationRepository(db),
      game: GameRepository(db),
      clock: () => _at,
      newId: () => 'id-${++ids}',
    );
    await inns.create(newInn());
  });

  Future<void> earn(int coins) async {
    await wallet.pay(
      CoinEntry(
        id: 'night-1',
        amount: coins,
        reason: CoinReason.night,
        at: _at,
      ),
    );
  }

  /// Runs [action], which must leave no trace.
  Future<T> unchanged<T>(Future<T> Function() action) async {
    final before = await dump(db);
    final result = await action();
    expect(await dump(db), before);
    return result;
  }

  test('opens an area once, even on a double tap', () async {
    await earn(1000);
    final results = await Future.wait([
      builder.open(AreaId.kitchen),
      builder.open(AreaId.kitchen),
    ]);
    expect(results, [BuildResult.done, BuildResult.alreadyDone]);
    expect(await wallet.load(), Wallet(850));
    expect((await inns.load())!.areas[AreaId.kitchen], Area(AreaId.kitchen));
  });

  test('takes nothing for what cannot be opened or paid', () async {
    expect(
      await unchanged(() => builder.open(AreaId.kitchen)),
      BuildResult.notEnoughCoins,
    );
    await earn(2000);
    for (final area in [AreaId.garden, AreaId.basement]) {
      expect(
        await unchanged(() => builder.open(area)),
        BuildResult.notPossible,
      );
    }
    expect(
      await unchanged(() => builder.open(AreaId.lobby)),
      BuildResult.alreadyDone,
    );
  });

  test('opens the whole inn in order', () async {
    await earn(1750);
    for (final area in [
      AreaId.kitchen,
      AreaId.garden,
      AreaId.tower,
      AreaId.basement,
    ]) {
      expect(await builder.open(area), BuildResult.done);
    }
    expect((await inns.load())!.areas.keys, AreaId.values);
    expect(await wallet.load(), Wallet());
  });

  test('upgrades one level for each time the user asks', () async {
    await earn(1500);
    final lobby = Area(AreaId.lobby);
    final results = await Future.wait([
      builder.upgrade(lobby),
      builder.upgrade(lobby),
    ]);
    expect(results, [BuildResult.done, BuildResult.alreadyDone]);
    expect(await wallet.load(), Wallet(1440));
    expect((await inns.load())!.areas[AreaId.lobby]!.level, 2);

    var room = Area(AreaId.lobby, level: 2);
    while (await builder.upgrade(room) == BuildResult.done) {
      room = (await inns.load())!.areas[AreaId.lobby]!;
    }
    expect(room.level, Area.maxLevel);
    expect(await wallet.load(), Wallet(1500 - 60 - 120 - 300 - 600));
  });

  test('an upgrade is refused for a room that changed meanwhile', () async {
    await earn(1000);
    await inns.change((inn) => inn.hurt(AreaId.lobby, 5));
    // The screen still shows a room without damage.
    expect(
      await unchanged(() => builder.upgrade(Area(AreaId.lobby))),
      BuildResult.notPossible,
    );
    expect(
      await unchanged(() => builder.upgrade(Area(AreaId.tower))),
      BuildResult.notPossible,
    );
    expect(
      await unchanged(() => builder.upgrade(Area(AreaId.bedrooms, level: 3))),
      BuildResult.notPossible,
    );
  });

  test('repairs again and again, each with its own payment', () async {
    await inns.change((inn) => inn.hurt(AreaId.lobby, 30));
    await earn(20);
    expect(
      await builder.repair(AreaId.lobby),
      isA<Repaired>().having((result) => result.cost, 'cost', 20),
    );
    await wallet.pay(
      CoinEntry(id: 'n2', amount: 50, reason: CoinReason.night, at: _at),
    );
    expect(await builder.repair(AreaId.lobby), isA<Repaired>());
    expect(await wallet.load(), Wallet(40));
    expect((await inns.load())!.areas[AreaId.lobby]!.damage, 0);
    expect(await builder.repair(AreaId.lobby), isA<RepairRefused>());
  });

  test('a bought decoration waits in storage', () async {
    final lamp = Decoration(
      id: 'lamp',
      name: 'Lamp',
      price: 30,
      areas: const {AreaId.lobby},
    );
    expect(await unchanged(() => builder.buy(lamp)), isNull);
    await earn(70);
    final first = await builder.buy(lamp);
    final second = await builder.buy(lamp);
    expect(await DecorationRepository(db).load(), [first, second]);
    expect(first!.placement, isNull);
    expect(await wallet.load(), Wallet(10));
    expect(await unchanged(() => builder.buy(lamp)), isNull);
  });

  test('never sells what belongs to a pack', () async {
    await earn(100);
    final packed = Decoration(
      id: 'lamp',
      name: 'Lamp',
      price: 0,
      areas: const {AreaId.lobby},
      packId: 'attic',
    );
    await expectLater(builder.buy(packed), throwsArgumentError);
    expect(await wallet.load(), Wallet(100));
  });
}
