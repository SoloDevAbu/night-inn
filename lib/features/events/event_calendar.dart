import 'dart:convert';

import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/event/seasonal_event.dart';
import 'package:night_inn/domain/time/local_date.dart';

/// A seasonal event as the user reads about it.
final class Festival extends Value {
  const new({required this.event, required this.story});

  final SeasonalEvent event;
  final String story;

  String get id => event.id;
  String get name => event.name;

  @override
  List<Object?> get props => [event, story];
}

/// The seasonal events of a year. They are part of the app, so they start and
/// end without a connection.
///
/// Event ids are written on the guests and decorations, so never change one.
final class EventCalendar {
  new(Iterable<Festival> festivals) : festivals = List.unmodifiable(festivals) {
    if ({for (final festival in this.festivals) festival.id}.length !=
        this.festivals.length) {
      throw const FormatException('Two events have the same id');
    }
  }

  /// Reads the content file. Throws a [FormatException] that names the event if
  /// something is wrong with it.
  factory parse(String source) {
    if (jsonDecode(source) case {'events': final List<Object?> entries}) {
      return EventCalendar(entries.map(_parseFestival));
    }
    throw const FormatException('Needs a list of "events"');
  }

  static Festival _parseFestival(Object? entry) {
    if (entry case {
      'id': final String id,
      'name': final String name,
      'firstDay': final String first,
      'lastDay': final String last,
      'story': final String story,
    }) {
      if ((_parseDay(first), _parseDay(last)) case (
        final firstDay?,
        final lastDay?,
      )) {
        return Festival(
          event: SeasonalEvent(
            id: id,
            name: name,
            firstDay: firstDay,
            lastDay: lastDay,
          ),
          story: story,
        );
      }
    }
    throw FormatException('Not an event: $entry');
  }

  /// Reads `12-31`. Null for anything else.
  static MonthDay? _parseDay(String text) {
    final match = RegExp(r'^(\d\d)-(\d\d)$').firstMatch(text);
    if (match == null) return null;
    final month = int.parse(match.group(1)!);
    final day = int.parse(match.group(2)!);
    // Not 29 February either: a festival that starts or ends then would be
    // announced on a day that most years do not have.
    final date = DateTime.utc(2026, month, day);
    return date.month == month && date.day == day ? MonthDay(month, day) : null;
  }

  /// In the order of the year.
  final List<Festival> festivals;

  /// What is on at [date]. There is never more than one at a time.
  Festival? on(LocalDate date) => festivals
      .where((festival) => festival.event.isActiveOn(date))
      .firstOrNull;

  /// The ids of what is on at [date], as the arrival rules want them.
  Set<String> idsOn(LocalDate date) => {?on(date)?.id};

  Festival? operator [](String id) =>
      festivals.where((festival) => festival.id == id).firstOrNull;

  /// The festivals that are not on at [today], the next one first, each with
  /// the number of days until it starts.
  List<({Festival festival, int days})> after(LocalDate today) => [
    for (final festival in festivals)
      if (!festival.event.isActiveOn(today))
        (festival: festival, days: _daysUntil(festival.event, today)),
  ]..sort((a, b) => a.days.compareTo(b.days));

  static int _daysUntil(SeasonalEvent event, LocalDate today) {
    var days = 1;
    while (!event.isActiveOn(today.addDays(days))) {
      days++;
    }
    return days;
  }
}
