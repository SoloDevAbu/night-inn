import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/game/inn/inn_view.dart';
import 'package:night_inn/main.dart' as app;

/// Covers the real art files and the real renderer.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the inn loads and can be explored', (tester) async {
    // The welcome has a test of its own.
    await (await SettingsStore.open()).write('onboarding.done', true);
    await app.main();
    final inn = find.byType(InnView);
    for (var i = 0; i < 100 && inn.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(inn, findsOneWidget);

    await tester.drag(inn, const Offset(-120, 0));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(inn);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });
}
