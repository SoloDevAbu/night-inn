import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/sync/outbox_repository.dart';

import 'support.dart';

void main() {
  late AppDatabase db;
  late OutboxRepository outbox;
  final now = DateTime.utc(2026, 6, 1, 8);
  setUp(() {
    db = memoryDatabase();
    outbox = OutboxRepository(db);
  });

  Future<void> add(String key, int coins) =>
      outbox.add(topic: 'inn', key: key, payload: {'coins': coins}, at: now);

  test('gives entries in the order they were added', () async {
    await add('a', 1);
    await add('b', 2);
    final due = await outbox.loadDue(now);
    expect([for (final entry in due) entry.key], ['a', 'b']);
    expect(due.first.payload, {'coins': 1});
    expect(due.first.createdAt, now);
    expect(await outbox.loadDue(now, limit: 1), [due.first]);
  });

  test('keeps a change that was made while the older one was sent', () async {
    await add('a', 1);
    final sending = (await outbox.loadDue(now)).single;
    await add('a', 2);
    await outbox.markSent(sending.id);
    final left = (await outbox.loadDue(now)).single;
    expect(left.payload, {'coins': 2});
    await outbox.markSent(left.id);
    expect(await outbox.loadDue(now), isEmpty);
  });

  test('waits before trying a failed entry again', () async {
    await add('a', 1);
    final retryAt = now.add(const Duration(minutes: 5));
    await outbox.markFailed(
      (await outbox.loadDue(now)).single.id,
      retryAt: retryAt,
    );
    expect(await outbox.loadDue(now), isEmpty);
    expect((await outbox.loadDue(retryAt)).single.attempts, 1);
  });

  test('is undone together with the change that it belongs to', () async {
    await expectLater(
      db.transaction(() async {
        await add('a', 1);
        throw StateError('failed');
      }),
      throwsStateError,
    );
    expect(await outbox.loadDue(now), isEmpty);
    await add('b', 1);
    await outbox.clear();
    expect(await outbox.loadDue(now), isEmpty);
  });
}
