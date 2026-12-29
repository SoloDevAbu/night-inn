import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/settings/settings.dart';
import 'package:night_inn/main.dart' as app;

/// Covers what fakes stand in for elsewhere: the real files, settings storage,
/// database and package details.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsOneWidget);
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
  }

  testWidgets('the app starts and saves to the phone', (tester) async {
    await app.main();
    // A new phone gets the welcome first.
    await waitFor(tester, find.text('Skip the tour'));
    await tester.ensureVisible(find.text('Skip the tour'));
    await tester.pump();
    await tester.tap(find.text('Skip the tour'));
    await waitFor(tester, find.byType(HomeScreen));

    await tester.ensureVisible(find.text(settingsHomeAction.label));
    await tester.tap(find.text(settingsHomeAction.label));
    // The name comes from the database.
    await waitFor(tester, find.text('Night Inn'));

    // Other features add rows, so these two may be further down.
    await scrollTo(tester, find.text('Less motion'));
    await tester.tap(find.text('Less motion'));
    await tester.pump(const Duration(seconds: 1));
    await scrollTo(tester, find.text('Licenses'));
    await waitFor(tester, find.textContaining(RegExp(r'^\d+\.\d+\.\d+ \(')));
    expect(tester.takeException(), isNull);
  });
}
