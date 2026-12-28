import 'package:drift/drift.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/domain/streak/streak.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';

final class StreakRepository {
  const new(this._db);

  final AppDatabase _db;

  Future<Streak> load() async {
    final row = await _db.select(_db.streaks).getSingleOrNull();
    if (row == null) return Streak();
    return Streak(
      current: row.current,
      best: row.best,
      candles: row.candles,
      lastNight: row.lastDate == null
          ? null
          : PlannedNight(
              date: row.lastDate!,
              bedtime: row.lastBedtime!,
              wakeTime: row.lastWakeTime!,
              bedtimeOffset: row.lastBedtimeOffset!,
              wakeOffset: row.lastWakeOffset!,
            ),
    );
  }

  Stream<Streak> watch() => _db.watchTables([_db.streaks], load);

  /// Changes the latest saved streak, such as with [Streak.excuse].
  Future<Streak> change(Streak Function(Streak streak) change) =>
      _db.transaction(() async {
        final changed = change(await load());
        final last = changed.lastNight;
        await _db
            .into(_db.streaks)
            .insertOnConflictUpdate(
              StreaksCompanion.insert(
                id: const Value(1),
                current: changed.current,
                best: changed.best,
                candles: changed.candles,
                lastDate: Value(last?.date),
                lastBedtime: Value(last?.bedtime),
                lastWakeTime: Value(last?.wakeTime),
                lastBedtimeOffset: Value(last?.bedtimeOffset),
                lastWakeOffset: Value(last?.wakeOffset),
              ),
            );
        return changed;
      });
}
