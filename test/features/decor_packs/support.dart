import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/decor_packs/decor_pack.dart';
import 'package:night_inn/features/decor_packs/decor_packs.dart';
import 'package:night_inn/features/decor_packs/pack_providers.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/paywall/fake_store.dart';
import 'package:night_inn/features/paywall/paywall.dart';
import 'package:night_inn/features/settings/settings.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

import '../../support/app_harness.dart';
import '../economy/support.dart';

List<DecorPack> readPacks() => DecorPack.parseAll(
  File('assets/content/packs/packs.json').readAsStringSync(),
  readCatalog(),
);

/// Only the screens that lead to the packs or follow them.
final _routes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const SizedBox(),
    routes: [
      settingsRoute([packsItem]),
      buildRoute([packsShopPart]),
      packsRoute,
    ],
  ),
];

final now = DateTime.utc(2026, 12, 28, 16);

/// The app with a shop for packs. Without a [store] nothing is for sale.
Future<ProviderContainer> startPacks(
  FakeStore? store, {
  InnSprites? sprites,
  bool wasUsed = false,
  List<Override> overrides = const [],
}) async {
  final container = await createTestContainer(
    now: () => now,
    preferences: {'store.used': wasUsed},
    routes: _routes,
    startup: [storeKeeperProvider, packKeeperProvider],
    overrides: [
      plusStoreProvider.overrideWithValue(store),
      decorationCatalogProvider.overrideWith((_) => readCatalog()),
      decorPacksProvider.overrideWith((_) => readPacks()),
      if (sprites != null) innSpritesProvider.overrideWith((_) => sprites),
      ...overrides,
    ],
  );
  await container
      .read(innRepositoryProvider)
      .create(Inn.fresh(id: 'inn', name: 'Night Inn', seed: 7));
  return container;
}
