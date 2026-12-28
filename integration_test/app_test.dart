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

  testWidgets('the app starts and saves to the phone', (tester) async {
    await app.main();
    await waitFor(tester, find.byType(HomeScreen));

    await tester.tap(find.text(settingsHomeAction.label));
    // The name comes from the database, the version from Android.
    await waitFor(tester, find.text('Night Inn'));
    await waitFor(tester, find.textContaining(RegExp(r'^\d+\.\d+\.\d+ \(')));

    await tester.tap(find.text('Less motion'));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });
}
