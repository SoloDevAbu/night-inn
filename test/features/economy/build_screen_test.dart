import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/feedback/feedback.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

import '../../game/inn/support.dart';
import '../../support/app_harness.dart';
import 'support.dart';

void main() {
  late InnSprites sprites;
  setUpAll(() async => sprites = await loadSprites());
  tearDownAll(() => sprites.dispose());

  Future<ProviderContainer> open(
    WidgetTester tester, {
    int coins = 0,
    Inn Function(Inn inn)? inn,
    // High enough to show every area at once.
    Size size = const Size(360, 3400),
    double textScale = 1,
    String location = '/build',
  }) async {
    final container = await startEconomy(sprites, coins: coins, inn: inn);
    await pumpApp(
      tester,
      container,
      location: location,
      size: size,
      textScale: textScale,
    );
    await settle(tester);
    return container;
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await settle(tester);
  }

  Inn innOf(ProviderContainer container) =>
      container.read(innProvider).requireValue!;
  int coinsOf(ProviderContainer container) =>
      container.read(walletProvider).requireValue.coins;

  testWidgets('shows what can be done in each area', (tester) async {
    await open(tester, coins: 200, inn: (inn) => inn.hurt(AreaId.lobby, 40));
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/build.png'),
    );
    expect(find.text('Repair for 40 coins'), findsOneWidget);
    // A damaged room is repaired before it is upgraded.
    expect(find.text('Upgrade for 60 coins'), findsOneWidget);
    expect(
      find.text('Open the kitchen first. That is the only way in.'),
      findsOneWidget,
    );
    expect(find.text('You need 300 coins more.'), findsOneWidget);
  });

  testWidgets('opens the kitchen after asking', (tester) async {
    final container = await open(tester, coins: 200);
    await tap(tester, 'Open for 150 coins');
    await tap(tester, 'Not now');
    expect(innOf(container).isOpen(AreaId.kitchen), isFalse);
    expect(coinsOf(container), 200);

    await tap(tester, 'Open for 150 coins');
    await tester.tap(find.text('Open for 150 coins').last);
    await settle(tester);
    expect(find.text('The kitchen is open!'), findsOneWidget);
    expect(innOf(container).isOpen(AreaId.kitchen), isTrue);
    expect(coinsOf(container), 50);

    await tap(tester, 'Lovely');
    expect(find.text('Decorate the kitchen'), findsOneWidget);
    // Now the garden can be next.
    expect(find.text('Open for 300 coins'), findsOneWidget);
  });

  testWidgets('keeps the basement secret until it opens', (tester) async {
    final container = await open(
      tester,
      coins: 800,
      inn: (inn) => inn.unlock(AreaId.kitchen).unlock(AreaId.garden),
    );
    final secret = find.textContaining(
      RegExp('basement', caseSensitive: false),
    );
    expect(find.text('???'), findsNothing);

    await container
        .read(innRepositoryProvider)
        .change((inn) => inn.unlock(AreaId.tower));
    await settle(tester);
    expect(find.text('???'), findsOneWidget);
    expect(secret, findsNothing);
    await tap(tester, 'Lift the rug for 800 coins');
    expect(secret, findsNothing);
    expect(
      find.bySemanticsLabel(RegExp('basement', caseSensitive: false)),
      findsNothing,
    );
    await tester.tap(find.text('Lift the rug for 800 coins').last);
    await settle(tester);
    expect(find.text('A secret basement!'), findsOneWidget);
    await expectLater(
      find.byType(PixelDialog),
      matchesGoldenFile('goldens/basement_opened.png'),
    );
    expect(innOf(container).isOpen(AreaId.basement), isTrue);
  });

  testWidgets('upgrades a room after showing it', (tester) async {
    final container = await open(tester, coins: 60, size: const Size(360, 900));
    await tester.tap(find.text('Upgrade for 60 coins').first);
    await settle(tester);
    expect(find.text('Upgrade the lobby?'), findsOneWidget);
    await expectLater(
      find.byType(PixelDialog),
      matchesGoldenFile('goldens/upgrade.png'),
    );
    await tester.tap(find.text('Upgrade for 60 coins').last);
    await settle(tester);
    expect(find.text('Lobby: level 2!'), findsOneWidget);
    expect(heardIn(container), [GameCue.upgrade.asset]);
    expect(find.text('Level 2 of 5'), findsOneWidget);
    expect(find.text('You need 120 coins more.'), findsOneWidget);
    expect(innOf(container).areas[AreaId.lobby]!.level, 2);
    expect(coinsOf(container), 0);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('says so when the room was damaged meanwhile', (tester) async {
    final container = await open(tester, coins: 60, size: const Size(360, 900));
    await tester.tap(find.text('Upgrade for 60 coins').first);
    await settle(tester);
    await container
        .read(innRepositoryProvider)
        .change((inn) => inn.hurt(AreaId.lobby, 10));
    await settle(tester);
    await tester.tap(find.text('Upgrade for 60 coins').last);
    await settle(tester);
    expect(find.text('The inn has changed. Nothing was paid.'), findsOneWidget);
    expect(coinsOf(container), 60);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('repairs a part, then waits for coins or a good night', (
    tester,
  ) async {
    final container = await open(
      tester,
      coins: 15,
      inn: (inn) => inn.hurt(AreaId.lobby, 40),
      size: const Size(360, 900),
    );
    await tap(tester, 'Repair a part for 15 coins');
    expect(find.text('That looks better already.'), findsOneWidget);
    expect(innOf(container).areas[AreaId.lobby]!.damage, 25);
    expect(coinsOf(container), 0);
    expect(
      tester
          .widget<PixelButton>(
            find.widgetWithText(PixelButton, 'Repair for 25 coins'),
          )
          .onPressed,
      isNull,
    );
    expect(
      find.text('After a good night your staff mend the worst room for free.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('two quick taps repair once', (tester) async {
    final container = await open(
      tester,
      coins: 100,
      inn: (inn) => inn.hurt(AreaId.lobby, 40),
      size: const Size(360, 900),
    );
    await tester.tap(find.text('Repair for 40 coins'));
    await tester.tap(find.text('Repair for 40 coins'));
    await settle(tester);
    expect(find.text('The lobby is as good as new.'), findsOneWidget);
    expect(coinsOf(container), 60);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a finished room has nothing left to buy', (tester) async {
    await open(
      tester,
      coins: 5000,
      inn: (inn) =>
          [for (var level = 1; level < Area.maxLevel; level++) level]
              .fold(inn, (inn, _) => inn.levelUp(AreaId.lobby)),
      size: const Size(360, 700),
    );
    expect(find.text('As fine as it gets.'), findsOneWidget);
  });

  testWidgets('lists where the coins came from and went', (tester) async {
    final container = await open(tester, coins: 200);
    await container.read(innBuilderProvider).upgrade(Area(AreaId.lobby));
    await tap(tester, 'Coin history');
    expect(find.text('A night at the inn'), findsOneWidget);
    expect(find.text('27 Dec 2026'), findsOneWidget);
    expect(find.text('+200'), findsOneWidget);
    expect(find.text('-60'), findsOneWidget);
  });

  testWidgets('explains an empty coin history', (tester) async {
    await open(tester, location: '/build/coins');
    expect(find.textContaining('No coins yet'), findsOneWidget);
  });

  testWidgets('offers another try when something cannot load', (tester) async {
    var isBroken = true;
    final container = await createTestContainer(
      routes: economyRoutes,
      overrides: [
        decorationCatalogProvider.overrideWith(
          (_) => isBroken ? throw const FormatException('bad') : readCatalog(),
        ),
        innSpritesProvider.overrideWith((_) => sprites),
      ],
    );
    await container
        .read(innRepositoryProvider)
        .create(Inn.fresh(id: 'inn', name: 'Night Inn', seed: 7));
    await pumpApp(tester, container, location: '/build');
    await settle(tester);
    expect(tester.takeException(), isFormatException);
    expect(find.textContaining('The toolbox is stuck'), findsOneWidget);

    isBroken = false;
    await tap(tester, 'Try again');
    expect(find.text('0 coins'), findsOneWidget);
  });

  testWidgets('fits a small phone with text at twice the size', (tester) async {
    for (final location in [
      '/build',
      '/build/coins',
      '/build/decorate/lobby',
      '/build/decorate/lobby/shop',
    ]) {
      await open(
        tester,
        coins: 200,
        inn: (inn) => inn.hurt(AreaId.lobby, 40),
        size: const Size(320, 480),
        textScale: 2,
        location: location,
      );
      expect(tester.takeException(), isNull, reason: location);
    }
  });
}
