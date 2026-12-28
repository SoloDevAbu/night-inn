import 'package:drift/drift.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/domain/inn/inn.dart';

/// The user's own inn.
final class InnRepository {
  const new(this._db);

  final AppDatabase _db;

  /// Null until [create] was called.
  Future<Inn?> load() => _db.transaction(() async {
    final row = await _db.select(_db.inns).getSingleOrNull();
    if (row == null) return null;
    final areas = await _db.select(_db.areas).get();
    return Inn(
      id: row.id,
      name: row.name,
      seed: row.seed,
      areas: [
        for (final area in areas)
          Area(area.area, level: area.level, damage: area.damage),
      ],
    );
  });

  Stream<Inn?> watch() => _db.watchTables([_db.inns, _db.areas], load);

  /// Saves the first inn. If there is one already, changes nothing and returns
  /// that one, so an inn can never be replaced by an empty one.
  Future<Inn> create(Inn inn) => _db.transaction(() async {
    final current = await load();
    if (current != null) return current;
    await _db
        .into(_db.inns)
        .insert(
          InnsCompanion.insert(id: inn.id, name: inn.name, seed: inn.seed),
        );
    await _saveAreas(inn);
    return inn;
  });

  /// Changes the latest saved inn and returns the result.
  Future<Inn> change(Inn Function(Inn inn) change) => _db.transaction(() async {
    final current = await load();
    if (current == null) throw StateError('There is no inn yet');
    final changed = change(current);
    if (changed.id != current.id || changed.seed != current.seed) {
      throw ArgumentError('Must stay the same inn', 'change');
    }
    await _db.update(_db.inns).write(InnsCompanion(name: Value(changed.name)));
    await _saveAreas(changed);
    return changed;
  });

  /// Never deletes an area, because progress is never lost.
  Future<void> _saveAreas(Inn inn) => _db.batch(
    (batch) => batch.insertAllOnConflictUpdate(_db.areas, [
      for (final area in inn.areas.values)
        AreasCompanion.insert(
          innId: inn.id,
          area: area.id,
          level: area.level,
          damage: area.damage,
        ),
    ]),
  );
}
