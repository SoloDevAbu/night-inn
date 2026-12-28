import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/design.dart';

void main() {
  late int Function() frame;

  setUp(() => frame = () => fail('nothing was built'));

  Widget frames({int count = 3, bool onScreen = true}) => TickerMode(
    enabled: onScreen,
    child: PixelFrames(
      count: count,
      frameTime: const Duration(milliseconds: 100),
      builder: (context, listenable) {
        frame = () => listenable.value;
        return const SizedBox();
      },
    ),
  );

  Future<void> wait(WidgetTester tester, int milliseconds) =>
      tester.pump(Duration(milliseconds: milliseconds));

  testWidgets('counts and starts over', (tester) async {
    await tester.pumpWidget(frames());
    expect(frame(), 0);
    await wait(tester, 200);
    expect(frame(), 2);
    await wait(tester, 100);
    expect(frame(), 0);
  });

  testWidgets('pauses while a page covers it', (tester) async {
    await tester.pumpWidget(frames());
    await wait(tester, 100);
    await tester.pumpWidget(frames(onScreen: false));
    await wait(tester, 1000);
    expect(frame(), 1);
    await tester.pumpWidget(frames());
    await wait(tester, 100);
    expect(frame(), 2);
  });

  testWidgets('starts over when the frames change', (tester) async {
    await tester.pumpWidget(frames());
    await wait(tester, 200);
    await tester.pumpWidget(frames(count: 2));
    expect(frame(), 0);
    await wait(tester, 100);
    expect(frame(), 1);
  });

  testWidgets('does not run when created while the app is hidden', (
    tester,
  ) async {
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    addTearDown(
      () => tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );
    // Flutter draws one frame at startup even if the app starts hidden.
    tester.binding
      ..attachRootWidget(tester.binding.wrapWithDefaultView(frames()))
      ..scheduleForcedFrame();
    await tester.pump();
    expect(find.byType(PixelFrames), findsOneWidget);
    await wait(tester, 1000);
    expect(frame(), 0);
  });
}
