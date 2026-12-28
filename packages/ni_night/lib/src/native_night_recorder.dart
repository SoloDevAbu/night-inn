import 'package:ni_night/src/messages.g.dart';
import 'package:ni_night/src/night_recorder.dart';

/// The phone's own recorder.
class NativeNightRecorder implements NightRecorder {
  new([NightHostApi? host]) : _host = host ?? NightHostApi();

  final NightHostApi _host;

  @override
  Future<MicrophonePermission> microphonePermission() =>
      _host.microphonePermission();

  @override
  Future<MicrophonePermission> requestMicrophone() => _host.requestMicrophone();

  @override
  Future<RecordingStart> start(RecordingPlan plan) => _host.start(
    PlanMessage(
      nightId: plan.nightId,
      untilMs: plan.until.millisecondsSinceEpoch,
      maxClipBytes: plan.maxClipBytes,
    ),
  );

  @override
  Future<void> stop() => _host.stop();

  @override
  Future<String?> activeNight() => _host.activeNight();

  @override
  Stream<RecorderState> states() => _host.states();

  @override
  Future<List<NightSound>> sounds(String nightId) async => [
    for (final sound in await _host.sounds(nightId))
      NightSound(
        id: sound.id,
        nightId: sound.nightId,
        kind: sound.kind,
        start: DateTime.fromMillisecondsSinceEpoch(sound.startMs, isUtc: true),
        duration: Duration(milliseconds: sound.durationMs),
        confidence: sound.confidence,
        clipPath: sound.clipPath,
      ),
  ];

  @override
  Future<ClipPlayback> playClip(String soundId) => _host.playClip(soundId);

  @override
  Future<void> stopClip() => _host.stopClip();

  @override
  Future<void> deleteClip(String soundId) => _host.deleteClip(soundId);

  @override
  Future<void> deleteNight(String nightId) => _host.deleteNight(nightId);

  @override
  Future<void> deleteAll() => _host.deleteAll();
}
