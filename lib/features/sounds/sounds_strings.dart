import 'package:ni_sounds/ni_sounds.dart';

abstract final class SoundsStrings {
  static const action = 'Sounds';
  static const title = 'Sleep sounds';

  static String sound(AmbientSound sound) => switch (sound) {
    AmbientSound.rain => 'Rain',
    AmbientSound.fireplace => 'Fireplace',
  };
  static String volume(AmbientSound sound) =>
      '${SoundsStrings.sound(sound)} volume';
  static const off = 'Off';
  static String percent(int percent) => '$percent%';

  static const play = 'Play';
  static const stop = 'Stop';

  static const quiet = 'All is quiet at the inn.';
  static const silentMix = 'Turn up the rain or the fire first.';
  static const playing = 'Playing until you stop it.';
  static String playingUntil(String time) => 'Fades out and stops at $time.';
  static const paused = 'Paused by a call or another app.';

  static const timer = 'Sleep timer';
  static const timerOff = 'Off';
  static String minutes(int minutes) => '$minutes min';

  static String time(int hour, int minute, {required bool is24Hour}) {
    final minutes = '$minute'.padLeft(2, '0');
    if (is24Hour) return '${'$hour'.padLeft(2, '0')}:$minutes';
    return '${(hour + 11) % 12 + 1}:$minutes ${hour < 12 ? 'AM' : 'PM'}';
  }

  /// The notice that Android shows while sounds play.
  static String notice(Iterable<AmbientSound> sounds) =>
      switch (sounds.toList()) {
        [final only] => sound(only),
        _ => 'Rain and fireplace',
      };

  static const busy = 'Something else is using the speaker. Try again later.';
  static const unsupported = 'This phone cannot play the sounds.';
  static const hidden = 'Open Night Inn to start the sounds.';
  static String problem(AmbientStart start) => switch (start) {
    AmbientStart.audioBusy => busy,
    AmbientStart.appHidden => hidden,
    AmbientStart.unsupported || AmbientStart.playing => unsupported,
  };

  static String scene({required bool rain, required bool fire}) => [
    'A room at the inn.',
    if (rain) 'Rain runs down the window.' else 'The moon is in the window.',
    if (fire) 'A fire burns.' else 'The fireplace is cold.',
    'A cat sleeps on the rug.',
  ].join(' ');
}
