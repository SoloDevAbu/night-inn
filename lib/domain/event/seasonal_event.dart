import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/time/local_date.dart';

/// A day that comes back every year.
final class MonthDay extends Value {
  new(this.month, this.day) {
    // 2024 is a leap year, so 29 February is allowed.
    LocalDate(2024, month, day);
  }

  final int month;
  final int day;

  int get _order => month * 100 + day;

  @override
  List<Object?> get props => [month, day];
}

/// An event that returns every year, by the user's local date.
final class SeasonalEvent extends Value {
  const new({
    required this.id,
    required this.name,
    required this.firstDay,
    required this.lastDay,
  });

  final String id;
  final String name;
  final MonthDay firstDay;

  /// Included. Before [firstDay] when the event runs over New Year.
  final MonthDay lastDay;

  bool isActiveOn(LocalDate date) {
    final today = date.month * 100 + date.day;
    final started = today >= firstDay._order;
    final notOver = today <= lastDay._order;
    return firstDay._order <= lastDay._order
        ? started && notOver
        : started || notOver;
  }

  @override
  List<Object?> get props => [id, name, firstDay, lastDay];
}
