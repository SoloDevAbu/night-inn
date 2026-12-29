import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/data/remote/fake_backend.dart';
import 'package:night_inn/data/remote/remote_providers.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/paywall/fake_store.dart';
import 'package:night_inn/features/paywall/paywall.dart';
import 'package:night_inn/features/paywall/plus_providers.dart';
import 'package:night_inn/features/paywall/plus_store.dart';
import 'package:night_inn/features/settings/settings.dart';

import '../../data/telemetry/fake_telemetry_service.dart';
import '../../domain/support.dart';
import '../../support/app_harness.dart';

/// A Monday evening, where this test lives.
final monday = DateTime.utc(2026, 12, 28, 16);

/// Only the screens of this feature, so that no other one changes these tests.
final _routes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const SizedBox(),
    routes: [
      settingsRoute([paywallItem]),
      paywallRoute([coinPursePerk]),
    ],
  ),
];

/// The app with a shop, on a phone whose time a test can move.
final class Phone {
  DateTime time = monday;
  late final store = FakeStore(now: () => time);
  final backend = FakeBackend();
  final analytics = FakeTelemetryService<AnalyticsEvent>();
  final links = <Uri>[];
  bool canOpenLinks = true;
  AppDatabase? _database;

  /// Starts the app, or starts it again with what it had saved.
  Future<ProviderContainer> start({
    bool hasStore = true,
    bool hasServer = false,
    bool wasUsed = false,
    String lastUser = '',
  }) async {
    final container = await createTestContainer(
      now: () => time,
      database: _database,
      preferences: {
        'telemetry.usage': true,
        'store.used': wasUsed,
        'store.user': lastUser,
      },
      routes: _routes,
      startup: [
        if (hasServer) accountKeeperProvider,
        storeKeeperProvider,
        coinPurseProvider,
      ],
      overrides: [
        timeZoneProvider.overrideWithValue(const TestZone(5.5)),
        analyticsServiceProvider.overrideWithValue(analytics),
        plusStoreProvider.overrideWithValue(hasStore ? store : null),
        openLinkProvider.overrideWithValue((address) async {
          links.add(address);
          return canOpenLinks;
        }),
        if (hasServer) backendProvider.overrideWith((_) => backend),
      ],
    );
    if (_database == null) {
      _database = container.read(databaseProvider);
      await container
          .read(innRepositoryProvider)
          .create(Inn.fresh(id: 'inn-1', name: 'Night Inn', seed: 1));
    }
    return container;
  }

  Subscription plan(PlanKind kind, {required int days}) => Subscription(
    kind: kind,
    expiresAt: time.add(Duration(days: days)),
  );
}

/// Waits until the store and the database have answered.
Future<void> settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

const PlanOffer yearlyWithoutTrial = PlanOffer(
  period: PlanPeriod.yearly,
  price: '₹1,999.00',
);
