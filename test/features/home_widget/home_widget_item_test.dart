import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_widget/ni_widget_fake.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/home_widget/home_widget.dart';
import 'package:night_inn/features/home_widget/home_widget_strings.dart';
import 'package:night_inn/features/native/native.dart';

import '../../support/app_harness.dart';

void main() {
  late FakeInnWidget phone;

  Future<void> show(WidgetTester tester) async {
    final container = await createTestContainer(
      startup: const [],
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => PixelScreen(
            title: 'Settings',
            child: homeWidgetItem.builder(context),
          ),
        ),
      ],
    );
    phone = container.read(innWidgetProvider) as FakeInnWidget;
    await pumpApp(tester, container);
  }

  testWidgets('offers the widget', (tester) async {
    await show(tester);
    await tester.tap(find.text(HomeWidgetStrings.title));
    await tester.pump();
    expect(phone.isPlaced, isTrue);
    expect(find.text(HomeWidgetStrings.byHand), findsNothing);
  });

  testWidgets('explains the way by hand if the launcher cannot ask', (
    tester,
  ) async {
    await show(tester);
    phone.canPin = false;
    await tester.tap(find.text(HomeWidgetStrings.title));
    await tester.pump();
    expect(find.text(HomeWidgetStrings.byHand), findsOneWidget);
    await tester.pump(const Duration(seconds: 8));
  });
}
