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

  /// Notices are switched off, so nothing would show that the microphone is on.
  noticeHidden,

  /// Another app is using the microphone.
  microphoneBusy,
  storageFull,

  /// The plan ends in the past.
  alreadyOver,

  /// Android only allows the microphone to an app that is on the screen.
  notInFront,

  /// This phone or build cannot record.
  unsupported,
}

enum RecorderState {
  idle,
  recording,

  /// A call or another app has the microphone. Recording resumes by itself.
  paused,
}

enum RecordingEnd {
  /// The night was over.
  finished,

  /// The app or the user stopped it, or another night began.
  stopped,

  /// Android or the phone's maker killed it, or the phone was off.
  interrupted,

  /// The user took the microphone permission away.
  permissionLost,
  storageFull,
}

enum SoundKind { snoring, speech }

enum ClipPlayback { finished, stopped, missing, failed, unsupported }

/// The words on the notice that Android shows while the night is recorded.
class RecordingNotice {
  const new({
    required this.title,
    required this.message,
    required this.actionLabel,
  });

  final String title;
  final String message;

  /// Stops recording.
  final String actionLabel;
}

class PlanMessage {
  const new({
    required this.nightId,
    required this.untilMs,
    required this.maxClipBytes,
    required this.notice,
  });

  final String nightId;
  final int untilMs;
  final int maxClipBytes;
  final RecordingNotice notice;
}

class ReportMessage {
  const new({
    required this.nightId,
    required this.startMs,
    required this.missedMs,
    this.endMs,
    this.end,
  });

  final String nightId;
  final int startMs;
  final int missedMs;
  final int? endMs;
  final RecordingEnd? end;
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
  bool canShowNotice();

  @async
  bool requestNotice();

  @async
  void openAppSettings();

  @async
  RecordingStart start(PlanMessage plan);

  @async
  void stop();

  @async
  String? activeNight();

  Stream<RecorderState> states();

  @async
  ReportMessage? report(String nightId);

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
