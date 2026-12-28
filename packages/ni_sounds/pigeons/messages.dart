import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    dartPackageName: 'ni_sounds',
    kotlinOut: 'android/src/main/kotlin/com/solodevabu/ni_sounds/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.solodevabu.ni_sounds'),
  ),
)
enum AmbientSound { rain, fireplace }

enum AmbientStart {
  playing,

  /// Something else holds the speaker, such as a phone call.
  audioBusy,

  /// This phone or build cannot play the sounds.
  unsupported,

  /// Android lets sounds start only while the app is on screen.
  appHidden,
}

enum AmbientState {
  stopped,
  playing,

  /// Interrupted by a call or another app. Playing resumes by itself.
  paused,
}

/// The words on the notice that Android shows while sounds play.
class AmbientNotice {
  const new({
    required this.title,
    required this.message,
    required this.actionLabel,
  });

  final String title;
  final String message;

  /// Stops the sounds.
  final String actionLabel;
}

class StatusMessage {
  const new({required this.state, required this.volumes, this.stopsAtMs});

  final AmbientState state;
  final Map<AmbientSound, double> volumes;
  final int? stopsAtMs;
}

@HostApi()
abstract class SoundsHostApi {
  @async
  AmbientStart play(Map<AmbientSound, double> volumes, AmbientNotice notice);

  @async
  void setSleepTimer(int? stopAfterMs);

  @async
  void stop();

  Stream<StatusMessage> statuses();
}
