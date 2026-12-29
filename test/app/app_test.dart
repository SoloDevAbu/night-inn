import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/app/registry.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/settings/settings.dart';
import 'package:night_inn/features/title/title_screen.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('home shows the inn above its menu', (tester) async {
    final container = await createTestContainer(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const HomeScreen(
            scene: TitleScreen(),
            actions: [settingsHomeAction],
          ),
        ),
      ],
    );
    await pumpApp(tester, container);
    await expectLater(
      find.byType(HomeScreen),
      matchesGoldenFile('goldens/home.png'),
    );
  });

  testWidgets('home leads to the settings and back', (tester) async {
    await pumpApp(tester, await createTestContainer());
    await tester.ensureVisible(find.text('Settings'));
    await tester.tap(find.text('Settings'));
    await tester.pumpDoors();
    expect(find.text('Your inn'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpDoors();
    expect(find.text('Your inn'), findsNothing);
  });

  testWidgets('every home button opens a screen', (tester) async {
    final container = await createTestContainer();
    await pumpApp(tester, container);
    final router = container.read(routerProvider);
    for (final action in homeActions) {
      expect(
        router.configuration.findMatch(Uri.parse(action.location)).isError,
        isFalse,
        reason: action.location,
      );
    }
  });

  testWidgets('an unknown address leads home', (tester) async {
    final container = await createTestContainer();
    await pumpApp(tester, container, location: '/no/such/screen');
    await tester.pump();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(container.read(routerProvider).state.uri.path, '/');
  });

  testWidgets('the system back button returns home', (tester) async {
    await pumpApp(tester, await createTestContainer(), location: '/settings');
    await tester.binding.handlePopRoute();
    await tester.pumpDoors();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Your inn'), findsNothing);
  });

  testWidgets('less motion stops animations at once, and never adds any', (
    tester,
  ) async {
    bool isStill() =>
        MediaQuery.disableAnimationsOf(tester.element(find.byType(HomeScreen)));
    final container = await createTestContainer();
    await pumpApp(tester, container);
    expect(isStill(), isFalse);

    await container.read(lessMotionProvider.notifier).set(true);
    await tester.pump();
    expect(isStill(), isTrue);

    await container.read(lessMotionProvider.notifier).set(false);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pump();
    expect(isStill(), isTrue);
  });

  testWidgets('a full menu with large text still leaves half to the inn', (
    tester,
  ) async {
    final container = await createTestContainer(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => HomeScreen(
            scene: const SizedBox.expand(key: Key('scene')),
            actions: [
              for (var i = 1; i <= 12; i++)
                HomeAction(
                  label: 'Screen $i',
                  icon: PixelGlyph.gear,
                  location: '/',
                ),
            ],
          ),
        ),
      ],
    );
    await pumpApp(tester, container, size: const Size(320, 480), textScale: 2);

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byKey(const Key('scene'))).height, 240);
  });
}
