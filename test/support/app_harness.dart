import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_alarm/ni_alarm_fake.dart';
import 'package:ni_blocking/ni_blocking_fake.dart';
import 'package:ni_health/ni_health_fake.dart';
import 'package:ni_media/ni_media_fake.dart';
import 'package:ni_night/ni_night_fake.dart';
import 'package:ni_sounds/ni_sounds_fake.dart';
import 'package:ni_speech/ni_speech_fake.dart';
import 'package:ni_widget/ni_widget_fake.dart';
import 'package:night_inn/app/night_inn_app.dart';
import 'package:night_inn/app/router.dart';
import 'package:night_inn/app/start.dart';
import 'package:night_inn/data/app_folders.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/home_widget/home_widget_keeper.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/game/effects/door_reveal.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'accessibility.dart';

/// The state of the whole app, with an empty database in memory and a fake for
/// every plugin. Reach a fake through its provider:
///
/// ```dart
/// final blocker = container.read(appBlockerProvider) as FakeAppBlocker;
/// ```
///
/// Time stands still unless [now] moves it. Put anything else that a feature
/// adds in [overrides].
///
/// Pass [routes] to show only the screens under test. Take images that way, or
/// they change whenever another feature adds something to the app.
///
/// Pass the [database] of an earlier container to restart the app, and real
/// [folders] if files matter. Ids count up from `id-1`, unless [newId] makes
/// others.
Future<ProviderContainer> createTestContainer({
  DateTime Function()? now,
  Map<String, Object> preferences = const {},
  List<Override> overrides = const [],
  List<RouteBase>? routes,
  List<ProviderListenable<Object?>>? startup,
  AppDatabase? database,
  AppFolders? folders,
  // Waiting would leave a timer behind.
  WidgetPace widgetPace = (start: Duration.zero, picture: Duration.zero),
  String Function()? newId,
}) async {
  final clock = now ?? () => DateTime.utc(2026, 12, 28, 16);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({...preferences});
  PackageInfo.setMockInitialValues(
    appName: 'Night Inn',
    packageName: 'com.solodevabu.nightinn',
    version: '0.1.0',
    buildNumber: '1',
    buildSignature: '',
  );
  final settings = await SettingsStore.open();
  // Without this, Drift leaves a timer behind that fails widget tests.
  final db =
      database ??
      AppDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
  addTearDown(db.close);

  var ids = 0;
  final container = createAppContainer(
    [
      appFoldersProvider.overrideWithValue(
        folders ?? AppFolders(Directory('/no/such/folder')),
      ),
      settingsStoreProvider.overrideWithValue(settings),
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(clock),
      newIdProvider.overrideWithValue(newId ?? () => 'id-${++ids}'),
      newSeedProvider.overrideWithValue(() => 7),
      ambientPlayerProvider.overrideWithValue(FakeAmbientPlayer(now: clock)),
      appBlockerProvider.overrideWithValue(FakeAppBlocker(now: clock)),
      effectPlayerProvider.overrideWithValue(FakeEffectPlayer()),
      gentleAlarmProvider.overrideWithValue(FakeGentleAlarm(now: clock)),
      innWidgetProvider.overrideWithValue(FakeInnWidget(now: clock)),
      nightRecorderProvider.overrideWithValue(FakeNightRecorder(now: clock)),
      revealExporterProvider.overrideWithValue(FakeRevealExporter()),
      sleepHealthProvider.overrideWithValue(FakeSleepHealth()),
      speechToTextProvider.overrideWithValue(FakeSpeechToText()),
      widgetPaceProvider.overrideWithValue(widgetPace),
      ...overrides,
    ],
    createRouter: routes == null
        ? createAppRouter
        : () => GoRouter(routes: routes),
    startup: startup,
  );
  addTearDown(container.dispose);
  return container;
}

/// Shows the app at [location], such as `/settings`, with home below it.
Future<void> pumpApp(
  WidgetTester tester,
  ProviderContainer container, {
  String location = '/',
  Size size = const Size(360, 780),
  double pixelRatio = 2,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = pixelRatio;
  tester.view.physicalSize = size * pixelRatio;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  watchAccessibility(tester);
  container.read(routerProvider).go(location);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const NightInnApp()),
  );
  // Not without a duration: what changed before the app was shown waits in a
  // timer, and until that has run Riverpod updates nothing else.
  await tester.pump(Duration.zero);
  // Lets the first queries answer. The home screen always moves, so waiting
  // until nothing changes would never end.
  await tester.pump();
}

extension PumpDoors on WidgetTester {
  /// Waits until a screen of the whole app has opened or closed. Screens under
  /// test that are passed as routes are there at once.
  Future<void> pumpDoors() async {
    await pump();
    await pump();
    await pump(DoorReveal.duration);
    await pump(DoorReveal.duration);
    await pump();
  }
}
