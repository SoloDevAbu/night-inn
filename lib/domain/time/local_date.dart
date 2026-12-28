import 'package:night_inn/domain/core/value.dart';

/// A calendar day with no time or time zone.
final class LocalDate extends Value implements Comparable<LocalDate> {
  factory(int year, int month, int day) {
    final date = DateTime.utc(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      throw ArgumentError('No such date: $year-$month-$day');
    }
    return LocalDate._(date);
  }

  const new _(this._midnight);

  /// Reads the `2026-12-28` form that [toString] writes.
  factory parse(String text) {
    final match = RegExp(r'^(\d{4})-(\d\d)-(\d\d)$').firstMatch(text);
    if (match == null) throw FormatException('Not a date', text);
    return LocalDate(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  final DateTime _midnight;

  int get year => _midnight.year;
  int get month => _midnight.month;
  int get day => _midnight.day;

  /// From [DateTime.monday] to [DateTime.sunday].
  int get weekday => _midnight.weekday;

  LocalDate addDays(int days) =>
      LocalDate._(DateTime.utc(year, month, day + days));

  /// How many days this date is after [other]. Negative when it is before.
  int daysSince(LocalDate other) =>
      _midnight.difference(other._midnight).inDays;

  @override
  int compareTo(LocalDate other) => _midnight.compareTo(other._midnight);

  bool operator <(LocalDate other) => compareTo(other) < 0;
  bool operator <=(LocalDate other) => compareTo(other) <= 0;
  bool operator >(LocalDate other) => compareTo(other) > 0;
  bool operator >=(LocalDate other) => compareTo(other) >= 0;

  @override
  List<Object?> get props => [_midnight];

  @override
  String toString() => _midnight.toIso8601String().substring(0, 10);
}
