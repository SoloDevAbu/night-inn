import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_sounds/ni_sounds_fake.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/feedback/feedback.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

import '../../data/telemetry/fake_telemetry_service.dart';
import '../../support/app_harness.dart';

/// The pieces for coins, those in packs and those of festivals.
DecorationCatalog readCatalog() => DecorationCatalog([
  for (final folder in ['items', 'packs', 'events'])
    ...DecorationCatalog.parse(
      File('assets/content/$folder/decorations.json').readAsStringSync(),
    ).items,
]);

/// Only the screens of this feature.
final economyRoutes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const SizedBox(),
    routes: [buildRoute(const [])],
  ),
];

/// The app with only the building screens, for a user with [coins]. No festival
/// is on without a [calendar].
Future<ProviderContainer> startEconomy(
  InnSprites sprites, {
  int coins = 0,
  Inn Function(Inn inn)? inn,
  FakeTelemetryService<AnalyticsEvent>? analytics,
  EventCalendar? calendar,
}) async {
  final container = await createTestContainer(
    routes: economyRoutes,
    preferences: {'telemetry.usage': analytics != null},
    overrides: [
      if (analytics != null)
        analyticsServiceProvider.overrideWithValue(analytics),
      innSpritesProvider.overrideWith((_) => sprites),
      decorationCatalogProvider.overrideWith((_) => readCatalog()),
      eventCalendarProvider.overrideWith((_) => calendar ?? EventCalendar([])),
    ],
  );
  if (coins > 0) {
    await container
        .read(walletRepositoryProvider)
        .pay(
          CoinEntry(
            id: 'night-1',
            amount: coins,
            reason: CoinReason.night,
            at: DateTime.utc(2026, 12, 27, 2),
          ),
        );
  }
  final inns = container.read(innRepositoryProvider);
  await inns.create(Inn.fresh(id: 'inn', name: 'Night Inn', seed: 7));
  if (inn != null) await inns.change(inn);
  return container;
}

/// What the user heard, apart from their own taps.
List<String> heardIn(ProviderContainer container) => [
  for (final sound
      in (container.read(effectPlayerProvider) as FakeEffectPlayer).played)
    if (sound != GameCue.tap.asset) sound,
];

/// Lets the database answer.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}
