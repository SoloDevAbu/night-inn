import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/features/health/health_strings.dart';
import 'package:night_inn/features/privacy/privacy.dart';
import 'package:night_inn/features/privacy/privacy_strings.dart';
import 'package:night_inn/features/settings/settings.dart';

import '../../support/app_harness.dart';

final _routes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const SizedBox(),
    routes: [
      settingsRoute([privacyItem]),
      privacyRoute,
    ],
  ),
];

void main() {
  final markdown = File(PrivacyPolicy.asset).readAsStringSync();
  final policy = PrivacyPolicy.parse(markdown);

  test('reads headings, paragraphs and lists', () {
    expect(
      PrivacyPolicy.parse(
        '# Title\n\nOne\ntwo.\n\nThree.\n\n## Part\n\nList:\n\n'
        '- a\n  b\n- c\n\n## Empty\n',
      ),
      [
        PolicySection('Title', const ['One two.', 'Three.']),
        PolicySection('Part', const ['List:', '- a b', '- c']),
      ],
    );
  });

  test('the policy uses nothing that the page would show as signs', () {
    for (final line in markdown.split('\n')) {
      expect(line, isNot(matches(RegExp(r'[*_`\[\]|<>]|^\d+\.|^###|^ *[+] '))));
      expect(line, isNot(startsWith('  - ')));
    }
    expect(policy.map((section) => section.title).toSet(), hasLength(16));
  });

  test('the policy calls the switches by their names', () {
    final health = policy.singleWhere(
      (section) => section.title == HealthStrings.policySection,
    );
    final text = health.paragraphs.join(' ');
    expect(text, contains('"${HealthStrings.saveNights}"'));
    expect(text, contains('"${HealthStrings.showOthers}"'));
  });

  testWidgets('the settings lead to every word of it', (tester) async {
    await pumpApp(
      tester,
      await createTestContainer(routes: _routes),
      location: '/settings',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(PrivacyStrings.title));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/privacy.png'),
    );
    for (final PolicySection(:paragraphs) in policy) {
      for (final paragraph in paragraphs) {
        await tester.scrollUntilVisible(find.text(paragraph), 200);
      }
    }
  });

  testWidgets('fits a small phone with text at twice the size', (tester) async {
    await pumpApp(
      tester,
      await createTestContainer(routes: _routes),
      location: privacyLocation,
      size: const Size(320, 480),
      textScale: 2,
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(policy.last.paragraphs.last),
      1000,
      maxScrolls: 200,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('says so if it cannot be opened', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (_) async => null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'flutter/assets',
        null,
      ),
    );
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(data: MediaQueryData(), child: PrivacyScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isFlutterError);
    expect(find.text(PrivacyStrings.failed), findsOneWidget);
  });
}
