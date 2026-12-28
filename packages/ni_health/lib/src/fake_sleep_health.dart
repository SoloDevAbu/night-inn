import 'package:ni_health/src/messages.g.dart';
import 'package:ni_health/src/sleep_health.dart';

/// A health store in memory. Add sleep from other apps to [sessions].
class FakeSleepHealth implements SleepHealth {
  HealthAvailability available = HealthAvailability.available;
  final Set<HealthPermission> granted = {};

  /// What the user agrees to when asked.
  Set<HealthPermission> grantsWhenAsked = {...HealthPermission.values};

  /// How often the settings of Health Connect were opened.
  int settingsOpened = 0;

  /// Set to make everything fail for this reason.
  HealthProblem? problem;

  /// Set to make only reading fail for this reason.
  HealthProblem? readProblem;

  /// Runs before each write. Return a problem to refuse that session.
  Future<HealthProblem?> Function(HealthSleepSession session)? beforeWrite;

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
  Future<HealthGrants> grantedPermissions() async => _grants();

  @override
  Future<HealthGrants> requestPermissions(
    Set<HealthPermission> permissions,
  ) async {
    if (_grants() case final HealthGrantsFailed failed) return failed;
    granted.addAll(permissions.intersection(grantsWhenAsked));
    return _grants();
  }

  HealthGrants _grants() {
    if (available != HealthAvailability.available) {
      return const HealthGrantsFailed(HealthProblem.unavailable);
    }
    return switch (problem) {
      null => HealthGranted({...granted}),
      final problem => HealthGrantsFailed(problem),
    };
  }

  @override
  Future<bool> openSettings() async {
    if (available != HealthAvailability.available) return false;
    settingsOpened++;
    return true;
  }

  @override
  Future<HealthRead> readSleep(DateTime from, DateTime to) async {
    if (_problemFor(HealthPermission.readSleep) ?? readProblem
        case final problem?) {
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
    if (await beforeWrite?.call(session) case final problem?) return problem;
    sessions.removeWhere((it) => it.fromNightInn && it.id == session.id);
    sessions.add(
      HealthSleepSession(
        id: session.id,
        start: session.start.toUtc(),
        end: session.end.toUtc(),
        startOffset: session.startOffset,
        endOffset: session.endOffset,
        awake: session.awake,
      ),
    );
    return null;
  }

  @override
  Future<HealthProblem?> deleteAllSleep() async {
    if (_problemFor(HealthPermission.writeSleep) case final problem?) {
      return problem;
    }
    sessions.removeWhere((session) => session.fromNightInn);
    return null;
  }
}
