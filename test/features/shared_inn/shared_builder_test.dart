import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/shared_inn/fake_shared_inn_server.dart';
import 'package:night_inn/features/shared_inn/shared_builder.dart';
import 'package:night_inn/features/shared_inn/shared_inn_providers.dart';

import '../friends/support.dart';
import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeSharedInnServer server;
  late ProviderContainer container;
  late SharedBuilder builder;

  Future<void> start({int coins = 300, Iterable<Area>? areas}) async {
    server = FakeSharedInnServer()
      ..inn = sharedInn(partner: mina, coins: coins, areas: areas);
    container = await friendsContainer(
      serverWithMina(),
      coins: 50,
      overrides: [sharedInnWith(server)],
    );
    await container.openHouse();
    builder = container.read(sharedBuilderProvider)!;
  }

  /// Pieces fit if nothing else has the same place.
  Future<BuildResult> place(
    OwnedDecoration piece, {
    required OwnedDecoration from,
  }) => builder.place(
    piece,
    from: from,
    fits: (owned) => !owned.any(
      (other) => other.id != piece.id && other.placement == piece.placement,
    ),
  );

  test('opens an area once, even on a double tap', () async {
    await start();
    final results = await Future.wait([
      builder.open(AreaId.kitchen),
      builder.open(AreaId.kitchen),
    ]);
    expect(results, [BuildResult.done, BuildResult.alreadyDone]);
    expect(server.inn!.coins, 150);
    // Shown at once, without asking again.
    expect(container.shownInn, server.inn);
    // The user's own coins and inn have nothing to do with it.
    expect(await container.coins(), 50);
    expect((await container.inn()).isOpen(AreaId.kitchen), isFalse);
  });

  test('keeps to the rules of building', () async {
    await start(coins: 100);
    expect(await builder.open(AreaId.garden), BuildResult.notPossible);
    expect(await builder.open(AreaId.basement), BuildResult.notPossible);
    expect(await builder.open(AreaId.kitchen), BuildResult.notEnoughCoins);
    // A damaged room is repaired first.
    expect(
      await builder.upgrade(Area(AreaId.bedrooms, damage: 30)),
      BuildResult.notPossible,
    );
    expect(server.inn!.version, 3);
  });

  test('upgrades from the level that the user sees', () async {
    await start();
    final lobby = Area(AreaId.lobby, level: 2);
    expect(
      await Future.wait([builder.upgrade(lobby), builder.upgrade(lobby)]),
      [BuildResult.done, BuildResult.alreadyDone],
    );
    expect(server.inn!.inn.areas[AreaId.lobby]!.level, 3);
    expect(server.inn!.coins, 180);
    expect(await builder.upgrade(Area(AreaId.lobby)), BuildResult.notPossible);
  });

  test('repairs as much as the coins allow', () async {
    await start(coins: 20);
    expect(await builder.repair(AreaId.bedrooms), (
      result: BuildResult.done,
      left: 10,
    ));
    expect(server.inn!.coins, 0);
    final (:result, left: _) = await builder.repair(AreaId.bedrooms);
    expect(result, BuildResult.alreadyDone);
  });

  test('buys and moves decorations', () async {
    await start();
    final rug = Decoration(
      id: 'rug',
      name: 'Rug',
      price: 40,
      areas: const {AreaId.lobby},
    );
    final (:result, :piece) = await builder.buy(rug);
    expect(result, BuildResult.done);
    expect(server.inn!.coins, 260);
    const spot = Placement(area: AreaId.bedrooms, x: 1, y: 5);
    expect(await place(piece!.placeAt(spot), from: piece), BuildResult.done);
    expect(server.inn!.decorations, [lamp, piece.placeAt(spot)]);
    expect(server.inn!.coins, 260);
    // Where it is already, there is nothing to send.
    final version = server.inn!.version;
    expect(await place(piece.placeAt(spot), from: piece), BuildResult.done);
    expect(server.inn!.version, version);
  });

  test('puts only one piece in one place', () async {
    await start();
    const one = OwnedDecoration(id: 'one', decorationId: 'rug');
    const two = OwnedDecoration(id: 'two', decorationId: 'rug');
    server.inn = sharedInn(partner: mina, decorations: [one, two]);
    container.invalidate(sharedHouseProvider);
    await container.read(sharedHouseProvider.future);
    const spot = Placement(area: AreaId.lobby, x: 1, y: 5);
    expect(
      await Future.wait([
        place(one.placeAt(spot), from: one),
        place(two.placeAt(spot), from: two),
      ]),
      [BuildResult.done, BuildResult.notPossible],
    );
    expect(server.inn!.decorations, [two, one.placeAt(spot)]);
  });

  test('moves a piece only from where the user saw it', () async {
    await start();
    Placement at(int x) => Placement(area: AreaId.lobby, x: x, y: 4);
    // Twice in a row, the second time while the first is on its way.
    expect(
      await Future.wait([
        place(lamp.placeAt(at(4)), from: lamp),
        place(lamp.placeAt(at(6)), from: lamp.placeAt(at(4))),
      ]),
      [BuildResult.done, BuildResult.done],
    );
    expect(
      await place(lamp.placeAt(at(1)), from: lamp),
      BuildResult.notPossible,
    );
    expect(server.inn!.decorations, [lamp.placeAt(at(6))]);
    // The kitchen is closed.
    expect(
      await place(
        lamp.placeAt(const Placement(area: AreaId.kitchen, x: 1, y: 4)),
        from: lamp.placeAt(at(6)),
      ),
      BuildResult.notPossible,
    );
  });

  test('never sells what belongs to a pack', () async {
    await start();
    final packed = Decoration(
      id: 'lamp',
      name: 'Lamp',
      price: 0,
      areas: const {AreaId.lobby},
      packId: 'attic',
    );
    await expectLater(builder.buy(packed), throwsArgumentError);
  });

  test('a change by the partner comes first', () async {
    await start();
    // Mina upgrades the lobby while the user looks at it.
    server.inn = server.inn!.change(
      price: 120,
      area: Area(AreaId.lobby, level: 3),
    );
    expect(await builder.open(AreaId.kitchen), BuildResult.notPossible);
    expect(server.inn!.coins, 180);
    await container.read(sharedHouseProvider.future);
    expect(container.shownInn, server.inn);
    expect(await builder.open(AreaId.kitchen), BuildResult.done);
    expect(server.inn!.inn.areas[AreaId.lobby]!.level, 3);
  });

  test('a lost answer is never paid twice', () async {
    await start();
    server.losesAnswer = true;
    expect(await builder.open(AreaId.kitchen), BuildResult.noAnswer);
    await container.read(sharedHouseProvider.future);
    // It worked after all.
    expect(await builder.open(AreaId.kitchen), BuildResult.alreadyDone);
    expect(server.inn!.coins, 150);
  });

  test('changes nothing without a connection', () async {
    await start();
    final before = server.inn;
    server.problem = BackendProblem.unreachable;
    expect(await builder.open(AreaId.kitchen), BuildResult.noAnswer);
    await container.read(sharedHouseProvider.future);
    // It is still there to look at.
    expect(container.shownInn, before);
    server.problem = null;
    expect(await builder.open(AreaId.kitchen), BuildResult.done);
  });

  test('offline, the last change stays in view', () async {
    await start();
    await builder.open(AreaId.kitchen);
    server.problem = BackendProblem.unreachable;
    container.invalidate(sharedHouseProvider);
    await container.read(sharedHouseProvider.future);
    expect(container.shownInn!.inn.isOpen(AreaId.kitchen), isTrue);
  });

  test('says so when the user is not in it any more', () async {
    await start();
    server.inn = null;
    expect(await builder.open(AreaId.kitchen), BuildResult.notPossible);
    await container.read(sharedHouseProvider.future);
    expect(await builder.open(AreaId.kitchen), BuildResult.notPossible);
    expect(container.read(innFreeUserProvider), 'me');
  });
}
