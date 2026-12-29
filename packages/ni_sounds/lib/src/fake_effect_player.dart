import 'package:ni_sounds/src/effect_player.dart';

/// Writes down what would be heard.
class FakeEffectPlayer implements EffectPlayer {
  /// Everything that has played, in order.
  final List<String> played = [];

  /// The files that are loaded now.
  Set<String> get prepared => Set.unmodifiable(_prepared);
  final Set<String> _prepared = {};

  /// Set while the phone itself is in silent mode.
  bool isSilenced = false;

  @override
  Future<void> prepare(List<String> assets) async => _prepared.addAll(assets);

  @override
  Future<bool> play(String asset) async {
    if (isSilenced || !_prepared.contains(asset)) return false;
    played.add(asset);
    return true;
  }

  @override
  Future<void> release() async => _prepared.clear();
}
