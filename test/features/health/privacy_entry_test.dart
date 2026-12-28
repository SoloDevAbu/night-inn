import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/features/health/health.dart';
import 'package:night_inn/features/health/health_strings.dart';

void main() {
  testWidgets('the page works without the rest of the app', (tester) async {
    healthPrivacyMain();
    await tester.pump();
    for (final (title, text) in HealthStrings.privacyParts) {
      await tester.scrollUntilVisible(find.text(text), 100);
      expect(find.text(title), findsOneWidget);
    }
  });

  test('the manifest names code that exists', () {
    final manifest = File(
      'packages/ni_health/android/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    String valueOf(String name) =>
        RegExp('"io\\.flutter\\.$name"\\s+android:value="([^"]+)"')
            .firstMatch(manifest)!
            .group(1)!;

    final file = File(
      valueOf('EntrypointUri').replaceFirst('package:night_inn/', 'lib/'),
    );
    expect(
      file.readAsStringSync(),
      contains("@pragma('vm:entry-point')\nvoid ${valueOf('Entrypoint')}() "),
    );
  });
}
