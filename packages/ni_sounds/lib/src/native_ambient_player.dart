import 'package:ni_sounds/src/ambient_player.dart';
import 'package:ni_sounds/src/messages.g.dart';

/// The phone's own player.
class NativeAmbientPlayer implements AmbientPlayer {
  new([SoundsHostApi? host]) : _host = host ?? SoundsHostApi();

  final SoundsHostApi _host;

  @override
  Future<AmbientStart> play(Map<AmbientSound, double> volumes) async {
    checkVolumes(volumes);
    return await _host.play(volumes);
  }

  @override
  Future<void> setSleepTimer(Duration? stopAfter) =>
      _host.setSleepTimer(stopAfter?.inMilliseconds);

  @override
  Future<void> stop() => _host.stop();

  @override
  Stream<AmbientState> states() => _host.states();
}
