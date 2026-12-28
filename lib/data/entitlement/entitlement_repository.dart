import 'package:drift/drift.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';

final class EntitlementRepository {
  const new(this._db);

  final AppDatabase _db;

  /// Null until the store has answered once.
  Future<Entitlements?> load() => _db.transaction(() async {
    final row = await _db.select(_db.storeChecks).getSingleOrNull();
    if (row == null) return null;
    final packs = await _db.select(_db.ownedPacks).get();
    return Entitlements(
      checkedAt: row.checkedAt,
      subscription: row.plan == null
          ? null
          : Subscription(kind: row.plan!, expiresAt: row.expiresAt!),
      packIds: {for (final pack in packs) pack.packId},
    );
  });

  Stream<Entitlements?> watch() =>
      _db.watchTables([_db.storeChecks, _db.ownedPacks], load);

  /// Replaces everything with what the store says now.
  Future<void> save(Entitlements entitlements) => _db.transaction(() async {
    await _db
        .into(_db.storeChecks)
        .insertOnConflictUpdate(
          StoreChecksCompanion.insert(
            id: const Value(1),
            checkedAt: entitlements.checkedAt,
            plan: Value(entitlements.subscription?.kind),
            expiresAt: Value(entitlements.subscription?.expiresAt),
          ),
        );
    await _db.delete(_db.ownedPacks).go();
    await _db.batch(
      (batch) => batch.insertAll(_db.ownedPacks, [
        for (final id in entitlements.packIds)
          OwnedPacksCompanion.insert(packId: id),
      ]),
    );
  });
}
