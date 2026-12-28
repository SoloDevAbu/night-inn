import 'package:ni_health/ni_health.dart';

/// The [sessions] that other apps recorded, newest first.
///
/// A watch and its phone often both record the same night. Of sessions that
/// overlap, only the one with the most sleep is kept.
List<HealthSleepSession> sleepOfOthers(List<HealthSleepSession> sessions) {
  final longestFirst = [
    for (final session in sessions)
      if (!session.fromNightInn) session,
  ]..sort((a, b) => b.asleep.compareTo(a.asleep));
  final kept = <HealthSleepSession>[];
  for (final session in longestFirst) {
    final isDouble = kept.any(
      (other) =>
          session.start.isBefore(other.end) &&
          other.start.isBefore(session.end),
    );
    if (!isDouble) kept.add(session);
  }
  return kept..sort((a, b) => b.start.compareTo(a.start));
}
