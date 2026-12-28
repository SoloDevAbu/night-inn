import 'dart:async';

import 'package:ni_sounds/src/ambient_player.dart';
import 'package:ni_sounds/src/messages.g.dart';

/// Plays in silence. [volumes] shows what the user would hear.
class FakeAmbientPlayer implements AmbientPlayer {
  new({required this.now});

  final DateTime Function() now;

  /// Set to refuse every start for this reason.
  AmbientStart? startProblem;

  Map<AmbientSound, double> _volumes = const {};
  DateTime? _stopAt;
  AmbientState _state = AmbientState.stopped;
  final _controller = StreamController<AmbientState>.broadcast(sync: true);

  /// The mix that is playing, or empty.
  Map<AmbientSound, double> get volumes => _volumes;

  /// A call starts or ends.
  void setInterrupted({required bool interrupted}) {
    tick();
    if (_state == AmbientState.stopped) return;
    _setState(interrupted ? AmbientState.paused : AmbientState.playing);
  }

  /// Notices that time has passed.
  void tick() {
    final stopAt = _stopAt;
    if (stopAt != null && !now().isBefore(stopAt)) _finish();
  }

  void _finish() {
    _volumes = const {};
    _stopAt = null;
    _setState(AmbientState.stopped);
  }

  void _setState(AmbientState state) {
    if (state == _state) return;
    _state = state;
    _controller.add(state);
  }

  @override
  Future<AmbientStart> play(Map<AmbientSound, double> volumes) async {
    checkVolumes(volumes);
    tick();
    if (startProblem case final problem?) return problem;
    _volumes = Map.unmodifiable(volumes);
    if (_state == AmbientState.stopped) _setState(AmbientState.playing);
    return AmbientStart.playing;
  }

  @override
  Future<void> setSleepTimer(Duration? stopAfter) async {
    tick();
    if (_state == AmbientState.stopped) return;
    _stopAt = stopAfter == null ? null : now().add(stopAfter);
  }

  @override
  Future<void> stop() async => _finish();

  @override
  Stream<AmbientState> states() => Stream.multi((listener) {
    tick();
    listener.add(_state);
    final changes = _controller.stream.listen(listener.add);
    listener.onCancel = changes.cancel;
  });
}
