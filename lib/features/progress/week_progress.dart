import 'package:collection/collection.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/time/local_date.dart';

/// The Monday on or before [date].
LocalDate weekOf(LocalDate date) =>
    date.addDays(DateTime.monday - date.weekday);

/// What the charts show of one night that is over.
final class NightSummary extends Value {
  const new({
    required this.id,
    required this.date,
    required this.asleep,
    required this.planned,
    required this.grade,
    required this.isOnTime,
  });

  /// Returns null while the night is not over at [now].
  static NightSummary? of(NightRecord record, DateTime now) {
    final NightRecord(:night, :result) = record;
    if (result == null && !night.canSettle(now)) return null;
    return NightSummary(
      id: night.id,
      date: night.plan.date,
      asleep: night.timeAsleep,
      planned: night.plan.length,
      // Once a night is settled, its saved result is the one that counts.
      grade: result?.grade ?? NightScore.of(night).grade,
      isOnTime: night.lateness <= Balance.onTimeGrace,
    );
  }

  final String id;
  final LocalDate date;
  final Duration asleep;
  final Duration planned;
  final NightGrade grade;
  final bool isOnTime;

  @override
  List<Object?> get props => [id, date, asleep, planned, grade, isOnTime];
}

/// The nights of one week, from the evening of [monday] to Sunday's.
final class WeekProgress extends Value {
  /// Picks the nights of the week from [nights], which are in order.
  new(this.monday, Iterable<NightSummary> nights)
    : nights = List.unmodifiable(
        nights.where((night) => weekOf(night.date) == monday),
      );

  final LocalDate monday;

  /// Oldest first. After a flight west, two can have the same date.
  final List<NightSummary> nights;

  /// The night to draw for a day. Of two on the same date, the longer one.
  NightSummary? nightOn(int weekday) => maxBy(
    nights.where((night) => night.date.weekday == weekday),
    (night) => night.asleep,
  );

  /// Null without any nights.
  Duration? get averageSleep => nights.isEmpty
      ? null
      : nights.fold(Duration.zero, (sum, night) => sum + night.asleep) ~/
            nights.length;

  /// How many days had a good night, so seven at most.
  int get goodDays => {
    for (final night in nights)
      if (night.grade.isGood) night.date,
  }.length;

  int get days => {for (final night in nights) night.date}.length;

  int get onTimeNights => nights.where((night) => night.isOnTime).length;

  @override
  List<Object?> get props => [monday, nights];
}
