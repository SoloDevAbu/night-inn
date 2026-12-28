import 'package:flutter/rendering.dart';
import 'package:night_inn/design/design.dart';

/// The sky over the hills just before the sun is up. Dark where the words are.
class DawnPainter extends CustomPainter {
  const new({required this.unit});

  /// Size of one art pixel.
  final double unit;

  static const _hills = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final columns = (size.width / unit).ceil();
    final rows = (size.height / unit).ceil();
    final ground = rows - _hills;
    final art = PixelCanvas(canvas, scale: unit)
      ..rect(0, 0, columns, rows, NightPalette.skyTop)
      ..rect(0, rows * 2 ~/ 5, columns, rows, NightPalette.skyMiddle)
      ..rect(0, rows * 3 ~/ 5, columns, rows, NightPalette.skyLow);
    for (var star = 0; star < columns * rows ~/ 160; star++) {
      // Scattered, but always in the same places. Dim, because the words are
      // written over them.
      art.rect(
        (star * 47 + star * star * 13) % columns,
        (star * 31 + star * star * 7) % (rows * 3 ~/ 5),
        1,
        1,
        NightPalette.starDim,
      );
    }
    for (final (height, color) in const [
      (18, NightPalette.wall),
      (13, NightPalette.roofShade),
      (8, NightPalette.roof),
      (4, NightPalette.lampDim),
    ]) {
      art.rect(0, ground - height, columns, height + _hills, color);
      for (var x = 0; x < columns; x += 9) {
        art.rect(x, ground - height - 1, 4, 1, color);
      }
    }
    for (var x = 0; x < columns; x++) {
      // Two rows of round hills.
      final far = _hill(x, 34, 7);
      final near = _hill(x + 11, 46, 8);
      art
        ..rect(x, ground - far, 1, far + _hills, NightPalette.wallShade)
        ..rect(x, rows - near - 4, 1, near + 4, NightPalette.ground)
        ..rect(x, rows - near - 4, 1, 1, NightPalette.grass);
    }
  }

  static int _hill(int x, int width, int height) {
    final offset = (x % width) * 2 / width - 1;
    return (height * (1 - offset * offset)).round();
  }

  @override
  bool shouldRepaint(DawnPainter oldDelegate) => oldDelegate.unit != unit;
}
