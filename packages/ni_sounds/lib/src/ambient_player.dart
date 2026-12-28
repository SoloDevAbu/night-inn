import 'package:ni_sounds/src/messages.g.dart';

/// Plays rain and fireplace loops, also while the screen is off.
abstract interface class AmbientPlayer {
  /// Starts playing, or changes the mix that is playing. [volumes] go from 0
  /// to 1, and a sound that is left out is silent.
  Future<AmbientStart> play(Map<AmbientSound, double> volumes);

  /// Fades out and stops after this long. Null turns the timer off. The timer
  /// ends with the sound, so set it after [play].
  Future<void> setSleepTimer(Duration? stopAfter);

  Future<void> stop();

  /// The current state, then every change.
  Stream<AmbientState> states();
}

/// Refuses a mix that no player could play.
void checkVolumes(Map<AmbientSound, double> volumes) {
  if (volumes.isEmpty) {
    throw ArgumentError.value(volumes, 'volumes', 'Needs a sound');
  }
  for (final volume in volumes.values) {
    // Written so that NaN is refused too.
    if (!(volume >= 0 && volume <= 1)) {
      throw ArgumentError.value(volumes, 'volumes', 'Must go from 0 to 1');
    }
  }
}
