import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_health/ni_health.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/health/health.dart';
import 'package:night_inn/features/health/health_settings.dart';
import 'package:night_inn/features/health/health_strings.dart';
import 'package:night_inn/features/settings/settings.dart';

import '../../support/app_harness.dart';
import 'support.dart';

final _routes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const SizedBox(),
    routes: [
      healthRoute,
      settingsRoute([healthItem]),
    ],
  ),
];

void main() {
  Future<ProviderContainer> create({
    Map<String, Object> preferences = const {},
  }) => createTestContainer(
    now: () => noon,
    routes: _routes,
    preferences: preferences,
    startup: [healthConsentProvider, nightSavingProvider],
  );

  Future<void> open(
    WidgetTester tester,
    ProviderContainer container, {
    String location = '/health',
    Size size = const Size(360, 780),
    double textScale = 1,
  }) async {
    await pumpApp(
      tester,
      container,
      location: location,
      size: size,
      textScale: textScale,
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> comeBack(WidgetTester tester) async {
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  bool isOn(WidgetTester tester, String title) => tester
      .widget<PixelSwitchRow>(find.widgetWithText(PixelSwitchRow, title))
      .value;

  HealthSleepSession sleep(int daysAgo, Duration length) {
    final end = DateTime.utc(
      2026,
      6,
      2,
      1,
      30,
    ).subtract(Duration(days: daysAgo));
    return HealthSleepSession(
      id: 'watch-$daysAgo',
      start: end.subtract(length),
      end: end,
      endOffset: const Duration(hours: -4),
      fromNightInn: false,
    );
  }

  testWidgets('opens from the settings with everything off', (tester) async {
    final container = await create();
    await open(tester, container, location: '/settings');
    await tap(tester, HealthStrings.title);

    expect(isOn(tester, HealthStrings.saveNights), isFalse);
    expect(isOn(tester, HealthStrings.showOthers), isFalse);
    expect(find.text(HealthStrings.delete), findsNothing);
    expect(healthOf(container).granted, isEmpty);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/health_off.png'),
    );
  });

  testWidgets('each switch asks for its own permission only', (tester) async {
    final container = await create();
    healthOf(container).sessions.addAll([
      sleep(1, const Duration(hours: 7, minutes: 5)),
      sleep(3, const Duration(minutes: 40)),
      sleep(9, const Duration(hours: 8)),
    ]);
    await open(tester, container);

    await tap(tester, HealthStrings.saveNights);
    expect(healthOf(container).granted, {HealthPermission.writeSleep});
    expect(isOn(tester, HealthStrings.saveNights), isTrue);
    expect(container.read(saveNightsProvider), isTrue);
    expect(find.text(HealthStrings.othersTitle), findsNothing);

    await tap(tester, HealthStrings.showOthers);
    expect(healthOf(container).granted, {...HealthPermission.values});
    // In the local time of the night: 21:30 on the day before.
    expect(find.text('Sun 31 May: 7 h 5 min'), findsOneWidget);
    expect(find.text('Fri 29 May: 40 min'), findsOneWidget);
    expect(find.textContaining('23 May'), findsNothing);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/health_on.png'),
    );

    await tap(tester, HealthStrings.showOthers);
    expect(container.read(showOtherSleepProvider), isFalse);
    expect(find.text(HealthStrings.othersTitle), findsNothing);
  });

  testWidgets('a refusal leaves the switch off and shows another way', (
    tester,
  ) async {
    final container = await create();
    final health = healthOf(container)..grantsWhenAsked = {};
    await open(tester, container);
    await tap(tester, HealthStrings.saveNights);

    expect(container.read(saveNightsProvider), isFalse);
    expect(find.text(HealthStrings.refused), findsOneWidget);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/health_refused.png'),
    );
    await tap(tester, HealthStrings.openSettings);
    expect(health.settingsOpened, 1);
    expect(isOn(tester, HealthStrings.saveNights), isFalse);
  });

  testWidgets('notices a permission that was taken back', (tester) async {
    final container = await create(preferences: {'health.save_nights': true});
    final health = healthOf(container)..granted.addAll(HealthPermission.values);
    await open(tester, container);
    expect(isOn(tester, HealthStrings.saveNights), isTrue);

    health.granted.clear();
    await comeBack(tester);
    expect(isOn(tester, HealthStrings.saveNights), isFalse);
    expect(container.read(saveNightsProvider), isFalse);

    health.granted.addAll(HealthPermission.values);
    await comeBack(tester);
    expect(isOn(tester, HealthStrings.saveNights), isFalse);
  });

  testWidgets('says when Health Connect does not answer', (tester) async {
    final container = await create(preferences: {'health.save_nights': true});
    final health = healthOf(container)
      ..granted.add(HealthPermission.writeSleep)
      ..problem = HealthProblem.failed;
    await open(tester, container);
    expect(find.text(HealthStrings.statusFailed), findsOneWidget);
    expect(find.byType(PixelSwitchRow), findsNothing);

    health.problem = null;
    await tap(tester, HealthStrings.tryAgain);
    expect(isOn(tester, HealthStrings.saveNights), isTrue);

    // Also when it fails between looking and asking.
    health.problem = HealthProblem.failed;
    await tester.tap(find.text(HealthStrings.showOthers));
    await tester.pump();
    await tester.pump();
    expect(find.text(HealthStrings.refused), findsNothing);
    expect(container.read(showOtherSleepProvider), isFalse);
    expect(find.text(HealthStrings.statusFailed), findsWidgets);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('leads to the store, and goes on after installing', (
    tester,
  ) async {
    final container = await create();
    final health = healthOf(container)
      ..available = HealthAvailability.needsInstall;
    await open(tester, container);
    expect(find.text(HealthStrings.needsInstall), findsOneWidget);
    expect(find.byType(PixelSwitchRow), findsNothing);
    await tap(tester, HealthStrings.install);

    health.available = HealthAvailability.available;
    await comeBack(tester);
    expect(find.byType(PixelSwitchRow), findsNWidgets(2));
  });

  testWidgets('says when the phone cannot use it', (tester) async {
    final container = await create();
    healthOf(container).available = HealthAvailability.unsupported;
    await open(tester, container);

    expect(find.text(HealthStrings.unsupported), findsOneWidget);
    expect(find.byType(PixelSwitchRow), findsNothing);
    expect(find.text(HealthStrings.install), findsNothing);
  });

  testWidgets('says when reading fails, and tries again', (tester) async {
    final container = await create(
      preferences: {'health.show_other_sleep': true},
    );
    final health = healthOf(container)
      ..granted.add(HealthPermission.readSleep)
      ..readProblem = HealthProblem.failed;
    await open(tester, container);
    expect(find.text(HealthStrings.othersFailed), findsOneWidget);

    health.readProblem = null;
    await tap(tester, HealthStrings.tryAgain);
    expect(find.text(HealthStrings.othersNone), findsOneWidget);
  });

  testWidgets('deletes the saved nights only after asking', (tester) async {
    final container = await create();
    final other = sleep(1, const Duration(hours: 7));
    final health = healthOf(container)
      ..granted.addAll(HealthPermission.values)
      ..sessions.add(other);
    await health.writeSleep(sleep(2, const Duration(hours: 8)));
    await open(tester, container);

    await tap(tester, HealthStrings.delete);
    await tap(tester, 'Cancel');
    expect(health.sessions, hasLength(2));

    await tap(tester, HealthStrings.delete);
    health.problem = HealthProblem.failed;
    await tester.tap(find.text(HealthStrings.deleteConfirm));
    await tester.pump();
    await tester.pump();
    expect(find.text(HealthStrings.deleteFailed), findsOneWidget);
    expect(health.sessions, hasLength(2));

    health.problem = null;
    await tap(tester, HealthStrings.delete);
    await tester.tap(find.text(HealthStrings.deleteConfirm));
    await tester.pump();
    await tester.pump();
    expect(find.text(HealthStrings.deleted), findsOneWidget);
    expect(health.sessions, [other]);
    // Lets the message go away.
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('explains what happens to the data', (tester) async {
    await open(tester, await create());
    await tap(tester, HealthStrings.privacy);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/health_privacy.png'),
    );
  });

  testWidgets('fits a small phone with text at twice the size', (tester) async {
    final container = await create(
      preferences: {'health.show_other_sleep': true},
    );
    healthOf(container)
      ..granted.addAll(HealthPermission.values)
      ..sessions.add(sleep(1, const Duration(hours: 7)));
    for (final location in ['/health', '/health/privacy']) {
      await open(
        tester,
        container,
        location: location,
        size: const Size(320, 480),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    }
  });
}
