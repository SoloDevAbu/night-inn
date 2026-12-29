import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_inn/data/remote/fake_backend.dart';
import 'package:night_inn/data/remote/remote_providers.dart';

import 'every_screen.dart';
import 'journey.dart';

/// Someone curious in the real app, with a server and a shop in memory. The
/// real server has its own journeys in test/journeys.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('every screen opens, and the shop and friends work', (
    tester,
  ) async {
    final journey = await Journey.start(
      tester,
      overrides: [backendProvider.overrideWith((_) => FakeBackend())],
    );
    // First, because the house rules hide some screens until then.
    await visitFriend(journey);
    await seeEveryScreen(journey);
    await goShopping(journey);
    await journey.end();
  });
}
