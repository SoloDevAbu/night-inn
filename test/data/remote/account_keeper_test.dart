import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/fake_backend.dart';
import 'package:night_inn/data/remote/outbox_sync.dart';
import 'package:night_inn/data/remote/remote_providers.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/domain/inn/inn.dart';

import '../../support/app_harness.dart';
import 'support.dart';

const _email = 'ann@example.com';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeBackend backend;
  late DateTime now;
  setUp(() {
    backend = FakeBackend();
    now = DateTime.utc(2026, 6, 1, 8);
  });

  /// The phone, with a new inn called Night Inn.
  Future<ProviderContainer> phone({
    Map<String, Object> preferences = const {},
    bool isRunning = true,
  }) async {
    final container = await createTestContainer(
      now: () => now,
      preferences: preferences,
      startup: const [],
      overrides: [backendProvider.overrideWith((_) => backend)],
    );
    await container
        .read(innRepositoryProvider)
        .create(Inn.fresh(id: 'inn-new', name: 'Night Inn', seed: 1));
    if (isRunning) await start(container);
    return container;
  }

  AccountKeeper keeperOf(ProviderContainer container) =>
      container.read(accountKeeperProvider.notifier);

  AccountState stateOf(ProviderContainer container) =>
      container.read(accountKeeperProvider);

  Future<void> logIn(ProviderContainer container) async {
    expect(await keeperOf(container).requestCode(_email), isNull);
    expect(await keeperOf(container).confirmCode(FakeBackend.code), isNull);
    await settle(container);
  }

  Future<SavedGame> gameOn(ProviderContainer container) async =>
      (await container.read(savedGameRepositoryProvider).load())!;

  test('without a server, the game runs and nothing is queued', () async {
    final container = await createTestContainer(
      startup: [accountKeeperProvider],
    );
    await container.read(backendProvider.future);
    expect(stateOf(container), const NoServer());
    await settle(container);
    expect(await waiting(container), 0);
  });

  test('starts as a guest without asking anything', () async {
    final container = await phone();
    expect(stateOf(container), const Guest(account: Account(id: 'user-1')));
    expect(backend.inns['user-1']!['name'], 'Night Inn');
    expect(backend.saves, isEmpty);
  });

  test('a guest who adds an email stays the same user', () async {
    final container = await phone();
    await logIn(container);

    expect(
      stateOf(container),
      const SignedIn(Account(id: 'user-1', email: _email)),
    );
    expect(backend.saves['user-1'], (await gameOn(container)).toPayloads());
  });

  test('a wrong code changes nothing', () async {
    final container = await phone();
    await keeperOf(container).requestCode(_email);
    expect(
      await keeperOf(container).confirmCode('000000'),
      BackendProblem.wrongCode,
    );
    expect(
      stateOf(container),
      const Guest(
        account: Account(id: 'user-1'),
        request: CodeRequest(CodePurpose.keepGuest, _email),
      ),
    );
    await keeperOf(container).cancelRequest();
    expect(stateOf(container), const Guest(account: Account(id: 'user-1')));
  });

  test('the code can still be typed in after a restart', () async {
    final container = await phone(
      preferences: {
        'account.code_request': ['signIn', _email],
      },
    );
    expect(
      (stateOf(container) as Guest).request,
      const CodeRequest(CodePurpose.signIn, _email),
    );
  });

  group('an account that has an inn from another phone', () {
    late String owner;
    setUp(() => owner = backend.addAccount(_email, savedGame().toPayloads()));

    test('sends nothing until the user has picked one', () async {
      final container = await phone();
      await logIn(container);

      expect(
        stateOf(container),
        ChoosingInn(Account(id: owner, email: _email), savedGame()),
      );
      await container
          .read(innRepositoryProvider)
          .change((inn) => inn.rename('Changed'));
      await settle(container);
      expect(backend.saves[owner], savedGame().toPayloads());
      expect(backend.inns[owner], isNull);
    });

    test('asks again after a restart', () async {
      backend.account = Account(id: owner, email: _email);
      final container = await phone();
      expect(stateOf(container), isA<ChoosingInn>());
      expect(backend.saves[owner], savedGame().toPayloads());
    });

    test('brings back the saved inn', () async {
      final container = await phone();
      await logIn(container);
      expect(await keeperOf(container).bringBackInn(), isNull);

      expect(await gameOn(container), savedGame());
      expect(stateOf(container), isA<SignedIn>());
      expect(backend.saves[owner], savedGame().toPayloads());
      expect(backend.inns[owner], savedGame().toInn());
      expect(backend.log, contains('sign out others'));
    });

    test('brings back what the other phone saved last', () async {
      final container = await phone();
      await logIn(container);
      backend.saves[owner] = savedGame(coins: 999).toPayloads();
      await keeperOf(container).bringBackInn();
      expect((await gameOn(container)).wallet.coins, 999);
    });

    test("keeps this phone's inn", () async {
      final container = await phone();
      await logIn(container);
      expect(await keeperOf(container).keepThisInn(), isNull);

      expect((await gameOn(container)).inn.name, 'Night Inn');
      expect(backend.saves[owner], (await gameOn(container)).toPayloads());
    });

    test('changes neither inn without a connection', () async {
      final container = await phone();
      await logIn(container);
      backend.problem = BackendProblem.unreachable;
      expect(
        await keeperOf(container).bringBackInn(),
        BackendProblem.unreachable,
      );
      expect(
        await keeperOf(container).keepThisInn(),
        BackendProblem.unreachable,
      );
      expect(stateOf(container), isA<ChoosingInn>());
      expect((await gameOn(container)).inn.name, 'Night Inn');
      expect(backend.saves[owner], savedGame().toPayloads());
    });

    test('a backup from a newer app stays until the user says so', () async {
      final newer = savedGame().toPayloads()
        ..[SaveTopic.inn] = {'version': 99, 'castle': true};
      backend.saves[owner] = newer;
      final container = await phone();
      await logIn(container);

      expect((stateOf(container) as ChoosingInn).saved, isNull);
      expect(await keeperOf(container).bringBackInn(), BackendProblem.refused);
      expect((await gameOn(container)).inn.name, 'Night Inn');
      expect(backend.saves[owner], newer);
    });

    test('asks about a first backup that was cut short', () async {
      final rest = savedGame().toPayloads()..remove(SaveTopic.inn);
      backend.saves[owner] = rest;
      final container = await phone();
      await logIn(container);

      expect((stateOf(container) as ChoosingInn).saved, isNull);
      expect(backend.saves[owner], rest);
    });

    test('waits if the account cannot be checked yet', () async {
      backend
        ..account = Account(id: owner, email: _email)
        ..problem = BackendProblem.unreachable;
      final container = await phone();
      expect(stateOf(container), isA<LookingForInn>());

      backend.problem = null;
      await settle(container);
      expect(stateOf(container), isA<ChoosingInn>());
    });

    test('a phone that was replaced has to choose when it returns', () async {
      final container = await phone();
      await logIn(container);
      await keeperOf(container).keepThisInn();

      // The other phone signs in and changes the backup.
      backend.saves[owner] = savedGame().toPayloads();
      backend.endSession();
      await settle(container);
      expect((stateOf(container) as Guest).account, isNotNull);

      await logIn(container);
      expect(stateOf(container), isA<ChoosingInn>());
      expect(backend.saves[owner], savedGame().toPayloads());
    });
  });

  test('an account without an inn takes the one on the phone', () async {
    final owner = backend.addAccount(_email);
    final container = await phone();
    await logIn(container);
    expect(stateOf(container), isA<SignedIn>());
    expect(backend.saves[owner], (await gameOn(container)).toPayloads());
  });

  test('signing out and in again asks nothing if nothing changed', () async {
    final container = await phone();
    await container
        .read(innRepositoryProvider)
        // Saved without the invisible character.
        .change((inn) => inn.rename('Bat\u200b Towers'));
    await logIn(container);
    await keeperOf(container).signOut();
    await logIn(container);
    expect(stateOf(container), isA<SignedIn>());

    await keeperOf(container).signOut();
    await container
        .read(innRepositoryProvider)
        .change((inn) => inn.rename('Changed'));
    await logIn(container);
    expect(stateOf(container), isA<ChoosingInn>());
  });

  test('forgets the changes of an account that signed it out', () async {
    final container = await phone();
    await logIn(container);
    backend.problem = BackendProblem.unreachable;
    await container
        .read(innRepositoryProvider)
        .change((inn) => inn.rename('Offline'));
    await settle(container);
    expect(await waiting(container), greaterThan(0));

    backend
      ..problem = null
      ..endSession();
    await settle(container);
    expect(stateOf(container), isA<Guest>());
    expect((stateOf(container) as Guest).wasSignedOut, isTrue);
    expect(await waiting(container), 0);

    const other = 'bob@example.com';
    await keeperOf(container).requestCode(other);
    await keeperOf(container).confirmCode(FakeBackend.code);
    await settle(container);
    final account = (stateOf(container) as SignedIn).account;
    expect(account.email, other);
    expect(backend.saves[account.id]![SaveTopic.inn]!['name'], 'Offline');
    expect(await waiting(container), 0);
    expect(backend.saves['user-1']![SaveTopic.inn]!['name'], 'Night Inn');
  });

  test('a guest whom the server has deleted loses nothing', () async {
    final container = await phone();
    await container
        .read(innRepositoryProvider)
        .change((inn) => inn.rename('Bat Towers'));
    final before = await gameOn(container);

    // The server deletes guests after a year without use.
    backend
      ..inns.clear()
      ..endSession();
    await settle(container);

    expect(stateOf(container), const Guest(account: Account(id: 'user-2')));
    expect(await gameOn(container), before);
    expect(backend.inns.keys, ['user-2']);
    expect(backend.inns['user-2']!['name'], 'Bat Towers');
  });

  test('changes made offline arrive later', () async {
    final container = await phone();
    await logIn(container);
    backend.problem = BackendProblem.unreachable;
    await container
        .read(innRepositoryProvider)
        .change((inn) => inn.rename('Offline'));
    final isSaved = container.listen(isSavedOnlineProvider, (_, _) {});
    await settle(container);
    expect(isSaved.read().value, isFalse);
    expect(backend.saves['user-1']![SaveTopic.inn]!['name'], 'Night Inn');

    backend.problem = null;
    now = now.add(OutboxSync.longestPause);
    await settle(container);
    expect(isSaved.read().value, isTrue);
    expect(backend.saves['user-1']![SaveTopic.inn]!['name'], 'Offline');
  });

  test('signing out saves first, keeps the inn and stays out', () async {
    final container = await phone();
    await logIn(container);
    await container
        .read(innRepositoryProvider)
        .change((inn) => inn.rename('Last'));
    await keeperOf(container).signOut();
    await settle(container);

    expect(stateOf(container), const Guest());
    expect(backend.saves['user-1']![SaveTopic.inn]!['name'], 'Last');
    expect((await gameOn(container)).inn.name, 'Last');
    expect(backend.log.where((name) => name == 'guest'), hasLength(1));
    expect(await waiting(container), 0);
  });

  test('deleting removes all of it online and keeps the inn', () async {
    final container = await phone();
    await logIn(container);
    expect(await keeperOf(container).deleteAccount(), isNull);
    await settle(container);

    expect(stateOf(container), const Guest());
    expect(backend.saves, isEmpty);
    expect(backend.inns, isEmpty);
    expect(backend.log.where((name) => name == 'guest'), hasLength(1));
    expect((await gameOn(container)).inn.name, 'Night Inn');
    expect(await waiting(container), 0);
  });

  test('a deletion that fails is not shown as done', () async {
    final container = await phone();
    await logIn(container);
    backend.problem = BackendProblem.unreachable;
    expect(
      await keeperOf(container).deleteAccount(),
      BackendProblem.unreachable,
    );
    expect(stateOf(container), isA<SignedIn>());

    // The server did it after all, and only its answer got lost.
    backend
      ..problem = null
      ..endSession();
    await settle(container);
    // The phone cannot tell why its session ended.
    expect(stateOf(container), const Guest(wasSignedOut: true));
    expect(backend.account, isNull);
  });

  testWidgets('sends changes after a quiet moment, or when hidden', (
    tester,
  ) async {
    final container = await phone(isRunning: false);
    final sub = container.listen(accountKeeperProvider, (_, _) {});
    await tester.pump();
    await tester.pump(AccountKeeper.quiet);
    await tester.pump();
    expect(backend.inns['user-1']!['name'], 'Night Inn');

    Future<void> rename(String name) async {
      await container
          .read(innRepositoryProvider)
          .change((inn) => inn.rename(name));
      await tester.pump(const Duration(seconds: 1));
    }

    await rename('One');
    await rename('Two');
    expect(backend.inns['user-1']!['name'], 'Night Inn');
    await tester.pump(AccountKeeper.quiet);
    await tester.pump();
    expect(backend.inns['user-1']!['name'], 'Two');

    await rename('Three');
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    await tester.pump();
    expect(backend.inns['user-1']!['name'], 'Three');

    // Tries again by itself while the app is on screen.
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    backend.problem = BackendProblem.unreachable;
    await rename('Four');
    await tester.pump(AccountKeeper.quiet);
    await tester.pump();
    expect(backend.inns['user-1']!['name'], 'Three');
    backend.problem = null;
    now = now.add(AccountKeeper.retryEvery);
    await tester.pump(AccountKeeper.retryEvery);
    await tester.pump();
    expect(backend.inns['user-1']!['name'], 'Four');
    sub.close();
    container.dispose();
  });
}

Future<void> start(ProviderContainer container) async {
  container.listen(accountKeeperProvider, (_, _) {});
  await container.read(backendProvider.future);
  await settle(container);
}

/// Has everything done that waits for a quiet moment.
Future<void> settle(ProviderContainer container) async {
  await pumpEventQueue();
  TestWidgetsFlutterBinding.instance
    ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
    ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
    ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
    ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await container.read(accountKeeperProvider.notifier).idle;
  await pumpEventQueue();
}

Future<int> waiting(ProviderContainer container) async {
  final db = container.read(databaseProvider);
  return (await db.select(db.outboxEntries).get()).length;
}
