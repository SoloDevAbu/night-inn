import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/night_palette.dart';
import 'package:night_inn/features/title/title_scene_painter.dart';
import 'package:night_inn/features/title/title_screen.dart';

final _app = WidgetsApp(
  color: NightPalette.skyTop,
  debugShowCheckedModeBanner: false,
  builder: (_, _) => const TitleScreen(),
);

void main() {
  int currentFrame(WidgetTester tester) {
    final paint = tester.widget<CustomPaint>(
      find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is TitleScenePainter,
      ),
    );
    return (paint.painter! as TitleScenePainter).frame.value;
  }

  void useSize(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('draws the inn', (tester) async {
    useSize(tester, const Size(360, 780));
    await tester.pumpWidget(_app);

    await expectLater(
      find.byType(TitleScreen),
      matchesGoldenFile('goldens/title_screen.png'),
    );
  });

  testWidgets('describes the scene to screen readers', (tester) async {
    await tester.pumpWidget(_app);

    expect(find.bySemanticsLabel(RegExp('^Night Inn')), findsOneWidget);
  });

  testWidgets('animates while visible and pauses while hidden', (tester) async {
    await tester.pumpWidget(_app);
    await tester.pump(const Duration(milliseconds: 600));
    expect(currentFrame(tester), 1);

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump(const Duration(seconds: 5));
    expect(currentFrame(tester), 1);

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 600));
    expect(currentFrame(tester), 2);
  });

  testWidgets('stays still when the user asks for less motion', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(_app);
    await tester.pump(const Duration(seconds: 5));

    expect(currentFrame(tester), 0);
  });

  for (final size in const [Size(240, 320), Size(1280, 800), Size(40, 40)]) {
    testWidgets('paints at $size without errors', (tester) async {
      useSize(tester, size);
      await tester.pumpWidget(_app);

      expect(tester.takeException(), isNull);
    });
  }
}
