import 'dart:async';

import 'package:ni_night/src/messages.g.dart';
import 'package:ni_night/src/night_recorder.dart';

/// Records nothing. Tests and builds without native code make the sounds
/// through [hear].
class FakeNightRecorder implements NightRecorder {
  new({required this.now});

  final DateTime Function() now;

  MicrophonePermission permission = MicrophonePermission.denied;

  /// What the user answers when asked for the microphone.
  MicrophonePermission answer = MicrophonePermission.granted;

  /// Set to refuse every start for this reason.
  RecordingStart? startProblem;

  RecordingPlan? _plan;
  RecorderState _state = RecorderState.idle;
  final List<NightSound> _sounds = [];
  final _controller = StreamController<RecorderState>.broadcast(sync: true);
  Completer<ClipPlayback>? _playback;
  int _nextId = 1;

  /// The sleeper makes a sound. Returns null if nothing is recording.
  NightSound? hear(
    SoundKind kind, {
    Duration duration = const Duration(seconds: 4),
    double confidence = 0.9,
  }) {
    tick();
    if (_state != RecorderState.recording) return null;
    final id = 'sound-${_nextId++}';
    final sound = NightSound(
      id: id,
      nightId: _plan!.nightId,
      kind: kind,
      start: now().toUtc(),
      duration: duration,
      confidence: confidence,
      clipPath: '/fake/clips/$id.wav',
    );
    _sounds.add(sound);
    return sound;
  }

  /// Another app takes the microphone, or gives it back.
  void setInterrupted({required bool interrupted}) {
    tick();
    if (_plan == null) return;
    _setState(interrupted ? RecorderState.paused : RecorderState.recording);
  }

  /// The clip that is playing reaches its end.
  void finishClip() => _endPlayback(ClipPlayback.finished);

  /// Notices that time has passed.
  void tick() {
    final plan = _plan;
    if (plan != null && !now().isBefore(plan.until)) _finish();
  }

  void _finish() {
    _plan = null;
    _setState(RecorderState.idle);
  }

  void _setState(RecorderState state) {
    if (state == _state) return;
    _state = state;
    _controller.add(state);
  }

  void _endPlayback(ClipPlayback result) {
    _playback?.complete(result);
    _playback = null;
  }

  @override
  Future<MicrophonePermission> microphonePermission() async => permission;

  @override
  Future<MicrophonePermission> requestMicrophone() async {
    if (permission == MicrophonePermission.denied) permission = answer;
    return permission;
  }

  @override
  Future<RecordingStart> start(RecordingPlan plan) async {
    tick();
    if (startProblem case final problem?) return problem;
    if (permission != MicrophonePermission.granted) {
      return RecordingStart.permissionMissing;
    }
    if (!now().isBefore(plan.until)) return RecordingStart.alreadyOver;
    _plan = plan;
    _setState(RecorderState.recording);
    return RecordingStart.started;
  }

  @override
  Future<void> stop() async => _finish();

  @override
  Future<String?> activeNight() async {
    tick();
    return _plan?.nightId;
  }

  @override
  Stream<RecorderState> states() => Stream.multi((listener) {
    tick();
    listener.add(_state);
    final changes = _controller.stream.listen(listener.add);
    listener.onCancel = changes.cancel;
  });

  @override
  Future<List<NightSound>> sounds(String nightId) async => [
    for (final sound in _sounds)
      if (sound.nightId == nightId) sound,
  ];

  @override
  Future<ClipPlayback> playClip(String soundId) async {
    _endPlayback(ClipPlayback.stopped);
    final hasClip = _sounds.any(
      (sound) => sound.id == soundId && sound.clipPath != null,
    );
    if (!hasClip) return ClipPlayback.missing;
    final playback = _playback = Completer<ClipPlayback>();
    return await playback.future;
  }

  @override
  Future<void> stopClip() async => _endPlayback(ClipPlayback.stopped);

  @override
  Future<void> deleteClip(String soundId) async {
    final index = _sounds.indexWhere((sound) => sound.id == soundId);
    if (index < 0) return;
    _endPlayback(ClipPlayback.stopped);
    final sound = _sounds[index];
    _sounds[index] = NightSound(
      id: sound.id,
      nightId: sound.nightId,
      kind: sound.kind,
      start: sound.start,
      duration: sound.duration,
      confidence: sound.confidence,
    );
  }

  @override
  Future<void> deleteNight(String nightId) async {
    _endPlayback(ClipPlayback.stopped);
    _sounds.removeWhere((sound) => sound.nightId == nightId);
  }

  @override
  Future<void> deleteAll() async {
    _endPlayback(ClipPlayback.stopped);
    _sounds.clear();
  }
}
