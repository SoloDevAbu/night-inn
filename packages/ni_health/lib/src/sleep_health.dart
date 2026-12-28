import 'package:flutter/foundation.dart' show immutable;
import 'package:ni_health/src/messages.g.dart';

@immutable
class HealthSleepSession {
  new({
    required this.id,
    required this.start,
    required this.end,
    this.startOffset,
    this.endOffset,
    this.fromNightInn = true,
  }) : assert(start.isBefore(end), 'Sleep must end after it starts');

  /// Chosen by whoever wrote it. Night Inn uses its night id.
  final String id;

  /// In UTC, like [end].
  final DateTime start;
  final DateTime end;

  /// The time zone offset at each moment, if known.
  final Duration? startOffset;
  final Duration? endOffset;

  /// False for sleep that another app recorded.
  final bool fromNightInn;

  @override
  bool operator ==(Object other) =>
      other is HealthSleepSession &&
      other.id == id &&
      other.start == start &&
      other.end == end &&
      other.startOffset == startOffset &&
      other.endOffset == endOffset &&
      other.fromNightInn == fromNightInn;

  @override
  int get hashCode =>
      Object.hash(id, start, end, startOffset, endOffset, fromNightInn);
}

sealed class HealthRead {
  const new();
}

final class HealthSleep extends HealthRead {
  const new(this.sessions);

  /// Oldest first.
  final List<HealthSleepSession> sessions;
}

final class HealthReadFailed extends HealthRead {
  const new(this.problem);

  final HealthProblem problem;
}

/// The phone's shared health store, used only after the user agrees.
abstract interface class SleepHealth {
  Future<HealthAvailability> availability();

  /// Opens the store page of Health Connect. Returns false if there is none.
  Future<bool> openInstallPage();

  Future<Set<HealthPermission>> grantedPermissions();

  /// Asks the user, and returns what is granted afterwards.
  Future<Set<HealthPermission>> requestPermissions();

  /// Sleep that overlaps the time between [from] and [to].
  Future<HealthRead> readSleep(DateTime from, DateTime to);

  /// Saves a night, replacing the one that Night Inn saved with the same id.
  /// Returns null when it worked.
  Future<HealthProblem?> writeSleep(HealthSleepSession session);

  /// Deletes a night that Night Inn saved. Returns null when it is gone.
  Future<HealthProblem?> deleteSleep(String id);
}
