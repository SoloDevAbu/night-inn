import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/home_widget/home_widget_strings.dart';
import 'package:night_inn/game/inn/day_phase.dart';

/// What the inn looks like from a moment on.
final class WidgetMoment extends Value {
  const new({
    required this.from,
    required this.phase,
    required this.guestIds,
    required this.message,
    this.eventId,
  });

  final DateTime from;
  final DayPhase phase;
  final List<String> guestIds;
  final String message;

  /// The seasonal event that is on.
  final String? eventId;

  bool _looksLike(WidgetMoment other) =>
      phase == other.phase &&
      message == other.message &&
      eventId == other.eventId &&
      const ListEquality<String>().equals(guestIds, other.guestIds);

  @override
  List<Object?> get props => [from, phase, guestIds, message, eventId];
}

/// Plans the widget ahead, so that it stays right while the app is not running.
///
/// The first moment is the one that [now] is in, and starts at or before it.
/// After [days] days without the app the widget stops at a sunny inn.
List<WidgetMoment> planWidget({
  required DateTime now,
  required LocalTimeZone zone,
  required Inn inn,
  required List<String> Function(LocalDate date) guestsOn,
  String? Function(LocalDate date)? eventOn,
  SleepSchedule? schedule,
  Night? openNight,
  PlannedNight? lastSettled,
  int days = 7,
}) {
  final today = zone.dateAt(now);
  final end = zone.instantOf(
    today.addDays(days),
    WallTime(DayPhase.day.startHour, 0),
  );
  final open = openNight == null || openNight.isFromWrongClock(now)
      ? null
      : openNight.plan;
  final nights = [
    ?open,
    ..._nightsAhead(now, end, zone, schedule, open ?? lastSettled),
  ];

  DateTime soon(PlannedNight night) =>
      night.bedtime.subtract(const Duration(hours: 1));
  DateTime late(PlannedNight night) => night.wakeTime.add(Night.lateWake);

  final starts = {
    // Yesterday's last phase can still be going.
    for (var day = -1; day <= days; day++) ...[
      // The guests and the festivals change with the date.
      zone.instantOf(today.addDays(day), WallTime(0, 0)),
      for (final phase in DayPhase.values)
        zone.instantOf(today.addDays(day), WallTime(phase.startHour, 0)),
    ],
    for (final night in nights) ...[
      soon(night),
      night.bedtime,
      night.wakeTime,
      if (night == open) late(night),
    ],
  }.where((start) => start.isBefore(end)).sorted((a, b) => a.compareTo(b));

  String messageAt(DateTime at, int guests) {
    if (open != null && at.isBefore(late(open))) {
      return at.isBefore(open.wakeTime)
          ? HomeWidgetStrings.asleep
          : HomeWidgetStrings.morning;
    }
    for (final night in nights) {
      if (night == open || !at.isBefore(night.wakeTime)) continue;
      if (!at.isBefore(night.bedtime)) return HomeWidgetStrings.bedtime;
      if (!at.isBefore(soon(night))) return HomeWidgetStrings.bedtimeSoon;
    }
    final worst = maxBy(inn.areas.values, (area) => area.damage)!;
    return switch (worst.look) {
      DamageLook.broken ||
      DamageLook.wrecked => HomeWidgetStrings.damaged(worst.id),
      DamageLook.none || DamageLook.scuffed => HomeWidgetStrings.guests(guests),
    };
  }

  WidgetMoment momentAt(DateTime at, [String? message]) {
    final local = at.add(zone.offsetAt(at));
    final date = zone.dateAt(at);
    // Every guest list needs pictures of its own, so from tomorrow on the same
    // guests stay until the app plans again.
    final tomorrow = today.addDays(1);
    final guests = guestsOn(date > tomorrow ? tomorrow : date);
    return WidgetMoment(
      from: at,
      phase: DayPhase.at(WallTime(local.hour, local.minute)),
      guestIds: guests,
      message: message ?? messageAt(at, guests.length),
      eventId: eventOn?.call(date),
    );
  }

  final first = math.max(0, starts.lastIndexWhere((at) => !at.isAfter(now)));
  final moments = <WidgetMoment>[];
  for (final at in starts.skip(first)) {
    final moment = momentAt(at);
    if (moments.lastOrNull?._looksLike(moment) ?? false) continue;
    moments.add(moment);
  }
  return moments..add(momentAt(end, HomeWidgetStrings.away));
}

/// The nights that are not over yet and start before [end].
Iterable<PlannedNight> _nightsAhead(
  DateTime now,
  DateTime end,
  LocalTimeZone zone,
  SleepSchedule? schedule,
  PlannedNight? done,
) sync* {
  if (schedule == null) return;
  var from = now;
  while (true) {
    final night = schedule.currentOrNext(from, zone, lastSettled: done);
    if (!night.bedtime.isBefore(end)) return;
    yield night;
    from = night.wakeTime;
  }
}
