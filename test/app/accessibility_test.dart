import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/app/registry.dart';
import 'package:night_inn/features/decor_packs/pack_providers.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/guests/guest_providers.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/quests/quest_providers.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

import '../features/decor_packs/support.dart';
import '../features/economy/support.dart';
import '../features/quests/support.dart' show readQuestBook;
import '../game/inn/support.dart';
import '../support/app_harness.dart';

/// What to put in an address for each of its variables.
const _samples = {
  ':night': 'n1',
  ':weekday': '1',
  ':package': 'flutter',
  ':guest': 'tuft',
  ':group': 'owls',
  ':friend': 'mina',
  ':area': 'lobby',
};

List<String> _addresses(List<RouteBase> routes, String above) => [
  for (final route in routes.whereType<GoRoute>()) ...[
    '$above/${route.path}',
    ..._addresses(route.routes, '$above/${route.path}'),
  ],
];

/// Every screen of the app, so also those that are added later. What a screen
/// looks like when it is full is up to the tests of its feature, which are
/// watched for the same problems.
void main() {
  late InnSprites sprites;
  setUpAll(() async => sprites = await loadSprites());
  tearDownAll(() => sprites.dispose());

  final addresses = ['/', ..._addresses(featureRoutes, '')];

  Future<void> show(
    WidgetTester tester,
    String address, {
    required Size size,
    required double textScale,
    double pixelRatio = 2,
  }) async {
    final container = await createTestContainer(
      preferences: {'onboarding.done': true},
      // Read from the disk, as nothing loads by itself in a test.
      overrides: [
        innSpritesProvider.overrideWith((_) => sprites),
        guestSheetProvider.overrideWith((_) => sprites.guests),
        guestAssetsProvider.overrideWithValue(DiskAssets()),
        decorationCatalogProvider.overrideWith((_) => readCatalog()),
        decorPacksProvider.overrideWith((_) => readPacks()),
        questBookProvider.overrideWith((_) => readQuestBook()),
        eventCalendarProvider.overrideWith(
          (_) => EventCalendar.parse(
            File('assets/content/events/events.json').readAsStringSync(),
          ),
        ),
      ],
    );
    final location = address
        .split('/')
        .map((part) => part.startsWith(':') ? _samples[part]! : part)
        .join('/');
    await pumpApp(
      tester,
      container,
      location: location,
      size: size,
      textScale: textScale,
      pixelRatio: pixelRatio,
    );
    await settle(tester);
    await tester.pumpDoors();
    expect(tester.takeException(), isNull);
  }

  for (final address in addresses) {
    testWidgets('$address can be read', (tester) async {
      await show(
        tester,
        address,
        size: const Size(360, 780),
        textScale: 1,
        // The check looks at one pixel for each dp. Anything finer would be
        // blended there into colors that are not on the screen.
        pixelRatio: 1,
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });

    for (final (name, size) in [
      ('a small phone', const Size(320, 480)),
      ('a phone on its side', const Size(640, 320)),
    ]) {
      testWidgets('$address fits $name with text at twice the size', (
        tester,
      ) async {
        await show(tester, address, size: size, textScale: 2);
      });
    }
  }
}
