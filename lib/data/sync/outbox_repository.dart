import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/domain/core/value.dart' as domain;

/// Something that still has to reach the server.
final class OutboxEntry extends domain.Value {
  const new({
    required this.id,
    required this.topic,
    required this.key,
    required this.payload,
    required this.createdAt,
    required this.attempts,
  });

  final int id;
  final String topic;
  final String key;
  final Map<String, Object?> payload;
  final DateTime createdAt;

  /// How often sending it has failed.
  final int attempts;

  @override
  List<Object?> get props => [id, topic, key, payload, createdAt, attempts];
}

/// Keeps changes for the server until it has them, so the app works offline.
final class OutboxRepository {
  const new(this._db);

  final AppDatabase _db;

  /// A failed entry never waits longer than this.
  static const longestWait = Duration(days: 1);

  /// Queues [payload]. Call it in the transaction that saves the change itself.
  ///
  /// Replaces a waiting entry with the same [topic] and [key], because only the
  /// latest state of a thing matters. Give each a key of its own if all of them
  /// must arrive.
  ///
  /// Never put audio, transcripts or the names of apps in here.
  Future<void> add({
    required String topic,
    required String key,
    required Map<String, Object?> payload,
    required DateTime at,
  }) => _db
      .into(_db.outboxEntries)
      .insert(
        OutboxEntriesCompanion.insert(
          topic: topic,
          key: key,
          payload: jsonEncode(payload),
          createdAt: at,
        ),
        // Gives the entry a new id, so markSent for the old one, which may be
        // on its way right now, cannot remove the new one.
        mode: InsertMode.insertOrReplace,
      );

  /// What can be sent at [now], in the order to send it.
  ///
  /// An entry that would have to wait for more than [longestWait] failed while
  /// the phone's clock was ahead, so it is due as well.
  Future<List<OutboxEntry>> loadDue(DateTime now, {int limit = 50}) async {
    final rows =
        await (_db.select(_db.outboxEntries)
              ..where(
                (row) =>
                    row.retryAt.isNull() |
                    row.retryAt.isSmallerOrEqualValue(
                      now.microsecondsSinceEpoch,
                    ) |
                    row.retryAt.isBiggerThanValue(
                      now.add(longestWait).microsecondsSinceEpoch,
                    ),
              )
              ..orderBy([(row) => OrderingTerm.asc(row.id)])
              ..limit(limit))
            .get();
    return [
      for (final row in rows)
        OutboxEntry(
          id: row.id,
          topic: row.topic,
          key: row.key,
          payload: jsonDecode(row.payload) as Map<String, Object?>,
          createdAt: row.createdAt,
          attempts: row.attempts,
        ),
    ];
  }

  Future<void> markSent(int id) =>
      (_db.delete(_db.outboxEntries)..where((row) => row.id.equals(id))).go();

  /// Tries again after [wait], or after [longestWait] if that is shorter.
  Future<void> markFailed(
    int id, {
    required DateTime now,
    required Duration wait,
  }) =>
      (_db.update(_db.outboxEntries)..where((row) => row.id.equals(id))).write(
        OutboxEntriesCompanion.custom(
          attempts: _db.outboxEntries.attempts + const Constant(1),
          retryAt: Constant(
            now
                .add(wait > longestWait ? longestWait : wait)
                .microsecondsSinceEpoch,
          ),
        ),
      );

  /// Forgets everything that is waiting, such as when the account is deleted.
  Future<void> clear() => _db.delete(_db.outboxEntries).go();
}
