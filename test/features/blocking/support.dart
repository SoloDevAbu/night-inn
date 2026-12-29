import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:ni_blocking/ni_blocking_fake.dart';
import 'package:night_inn/app/start.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

import '../../data/telemetry/fake_telemetry_service.dart';
import '../../domain/support.dart';
import '../../support/app_harness.dart';

const reels = 'com.example.reels';
const chirps = 'com.example.chirps';

/// Half past ten in the evening, where this test lives.
final bedtime = DateTime.utc(2026, 12, 28, 17);
final wakeTime = DateTime.utc(2026, 12, 29, 1, 30);
const _offset = Duration(hours: 5, minutes: 30);

PlannedNight plan([int days = 0]) => PlannedNight(
  date: LocalDate(2026, 12, 28).addDays(days),
  bedtime: bedtime.add(Duration(days: days)),
  wakeTime: wakeTime.add(Duration(days: days)),
  bedtimeOffset: _offset,
  wakeOffset: _offset,
);

/// The app with only the screens of this feature.
Future<ProviderContainer> createBlockingContainer({
  DateTime Function()? now,
  List<String> chosen = const [reels],
  FakeTelemetryService<AnalyticsEvent>? analytics,
}) => createTestContainer(
  now: now ?? () => bedtime,
  preferences: {
    if (chosen.isNotEmpty) 'blocking.apps': chosen,
    if (analytics != null) 'telemetry.usage': true,
  },
  overrides: [
    timeZoneProvider.overrideWithValue(const TestZone(5.5)),
    if (analytics != null)
      analyticsServiceProvider.overrideWithValue(analytics),
  ],
  routes: _routes,
  startup: [nightBlockingProvider],
);

final _routes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const SizedBox(),
    routes: [blockingRoute],
  ),
];

/// Like [createBlockingContainer], but on a phone where things go wrong. The
/// shared harness always brings a phone that works.
Future<ProviderContainer> createFailingContainer({
  required BrokenAppBlocker phone,
  InMemorySharedPreferencesAsync? storage,
}) async {
  SharedPreferencesAsyncPlatform.instance =
      storage ??
      InMemorySharedPreferencesAsync.withData({
        'blocking.apps': [reels],
      });
  final db = AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  addTearDown(db.close);
  final container = createAppContainer(
    [
      settingsStoreProvider.overrideWithValue(await SettingsStore.open()),
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(phone.now),
      timeZoneProvider.overrideWithValue(const TestZone(5.5)),
      appBlockerProvider.overrideWithValue(phone),
    ],
    createRouter: () => GoRouter(routes: _routes),
    startup: [nightBlockingProvider],
  );
  addTearDown(container.dispose);
  return container;
}

/// Collects reported errors, which would fail the test otherwise.
List<Object> collectErrors() {
  final errors = <Object>[];
  final report = FlutterError.onError;
  FlutterError.onError = (details) => errors.add(details.exception);
  addTearDown(() => FlutterError.onError = report);
  return errors;
}

/// Storage that is full.
base class FullStorage extends InMemorySharedPreferencesAsync {
  new() : super.empty();

  @override
  Future<bool> setStringList(
    String key,
    List<String> value,
    SharedPreferencesOptions options,
  ) => throw PlatformException(code: 'full');
}

extension BlockingContainer on ProviderContainer {
  FakeAppBlocker get phone => read(appBlockerProvider) as FakeAppBlocker;

  Future<Night> openInn({String id = 'night-1', int days = 0}) => read(
    nightRepositoryProvider,
  ).open(Night.open(id: id, plan: plan(days), at: read(clockProvider)()));

  Future<void> closeInn([String id = 'night-1']) =>
      read(nightRepositoryProvider)
          .change(id, (night) => night.close(read(clockProvider)()));

  Future<Night> savedNight([String id = 'night-1']) async =>
      (await read(nightRepositoryProvider).load(id))!.night;
}

/// A phone on which single calls fail.
class BrokenAppBlocker extends FakeAppBlocker {
  new({required super.now});

  /// Such as `events`.
  final Set<String> broken = {};

  /// Runs in the middle of a start, before the plan is there.
  Future<void> Function()? whileStarting;

  void _check(String call) {
    if (broken.contains(call)) throw Exception('$call is broken');
  }

  @override
  Future<BlockingPlan?> activePlan() async {
    _check('activePlan');
    return await super.activePlan();
  }

  @override
  Future<List<BlockableApp>> blockableApps() async {
    _check('blockableApps');
    return await super.blockableApps();
  }

  @override
  Future<BlockingStart> start(BlockingPlan plan) async {
    await whileStarting?.call();
    return await super.start(plan);
  }

  @override
  Future<void> stop() async {
    _check('stop');
    await super.stop();
  }

  @override
  Future<void> emergencyUnlock() async {
    _check('emergencyUnlock');
    await super.emergencyUnlock();
  }

  @override
  Future<List<AppUse>> timeInApps(
    Set<String> appIds, {
    required DateTime from,
    required DateTime to,
  }) async {
    _check('timeInApps');
    return await super.timeInApps(appIds, from: from, to: to);
  }

  @override
  Future<List<BlockingEvent>> events(String nightId) async {
    _check('events');
    return await super.events(nightId);
  }
}
