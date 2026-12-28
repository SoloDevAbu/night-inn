import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:ni_health/src/messages.g.dart';

/// A time in UTC when the user was awake or out of bed.
typedef AwakeTime = ({DateTime start, DateTime end});

@immutable
class HealthSleepSession {
  new({
    required this.id,
    required this.start,
    required this.end,
    this.startOffset,
    this.endOffset,
    this.awake = const [],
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

  /// Breaks within the session, oldest first, without overlaps.
  final List<AwakeTime> awake;

  /// False for sleep that another app recorded.
  final bool fromNightInn;

  /// How long the user slept, without the breaks.
  Duration get asleep => awake.fold(
    end.difference(start),
    (asleep, pause) => asleep - pause.end.difference(pause.start),
  );

  @override
  bool operator ==(Object other) =>
      other is HealthSleepSession &&
      other.id == id &&
      other.start == start &&
      other.end == end &&
      other.startOffset == startOffset &&
      other.endOffset == endOffset &&
      listEquals(other.awake, awake) &&
      other.fromNightInn == fromNightInn;

  @override
  int get hashCode => Object.hash(
    id,
    start,
    end,
    startOffset,
    endOffset,
    Object.hashAll(awake),
    fromNightInn,
  );
}

sealed class HealthGrants {
  const new();
}

final class HealthGranted extends HealthGrants {
  const new(this.permissions);

  final Set<HealthPermission> permissions;
}

/// It is not known what is granted.
final class HealthGrantsFailed extends HealthGrants {
  const new(this.problem);

  final HealthProblem problem;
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

  Future<HealthGrants> grantedPermissions();

  /// Asks the user for what is missing of [permissions], and returns everything
  /// that is granted afterwards.
  ///
  /// After two refusals the phone stops asking and this returns at once. Offer
  /// [openSettings] then.
  Future<HealthGrants> requestPermissions(Set<HealthPermission> permissions);

  /// Opens Health Connect, where the user can change what Night Inn may do.
  /// Returns false if that is not possible.
  Future<bool> openSettings();

  /// Sleep that overlaps the time between [from] and [to].
  Future<HealthRead> readSleep(DateTime from, DateTime to);

  /// Saves a night, replacing the one that Night Inn saved with the same id.
  /// Returns null when it worked.
  Future<HealthProblem?> writeSleep(HealthSleepSession session);

  /// Deletes every night that Night Inn saved, and never the sleep of another
  /// app. Returns null when they are gone.
  Future<HealthProblem?> deleteAllSleep();
}
