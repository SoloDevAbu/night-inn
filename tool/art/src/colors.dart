import 'art.dart';

/// The colors that all sprites are drawn with. The night colors are the same as
/// in `lib/design/night_palette.dart`, which a script cannot import because it
/// needs Flutter. Each list runs from dark to light.
abstract final class Ink {
  static const outline = 0xFF0D0B20;

  static const night = [
    0xFF141230,
    0xFF1D1840,
    0xFF2A2350,
    0xFF3A2D5C,
    0xFF4B3B72,
    0xFF5A4C8E,
    0xFF7A71B0,
    0xFF9A90CE,
    0xFFB9B1E0,
    0xFFE8E4FF,
  ];
  static const rose = [
    0xFF3D1830,
    0xFF5A2340,
    0xFF6B2C4A,
    0xFF8A3B5C,
    0xFFC65F80,
    0xFFE99AAE,
    0xFFF8CDD0,
  ];
  static const wood = [
    0xFF2A1B2E,
    0xFF432A38,
    0xFF633F40,
    0xFF8A5A48,
    0xFFB47C56,
    0xFFD8A870,
  ];
  static const gold = [
    0xFF7A4A2A,
    0xFFB87328,
    0xFFD9923B,
    0xFFFFC857,
    0xFFFFE59A,
    0xFFFFF1C2,
  ];
  static const leaf = [
    0xFF17231F,
    0xFF25402F,
    0xFF35603E,
    0xFF4F8A52,
    0xFF7FB862,
    0xFFB9E07F,
  ];
  static const mint = [0xFF1F4A4A, 0xFF4A9470, 0xFF7FD1A0, 0xFFB9F0CB];
  static const blue = [
    0xFF1B2450,
    0xFF2B3F7C,
    0xFF3F66B0,
    0xFF5F9BE0,
    0xFF9CCBF5,
    0xFFD6EEFF,
  ];
  static const gray = [
    0xFF23222F,
    0xFF3A3A4C,
    0xFF5A5B70,
    0xFF83869B,
    0xFFB0B4C4,
    0xFFDADDE6,
    0xFFF6F5FA,
  ];
  static const skin = [0xFF8A5048, 0xFFB97860, 0xFFDDA383, 0xFFF3CDA8];
  static const red = [0xFF5A1B2A, 0xFF96283A, 0xFFD2443F, 0xFFF07A58];
  static const orange = [0xFF8A3B20, 0xFFC9602C, 0xFFF0903C, 0xFFFFBF69];
  static const purple = [0xFF3A1A55, 0xFF5C2C86, 0xFF8A4BC0, 0xFFB98AE6];
}

/// Three neighboring colors of a list, with [middle] as the main one.
Tone tone(List<int> ramp, int middle) =>
    (light: ramp[middle + 1], mid: ramp[middle], dark: ramp[middle - 1]);

abstract final class Tones {
  static final Tone ghost = (
    light: Ink.gray[6],
    mid: Ink.night[9],
    dark: Ink.night[8],
  );
  static final Tone bone = (
    light: Ink.gray[6],
    mid: Ink.gold[5],
    dark: Ink.wood[5],
  );
  static final Tone cloth = tone(Ink.gray, 5);
  static final Tone stone = tone(Ink.gray, 3);
  static final Tone iron = tone(Ink.gray, 2);
  static final Tone wood = tone(Ink.wood, 3);
  static final Tone darkWood = tone(Ink.wood, 2);
  static final Tone lightWood = tone(Ink.wood, 4);
  static final Tone gold = tone(Ink.gold, 3);
  static final Tone brass = tone(Ink.gold, 2);
  static final Tone skin = tone(Ink.skin, 2);
  static final Tone red = tone(Ink.red, 2);
  static final Tone rose = tone(Ink.rose, 4);
  static final Tone wine = tone(Ink.rose, 3);
  static final Tone pink = tone(Ink.rose, 5);
  static final Tone orange = tone(Ink.orange, 2);
  static final Tone leaf = tone(Ink.leaf, 3);
  static final Tone darkLeaf = tone(Ink.leaf, 2);
  static final Tone lime = tone(Ink.leaf, 4);
  static final Tone mint = tone(Ink.mint, 2);
  static final Tone blue = tone(Ink.blue, 3);
  static final Tone navy = tone(Ink.blue, 2);
  static final Tone sky = tone(Ink.blue, 4);
  static final Tone purple = tone(Ink.purple, 2);
  static final Tone grape = tone(Ink.purple, 1);
  static final Tone night = tone(Ink.night, 4);
  static final Tone black = (
    light: Ink.night[4],
    mid: Ink.night[2],
    dark: Ink.night[1],
  );
}
