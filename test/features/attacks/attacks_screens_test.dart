import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/features/attacks/attacks.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/sleep/sleep.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

import '../../domain/support.dart';
import '../../game/inn/support.dart';
import '../../game/monsters/support.dart';
import '../../support/app_harness.dart';
import 'support.dart';

void main() {
  late InnSprites sprites;
  late PixelSpriteSheet monsters;
  setUpAll(() async {
    sprites = await loadSprites();
    monsters = await loadMonsters();
  });
  tearDownAll(() {
    sprites.dispose();
    monsters.dispose();
  });

  final plan = plannedNight();
  late DateTime now;
  setUp(() => now = plan.bedtime.add(const Duration(hours: 1)));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump();
    }
  }

  Night withSlips(int slips) {
    var night = openNight();
    for (var i = 0; i < slips; i++) {
      night = night.withEvent(
        BlockedAppOpened(plan.bedtime.add(Duration(minutes: 5 * i))),
      );
    }
    return night;
  }

  Future<ProviderContainer> start(
    WidgetTester tester,
    Night night, {
    String location = '/',
    double textScale = 1,
    bool brokenArt = false,
    Size size = const Size(360, 780),
  }) async {
    final container = await attacksContainer(
      now: () => now,
      night: night,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => HomeScreen(
            scene: MonsterWatch(
              builder: (layers) =>
                  InnHome(loading: const SizedBox(), layers: layers),
            ),
            // So many that the scene is as small as in the app.
            actions: [
              for (var i = 0; i < 7; i++)
                HomeAction(
                  label: 'Something ${i + 1}',
                  icon: PixelGlyph.moon,
                  location: '/',
                ),
            ],
          ),
          routes: [
            nightRoute,
            morningRoute([attacksMorningPart]),
            GoRoute(path: 'build', builder: (_, _) => const Text('build')),
          ],
        ),
      ],
      overrides: [
        innSpritesProvider.overrideWith((_) => sprites),
        monsterSheetProvider.overrideWith(
          (_) => brokenArt ? throw const FormatException('broken') : monsters,
        ),
      ],
    );
    if (night.slips > 0) {
      await container.read(gameRepositoryProvider).sendMonsters(night.id);
    }
    await pumpApp(
      tester,
      container,
      location: location,
      textScale: textScale,
      size: size,
    );
    await settle(tester);
    return container;
  }

  Future<void> close(ProviderContainer container) => container
      .read(nightRepositoryProvider)
      .change(nightId, (night) => night.close(plan.wakeTime));

  Future<void> matches(String name) => expectLater(
    find.byType(WidgetsApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  group('at night', () {
    testWidgets('home shows the monster until the night is over', (
      tester,
    ) async {
      final container = await start(tester, withSlips(1));
      final attack = (await container.attacks()).single;
      expect(find.textContaining('!'), findsOneWidget);
      expect(attack.damage, isPositive);
      await matches('home');

      await close(container);
      await settle(tester);
      expect(find.byType(PixelPanel), findsNothing);
    });

    for (final size in const [Size(320, 568), Size(360, 780)]) {
      testWidgets('home leaves the inn in sight with large text, $size', (
        tester,
      ) async {
        await start(tester, withSlips(1), textScale: 2, size: size);
        expect(tester.takeException(), isNull);
        final scene = tester.getSize(find.byType(MonsterWatch)).height;
        final notice = tester.getSize(
          find.ancestor(
            of: find.byType(MonsterNotice),
            matching: find.byType(SingleChildScrollView),
          ),
        );
        expect(notice.height, lessThanOrEqualTo(scene / 2));
      });
    }

    testWidgets('home counts several, and is quiet without any', (
      tester,
    ) async {
      final container = await start(tester, openNight());
      expect(find.byType(PixelPanel), findsNothing);
      for (var i = 0; i < 6; i++) {
        await container.add(
          BlockedAppOpened(plan.bedtime.add(Duration(minutes: 5 * i))),
        );
      }
      await container.read(gameRepositoryProvider).sendMonsters(nightId);
      await settle(tester);
      final kinds = {
        for (final attack in await container.attacks()) attack.monster,
      };
      expect(kinds.length, greaterThan(1));
      expect(
        find.text('${kinds.length} monsters are in the inn!'),
        findsOneWidget,
      );
    });

    testWidgets('the night screen says it too', (tester) async {
      await start(tester, withSlips(1), location: nightLocation);
      expect(find.textContaining('Put the phone down'), findsOneWidget);
      await matches('night');
    });

    testWidgets('nobody is sent back to bed after the wake time', (
      tester,
    ) async {
      now = plan.wakeTime.add(const Duration(minutes: 5));
      await start(tester, withSlips(1), location: nightLocation);
      expect(find.textContaining('Put the phone down'), findsNothing);
      expect(find.textContaining('when you close the inn'), findsOneWidget);
    });

    testWidgets('broken art does not hide the news', (tester) async {
      await start(
        tester,
        withSlips(1),
        brokenArt: true,
        location: nightLocation,
      );
      expect(tester.takeException(), isFormatException);
      expect(find.textContaining('Put the phone down'), findsOneWidget);
    });
  });

  group('in the morning', () {
    Future<ProviderContainer> morning(
      WidgetTester tester,
      int slips, {
      double textScale = 1,
    }) async {
      final container = await start(
        tester,
        withSlips(slips).close(plan.wakeTime),
        location: morningLocation(nightId),
        textScale: textScale,
      );
      return container;
    }

    testWidgets('says who came and leads to the repairs', (tester) async {
      final container = await morning(tester, 2);
      expect(find.text('Uninvited guests'), findsOneWidget);
      expect(find.textContaining('Made a mess in'), findsWidgets);
      expect(find.textContaining('barred the doors'), findsNothing);
      await matches('morning');

      final button = find.text('Go and repair');
      await tester.ensureVisible(button);
      await tester.pump();
      await tester.tap(button);
      await settle(tester);
      expect(container.read(routerProvider).state.uri.path, buildLocation);

      container.read(routerProvider).pop();
      await container.repairAll();
      await settle(tester);
      expect(button, findsNothing);
      expect(find.textContaining('good as new'), findsOneWidget);
    });

    testWidgets('a very bad night has a row for each kind and a limit', (
      tester,
    ) async {
      await morning(tester, 40);
      expect(find.byType(PixelRowContent), findsNWidgets(5));
      expect(find.textContaining('barred the doors'), findsOneWidget);
    });

    testWidgets('does not name a limit that was not reached', (tester) async {
      final container = await start(tester, withSlips(3).close(plan.wakeTime));
      // As if the rooms had been too damaged already for any more.
      await container
          .read(databaseProvider)
          .customStatement(
            'UPDATE monster_attacks SET damage = 0 WHERE position = 2',
          );
      container.read(routerProvider).go(morningLocation(nightId));
      await settle(tester);
      expect(find.text('Uninvited guests'), findsOneWidget);
      expect(find.textContaining('barred the doors'), findsNothing);
    });

    testWidgets('a quiet night says so once it is settled', (tester) async {
      final container = await morning(tester, 0);
      expect(find.text('Uninvited guests'), findsNothing);
      now = plan.wakeTime;
      await container
          .read(gameRepositoryProvider)
          .settle(
            nightId,
            now: now,
            catalog: catalog,
            activeEventIds: const {},
          );
      await settle(tester);
      expect(find.textContaining('No monsters last night'), findsOneWidget);
    });

    testWidgets('fits a small phone with large text', (tester) async {
      await morning(tester, 5, textScale: 2);
      expect(tester.takeException(), isNull);
    });
  });
}
