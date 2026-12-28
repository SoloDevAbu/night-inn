import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/fake_backend.dart';
import 'package:night_inn/data/remote/outbox_sync.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/data/settings/settings_store.dart';
import 'package:night_inn/data/sync/outbox_repository.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../support.dart';
import 'support.dart';

void main() {
  late AppDatabase db;
  late OutboxRepository outbox;
  late SettingsStore store;
  late FakeBackend backend;
  late DateTime now;
  late List<FlutterErrorDetails> errors;
  const ann = Account(id: 'ann', email: 'ann@example.com');

  OutboxSync sync({Map<String, OutboxRoute>? routes}) =>
      OutboxSync(outbox: outbox, store: store, now: () => now, routes: routes);

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    db = memoryDatabase();
    outbox = OutboxRepository(db);
    store = await SettingsStore.open();
    backend = FakeBackend()..account = ann;
    now = DateTime.utc(2026, 6, 1, 8);
    errors = [];
    final before = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = before);
  });

  Future<List<String>> waiting() async => [
    for (final row in await db.select(db.outboxEntries).get()) row.topic,
  ];

  test('sends the whole game once, and then only what changed', () async {
    await sync().queue(savedGame(), ann);
    expect(await sync().flush(backend), isTrue);
    expect(backend.saves['ann'], savedGame().toPayloads());
    expect(backend.inns['ann'], savedGame().toInn());

    backend.log.clear();
    // Also after a restart.
    await sync().queue(savedGame(), ann);
    await sync().flush(backend);
    expect(backend.log, isEmpty);

    await sync().queue(savedGame(coins: 5), ann);
    await sync().flush(backend);
    expect(backend.log, ['put wallet']);
    expect(backend.saves['ann']![SaveTopic.wallet]!['coins'], 5);
  });

  test('a change that is taken back before it is sent stays back', () async {
    await sync().queue(savedGame(coins: 1), ann);
    await sync().queue(savedGame(coins: 2), ann);
    await sync().queue(savedGame(coins: 1), ann);
    await sync().flush(backend);
    expect(backend.saves['ann']![SaveTopic.wallet]!['coins'], 1);
  });

  test('a guest has no backup, only an inn that friends can see', () async {
    const guest = Account(id: 'guest');
    backend.account = guest;
    await sync().queue(savedGame(), guest);
    await sync().flush(backend);
    expect(backend.saves, isEmpty);
    expect(backend.inns.keys, ['guest']);
  });

  test('keeps everything while the server is away, then sends it', () async {
    await sync().queue(savedGame(), ann);
    backend.problem = BackendProblem.unreachable;
    for (var i = 0; i < 20; i++) {
      expect(await sync().flush(backend), isFalse);
    }
    expect(errors, isEmpty);

    backend.problem = null;
    expect(await sync().flush(backend), isTrue);
    // In order, so that a backup never lacks the inn that the rest belongs to.
    expect(backend.log.first, 'put inn');
    expect(backend.saves['ann'], savedGame().toPayloads());
    expect(await waiting(), isEmpty);
  });

  test('trouble with one entry holds up the others only for a while', () async {
    await sync().queue(savedGame(), ann);
    backend
      ..problem = BackendProblem.unreachable
      ..problemCode = '57014';
    for (var i = 0; i <= OutboxSync.patience; i++) {
      expect(await sync().flush(backend), isFalse);
    }
    backend.problem = null;
    await sync().flush(backend);
    expect(await waiting(), ['save.inn']);
    now = now.add(OutboxSync.longestPause);
    await sync().flush(backend);
    expect(await waiting(), isEmpty);
  });

  test('stops when the phone is signed out', () async {
    await sync().queue(savedGame(), ann);
    final before = await waiting();
    backend.problem = BackendProblem.signedOut;
    expect(await sync().flush(backend), isFalse);
    backend
      ..problem = null
      ..account = null;
    expect(await sync().flush(backend), isFalse);
    expect(await waiting(), before);
    expect(backend.log, isEmpty);
  });

  test("one user's changes never end up with another", () async {
    await sync().queue(savedGame(), ann);
    backend.account = const Account(id: 'bob', email: 'bob@example.com');
    await sync().flush(backend);
    expect(backend.saves, isEmpty);

    await sync().reset();
    await sync().queue(savedGame(), backend.account!);
    await sync().flush(backend);
    expect(backend.saves.keys, ['bob']);
  });

  test('for the own inn the phone wins: a refusal is tried again', () async {
    backend.refusals.add('inn');
    await sync().queue(savedGame(), ann);
    expect(await sync().flush(backend), isTrue);
    expect(await waiting(), ['save.inn']);
    // Reported without anything of what was sent.
    expect(
      errors.single.exceptionAsString(),
      'Bad state: The server refused save.inn with 42501',
    );

    backend.refusals.clear();
    now = now.add(OutboxRepository.longestWait);
    await sync().flush(backend);
    expect(await waiting(), isEmpty);
    expect(backend.saves['ann'], savedGame().toPayloads());
  });

  test('for shared data the server wins: a refusal drops the change', () async {
    final sent = <Object?>[];
    final routes = {
      'gift': OutboxRoute(
        winner: Winner.server,
        send: (_, entry) async {
          sent.add(entry.payload['to']);
          return entry.payload['to'] == 'nobody'
              ? const Failed(BackendProblem.refused, '23514')
              : const Done(null);
        },
      ),
    };
    for (final to in ['nobody', 'bob']) {
      await outbox.add(topic: 'gift', key: to, payload: {'to': to}, at: now);
    }
    expect(await sync(routes: routes).flush(backend), isTrue);
    expect(sent, ['nobody', 'bob']);
    expect(await waiting(), isEmpty);
    expect(errors, hasLength(1));
  });

  test('drops what no version knows any more', () async {
    await outbox.add(topic: 'old', key: 'x', payload: const {}, at: now);
    expect(await sync().flush(backend), isTrue);
    expect(await waiting(), isEmpty);
  });
}
