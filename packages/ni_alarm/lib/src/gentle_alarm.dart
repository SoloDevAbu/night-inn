import 'package:flutter/foundation.dart' show immutable;
import 'package:ni_alarm/src/messages.g.dart';

/// A minute on the clock wherever the phone is, so the alarm still rings at
/// seven after the user travels or the clocks change.
@immutable
class WallTime {
  const new(this.year, this.month, this.day, this.hour, this.minute)
    : assert(month >= 1 && month <= 12, 'No such month'),
      assert(day >= 1 && day <= 31, 'No such day'),
      assert(hour >= 0 && hour < 24, 'No such hour'),
      assert(minute >= 0 && minute < 60, 'No such minute');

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
  }) : assert(maxSnoozes >= 0, 'Snoozes cannot be negative');

  final String nightId;
  final WallTime wakeAt;
  final AlarmText text;

  /// How long the volume takes to rise from silent to full.
  final Duration ramp;
  final Duration snooze;
  final int maxSnoozes;
}

@immutable
class AlarmStatus {
  const new({required this.phase, this.nightId, this.nextRing, this.stoppedAt});

  final AlarmPhase phase;

  /// The night of the current alarm, or of the last one that was stopped.
  final String? nightId;

  /// In UTC. Set while scheduled or snoozed. It moves when the time zone does.
  final DateTime? nextRing;

  /// In UTC. When the user stopped the last alarm, until a new one is set.
  final DateTime? stoppedAt;

  @override
  bool operator ==(Object other) =>
      other is AlarmStatus &&
      other.phase == phase &&
      other.nightId == nightId &&
      other.nextRing == nextRing &&
      other.stoppedAt == stoppedAt;

  @override
  int get hashCode => Object.hash(phase, nightId, nextRing, stoppedAt);

  @override
  String toString() =>
      'AlarmStatus($phase, $nightId, next $nextRing, stopped $stoppedAt)';
}

/// One alarm that starts silent and slowly gets louder.
///
/// The phone keeps the alarm, not Flutter, so it rings when the app is killed
/// and after a restart.
abstract interface class GentleAlarm {
  Future<Set<AlarmPermission>> missingPermissions();

  /// Opens the system question or settings page. Returns false if there is
  /// none. Check [missingPermissions] again when the app is back in front.
  Future<bool> requestPermission(AlarmPermission permission);

  /// Sets the alarm. The one before is replaced only if this one is set.
  Future<AlarmScheduling> schedule(AlarmPlan plan);

  /// Forgets the alarm, ringing or not.
  Future<void> cancel();

  /// Returns false if the alarm is not ringing or has no snoozes left.
  Future<bool> snooze();

  /// Stops an alarm that is ringing or snoozed, and notes the time. Does
  /// nothing in any other phase.
  Future<void> stop();

  /// The current status, then every change.
  Stream<AlarmStatus> statuses();
}
