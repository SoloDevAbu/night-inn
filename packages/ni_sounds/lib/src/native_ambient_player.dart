import 'package:ni_sounds/src/ambient_player.dart';
import 'package:ni_sounds/src/messages.g.dart';

/// The phone's own player.
class NativeAmbientPlayer implements AmbientPlayer {
  new([SoundsHostApi? host]) : _host = host ?? SoundsHostApi();

  final SoundsHostApi _host;

  @override
  Future<AmbientStart> play(
    Map<AmbientSound, double> volumes, {
    required AmbientNotice notice,
  }) async {
    checkVolumes(volumes);
    return await _host.play(volumes, notice);
  }

  @override
  Future<void> setSleepTimer(Duration? stopAfter) =>
      _host.setSleepTimer(stopAfter?.inMilliseconds);

  @override
  Future<void> stop() => _host.stop();

  @override
  Stream<AmbientStatus> statuses() => _host.statuses().map(
    (status) => AmbientStatus(
      state: status.state,
      volumes: Map.unmodifiable(status.volumes),
      stopsAt: switch (status.stopsAtMs) {
        null => null,
        final ms => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
      },
    ),
  );
}
