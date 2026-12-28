import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/features/settings/settings.dart';

import '../../support/app_harness.dart';

/// Only the settings of this feature, so that no other one changes these tests.
final _routes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const SizedBox(),
    routes: [
      settingsRoute([innNameItem, lessMotionItem, versionItem, licensesItem]),
    ],
  ),
];

void main() {
  Future<String?> savedName(ProviderContainer container) async =>
      (await container.read(innRepositoryProvider).load())?.name;

  Future<ProviderContainer> openSettings(WidgetTester tester) async {
    final container = await createTestContainer(routes: _routes);
    await pumpApp(tester, container, location: '/settings');
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('shows what can be set', (tester) async {
    await openSettings(tester);

    expect(find.text('Night Inn'), findsOneWidget);
    expect(find.text('0.1.0 (1)'), findsOneWidget);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/settings.png'),
    );
  });

  testWidgets('fits a small phone with text at twice the size', (tester) async {
    await pumpApp(
      tester,
      await createTestContainer(routes: _routes),
      location: '/settings',
      size: const Size(320, 480),
      textScale: 2,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('renames the inn', (tester) async {
    final container = await openSettings(tester);
    await tester.tap(find.text('Name'));
    await tester.pump();
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/inn_name.png'),
    );

    await tester.enterText(find.byType(EditableText), '  Bat Towers ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Bat Towers'), findsOneWidget);
    expect(await savedName(container), 'Bat Towers');
  });

  testWidgets('refuses an empty name and cuts a long one', (tester) async {
    final container = await openSettings(tester);
    await tester.tap(find.text('Name'));
    await tester.pump();

    await tester.enterText(find.byType(EditableText), '   ');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Even a haunted inn needs a name.'), findsOneWidget);
    expect(await savedName(container), 'Night Inn');

    await tester.enterText(find.byType(EditableText), 'x' * 40);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(await savedName(container), 'x' * 24);
  });

  testWidgets('cancelling keeps the name', (tester) async {
    final container = await openSettings(tester);
    await tester.tap(find.text('Name'));
    await tester.pump();
    await tester.enterText(find.byType(EditableText), 'Bat Towers');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(await savedName(container), 'Night Inn');
  });

  testWidgets('less motion can be switched on and is saved', (tester) async {
    final container = await openSettings(tester);
    await tester.tap(find.text('Less motion'));
    await tester.pumpAndSettle();

    expect(container.read(lessMotionProvider), isTrue);
    expect(
      container.read(settingsStoreProvider).read('display.less_motion'),
      isTrue,
    );
  });

  testWidgets('licenses can be read by package', (tester) async {
    LicenseRegistry.addLicense(
      () => Stream.value(
        const LicenseEntryWithLineBreaks(['Bats & co/bats'], 'Be kind to bats'),
      ),
    );
    addTearDown(LicenseRegistry.reset);
    await openSettings(tester);
    await tester.ensureVisible(find.text('Licenses'));
    await tester.tap(find.text('Licenses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bats & co/bats'));
    await tester.pumpAndSettle();
    expect(find.text('Be kind to bats'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Bats & co/bats'), findsOneWidget);
  });
}
