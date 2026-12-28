import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    dartPackageName: 'ni_night',
    kotlinOut: 'android/src/main/kotlin/com/solodevabu/ni_night/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.solodevabu.ni_night'),
  ),
)
enum MicrophonePermission {
  granted,

  /// Not allowed yet, but the app may ask.
  denied,

  /// Android no longer shows the question, so only the settings can change it.
  deniedForever,
}

enum RecordingStart {
  started,
  permissionMissing,

  /// Another app is using the microphone.
  microphoneBusy,
  storageFull,

  /// The plan ends in the past.
  alreadyOver,

  /// This phone or build cannot record.
  unsupported,
}

enum RecorderState {
  idle,
  recording,

  /// A call or another app has the microphone. Recording resumes by itself.
  paused,
}

enum SoundKind { snoring, speech }

enum ClipPlayback { finished, stopped, missing, failed, unsupported }

class PlanMessage {
  const new({
    required this.nightId,
    required this.untilMs,
    required this.maxClipBytes,
  });

  final String nightId;
  final int untilMs;
  final int maxClipBytes;
}

class SoundMessage {
  const new({
    required this.id,
    required this.nightId,
    required this.kind,
    required this.startMs,
    required this.durationMs,
    required this.confidence,
    this.clipPath,
  });

  final String id;
  final String nightId;
  final SoundKind kind;
  final int startMs;
  final int durationMs;
  final double confidence;
  final String? clipPath;
}

@HostApi()
abstract class NightHostApi {
  @async
  MicrophonePermission microphonePermission();

  @async
  MicrophonePermission requestMicrophone();

  @async
  RecordingStart start(PlanMessage plan);

  @async
  void stop();

  @async
  String? activeNight();

  Stream<RecorderState> states();

  @async
  List<SoundMessage> sounds(String nightId);

  @async
  ClipPlayback playClip(String soundId);

  @async
  void stopClip();

  @async
  void deleteClip(String soundId);

  @async
  void deleteNight(String nightId);

  @async
  void deleteAll();
}
