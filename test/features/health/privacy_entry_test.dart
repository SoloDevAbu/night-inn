import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/features/health/health.dart';
import 'package:night_inn/features/health/health_strings.dart';
import 'package:night_inn/features/privacy/privacy.dart';
import 'package:night_inn/features/privacy/privacy_strings.dart';
import 'package:night_inn/main.dart' as app;

void main() {
  testWidgets('the page works without the rest of the app', (tester) async {
    final policy = (await tester.runAsync(PrivacyPolicy.load))!;
    final health = policy.singleWhere(
      (section) => section.title == HealthStrings.policySection,
    );
    await app.main([healthPrivacyArgument]);
    await tester.pumpAndSettle();
    // The part that people come for is at the top, and the rest below it.
    final other = policy.first.paragraphs.first;
    expect(
      tester.getTopLeft(find.text(health.title)).dy,
      lessThan(tester.view.physicalSize.height / 4),
    );
    for (final text in [...health.paragraphs, other]) {
      await tester.scrollUntilVisible(find.text(text), 100);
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
    expect(find.text(PrivacyStrings.title), findsOneWidget);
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
