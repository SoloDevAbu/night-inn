import 'package:drift/drift.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';

final class ScheduleRepository {
  const new(this._db);

  final AppDatabase _db;

  /// Null until the user has chosen a bedtime.
  Future<SleepSchedule?> load() async {
    final rows = await _db.select(_db.sleepPlans).get();
    if (rows.isEmpty) return null;
    return SleepSchedule({
      for (final row in rows)
        row.weekday: SleepPlan(
          bedtime: WallTime.fromMinutes(row.bedtime),
          wakeTime: WallTime.fromMinutes(row.wakeTime),
        ),
    });
  }

  Stream<SleepSchedule?> watch() => _db.watchTables([_db.sleepPlans], load);

  Future<void> save(SleepSchedule schedule) => _db.batch(
    (batch) => batch.insertAllOnConflictUpdate(_db.sleepPlans, [
      for (final MapEntry(key: weekday, value: plan) in schedule.plans.entries)
        SleepPlansCompanion.insert(
          weekday: Value(weekday),
          bedtime: plan.bedtime.minutesSinceMidnight,
          wakeTime: plan.wakeTime.minutesSinceMidnight,
        ),
    ]),
  );
}
