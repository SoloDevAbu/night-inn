import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/features/health/health.dart';
import 'package:night_inn/features/health/health_strings.dart';
import 'package:night_inn/main.dart' as app;

void main() {
  testWidgets('the page works without the rest of the app', (tester) async {
    await app.main([healthPrivacyArgument]);
    await tester.pump();
    for (final (title, text) in HealthStrings.privacyParts) {
      await tester.scrollUntilVisible(find.text(text), 100);
      expect(find.text(title), findsOneWidget);
    }
  });

  testWidgets('waits until Android has told the size of the screen', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size.zero;
    addTearDown(tester.view.reset);
    startHealthPrivacy();
    await tester.pump();
    expect(tester.takeException(), isNull);

    tester.view.reset();
    await tester.pump();
    expect(find.text(HealthStrings.privacy), findsOneWidget);
  });

  test('the Android activity passes what main expects', () {
    final activity = File(
      'packages/ni_health/android/src/main/kotlin/com/solodevabu/ni_health/'
      'PrivacyActivity.kt',
    ).readAsStringSync();
    expect(
      activity,
      contains(
        'getDartEntrypointArgs(): List<String> = '
        'listOf("$healthPrivacyArgument")',
      ),
    );
  });
}
