import 'package:night_inn/design/design.dart';

/// A button on the home screen that opens another screen.
final class HomeAction {
  const new({
    required this.label,
    required this.icon,
    required this.location,
    this.kind = PixelButtonKind.secondary,
  });

  final String label;
  final PixelGlyph icon;

  /// The full path of the screen, such as `/settings`.
  final String location;
  final PixelButtonKind kind;
}
