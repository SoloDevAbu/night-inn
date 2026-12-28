import 'package:drift/drift.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/time/local_date.dart';

final class QuestRepository {
  new(this._db) : _wallet = WalletRepository(_db);

  final AppDatabase _db;
  final WalletRepository _wallet;

  Future<List<DailyQuest>> loadDay(LocalDate date) async {
    final rows =
        await (_db.select(_db.dailyQuests)
              ..where((row) => row.date.equalsValue(date))
              ..orderBy([(row) => OrderingTerm.asc(row.id)]))
            .get();
    return rows.map(_quest).toList();
  }

  Stream<List<DailyQuest>> watchDay(LocalDate date) =>
      _db.watchTables([_db.dailyQuests], () => loadDay(date));

  /// Adds the quests of a day. One that is already there keeps its progress.
  Future<void> addAll(Iterable<DailyQuest> quests) => _db.batch(
    (batch) => batch.insertAll(_db.dailyQuests, [
      for (final quest in quests)
        DailyQuestsCompanion.insert(
          id: quest.id,
          date: quest.date,
          kind: quest.kind,
          target: quest.target,
          reward: quest.reward,
          progress: quest.progress,
          claimedAt: Value(quest.claimedAt),
        ),
    ], onConflict: DoNothing<$DailyQuestsTable, DailyQuestRow>()),
  );

  Future<DailyQuest> advance(String id, int amount) =>
      _db.transaction(() async {
        final quest = (await _load(id)).advance(amount);
        await _save(quest);
        return quest;
      });

  /// Pays the reward, once. Returns null when the quest is not complete or was
  /// claimed before.
  Future<DailyQuest?> claim(String id, DateTime at) =>
      _db.transaction(() async {
        final claimed = (await _load(id)).claim(at);
        if (claimed == null) return null;
        final result = await _wallet.pay(
          CoinEntry(
            id: 'quest-$id',
            amount: claimed.reward,
            reason: CoinReason.quest,
            at: at,
          ),
          deliver: () => _save(claimed),
        );
        return result == PaymentResult.saved ? claimed : null;
      });

  Future<DailyQuest> _load(String id) async => _quest(
    await (_db.select(
      _db.dailyQuests,
    )..where((row) => row.id.equals(id))).getSingle(),
  );

  Future<void> _save(DailyQuest quest) =>
      (_db.update(
        _db.dailyQuests,
      )..where((row) => row.id.equals(quest.id))).write(
        DailyQuestsCompanion(
          progress: Value(quest.progress),
          claimedAt: Value(quest.claimedAt),
        ),
      );
}

DailyQuest _quest(DailyQuestRow row) => DailyQuest(
  id: row.id,
  date: row.date,
  kind: row.kind,
  target: row.target,
  reward: row.reward,
  progress: row.progress,
  claimedAt: row.claimedAt,
);
