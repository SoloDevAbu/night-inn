import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/data/settings/settings_store.dart';
import 'package:night_inn/data/sync/outbox_repository.dart';
import 'package:night_inn/domain/core/utc.dart';
import 'package:uuid/uuid.dart';

/// Who is right when the server refuses a change.
enum Winner {
  /// The phone. The change stays and is tried again every now and then.
  phone,

  /// The server. The change is dropped, and the phone has to show what the
  /// server says.
  server,
}

/// How to send the outbox entries of one topic.
final class OutboxRoute {
  const new({required this.winner, required this.send});

  final Winner winner;

  /// Sending the same entry twice must do no harm, because an answer can get
  /// lost on its way back.
  final Future<Reply<void>> Function(Backend backend, OutboxEntry entry) send;
}

/// Everything that goes through the outbox, by topic.
///
/// Topics from an older version of the app may still be waiting on a phone, so
/// rename none.
final Map<String, OutboxRoute> outboxRoutes = {
  // The key of these is the user whom the entry belongs to.
  for (final topic in SaveTopic.values)
    _saveTopic(topic): OutboxRoute(
      winner: Winner.phone,
      send: (backend, entry) =>
          backend.putSave(entry.key, topic, entry.payload),
    ),
  _innTopic: OutboxRoute(
    winner: Winner.phone,
    send: (backend, entry) => backend.putInn(entry.key, entry.payload),
  ),
};

const _innTopic = 'inn';
String _saveTopic(SaveTopic topic) => 'save.${topic.id}';

/// Notices what changed in the game, and brings the outbox to the server.
final class OutboxSync {
  new({
    required this._outbox,
    required this._store,
    required this._now,
    Map<String, OutboxRoute>? routes,
  }) : _routes = routes ?? outboxRoutes;

  final OutboxRepository _outbox;
  final SettingsStore _store;
  final UtcClock _now;
  final Map<String, OutboxRoute> _routes;

  /// How often the server may have trouble with one entry before the entries
  /// behind it go first.
  static const patience = 5;

  /// The longest wait for an entry that the server has trouble with.
  static const longestPause = Duration(minutes: 15);

  static String _queuedKey(String topic) => 'sync.queued.$topic';

  /// Queues the parts of [game] that changed since the last time. A guest has
  /// no backup, because nobody could ever get it back.
  Future<void> queue(SavedGame game, Account account) async {
    final payloads = {
      if (!account.isGuest)
        for (final MapEntry(key: topic, value: payload)
            in game.toPayloads().entries)
          _saveTopic(topic): payload,
      _innTopic: game.toInn(),
    };
    for (final MapEntry(key: topic, value: payload) in payloads.entries) {
      // A short stand-in for the payload, different for each user.
      final print = const Uuid().v5(
        Namespace.url.value,
        '${account.id} ${jsonEncode(payload)}',
      );
      if (_store.read(_queuedKey(topic)) == print) continue;
      await _outbox.add(
        topic: topic,
        key: account.id,
        payload: payload,
        at: _now(),
      );
      // Afterwards, so that a killed app queues it twice rather than never.
      await _store.write(_queuedKey(topic), print);
    }
  }

  /// Forgets what is waiting and what was sent, because the phone now belongs
  /// to somebody else or to nobody.
  Future<void> reset() async {
    await _outbox.clear();
    await forgetQueued(_store, _routes.keys);
  }

  /// Has [queue] send everything again.
  static Future<void> forgetQueued(
    SettingsStore store, [
    Iterable<String>? topics,
  ]) async {
    for (final topic in topics ?? outboxRoutes.keys) {
      if (store.read(_queuedKey(topic)) != null) {
        await store.write(_queuedKey(topic), '');
      }
    }
  }

  /// Sends what is due. Returns false if it had to stop early.
  Future<bool> flush(Backend backend) async {
    while (true) {
      final due = await _outbox.loadDue(_now());
      if (due.isEmpty) return true;
      for (final entry in due) {
        if (backend.account == null) return false;
        if (!await _send(backend, entry)) return false;
      }
    }
  }

  Future<bool> _send(Backend backend, OutboxEntry entry) async {
    final route = _routes[entry.topic];
    if (route == null) {
      // An older version queued something that no longer exists.
      await _outbox.markSent(entry.id);
      return true;
    }
    switch (await route.send(backend, entry)) {
      case Done():
        await _outbox.markSent(entry.id);
        return true;
      case Failed(problem: BackendProblem.signedOut):
        return false;
      case Failed(problem: BackendProblem.tooMany):
      case Failed(problem: BackendProblem.unreachable, code: null):
        // It stays first, because a backup that arrives out of order could
        // lack its most important part.
        return false;
      case Failed(problem: BackendProblem.unreachable):
        // The server answered, so perhaps only this entry is the trouble.
        await _outbox.markFailed(
          entry.id,
          now: _now(),
          wait: _pause(entry.attempts),
        );
        return false;
      case Failed(:final code):
        FlutterError.reportError(
          FlutterErrorDetails(
            // Names no content, only what kind of thing was refused.
            exception: StateError(
              'The server refused ${entry.topic} with $code',
            ),
            library: 'night_inn',
          ),
        );
        if (route.winner == Winner.server) {
          await _outbox.markSent(entry.id);
        } else {
          await _outbox.markFailed(
            entry.id,
            now: _now(),
            wait: OutboxRepository.longestWait,
          );
        }
        return true;
    }
  }

  static Duration _pause(int attempts) {
    if (attempts < patience) return Duration.zero;
    final pause = Duration(minutes: 1 << min(attempts - patience, 10));
    return pause > longestPause ? longestPause : pause;
  }
}
