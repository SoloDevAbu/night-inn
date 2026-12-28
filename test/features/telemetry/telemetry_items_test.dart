import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/features/settings/settings.dart';
import 'package:night_inn/features/telemetry/telemetry.dart';

import '../../support/app_harness.dart';

final _routes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const SizedBox(),
    routes: [
      settingsRoute([shareUsageItem, shareCrashesItem]),
    ],
  ),
];

void main() {
  testWidgets('both kinds of sharing start off and are switched apart', (
    tester,
  ) async {
    final container = await createTestContainer(routes: _routes, startup: []);
    await pumpApp(tester, container, location: '/settings');
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/sharing.png'),
    );

    await tester.tap(find.text('Share app usage'));
    await tester.pumpAndSettle();
    expect(container.read(shareUsageProvider), isTrue);
    expect(container.read(shareCrashesProvider), isFalse);

    await tester.tap(find.text('Send crash reports'));
    await tester.pumpAndSettle();
    expect(container.read(shareCrashesProvider), isTrue);

    await tester.tap(find.text('Share app usage'));
    await tester.pumpAndSettle();
    expect(container.read(shareUsageProvider), isFalse);
  });

  testWidgets('fits a small phone with text at twice the size', (tester) async {
    await pumpApp(
      tester,
      await createTestContainer(routes: _routes, startup: []),
      location: '/settings',
      size: const Size(320, 480),
      textScale: 2,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
