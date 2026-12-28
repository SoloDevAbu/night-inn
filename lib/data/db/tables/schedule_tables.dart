import 'package:drift/drift.dart';

/// Bedtime and wake time for each day of the week.
@DataClassName('SleepPlanRow')
class SleepPlans extends Table {
  /// From [DateTime.monday] to [DateTime.sunday].
  IntColumn get weekday => integer()();

  /// Wall-clock times, in minutes since midnight.
  IntColumn get bedtime => integer()();
  IntColumn get wakeTime => integer()();

  @override
  Set<Column> get primaryKey => {weekday};

  @override
  bool get isStrict => true;
}
