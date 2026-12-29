import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_blocking/ni_blocking.dart' show BlockingPermission;
import 'package:night_inn/app/first_inn.dart';
import 'package:night_inn/app/night_inn_app.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/data/remote/fake_backend.dart';
import 'package:night_inn/data/remote/remote_providers.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/morning/morning.dart';
import 'package:night_inn/features/onboarding/onboarding.dart';
import 'package:night_inn/features/onboarding/onboarding_strings.dart';
import 'package:night_inn/features/permissions/permissions.dart';
import 'package:night_inn/features/privacy/privacy.dart';
import 'package:night_inn/features/recording/recording.dart';
import 'package:night_inn/features/sleep/sleep.dart';
import 'package:night_inn/features/title/title_screen.dart';

import '../../data/telemetry/fake_telemetry_service.dart';
import '../../support/accessibility.dart';
import '../../support/app_harness.dart';
import '../permissions/support.dart';

void main() {
  late FakeTelemetryService<AnalyticsEvent> analytics;
  late PixelSpriteSheet staff;
  setUp(() => analytics = FakeTelemetryService());
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    staff = await PixelSpriteSheet.load('assets/sprites/staff.json');
  });
  tearDownAll(() => staff.dispose());

  Future<ProviderContainer> create({
    Map<String, Object> preferences = const {},
    AppDatabase? database,
    List<ProviderListenable<Object?>> startup = const [],
    List<Override> overrides = const [],
  }) async {
    final container = await createTestContainer(
      now: () => evening,
      preferences: preferences,
      overrides: [
        timeZoneProvider.overrideWithValue(utcZone),
        staffSheetProvider.overrideWith((_) => staff),
        analyticsServiceProvider.overrideWithValue(analytics),
        ...overrides,
      ],
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const SizedBox(key: Key('home')),
          routes: [
            onboardingRoute(const TitleScreen()),
            blockingRoute,
            recordingRoute,
            bedtimesRoute,
            nightRoute,
            privacyRoute,
          ],
        ),
      ],
      database: database,
      startup: [firstInnProvider, onboardingGuideProvider, ...startup],
    );
    container.blocker.granted.clear();
    container.alarm.granted.clear();
    return container;
  }

  /// Starts the app like the phone does, without choosing a screen.
  Future<void> start(
    WidgetTester tester,
    ProviderContainer container, {
    Size size = const Size(360, 780),
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = size * 2;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    watchAccessibility(tester);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const NightInnApp(),
      ),
    );
    await settle(tester);
  }

  Future<void> expectImage(String name) => expectLater(
    find.byType(WidgetsApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  bool isDone(ProviderContainer container) =>
      container.read(onboardingDoneProvider);
  String location(ProviderContainer container) =>
      container.read(routerProvider).state.uri.path;
  Iterable<AnalyticsEvent> finished() => analytics.sent.where(
    (event) => event == const AnalyticsEvent.onboardingFinished(),
  );

  testWidgets('leads a new user to their first night', (tester) async {
    final container = await create();
    await start(tester, container);
    expect(find.text('Welcome, innkeeper'), findsOneWidget);
    await expectImage('welcome');

    await tapText(tester, 'Show me around');
    await expectImage('bedtime');
    await tapText(tester, 'Save');
    expect(await container.read(scheduleRepositoryProvider).load(), isNotNull);

    expect(find.text('What keeps you up?'), findsOneWidget);
    await expectImage('apps');
    await tapText(tester, 'Choose apps');
    final app = (await container.blocker.blockableApps()).first;
    await tapText(tester, app.name);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('1 app chosen'), findsOneWidget);
    await expectImage('apps_chosen');

    // Only now is there a reason to ask.
    expect(find.byType(PermissionQuestion), findsNothing);
    await tapText(tester, 'Next');
    expect(find.text('Usage access'), findsOneWidget);
    await tapText(tester, 'Allow');
    expect(find.text('Show over other apps'), findsOneWidget);
    await tapText(tester, 'Not now');

    expect(find.text('Shall I wake you?'), findsOneWidget);
    await expectImage('alarm');
    // On a real phone, notifications are one permission for all features.
    container.blocker.granted.add(BlockingPermission.notifications);
    await tapText(tester, 'Next');
    await tapText(tester, 'Allow');
    await tapText(tester, 'Allow');

    expect(find.text('Do you talk at night?'), findsOneWidget);
    await expectImage('recording');
    await tapText(tester, 'Next');
    expect(container.read(recordingEnabledProvider), isFalse);

    expect(find.text('Help the builders?'), findsOneWidget);
    expect(container.read(shareUsageProvider), isFalse);
    expect(container.read(shareCrashesProvider), isFalse);
    await expectImage('privacy');
    await tapText(tester, 'Share app usage');
    await tapText(tester, 'Next');

    expect(find.textContaining('At 11:00 PM'), findsOneWidget);
    await expectImage('ready');
    expect(isDone(container), isFalse);
    await tapText(tester, 'To my inn');
    expect(find.byKey(const Key('home')), findsOneWidget);
    expect(isDone(container), isTrue);
    expect(finished(), hasLength(1));
  });

  testWidgets('says that the inn is on the server, if there is one', (
    tester,
  ) async {
    const step = {'onboarding.step': 'privacy'};
    await start(tester, await create(preferences: step));
    expect(find.text(OnboardingStrings.privacyInn), findsNothing);
    await tester.pumpWidget(const SizedBox());

    await start(
      tester,
      await create(
        preferences: step,
        overrides: [backendProvider.overrideWith((_) => FakeBackend())],
        startup: [accountKeeperProvider],
      ),
    );
    expect(find.text(OnboardingStrings.privacyInn), findsOneWidget);
    await tapText(tester, 'Privacy policy');
    expect(find.byType(PrivacyScreen), findsOneWidget);
  });

  testWidgets('needs no yes to anything', (tester) async {
    final container = await create();
    await start(tester, container);
    await tapText(tester, 'Show me around');
    await tapText(tester, 'Save');
    await tapText(tester, 'Not now');
    await tapText(tester, 'Wake me gently');
    await tapText(tester, 'Next');
    expect(find.byType(PermissionQuestion), findsNothing);
    await tapText(tester, 'Next');
    await tapText(tester, 'Next');
    await tapText(tester, 'To my inn');

    expect(isDone(container), isTrue);
    expect(container.blocker.granted, isEmpty);
    expect(container.alarm.granted, isEmpty);
  });

  testWidgets('can be skipped, and does not come back', (tester) async {
    final container = await create(preferences: {'telemetry.usage': true});
    await start(tester, container);
    await tapText(tester, 'Skip the tour');
    expect(find.byKey(const Key('home')), findsOneWidget);
    expect(isDone(container), isTrue);
    expect(finished(), isEmpty);
  });

  testWidgets('stays away once it is done', (tester) async {
    final container = await create(preferences: {'onboarding.done': true});
    await start(tester, container);
    expect(location(container), '/');
  });

  group('with a bedtime', () {
    final schedule = SleepSchedule.everyDay(
      SleepPlan(bedtime: WallTime(23, 0), wakeTime: WallTime(7, 0)),
    );

    /// The database that an earlier start left behind.
    Future<AppDatabase> database({bool openNight = false}) async {
      final before = await createTestContainer(startup: const []);
      await before.read(scheduleRepositoryProvider).save(schedule);
      if (openNight) {
        await before
            .read(nightRepositoryProvider)
            .open(
              Night.open(
                id: 'night',
                plan: schedule.nightOf(LocalDate(2026, 6, 1), utcZone),
                at: evening,
              ),
            );
      }
      final saved = before.read(databaseProvider);
      return saved;
    }

    for (final step in ['', 'welcome']) {
      testWidgets('leaves alone whoever set up the inn without it ($step)', (
        tester,
      ) async {
        final container = await create(
          preferences: {if (step.isNotEmpty) 'onboarding.step': step},
          database: await database(),
        );
        await start(tester, container);
        expect(location(container), '/');
        expect(isDone(container), isTrue);
        expect(finished(), isEmpty);
      });
    }

    testWidgets('goes on after a restart behind the bedtime page', (
      tester,
    ) async {
      final container = await create(
        preferences: {'onboarding.step': 'apps'},
        database: await database(),
      );
      await start(tester, container);
      expect(find.text('What keeps you up?'), findsOneWidget);
      expect(isDone(container), isFalse);
    });

    for (final step in ['', 'apps']) {
      testWidgets('an open night comes first ($step)', (tester) async {
        final container = await create(
          preferences: {if (step.isNotEmpty) 'onboarding.step': step},
          database: await database(openNight: true),
          startup: [nightKeeperProvider],
        );
        await start(tester, container);
        await settle(tester);
        expect(location(container), nightLocation);
      });
    }
  });

  testWidgets('goes on where it was, and back a page at a time', (
    tester,
  ) async {
    final container = await create(preferences: {'onboarding.step': 'alarm'});
    await start(tester, container);
    expect(find.text('Shall I wake you?'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back'));
    await settle(tester);
    expect(find.text('What keeps you up?'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Welcome, innkeeper'), findsOneWidget);

    // Leaving is not the same as skipping.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(location(container), '/');
    expect(isDone(container), isFalse);
  });

  testWidgets('starts over after a step it does not know', (tester) async {
    await start(tester, await create(preferences: {'onboarding.step': 'moat'}));
    expect(find.text('Welcome, innkeeper'), findsOneWidget);
  });

  testWidgets('keeps a bedtime that is already set', (tester) async {
    final container = await create(preferences: {'onboarding.step': 'bedtime'});
    final schedule = SleepSchedule.everyDay(
      SleepPlan(bedtime: WallTime(22, 15), wakeTime: WallTime(6, 0)),
    );
    await container.read(scheduleRepositoryProvider).save(schedule);
    await start(tester, container);
    expect(find.textContaining('10:15 PM'), findsOneWidget);
    await tapText(tester, 'Next');
    expect(await container.read(scheduleRepositoryProvider).load(), schedule);
    expect(find.text('What keeps you up?'), findsOneWidget);
  });

  testWidgets('recording goes through its own consent', (tester) async {
    final container = await create(
      preferences: {'onboarding.step': 'recording'},
    );
    await start(tester, container);
    await tapText(tester, 'See how it works');
    await tapText(tester, 'Listen at night');
    expect(find.text('Listen while you sleep?'), findsOneWidget);
    await tapText(tester, 'Turn on');
    expect(container.read(recordingEnabledProvider), isTrue);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('The inn will listen at night.'), findsOneWidget);
  });

  for (final step in [
    'welcome',
    'bedtime',
    'apps',
    'alarm',
    'recording',
    'privacy',
    'ready',
  ]) {
    testWidgets('$step fits large text on a small phone', (tester) async {
      await start(
        tester,
        await create(preferences: {'onboarding.step': step}),
        size: const Size(320, 480),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
