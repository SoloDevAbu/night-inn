import 'package:ni_health/src/messages.g.dart';
import 'package:ni_health/src/sleep_health.dart';

/// A health store in memory. Add sleep from other apps to [sessions].
class FakeSleepHealth implements SleepHealth {
  HealthAvailability available = HealthAvailability.available;
  final Set<HealthPermission> granted = {};

  /// What the user agrees to when asked.
  Set<HealthPermission> grantsWhenAsked = {...HealthPermission.values};

  /// Set to make every read and write fail for this reason.
  HealthProblem? problem;

  final List<HealthSleepSession> sessions = [];

  HealthProblem? _problemFor(HealthPermission permission) {
    if (available != HealthAvailability.available) {
      return HealthProblem.unavailable;
    }
    if (!granted.contains(permission)) return HealthProblem.permissionMissing;
    return problem;
  }

  @override
  Future<HealthAvailability> availability() async => available;

  @override
  Future<bool> openInstallPage() async =>
      available != HealthAvailability.unsupported;

  @override
  Future<Set<HealthPermission>> grantedPermissions() async => {...granted};

  @override
  Future<Set<HealthPermission>> requestPermissions() async {
    if (available == HealthAvailability.available) {
      granted.addAll(grantsWhenAsked);
    }
    return {...granted};
  }

  @override
  Future<HealthRead> readSleep(DateTime from, DateTime to) async {
    if (_problemFor(HealthPermission.readSleep) case final problem?) {
      return HealthReadFailed(problem);
    }
    return HealthSleep(
      [
        for (final session in sessions)
          if (session.start.isBefore(to) && session.end.isAfter(from)) session,
      ]..sort((a, b) => a.start.compareTo(b.start)),
    );
  }

  @override
  Future<HealthProblem?> writeSleep(HealthSleepSession session) async {
    if (_problemFor(HealthPermission.writeSleep) case final problem?) {
      return problem;
    }
    _removeOwn(session.id);
    sessions.add(
      HealthSleepSession(
        id: session.id,
        start: session.start.toUtc(),
        end: session.end.toUtc(),
        startOffset: session.startOffset,
        endOffset: session.endOffset,
      ),
    );
    return null;
  }

  @override
  Future<HealthProblem?> deleteSleep(String id) async {
    if (_problemFor(HealthPermission.writeSleep) case final problem?) {
      return problem;
    }
    _removeOwn(id);
    return null;
  }

  void _removeOwn(String id) =>
      sessions.removeWhere((saved) => saved.fromNightInn && saved.id == id);
}
