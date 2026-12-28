import 'dart:async';

import 'package:ni_alarm/src/gentle_alarm.dart';
import 'package:ni_alarm/src/messages.g.dart';

/// Rings silently when [tick] notices that it is time.
class FakeGentleAlarm implements GentleAlarm {
  new({required this.now, this.toInstant = _inLocalZone});

  final DateTime Function() now;

  /// Finds the instant of a wall time. Replace it to play a time zone change.
  DateTime Function(WallTime time) toInstant;

  final Set<AlarmPermission> granted = {...AlarmPermission.values};

  /// What the user does when asked for a permission.
  bool grantsWhenAsked = true;

  /// Set to refuse every alarm for this reason.
  AlarmScheduling? scheduleProblem;

  AlarmPlan? _plan;
  int _snoozes = 0;
  AlarmStatus _status = const AlarmStatus(phase: AlarmPhase.none);
  final _controller = StreamController<AlarmStatus>.broadcast(sync: true);

  static DateTime _inLocalZone(WallTime time) =>
      DateTime(time.year, time.month, time.day, time.hour, time.minute).toUtc();

  /// Notices that time has passed or that the time zone changed.
  void tick() {
    if (_status.phase == AlarmPhase.scheduled) {
      _set(AlarmPhase.scheduled, nextRing: toInstant(_plan!.wakeAt));
    }
    final nextRing = _status.nextRing;
    if (nextRing != null && !now().isBefore(nextRing)) _set(AlarmPhase.ringing);
  }

  void _set(AlarmPhase phase, {DateTime? nextRing, DateTime? stoppedAt}) {
    final status = AlarmStatus(
      phase: phase,
      nightId: _plan?.nightId,
      nextRing: nextRing?.toUtc(),
      stoppedAt: stoppedAt?.toUtc(),
    );
    if (status == _status) return;
    _status = status;
    _controller.add(status);
  }

  @override
  Future<Set<AlarmPermission>> missingPermissions() async =>
      AlarmPermission.values.toSet().difference(granted);

  @override
  Future<bool> requestPermission(AlarmPermission permission) async {
    if (grantsWhenAsked) granted.add(permission);
    return true;
  }

  @override
  Future<AlarmScheduling> schedule(AlarmPlan plan) async {
    if (scheduleProblem case final problem?) return problem;
    if (!granted.contains(AlarmPermission.exactAlarms)) {
      return AlarmScheduling.permissionMissing;
    }
    final nextRing = toInstant(plan.wakeAt);
    if (!now().isBefore(nextRing)) return AlarmScheduling.alreadyPassed;
    _plan = plan;
    _snoozes = 0;
    _set(AlarmPhase.scheduled, nextRing: nextRing);
    return AlarmScheduling.scheduled;
  }

  @override
  Future<void> cancel() async {
    if (_status.phase == AlarmPhase.none) return;
    _plan = null;
    _set(AlarmPhase.none);
  }

  @override
  Future<bool> snooze() async {
    tick();
    final plan = _plan;
    if (_status.phase != AlarmPhase.ringing ||
        plan == null ||
        _snoozes >= plan.maxSnoozes) {
      return false;
    }
    _snoozes++;
    _set(AlarmPhase.snoozed, nextRing: now().add(plan.snooze));
    return true;
  }

  @override
  Future<void> stop() async {
    tick();
    if (_status.phase case AlarmPhase.ringing || AlarmPhase.snoozed) {
      _set(AlarmPhase.none, stoppedAt: now());
    }
  }

  @override
  Stream<AlarmStatus> statuses() => Stream.multi((listener) {
    tick();
    listener.add(_status);
    final changes = _controller.stream.listen(listener.add);
    listener.onCancel = changes.cancel;
  });
}
