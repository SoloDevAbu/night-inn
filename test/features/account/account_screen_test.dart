import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/fake_backend.dart';
import 'package:night_inn/data/remote/remote_providers.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/account/account.dart';
import 'package:night_inn/features/settings/settings.dart';

import '../../data/remote/support.dart';
import '../../support/app_harness.dart';

/// Only the screens of this feature, so that no other one changes these tests.
final _routes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const SizedBox(),
    routes: [
      settingsRoute([accountItem]),
      accountRoute,
    ],
  ),
];

const _email = 'ann@example.com';

void main() {
  late FakeBackend backend;
  setUp(() => backend = FakeBackend());

  Future<ProviderContainer> open(
    WidgetTester tester, {
    String location = accountLocation,
    bool hasServer = true,
    Size size = const Size(360, 780),
    double textScale = 1,
  }) async {
    final container = await createTestContainer(
      routes: _routes,
      startup: [accountKeeperProvider],
      overrides: [if (hasServer) backendProvider.overrideWith((_) => backend)],
    );
    // Before the test ends, because the keeper still has a timer running.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    await container
        .read(innRepositoryProvider)
        .create(Inn.fresh(id: 'inn-new', name: 'Night Inn', seed: 1));
    await pumpApp(
      tester,
      container,
      location: location,
      size: size,
      textScale: textScale,
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> tap(WidgetTester tester, String label) async {
    // A field that just got text scrolls into view first.
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(label).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Future<void> logIn(WidgetTester tester) async {
    await tester.enterText(find.byType(EditableText), ' Ann@Example.com ');
    await tap(tester, 'Send me a code');
    await tester.enterText(find.byType(EditableText), FakeBackend.code);
    await tap(tester, 'Confirm');
  }

  Future<void> expectImage(String name) => expectLater(
    find.byType(WidgetsApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  testWidgets('says so when there is no server', (tester) async {
    await open(tester, location: '/settings', hasServer: false);
    await tap(tester, 'Account');
    expect(
      find.text('This version keeps your inn on this phone only'),
      findsOneWidget,
    );
    expect(find.text('Send me a code'), findsNothing);
  });

  testWidgets('adds an email to the inn', (tester) async {
    await open(tester, location: '/settings');
    await tap(tester, 'Account');
    await expectImage('guest');

    await tester.enterText(find.byType(EditableText), 'ann@');
    await tap(tester, 'Send me a code');
    expect(
      find.text('That does not look like an email address.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(EditableText), ' Ann@Example.com ');
    await tap(tester, 'Send me a code');
    expect(find.text('We sent 6 digits to $_email.'), findsOneWidget);
    await expectImage('code');

    await tester.enterText(find.byType(EditableText), '12');
    await tap(tester, 'Confirm');
    expect(find.text('That code is wrong or too old.'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '000000');
    await tap(tester, 'Confirm');
    expect(find.text('That code is wrong or too old.'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), FakeBackend.code);
    await tap(tester, 'Confirm');
    expect(find.text(_email), findsOneWidget);
    expect(find.text('Everything is saved'), findsOneWidget);
    await expectImage('signed_in');
  });

  testWidgets('can use another email, or ask for a new code', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(EditableText), _email);
    await tap(tester, 'Send me a code');
    await tap(tester, 'Send a new code');
    expect(find.text('A new code is on its way.'), findsOneWidget);

    backend.problem = BackendProblem.tooMany;
    await tap(tester, 'Send a new code');
    expect(
      find.text('That was a bit fast. Try again in a minute.'),
      findsOneWidget,
    );
    await tap(tester, 'Use another email');
    expect(find.text('Send me a code'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('says when there is no connection', (tester) async {
    await open(tester);
    backend.problem = BackendProblem.unreachable;
    await tester.enterText(find.byType(EditableText), _email);
    await tap(tester, 'Send me a code');
    expect(find.textContaining('No connection to the inn.'), findsOneWidget);
    expect(find.text('Send me a code'), findsOneWidget);
  });

  testWidgets('brings back the saved inn after a warning', (tester) async {
    backend.addAccount(_email, savedGame().toPayloads());
    final container = await open(tester);
    await logIn(tester);
    expect(
      find.text('2 guests met, 120 coins, best streak 9 nights'),
      findsOneWidget,
    );
    await expectImage('two_inns');

    await tap(tester, 'Use the saved inn');
    expect(find.text('"Night Inn" will be gone for good.'), findsOneWidget);
    await tap(tester, 'Cancel');
    expect(find.text('You have two inns'), findsOneWidget);

    await tap(tester, 'Use the saved inn');
    await tap(tester, 'Replace');
    expect(find.text('Welcome back, innkeeper.'), findsOneWidget);
    expect(find.text('Everything is saved'), findsOneWidget);
    expect(
      await container.read(savedGameRepositoryProvider).load(),
      savedGame(),
    );
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets("keeps this phone's inn after a warning", (tester) async {
    final owner = backend.addAccount(_email, savedGame().toPayloads());
    await open(tester);
    await logIn(tester);
    await tap(tester, "Keep this phone's inn");
    expect(find.text('"Bat Towers" will be gone for good.'), findsOneWidget);
    await tap(tester, 'Replace');
    expect(find.text('Signed in as'), findsOneWidget);
    expect(backend.inns[owner]!['name'], 'Night Inn');
  });

  testWidgets('says that another phone took over', (tester) async {
    await open(tester, location: '/settings');
    await tap(tester, 'Account');
    expect(find.textContaining('You were signed out'), findsNothing);
    await logIn(tester);
    backend.endSession();
    await tester.pumpAndSettle();
    expect(find.textContaining('You were signed out'), findsWidgets);
    await expectImage('signed_out');

    await logIn(tester);
    expect(find.text('Signed in as'), findsOneWidget);
    expect(find.textContaining('You were signed out'), findsNothing);
  });

  testWidgets('signs out', (tester) async {
    await open(tester);
    await logIn(tester);
    await tap(tester, 'Sign out');
    await tap(tester, 'Sign out');
    expect(find.text('Send me a code'), findsOneWidget);
    // Nothing is left online that a guest could delete.
    expect(find.text('Delete online data'), findsNothing);
    expect(backend.saves, isNotEmpty);
  });

  testWidgets('deletes the account only after a yes', (tester) async {
    await open(tester);
    await logIn(tester);
    await tap(tester, 'Delete account');
    await expectImage('delete');
    await tap(tester, 'Cancel');
    expect(backend.saves, isNotEmpty);

    backend.problem = BackendProblem.unreachable;
    await tap(tester, 'Delete account');
    await tap(tester, 'Delete');
    expect(find.textContaining('No connection to the inn.'), findsOneWidget);
    expect(find.text('Signed in as'), findsOneWidget);

    backend.problem = null;
    await tap(tester, 'Delete account');
    await tap(tester, 'Delete');
    expect(find.text('Everything online is deleted.'), findsOneWidget);
    expect(backend.saves, isEmpty);
    expect(find.text('Send me a code'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a guest can delete what is online too', (tester) async {
    await open(tester);
    expect(backend.inns, isNotEmpty);
    await tap(tester, 'Delete online data');
    await tap(tester, 'Delete');
    expect(backend.inns, isEmpty);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('fits a small phone with text at twice the size', (tester) async {
    backend.addAccount(_email, savedGame().toPayloads());
    await open(tester, size: const Size(320, 480), textScale: 2);
    await logIn(tester);
    expect(find.text('You have two inns'), findsOneWidget);
    await tap(tester, "Keep this phone's inn");
    await tap(tester, 'Replace');
    expect(find.text('Signed in as'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
