import 'package:flutter/foundation.dart';
import 'package:ni_sounds/src/messages.g.dart';

/// What is playing now, also when the app was closed in between.
@immutable
class AmbientStatus {
  const new({required this.state, this.volumes = const {}, this.stopsAt});

  final AmbientState state;

  /// The mix, or empty when stopped.
  final Map<AmbientSound, double> volumes;

  /// In UTC. When the sleep timer ends, if it is on.
  final DateTime? stopsAt;

  @override
  bool operator ==(Object other) =>
      other is AmbientStatus &&
      other.state == state &&
      mapEquals(other.volumes, volumes) &&
      other.stopsAt == stopsAt;

  @override
  int get hashCode => Object.hash(
    state,
    Object.hashAllUnordered(
      volumes.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
    stopsAt,
  );

  @override
  String toString() => 'AmbientStatus($state, $volumes, stops at $stopsAt)';
}

/// Plays rain and fireplace loops, also while the screen is off.
abstract interface class AmbientPlayer {
  /// Starts playing, or changes the mix that is playing. [volumes] go from 0
  /// to 1, and a sound that is left out is silent.
  Future<AmbientStart> play(
    Map<AmbientSound, double> volumes, {
    required AmbientNotice notice,
  });

  /// Fades out and stops after this long. Null turns the timer off. The timer
  /// ends with the sound, so set it after [play].
  Future<void> setSleepTimer(Duration? stopAfter);

  Future<void> stop();

  /// The current status, then every change.
  Stream<AmbientStatus> statuses();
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
