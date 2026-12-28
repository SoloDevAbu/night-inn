import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_sounds/ni_sounds.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/sounds/sounds_strings.dart';

final ambientStatusProvider = StreamProvider<AmbientStatus>(
  (ref) => ref.watch(ambientPlayerProvider).statuses(),
);

/// How many minutes the sounds play. 0 is all night.
final NotifierProvider<SettingNotifier<int>, int> timerMinutesProvider =
    settingProvider('sounds.timer_minutes', 45);

final Map<AmbientSound, NotifierProvider<SettingNotifier<double>, double>>
_savedVolumeProviders = {
  AmbientSound.rain: settingProvider('sounds.rain', 0.7),
  AmbientSound.fireplace: settingProvider('sounds.fireplace', 0.5),
};

/// The mix on the sliders, from 0 to 1 for each sound, and what to do with it.
final soundsControllerProvider =
    NotifierProvider<SoundsController, Map<AmbientSound, double>>(
      SoundsController.new,
    );

final class SoundsController extends Notifier<Map<AmbientSound, double>> {
  @override
  Map<AmbientSound, double> build() => {
    for (final MapEntry(key: sound, value: saved)
        in _savedVolumeProviders.entries)
      // Read once: saving one slider must not undo a drag of the other.
      sound: ref.read(saved),
  };

  AmbientPlayer get _player => ref.read(ambientPlayerProvider);

  bool get _isOn => switch (ref.read(ambientStatusProvider).value?.state) {
    AmbientState.playing || AmbientState.paused => true,
    AmbientState.stopped || null => false,
  };

  /// Starts the mix with the chosen timer. Something must be turned up.
  Future<AmbientStart> start() async {
    final started = await _play();
    if (started == AmbientStart.playing) await _startTimer();
    return started;
  }

  Future<void> stop() => _player.stop();

  /// Follows a slider while it moves, also in what is playing.
  Future<AmbientStart> change(AmbientSound sound, double volume) async {
    state = {...state, sound: volume};
    return _isOn ? await _play() : AmbientStart.playing;
  }

  /// Keeps the mix when the slider is let go.
  Future<void> save(AmbientSound sound) async {
    final volume = state[sound]!;
    // Silence would only use up the battery.
    if (_isOn && isSilent(state)) await stop();
    await ref.read(_savedVolumeProviders[sound]!.notifier).set(volume);
  }

  /// Also starts the time again when the sounds are playing.
  Future<void> setTimer(int minutes) async {
    await ref.read(timerMinutesProvider.notifier).set(minutes);
    if (_isOn) await _startTimer();
  }

  Future<AmbientStart> _play() => _player.play(
    state,
    notice: AmbientNotice(
      title: SoundsStrings.title,
      message: SoundsStrings.notice([
        for (final MapEntry(key: sound, value: volume) in state.entries)
          if (volume > 0) sound,
      ]),
      actionLabel: SoundsStrings.stop,
    ),
  );

  Future<void> _startTimer() {
    final minutes = ref.read(timerMinutesProvider);
    return _player.setSleepTimer(
      minutes == 0 ? null : Duration(minutes: minutes),
    );
  }

  static bool isSilent(Map<AmbientSound, double> mix) =>
      mix.values.every((volume) => volume == 0);
}
