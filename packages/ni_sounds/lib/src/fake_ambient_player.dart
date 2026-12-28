import 'dart:async';

import 'package:ni_sounds/src/ambient_player.dart';
import 'package:ni_sounds/src/messages.g.dart';

/// Plays in silence.
class FakeAmbientPlayer implements AmbientPlayer {
  new({required this.now});

  final DateTime Function() now;

  /// Set to refuse every start for this reason.
  AmbientStart? startProblem;

  /// The words that the user would see while sounds play.
  AmbientNotice? notice;

  AmbientStatus _status = _stopped;
  final _controller = StreamController<AmbientStatus>.broadcast(sync: true);

  static const _stopped = AmbientStatus(state: AmbientState.stopped);

  /// A call starts or ends.
  void setInterrupted({required bool interrupted}) {
    tick();
    if (_status.state == AmbientState.stopped) return;
    _set(
      AmbientStatus(
        state: interrupted ? AmbientState.paused : AmbientState.playing,
        volumes: _status.volumes,
        stopsAt: _status.stopsAt,
      ),
    );
  }

  /// Notices that time has passed.
  void tick() {
    final stopsAt = _status.stopsAt;
    if (stopsAt != null && !now().isBefore(stopsAt)) _set(_stopped);
  }

  void _set(AmbientStatus status) {
    if (status == _status) return;
    _status = status;
    _controller.add(status);
  }

  @override
  Future<AmbientStart> play(
    Map<AmbientSound, double> volumes, {
    required AmbientNotice notice,
  }) async {
    checkVolumes(volumes);
    tick();
    if (startProblem case final problem?) return problem;
    this.notice = notice;
    _set(
      AmbientStatus(
        state: _status.state == AmbientState.paused
            ? AmbientState.paused
            : AmbientState.playing,
        volumes: Map.unmodifiable(volumes),
        stopsAt: _status.stopsAt,
      ),
    );
    return AmbientStart.playing;
  }

  @override
  Future<void> setSleepTimer(Duration? stopAfter) async {
    tick();
    if (_status.state == AmbientState.stopped) return;
    _set(
      AmbientStatus(
        state: _status.state,
        volumes: _status.volumes,
        stopsAt: stopAfter == null ? null : now().add(stopAfter).toUtc(),
      ),
    );
  }

  @override
  Future<void> stop() async => _set(_stopped);

  @override
  Stream<AmbientStatus> statuses() => Stream.multi((listener) {
    tick();
    listener.add(_status);
    final changes = _controller.stream.listen(listener.add);
    listener.onCancel = changes.cancel;
  });
}
