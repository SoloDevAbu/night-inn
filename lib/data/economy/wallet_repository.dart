import 'package:drift/drift.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/domain/economy/wallet.dart';

enum PaymentResult { saved, alreadySaved, notEnoughCoins }

final class WalletRepository {
  const new(this._db);

  final AppDatabase _db;

  Future<Wallet> load() async {
    final total = _db.coinEntries.amount.sum();
    final query = _db.selectOnly(_db.coinEntries)..addColumns([total]);
    return Wallet((await query.getSingle()).read(total) ?? 0);
  }

  Stream<Wallet> watch() => _db.watchTables([_db.coinEntries], load);

  /// Saves money earned or spent, once for each [CoinEntry.id].
  ///
  /// [deliver] saves what was paid for. It runs only if the payment went
  /// through, and in the same transaction, so the user can never pay without
  /// getting anything or the other way round.
  Future<PaymentResult> pay(
    CoinEntry entry, {
    Future<void> Function()? deliver,
  }) => _db.transaction(() async {
    final known = await (_db.select(
      _db.coinEntries,
    )..where((row) => row.id.equals(entry.id))).getSingleOrNull();
    if (known != null) return PaymentResult.alreadySaved;
    if (entry.amount < 0 && (await load()).spend(-entry.amount) == null) {
      return PaymentResult.notEnoughCoins;
    }
    await _db
        .into(_db.coinEntries)
        .insert(
          CoinEntriesCompanion.insert(
            id: entry.id,
            amount: entry.amount,
            reason: entry.reason,
            at: entry.at,
          ),
        );
    await deliver?.call();
    return PaymentResult.saved;
  });

  /// Which of these [CoinEntry.id]s are in the coin history already.
  Future<Set<String>> loadKnown(Iterable<String> ids) async {
    final rows = await (_db.select(
      _db.coinEntries,
    )..where((row) => row.id.isIn(ids))).get();
    return {for (final row in rows) row.id};
  }

  /// Like [pay], for one of several rewards whose ids begin with [prefix], but
  /// only as long as fewer than [limit] of them were paid. Returns whether it
  /// was paid just now.
  Future<bool> payUpTo(int limit, CoinEntry entry, {required String prefix}) =>
      _db.transaction(() async {
        if ((await loadKnownWith(prefix)).length >= limit) return false;
        return await pay(entry) == PaymentResult.saved;
      });

  /// The [CoinEntry.id]s in the coin history that begin with [prefix].
  Future<Set<String>> loadKnownWith(String prefix) async {
    final rows = await (_db.select(
      _db.coinEntries,
    )..where((row) => row.id.substr(1, prefix.length).equals(prefix))).get();
    return {for (final row in rows) row.id};
  }

  /// The latest lines of the coin history, newest first. Without those of no
  /// coins, which are only there so that nothing is paid twice.
  Future<List<CoinEntry>> loadHistory({int limit = 50}) async {
    final rows =
        await (_db.select(_db.coinEntries)
              ..where((row) => row.amount.equals(0).not())
              ..orderBy([
                (row) => OrderingTerm.desc(row.at),
                (row) => OrderingTerm.desc(row.rowId),
              ])
              ..limit(limit))
            .get();
    return [
      for (final row in rows)
        CoinEntry(
          id: row.id,
          amount: row.amount,
          reason: row.reason,
          at: row.at,
        ),
    ];
  }
}
