import 'package:ni_health/src/messages.g.dart';
import 'package:ni_health/src/sleep_health.dart';

/// Health Connect.
class NativeSleepHealth implements SleepHealth {
  new([HealthHostApi? host]) : _host = host ?? HealthHostApi();

  final HealthHostApi _host;

  @override
  Future<HealthAvailability> availability() => _host.availability();

  @override
  Future<bool> openInstallPage() => _host.openInstallPage();

  @override
  Future<Set<HealthPermission>> grantedPermissions() async =>
      (await _host.grantedPermissions()).toSet();

  @override
  Future<Set<HealthPermission>> requestPermissions(
    Set<HealthPermission> permissions,
  ) async => (await _host.requestPermissions(permissions.toList())).toSet();

  @override
  Future<bool> openSettings() => _host.openSettings();

  @override
  Future<HealthRead> readSleep(DateTime from, DateTime to) async {
    final result = await _host.readSleep(
      from.millisecondsSinceEpoch,
      to.millisecondsSinceEpoch,
    );
    if (result.problem case final problem?) return HealthReadFailed(problem);
    return HealthSleep([
      for (final session in result.sessions)
        HealthSleepSession(
          id: session.id,
          start: _instant(session.startMs),
          end: _instant(session.endMs),
          startOffset: _offset(session.startOffsetMinutes),
          endOffset: _offset(session.endOffsetMinutes),
          awake: [
            for (final pause in session.awake)
              (start: _instant(pause.startMs), end: _instant(pause.endMs)),
          ],
          fromNightInn: session.fromNightInn,
        ),
    ]);
  }

  @override
  Future<HealthProblem?> writeSleep(HealthSleepSession session) =>
      _host.writeSleep(
        SessionMessage(
          id: session.id,
          startMs: session.start.millisecondsSinceEpoch,
          endMs: session.end.millisecondsSinceEpoch,
          startOffsetMinutes: session.startOffset?.inMinutes,
          endOffsetMinutes: session.endOffset?.inMinutes,
          awake: [
            for (final pause in session.awake)
              AwakeMessage(
                startMs: pause.start.millisecondsSinceEpoch,
                endMs: pause.end.millisecondsSinceEpoch,
              ),
          ],
          fromNightInn: true,
        ),
      );

  @override
  Future<HealthProblem?> deleteAllSleep() => _host.deleteAllSleep();

  @override
  Future<bool> takePrivacyRequest() => _host.takePrivacyRequest();

  DateTime _instant(int ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

  Duration? _offset(int? minutes) =>
      minutes == null ? null : Duration(minutes: minutes);
}
