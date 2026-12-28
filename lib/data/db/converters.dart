import 'package:drift/drift.dart';
import 'package:night_inn/domain/time/local_date.dart';

/// Whole microseconds, so that a saved instant equals the one it came from.
/// Drift's own date columns would cut it to seconds.
final class UtcConverter extends TypeConverter<DateTime, int> {
  const new();

  @override
  DateTime fromSql(int fromDb) =>
      DateTime.fromMicrosecondsSinceEpoch(fromDb, isUtc: true);

  @override
  int toSql(DateTime value) => value.microsecondsSinceEpoch;
}

final class DurationConverter extends TypeConverter<Duration, int> {
  const new();

  @override
  Duration fromSql(int fromDb) => Duration(microseconds: fromDb);

  @override
  int toSql(Duration value) => value.inMicroseconds;
}

/// Written as `2026-12-28`, which also sorts by date.
final class LocalDateConverter extends TypeConverter<LocalDate, String> {
  const new();

  @override
  LocalDate fromSql(String fromDb) => LocalDate.parse(fromDb);

  @override
  String toSql(LocalDate value) => value.toString();
}
