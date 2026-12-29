import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/app/registry.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/feedback/feedback.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/settings/settings.dart';
import 'package:night_inn/features/settings/settings_screen.dart';
import 'package:night_inn/game/effects/door_reveal.dart';

import '../../support/app_harness.dart';

List<String> _paths(List<RouteBase> routes, [String parent = '']) => [
  for (final route in routes.cast<GoRoute>()) ...[
    '$parent/${route.path}',
    ..._paths(route.routes, '$parent/${route.path}'),
  ],
];

void main() {
  final routes = [
    GoRoute(
      path: '/',
      builder: (_, _) => const ColoredBox(color: NightPalette.goodShade),
      routes: withDoors([
        settingsRoute([lessMotionItem]),
      ]),
    ),
  ];

  test('every screen of the app keeps its address', () {
    final doors = withDoors(featureRoutes);
    expect(_paths(doors), _paths(featureRoutes));
    for (final (index, route) in doors.cast<GoRoute>().indexed) {
      final before = featureRoutes[index] as GoRoute;
      expect(route.redirect, before.redirect);
      expect(route.onExit, before.onExit);
      expect(route.name, before.name);
      expect(route.redirectOnly, before.redirectOnly);
    }
  });

  testWidgets('a screen opens like two doors, and closes again', (
    tester,
  ) async {
    final container = await createTestContainer(routes: routes, startup: []);
    await pumpApp(tester, container);
    container.read(routerProvider).go('/settings');
    await tester.pump();
    await tester.pump();
    await tester.pump(DoorReveal.duration ~/ 4);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/doors.png'),
    );
    await tester.pump(DoorReveal.duration);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpDoors();
    expect(find.byType(SettingsScreen), findsNothing);
  });

  testWidgets('with less motion a screen is there at once', (tester) async {
    final container = await createTestContainer(
      routes: routes,
      startup: [],
      preferences: {'display.less_motion': true},
    );
    await pumpApp(tester, container);
    container.read(routerProvider).go('/settings');
    await tester.pump();
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(
      tester.widget<DoorReveal>(find.byType(DoorReveal)).animation.value,
      1,
    );
  });

  group('a screen that is open closes at once', () {
    Future<void> expectClosesAtOnce(WidgetTester tester) async {
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump();
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.byType(SettingsScreen), findsNothing);
    }

    Future<void> openSettings(WidgetTester tester) async {
      final container = await createTestContainer(routes: routes, startup: []);
      await pumpApp(tester, container);
      container.read(routerProvider).go('/settings');
      await tester.pumpDoors();
    }

    testWidgets('after less motion was turned on in it', (tester) async {
      await openSettings(tester);
      await tester.tap(find.text('Less motion'));
      await tester.pumpAndSettle();
      await expectClosesAtOnce(tester);
    });

    testWidgets("after the phone's own setting changed", (tester) async {
      await openSettings(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pumpAndSettle();
      await expectClosesAtOnce(tester);
    });
  });
}
