import 'dart:ui';

import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/time/wall_time.dart';

/// The time of day at the inn, which follows the user's own clock.
enum DayPhase {
  night(
    startHour: 21,
    sky: [NightPalette.skyTop, NightPalette.skyMiddle, NightPalette.skyLow],
    shade: Color(0xFF8A86C2),
    isDark: true,
  ),
  dawn(
    startHour: 5,
    sky: [Color(0xFF4A3F7A), Color(0xFF9A6390), Color(0xFFE8A08A)],
    shade: Color(0xFFD8BCD0),
    isDark: false,
  ),
  day(
    startHour: 8,
    sky: [Color(0xFF6C9BD2), Color(0xFF8FBCE0), Color(0xFFBFDDE8)],
    shade: Color(0xFFFFFFFF),
    isDark: false,
  ),
  dusk(
    startHour: 18,
    sky: [Color(0xFF332A63), Color(0xFF7A416F), Color(0xFFD9785C)],
    shade: Color(0xFFBFA0C4),
    isDark: true,
  );

  new({
    required this.startHour,
    required this.sky,
    required this.shade,
    required this.isDark,
  });

  factory at(WallTime time) => switch (time.hour) {
    < 5 || >= 21 => night,
    < 8 => dawn,
    < 18 => day,
    _ => dusk,
  };

  final int startHour;

  /// From the top down to the horizon.
  final List<Color> sky;

  /// Every sprite's colors are multiplied by this. White changes nothing.
  final Color shade;

  /// Whether the lamps are lit and the stars are out.
  final bool isDark;

  /// How long this phase still lasts at [time].
  Duration remainingAt(WallTime time) =>
      time.until(WallTime(values[(index + 1) % values.length].startHour, 0));
}
