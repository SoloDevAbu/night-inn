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
}

enum AmbientState {
  stopped,
  playing,

  /// Interrupted by a call or another app. Playing resumes by itself.
  paused,
}

@HostApi()
abstract class SoundsHostApi {
  @async
  AmbientStart play(Map<AmbientSound, double> volumes);

  @async
  void setSleepTimer(int? stopAfterMs);

  @async
  void stop();

  Stream<AmbientState> states();
}
