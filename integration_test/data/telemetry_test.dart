import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/posthog_analytics.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

/// The real Android side of PostHog, with an address that nobody listens on.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('switching sharing off and on starts with a new random id', (
    _,
  ) async {
    const service = PostHogAnalytics(
      projectToken: 'phc_test',
      host: 'https://127.0.0.1:9',
    );
    await service.start();
    final before = await Posthog().getDistinctId();
    expect(before, isNotEmpty);
    await service.send(const AnalyticsEvent.appOpened());
    await service.stop();

    await service.start();
    final after = await Posthog().getDistinctId();
    expect(after, isNotEmpty);
    expect(after, isNot(before));
    await service.stop();
  });
}
