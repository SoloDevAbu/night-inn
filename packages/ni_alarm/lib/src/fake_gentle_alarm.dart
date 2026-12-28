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

  /// What [silences] answers.
  final Set<AlarmSilence> silencedBy = {};

  /// Set to make [schedule] throw.
  Exception? scheduleError;

  /// Set to refuse every alarm for this reason.
  AlarmScheduling? scheduleProblem;

  /// Every plan that was accepted, oldest first.
  final List<AlarmPlan> plans = [];

  AlarmPlan? _plan;
  int _snoozesLeft = 0;

  /// Whether the alarm was missed without ringing, so that a corrected clock
  /// brings it back.
  bool _canReturn = false;
  DateTime? _ringingSince;
  AlarmStatus _status = const AlarmStatus(phase: AlarmPhase.none);
  final _controller = StreamController<AlarmStatus>.broadcast(sync: true);

  static DateTime _inLocalZone(WallTime time) =>
      DateTime(time.year, time.month, time.day, time.hour, time.minute).toUtc();

  /// Notices that time has passed or that the time zone changed.
  void tick() {
    if (_canReturn) {
      final ring = toInstant(_plan!.wakeAt);
      if (now().isBefore(ring)) {
        _snoozesLeft = _plan!.maxSnoozes;
        _set(AlarmPhase.scheduled, nextRing: ring);
      }
    }
    if (_status.phase == AlarmPhase.scheduled) {
      final before = _status.nextRing!;
      final ring = toInstant(_plan!.wakeAt);
      final skipped = !now().isBefore(ring) && now().isBefore(before);
      _set(AlarmPhase.scheduled, nextRing: skipped ? now() : ring);
    }
    final since = _ringingSince ?? _status.nextRing;
    if (since == null || now().isBefore(since)) return;
    if (now().isBefore(since.add(_plan!.ringFor))) {
      _set(AlarmPhase.ringing);
      _ringingSince = since;
    } else {
      final hasRung = _status.phase != AlarmPhase.scheduled;
      _set(AlarmPhase.none, missedAt: since);
      _canReturn = !hasRung;
    }
  }

  void _set(
    AlarmPhase phase, {
    DateTime? nextRing,
    DateTime? stoppedAt,
    DateTime? missedAt,
  }) {
    _ringingSince = null;
    _canReturn = false;
    final status = AlarmStatus(
      phase: phase,
      nightId: _plan?.nightId,
      nextRing: nextRing?.toUtc(),
      snoozesLeft: phase == AlarmPhase.none ? 0 : _snoozesLeft,
      stoppedAt: stoppedAt?.toUtc(),
      missedAt: missedAt?.toUtc(),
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
  Future<Set<AlarmSilence>> silences() async => {...silencedBy};

  @override
  Future<AlarmScheduling> schedule(AlarmPlan plan) async {
    if (scheduleError case final error?) throw error;
    if (scheduleProblem case final problem?) return problem;
    if (!granted.contains(AlarmPermission.exactAlarms)) {
      return AlarmScheduling.permissionMissing;
    }
    final nextRing = toInstant(plan.wakeAt);
    if (!now().isBefore(nextRing)) return AlarmScheduling.alreadyPassed;
    plans.add(plan);
    _plan = plan;
    _snoozesLeft = plan.maxSnoozes;
    _set(AlarmPhase.scheduled, nextRing: nextRing);
    return AlarmScheduling.scheduled;
  }

  @override
  Future<void> cancel() async {
    tick();
    _canReturn = false;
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
        _snoozesLeft == 0) {
      return false;
    }
    _snoozesLeft--;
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
