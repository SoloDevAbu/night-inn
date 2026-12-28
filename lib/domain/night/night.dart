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

/// One night, from opening the inn to closing it in the morning.
final class Night extends Value {
  new({
    required this.id,
    required this.plan,
    required DateTime openedAt,
    DateTime? closedAt,
    this.awake = Duration.zero,
    List<NightEvent> events = const [],
  }) : openedAt = requireUtc(openedAt, 'openedAt'),
       closedAt = closedAt == null ? null : requireUtc(closedAt, 'closedAt'),
       events = List.unmodifiable(events) {
    if (closedAt != null && closedAt.isBefore(openedAt)) {
      throw ArgumentError('The inn cannot close before it opens');
    }
    if (awake.isNegative) throw ArgumentError.value(awake, 'awake');
  }

  /// Openings this close together are one slip, such as a double tap.
  static const sameOpening = Duration(minutes: 1);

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
  final DateTime openedAt;
  final DateTime? closedAt;

  /// Time in between that the user was up.
  final Duration awake;

  /// In the order they were recorded. The phone's clock can be changed during
  /// the night, so their times may go backwards.
  final List<NightEvent> events;

  bool get isOpen => closedAt == null;

  Night _copy({
    required DateTime? closedAt,
    Duration? awake,
    List<NightEvent>? events,
  }) => Night(
    id: id,
    plan: plan,
    openedAt: openedAt,
    closedAt: closedAt,
    awake: awake ?? this.awake,
    events: events ?? this.events,
  );

  Night withEvent(NightEvent event) {
    if (!isOpen) throw StateError('The inn is already closed');
    return _copy(closedAt: null, events: [...events, event]);
  }

  /// Closes the inn. If the phone's clock was turned back past the opening, the
  /// night counts as having no length.
  Night close(DateTime at) {
    if (!isOpen) throw StateError('The inn is already closed');
    requireUtc(at, 'at');
    return _copy(closedAt: at.isBefore(openedAt) ? openedAt : at);
  }

  /// Goes back to sleep after closing too soon. The gap counts as awake.
  Night reopen(DateTime at) {
    final closed = closedAt;
    if (closed == null) throw StateError('The inn is already open');
    final gap = requireUtc(at, 'at').difference(closed);
    return _copy(closedAt: null, awake: gap.isNegative ? awake : awake + gap);
  }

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

  /// How often the user slipped. An emergency unlock has no price: whatever is
  /// opened after it is not counted.
  int get slips {
    var count = 0;
    DateTime? last;
    for (final event in events) {
      switch (event) {
        case EmergencyUnlocked():
          return count;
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
  Duration get timeAsleep {
    final closed = closedAt;
    if (closed == null) return Duration.zero;
    final earliest = plan.bedtime.subtract(earlyBed);
    final from = openedAt.isBefore(earliest) ? earliest : openedAt;
    final asleep = closed.difference(from) - awake;
    return asleep.isNegative ? Duration.zero : asleep;
  }

  @override
  List<Object?> get props => [id, plan, openedAt, closedAt, awake, events];
}
