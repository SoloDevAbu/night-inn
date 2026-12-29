import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/features/arrivals/arrivals.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/guests/guests.dart';

import '../../data/telemetry/fake_telemetry_service.dart';
import '../../domain/support.dart';
import '../../support/app_harness.dart';
import '../events/support.dart';
import '../guests/support.dart';

/// Wake time of the usual night, [days] after 1 June 2026.
DateTime morningOf([int days = 0]) => plannedNight(days).wakeTime;

/// The app with an inn and [nights] saved, but with nothing started yet.
/// Reading [nightSettlerProvider] starts it.
Future<ProviderContainer> arrivalsContainer({
  required DateTime Function() now,
  List<Night> nights = const [],
  AppDatabase? database,
  List<RouteBase>? routes,
  FakeTelemetryService<AnalyticsEvent>? analytics,
  Map<String, Object> preferences = const {},
  GuestCatalog Function()? catalog,
  EventCalendar Function()? calendar,
  List<Override> overrides = const [],
}) async {
  final container = await createTestContainer(
    now: now,
    database: database,
    routes: routes ?? [],
    startup: const [],
    preferences: {'telemetry.usage': analytics != null, ...preferences},
    overrides: [
      timeZoneProvider.overrideWithValue(utcZone),
      guestCatalogProvider.overrideWith((_) => catalog?.call() ?? testCatalog),
      eventCalendarProvider.overrideWith(
        (_) => calendar?.call() ?? testCalendar,
      ),
      if (analytics != null)
        analyticsServiceProvider.overrideWithValue(analytics),
      ...overrides,
    ],
  );
  await container.read(innRepositoryProvider).create(newInn());
  for (final night in nights) {
    await container.read(nightRepositoryProvider).open(night);
  }
  return container;
}

typedef Game = ({Inn inn, Wallet wallet, GuestBook book, int payments});

extension ArrivalsContainer on ProviderContainer {
  /// Starts paying out nights, like the app does.
  NightSettler startSettler() {
    listen(nightBlockingProvider, (_, _) {});
    listen(nightSettlerProvider, (_, _) {});
    return read(nightSettlerProvider.notifier);
  }

  Future<NightResult?> result(Night night) async =>
      (await read(nightRepositoryProvider).load(night.id))?.result;

  Future<Game> game() async => (
    inn: (await read(innRepositoryProvider).load())!,
    wallet: await read(walletRepositoryProvider).load(),
    book: await read(guestBookRepositoryProvider).load(),
    payments: (await read(walletRepositoryProvider).loadHistory()).length,
  );
}

/// Waits for what the app does by itself.
Future<void> catchUp(NightSettler settler) async {
  await pumpEventQueue();
  await settler.settle();
}
