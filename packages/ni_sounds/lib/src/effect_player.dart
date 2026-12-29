import 'package:ni_sounds/src/messages.g.dart';

/// Plays short sounds, such as the tap of a button.
///
/// The phone keeps them quiet in silent mode, during calls, while anything
/// records and while any alarm rings.
abstract interface class EffectPlayer {
  /// Starts loading these files of the app, such as
  /// `assets/audio/effects/tap.wav`.
  Future<void> prepare(List<String> assets);

  /// Returns whether it plays. A sound that is not loaded yet is left out,
  /// because it would come too late.
  Future<bool> play(String asset);

  /// Goes silent at once and frees the memory, until the next [prepare].
  Future<void> release();
}

/// The phone's own player.
class NativeEffectPlayer implements EffectPlayer {
  new([EffectsHostApi? host]) : _host = host ?? EffectsHostApi();

  final EffectsHostApi _host;

  @override
  Future<void> prepare(List<String> assets) => _host.prepare(assets);

  @override
  Future<bool> play(String asset) => _host.play(asset);

  @override
  Future<void> release() => _host.release();
}
