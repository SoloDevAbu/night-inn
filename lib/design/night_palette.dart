import 'dart:ui';

/// The colors every pixel in the app is drawn with.
abstract final class NightPalette {
  static const skyTop = Color(0xFF141230);
  static const skyMiddle = Color(0xFF1E1A45);
  static const skyLow = Color(0xFF2C2459);
  static const star = Color(0xFFE8E4FF);
  static const starDim = Color(0xFF7A71B0);
  static const moon = Color(0xFFFFF1C2);
  static const wall = Color(0xFF4B3B72);
  static const wallShade = Color(0xFF3A2D5C);
  static const roof = Color(0xFF8A3B5C);
  static const roofShade = Color(0xFF6B2C4A);
  static const wood = Color(0xFF2A1F47);
  static const lamp = Color(0xFFFFC857);
  static const lampDim = Color(0xFFD9923B);
  static const ground = Color(0xFF17231F);
  static const grass = Color(0xFF25402F);

  // Controls and text. test/design/contrast_test.dart checks these pairs.
  static const outline = Color(0xFF0D0B20);
  static const panel = Color(0xFF2A2350);
  static const panelLight = Color(0xFF5A4C8E);
  static const panelShade = Color(0xFF1D1840);
  static const Color text = star;
  static const textMuted = Color(0xFFB9B1E0);
  static const controlEdge = Color(0xFF9A90CE);
  static const Color action = lamp;
  static const Color actionLight = moon;
  static const actionShade = Color(0xFFB87328);
  static const Color danger = roof;
  static const dangerLight = Color(0xFFC65F80);
  static const dangerShade = Color(0xFF5A2340);
  static const good = Color(0xFF7FD1A0);
  static const goodLight = Color(0xFFB9F0CB);
  static const goodShade = Color(0xFF4A9470);
  static const barrier = Color(0xCC0D0B20);
}
