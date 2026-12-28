import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_inn/features/title/title_screen.dart';
import 'package:night_inn/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the app starts on a real Android runtime', (tester) async {
    app.main();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(TitleScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
