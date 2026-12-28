import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/domain/guest/guest.dart';

/// Everyone the user has met. There is no way to remove a guest.
final class GuestBookRepository {
  const new(this._db);

  final AppDatabase _db;

  Future<GuestBook> load() async {
    final rows = await _db.select(_db.guestEntries).get();
    return GuestBook([
      for (final row in rows)
        GuestEntry(
          guestId: row.guestId,
          firstVisit: row.firstVisit,
          lastVisit: row.lastVisit,
          visits: row.visits,
        ),
    ]);
  }

  Stream<GuestBook> watch() => _db.watchTables([_db.guestEntries], load);

  /// Changes the latest saved book, such as by welcoming a guest.
  Future<GuestBook> change(GuestBook Function(GuestBook book) change) =>
      _db.transaction(() async {
        final before = await load();
        final after = change(before);
        await _db.batch(
          (batch) => batch.insertAllOnConflictUpdate(_db.guestEntries, [
            for (final entry in after.entries.values)
              if (entry != before.entries[entry.guestId])
                GuestEntriesCompanion.insert(
                  guestId: entry.guestId,
                  firstVisit: entry.firstVisit,
                  lastVisit: entry.lastVisit,
                  visits: entry.visits,
                ),
          ]),
        );
        return after;
      });
}
