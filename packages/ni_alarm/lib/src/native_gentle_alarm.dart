import 'package:ni_alarm/src/gentle_alarm.dart';
import 'package:ni_alarm/src/messages.g.dart';

/// The phone's own alarm.
class NativeGentleAlarm implements GentleAlarm {
  new([AlarmHostApi? host]) : _host = host ?? AlarmHostApi();

  final AlarmHostApi _host;

  @override
  Future<Set<AlarmPermission>> missingPermissions() async =>
      (await _host.missingPermissions()).toSet();

  @override
  Future<bool> requestPermission(AlarmPermission permission) =>
      _host.requestPermission(permission);

  @override
  Future<Set<AlarmSilence>> silences() async =>
      (await _host.silences()).toSet();

  @override
  Future<AlarmScheduling> schedule(AlarmPlan plan) => _host.schedule(
    PlanMessage(
      nightId: plan.nightId,
      localTime: plan.wakeAt.toIso8601(),
      rampMs: plan.ramp.inMilliseconds,
      snoozeMs: plan.snooze.inMilliseconds,
      maxSnoozes: plan.maxSnoozes,
      ringForMs: plan.ringFor.inMilliseconds,
      vibrate: plan.vibrate,
      text: plan.text,
    ),
  );

  @override
  Future<void> cancel() => _host.cancel();

  @override
  Future<bool> snooze() => _host.snooze();

  @override
  Future<void> stop() => _host.stop();

  @override
  Stream<AlarmStatus> statuses() => _host.statuses().map(
    (status) => AlarmStatus(
      phase: status.phase,
      nightId: status.nightId,
      nextRing: _instant(status.nextRingMs),
      snoozesLeft: status.snoozesLeft,
      stoppedAt: _instant(status.stoppedMs),
      missedAt: _instant(status.missedMs),
    ),
  );

  DateTime? _instant(int? ms) =>
      ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
}
