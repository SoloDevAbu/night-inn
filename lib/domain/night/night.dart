import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';

/// Something the user did with the phone while the inn was open.
///
/// Never holds the name of an app. This reaches the game, sync and the morning
/// story, and app names must not.
sealed class NightEvent extends Value {
  new(DateTime at) : at = requireUtc(at, 'at');

  final DateTime at;

  @override
  List<Object?> get props => [at];
}

final class BlockedAppOpened extends NightEvent {
  new(super.at);
}

final class EmergencyUnlocked extends NightEvent {
  new(super.at);
}

/// A time during which the inn was open.
final class OpenStretch extends Value {
  new(DateTime from, [DateTime? to])
    : from = requireUtc(from, 'from'),
      to = to == null ? null : requireUtc(to, 'to') {
    if (to != null && to.isBefore(from)) {
      throw ArgumentError('The inn cannot close before it opens');
    }
  }

  final DateTime from;

  /// Null while the inn is still open.
  final DateTime? to;

  @override
  List<Object?> get props => [from, to];
}

/// One night, from opening the inn to closing it in the morning.
final class Night extends Value {
  new({
    required this.id,
    required this.plan,
    required List<OpenStretch> stretches,
    List<NightEvent> events = const [],
  }) : stretches = List.unmodifiable(stretches),
       events = List.unmodifiable(events) {
    if (stretches.isEmpty) throw ArgumentError('A night starts by opening');
    for (var i = 1; i < stretches.length; i++) {
      final closed = stretches[i - 1].to;
      if (closed == null || stretches[i].from.isBefore(closed)) {
        throw ArgumentError('Stretches must follow each other');
      }
    }
  }

  /// Opens the inn.
  factory open({
    required String id,
    required PlannedNight plan,
    required DateTime at,
  }) => Night(id: id, plan: plan, stretches: [OpenStretch(at)]);

  /// Openings this close together are one slip, such as a double tap.
  static const sameOpening = Duration(minutes: 1);

  /// An opening this short before an emergency unlock led to it: the button is
  /// on the block screen, so the user has to open an app to reach it. Wait this
  /// long after an opening before monsters come for it.
  static const unlockGrace = Duration(seconds: 30);

  /// The night may be settled this long before the planned wake time.
  static const earlyWake = Duration(minutes: 90);

  /// The inn may stay open this long after the planned wake time.
  static const lateWake = Duration(hours: 4);

  /// Sleep counts from this long before bedtime at the earliest.
  static const earlyBed = Duration(hours: 1);

  final String id;

  /// Copied from the schedule when the inn opened, so editing the schedule or
  /// changing time zone during the night does not move the goal.
  final PlannedNight plan;

  /// When the inn was open, in order. More than one if the user closed it,
  /// was up for a while and went back to sleep.
  final List<OpenStretch> stretches;

  /// In the order they were recorded. The phone's clock can be changed during
  /// the night, so their times may go backwards.
  final List<NightEvent> events;

  DateTime get openedAt => stretches.first.from;
  DateTime? get closedAt => stretches.last.to;
  bool get isOpen => closedAt == null;

  Night _copy({List<OpenStretch>? stretches, List<NightEvent>? events}) =>
      Night(
        id: id,
        plan: plan,
        stretches: stretches ?? this.stretches,
        events: events ?? this.events,
      );

  Night withEvent(NightEvent event) {
    if (!isOpen) throw StateError('The inn is already closed');
    return _copy(events: [...events, event]);
  }

  /// Closes the inn. If the phone's clock was turned back past the opening, the
  /// stretch counts as having no length.
  Night close(DateTime at) {
    if (!isOpen) throw StateError('The inn is already closed');
    final from = stretches.last.from;
    return _copy(
      stretches: [
        ...stretches.take(stretches.length - 1),
        OpenStretch(from, _latest(from, requireUtc(at, 'at'))),
      ],
    );
  }

  /// Goes back to sleep after closing too soon.
  Night reopen(DateTime at) {
    final closed = closedAt;
    if (closed == null) throw StateError('The inn is already open');
    return _copy(
      stretches: [
        ...stretches,
        OpenStretch(_latest(closed, requireUtc(at, 'at'))),
      ],
    );
  }

  /// Whether the night was opened while the phone's clock was ahead and [now]
  /// is right again. It could stay open for years, so discard it.
  ///
  /// If the night that really was under way is not over, open that one instead.
  /// If it is over, pass it to `Streak.excuse`, so that it does not count as
  /// missed. Never pass this night's own [plan], which lies in the future.
  bool isFromWrongClock(DateTime now) =>
      openedAt.difference(now) > const Duration(hours: 1);

  /// Closes a night that the user forgot, or that ended with a dead battery.
  /// Assumes that they woke up as planned. Returns null while it is too early.
  Night? closeIfOverdue(DateTime now) {
    if (!isOpen || now.isBefore(plan.wakeTime.add(lateWake))) return null;
    return close(plan.wakeTime);
  }

  /// Whether the morning may come. Someone who closes the inn at 3 AM can still
  /// go back to sleep, so their night is not over yet.
  bool canSettle(DateTime now) =>
      !isOpen && !now.isBefore(plan.wakeTime.subtract(earlyWake));

  /// How often the user slipped. An emergency unlock has no price: neither the
  /// opening that led to it nor whatever is opened after it is counted.
  int get slips {
    var count = 0;
    DateTime? last;
    for (final event in events) {
      switch (event) {
        case EmergencyUnlocked(:final at):
          final ledToUnlock =
              last != null && at.difference(last).abs() <= unlockGrace;
          return ledToUnlock ? count - 1 : count;
        case BlockedAppOpened(:final at):
          if (last == null || at.difference(last).abs() >= sameOpening) {
            count++;
            last = at;
          }
      }
    }
    return count;
  }

  /// How long the user slept. Zero while the inn is still open.
  ///
  /// Counts from [earlyBed] to [lateWake] at most, so a clock that jumps ahead
  /// before the inn closes cannot add years of sleep.
  Duration get timeAsleep {
    if (isOpen) return Duration.zero;
    final earliest = plan.bedtime.subtract(earlyBed);
    final latest = plan.wakeTime.add(lateWake);
    return stretches.fold(Duration.zero, (total, stretch) {
      final asleep = _earliest(
        stretch.to!,
        latest,
      ).difference(_latest(stretch.from, earliest));
      return asleep.isNegative ? total : total + asleep;
    });
  }

  /// How long after bedtime the inn was closed before the user last settled
  /// down. Counting the gaps means that opening the inn on time, leaving, and
  /// coming back hours later is a late night, while a short trip costs little.
  Duration get lateness {
    var late = Duration.zero;
    var closed = plan.bedtime;
    for (final stretch in stretches) {
      final gap = stretch.from.difference(closed);
      if (!gap.isNegative) late += gap;
      closed = _latest(closed, stretch.to ?? stretch.from);
    }
    return late;
  }

  @override
  List<Object?> get props => [id, plan, stretches, events];
}

DateTime _latest(DateTime a, DateTime b) => a.isAfter(b) ? a : b;

DateTime _earliest(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
