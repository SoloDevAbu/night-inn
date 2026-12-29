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

  bool noticeAllowed = true;

  /// What the user answers when asked for notices.
  bool noticeAnswer = true;

  /// Set to refuse every start for this reason.
  RecordingStart? startProblem;

  /// How long [stop] takes. The real one first finishes reading the microphone.
  Duration stopTime = Duration.zero;

  /// The sound that is playing, if any.
  String? get playingId => _playingId;

  /// Whether the app sent the user to the phone's settings.
  bool settingsOpened = false;

  /// Where the clips of [hear] are said to be.
  String clipFolder = '/fake/clips';

  RecordingPlan? _plan;
  RecorderState _state = RecorderState.idle;
  DateTime? _pausedAt;
  final Map<String, RecordingReport> _reports = {};
  final List<NightSound> _sounds = [];
  final _controller = StreamController<RecorderState>.broadcast(sync: true);
  Completer<ClipPlayback>? _playback;
  String? _playingId;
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
      clipPath: '$clipFolder/$id.wav',
    );
    _sounds.add(sound);
    return sound;
  }

  /// Another app takes the microphone, or gives it back.
  void setInterrupted({required bool interrupted}) {
    tick();
    if (_plan == null) return;
    if (interrupted) {
      _pausedAt ??= now();
    } else {
      _countPause(now());
    }
    _setState(interrupted ? RecorderState.paused : RecorderState.recording);
  }

  /// Recording ends in a way that the user did not choose.
  void breakOff(RecordingEnd reason) {
    tick();
    _finish(reason, now());
  }

  void _countPause(DateTime until) {
    final pausedAt = _pausedAt;
    if (pausedAt == null) return;
    _pausedAt = null;
    _change(_plan!.nightId, missed: until.difference(pausedAt));
  }

  /// Leaves the end out while the night is recorded.
  void _change(
    String nightId, {
    Duration missed = Duration.zero,
    DateTime? endedAt,
    RecordingEnd? end,
  }) {
    final report = _reports[nightId]!;
    _reports[nightId] = RecordingReport(
      nightId: nightId,
      start: report.start,
      missed: report.missed + missed,
      endedAt: endedAt?.toUtc(),
      end: end,
    );
  }

  /// The clip that is playing reaches its end.
  void finishClip() => _endPlayback(ClipPlayback.finished);

  /// Notices that time has passed.
  void tick() {
    final plan = _plan;
    if (plan != null && !now().isBefore(plan.until)) {
      _finish(RecordingEnd.finished, plan.until);
    }
  }

  void _finish(RecordingEnd end, DateTime at) {
    final plan = _plan;
    if (plan == null) return;
    _countPause(at);
    _change(plan.nightId, endedAt: at, end: end);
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
    _playingId = null;
  }

  /// Stops the clip if it was deleted.
  void _stopDeletedClip() {
    if (!_sounds.any((sound) => sound.id == _playingId && _hasClip(sound))) {
      _endPlayback(ClipPlayback.stopped);
    }
  }

  bool _hasClip(NightSound sound) => sound.clipPath != null;

  @override
  Future<MicrophonePermission> microphonePermission() async => permission;

  @override
  Future<MicrophonePermission> requestMicrophone() async {
    if (permission == MicrophonePermission.denied) permission = answer;
    return permission;
  }

  @override
  Future<bool> canShowNotice() async => noticeAllowed;

  @override
  Future<bool> requestNotice() async => noticeAllowed = noticeAnswer;

  @override
  Future<void> openAppSettings() async => settingsOpened = true;

  @override
  Future<RecordingStart> start(RecordingPlan plan) async {
    tick();
    if (startProblem case final problem?) return problem;
    if (permission != MicrophonePermission.granted) {
      return RecordingStart.permissionMissing;
    }
    if (!noticeAllowed) return RecordingStart.noticeHidden;
    if (!now().isBefore(plan.until)) return RecordingStart.alreadyOver;
    if (_plan?.nightId != plan.nightId) _finish(RecordingEnd.stopped, now());
    if (_reports[plan.nightId] case final report?) {
      final endedAt = report.endedAt;
      _change(
        plan.nightId,
        missed: endedAt == null ? Duration.zero : now().difference(endedAt),
      );
    } else {
      _reports[plan.nightId] = RecordingReport(
        nightId: plan.nightId,
        start: now().toUtc(),
      );
    }
    _plan = plan;
    _countPause(now());
    _setState(RecorderState.recording);
    return RecordingStart.started;
  }

  @override
  Future<void> stop() async {
    if (stopTime > Duration.zero) await Future<void>.delayed(stopTime);
    tick();
    _finish(RecordingEnd.stopped, now());
  }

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
  Future<RecordingReport?> report(String nightId) async {
    tick();
    return _reports[nightId];
  }

  @override
  Future<List<NightSound>> sounds(String nightId) async => [
    for (final sound in _sounds)
      if (sound.nightId == nightId) sound,
  ];

  @override
  Future<ClipPlayback> playClip(String soundId) async {
    _endPlayback(ClipPlayback.stopped);
    final hasClip = _sounds.any(
      (sound) => sound.id == soundId && _hasClip(sound),
    );
    if (!hasClip) return ClipPlayback.missing;
    _playingId = soundId;
    final playback = _playback = Completer<ClipPlayback>();
    return await playback.future;
  }

  @override
  Future<void> stopClip() async => _endPlayback(ClipPlayback.stopped);

  @override
  Future<void> deleteClip(String soundId) async {
    final index = _sounds.indexWhere((sound) => sound.id == soundId);
    if (index < 0) return;
    final sound = _sounds[index];
    _sounds[index] = NightSound(
      id: sound.id,
      nightId: sound.nightId,
      kind: sound.kind,
      start: sound.start,
      duration: sound.duration,
      confidence: sound.confidence,
    );
    _stopDeletedClip();
  }

  @override
  Future<void> deleteNight(String nightId) async {
    tick();
    if (_plan?.nightId == nightId) _finish(RecordingEnd.stopped, now());
    _reports.remove(nightId);
    _sounds.removeWhere((sound) => sound.nightId == nightId);
    _stopDeletedClip();
  }

  @override
  Future<void> deleteAll() async {
    await stop();
    _reports.clear();
    _sounds.clear();
    _stopDeletedClip();
  }
}
