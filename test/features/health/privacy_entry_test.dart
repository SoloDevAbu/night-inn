import 'dart:io';

import 'package:flutter/widgets.dart';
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

  testWidgets('waits until Android has told the size of the screen', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size.zero;
    addTearDown(tester.view.reset);
    healthPrivacyMain();
    await tester.pump();
    expect(tester.takeException(), isNull);

    tester.view.reset();
    await tester.pump();
    expect(find.text(HealthStrings.privacy), findsOneWidget);
  });

  test('the Android activity names code that exists', () {
    final activity = File(
      'packages/ni_health/android/src/main/kotlin/com/solodevabu/ni_health/'
      'PrivacyActivity.kt',
    ).readAsStringSync();
    String valueOf(String getter) =>
        RegExp('$getter\\(\\) =\\s+"([^"]+)"').firstMatch(activity)!.group(1)!;

    final file = File(
      valueOf('getDartEntrypointLibraryUri')
          .replaceFirst('package:night_inn/', 'lib/'),
    );
    final function = valueOf('getDartEntrypointFunctionName');
    expect(
      file.readAsStringSync(),
      contains("@pragma('vm:entry-point')\nvoid $function() "),
    );
  });
}
