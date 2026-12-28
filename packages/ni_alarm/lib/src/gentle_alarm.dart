import 'package:flutter/foundation.dart' show immutable;
import 'package:ni_alarm/src/messages.g.dart';

/// A minute on the clock wherever the phone is, so the alarm still rings at
/// seven after the user travels or the clocks change.
@immutable
class WallTime {
  /// Throws if there is no such day or minute, which Android would refuse.
  new(this.year, this.month, this.day, this.hour, this.minute) {
    // DateTime turns 31 February into a day in March.
    final date = DateTime.utc(year, month, day, hour, minute);
    if (date.year != year ||
        date.month != month ||
        date.day != day ||
        date.hour != hour ||
        date.minute != minute) {
      throw ArgumentError('There is no ${toIso8601()}');
    }
  }

  final int year;
  final int month;
  final int day;
  final int hour;
  final int minute;

  /// Such as 2026-12-29T07:00.
  String toIso8601() {
    String pad(int value, [int width = 2]) => '$value'.padLeft(width, '0');
    return '${pad(year, 4)}-${pad(month)}-${pad(day)}'
        'T${pad(hour)}:${pad(minute)}';
  }

  @override
  bool operator ==(Object other) =>
      other is WallTime && other.toIso8601() == toIso8601();

  @override
  int get hashCode => Object.hash(year, month, day, hour, minute);

  @override
  String toString() => toIso8601();
}

@immutable
class AlarmPlan {
  const new({
    required this.nightId,
    required this.wakeAt,
    required this.text,
    this.ramp = const Duration(minutes: 1),
    this.snooze = const Duration(minutes: 9),
    this.maxSnoozes = 3,
    this.ringFor = const Duration(minutes: 10),
    this.vibrate = true,
  }) : assert(maxSnoozes >= 0, 'Snoozes cannot be negative');

  final String nightId;
  final WallTime wakeAt;
  final AlarmText text;

  /// How long the volume takes to rise from silent to full.
  final Duration ramp;
  final Duration snooze;
  final int maxSnoozes;

  /// How long it rings before it gives up and counts as missed.
  final Duration ringFor;

  /// Whether it also vibrates once the volume has risen.
  final bool vibrate;
}

@immutable
class AlarmStatus {
  const new({
    required this.phase,
    this.nightId,
    this.nextRing,
    this.snoozesLeft = 0,
    this.stoppedAt,
    this.missedAt,
  });

  final AlarmPhase phase;

  /// The night of the current alarm, or of the last one that was stopped
  /// or missed.
  final String? nightId;

  /// In UTC. Set while scheduled or snoozed. It moves when the time zone does.
  final DateTime? nextRing;

  /// How often the user may still snooze.
  final int snoozesLeft;

  /// In UTC. When the user stopped the last alarm, until a new one is set.
  final DateTime? stoppedAt;

  /// In UTC. When the last alarm rang, or should have rung, without an answer.
  /// Set until a new alarm is set.
  final DateTime? missedAt;

  @override
  bool operator ==(Object other) =>
      other is AlarmStatus &&
      other.phase == phase &&
      other.nightId == nightId &&
      other.nextRing == nextRing &&
      other.snoozesLeft == snoozesLeft &&
      other.stoppedAt == stoppedAt &&
      other.missedAt == missedAt;

  @override
  int get hashCode =>
      Object.hash(phase, nightId, nextRing, snoozesLeft, stoppedAt, missedAt);

  @override
  String toString() =>
      'AlarmStatus($phase, $nightId, next $nextRing, '
      '$snoozesLeft snoozes left, stopped $stoppedAt, missed $missedAt)';
}

/// One alarm that starts silent and slowly gets louder.
///
/// The phone keeps the alarm, not Flutter, so it rings when the app is killed
/// and after a restart. If the phone was off at the time, the alarm rings when
/// it starts within [AlarmPlan.ringFor], and is missed after that. If a new
/// time zone jumps past the wall time, the alarm rings at once. If a wrong
/// clock made it count as missed, it is set again once the clock is right.
abstract interface class GentleAlarm {
  Future<Set<AlarmPermission>> missingPermissions();

  /// Opens the system question or settings page. Returns false if there is
  /// none. Check [missingPermissions] again when the app is back in front.
  Future<bool> requestPermission(AlarmPermission permission);

  /// What would keep the alarm silent if it rang now. Do Not Disturb can also
  /// be set up to hold back alarms alone, which Android does not tell apps.
  Future<Set<AlarmSilence>> silences();

  /// Sets the alarm. The one before is replaced only if this one is set. Throws
  /// if the phone cannot save it, such as when its storage is full.
  Future<AlarmScheduling> schedule(AlarmPlan plan);

  /// Forgets the alarm, ringing or not. Keeps when the last one was stopped or
  /// missed.
  Future<void> cancel();

  /// Returns false if the alarm is not ringing or has no snoozes left.
  Future<bool> snooze();

  /// Stops an alarm that is ringing or snoozed, and notes the time. Does
  /// nothing in any other phase. The button on the ringing alarm does the same
  /// and opens the app, so that it can end the night.
  Future<void> stop();

  /// The current status, then every change.
  Stream<AlarmStatus> statuses();
}
