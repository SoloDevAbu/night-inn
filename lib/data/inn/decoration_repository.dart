import 'package:drift/drift.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/domain/inn/decoration.dart';

/// The decorations that the user owns. There is no way to remove one.
final class DecorationRepository {
  const new(this._db);

  final AppDatabase _db;

  Future<List<OwnedDecoration>> load() async {
    final rows = await (_db.select(
      _db.ownedDecorations,
    )..orderBy([(row) => OrderingTerm.asc(row.id)])).get();
    return [
      for (final row in rows)
        OwnedDecoration(
          id: row.id,
          decorationId: row.decorationId,
          placement: row.area == null
              ? null
              : Placement(area: row.area!, x: row.x!, y: row.y!),
        ),
    ];
  }

  Stream<List<OwnedDecoration>> watch() =>
      _db.watchTables([_db.ownedDecorations], load);

  /// Adds a decoration, or saves where a known one stands now.
  Future<void> save(OwnedDecoration decoration) => _db
      .into(_db.ownedDecorations)
      .insertOnConflictUpdate(
        OwnedDecorationsCompanion.insert(
          id: decoration.id,
          decorationId: decoration.decorationId,
          area: Value(decoration.placement?.area),
          x: Value(decoration.placement?.x),
          y: Value(decoration.placement?.y),
        ),
      );
}
