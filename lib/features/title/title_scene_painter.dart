import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:night_inn/design/night_palette.dart';
import 'package:night_inn/design/pixel_canvas.dart';

/// The inn at night: twinkling stars, a moon and lamps that flicker.
class TitleScenePainter extends CustomPainter {
  new({required this.frame, required this.devicePixelRatio})
    : super(repaint: frame);

  static const frameCount = 4;

  /// The composition fits this many art pixels; any extra space is sky.
  static const _artWidth = 72;
  static const _artHeight = 112;

  final ValueListenable<int> frame;
  final double devicePixelRatio;

  static const _letters = <String, List<String>>{
    'N': ['#...#', '##..#', '#.#.#', '#..##', '#...#', '#...#', '#...#'],
    'I': ['###', '.#.', '.#.', '.#.', '.#.', '.#.', '###'],
    'G': ['.###.', '#....', '#....', '#.###', '#...#', '#...#', '.###.'],
    'H': ['#...#', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'],
    'T': ['#####', '..#..', '..#..', '..#..', '..#..', '..#..', '..#..'],
  };

  static const _moon = [
    '...####.',
    '..###...',
    '.###....',
    '.###....',
    '.###....',
    '.####...',
    '..######',
    '...####.',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // Whole device pixels per art pixel, so no art pixel is ever blurred.
    final fit = math.min(size.width / _artWidth, size.height / _artHeight);
    final scale =
        math.max(1, (fit * devicePixelRatio).floor()) / devicePixelRatio;
    final columns = (size.width / scale).ceil();
    final rows = (size.height / scale).ceil();
    final step = frame.value % frameCount;
    final art = PixelCanvas(canvas, scale: scale);

    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    _paintSky(art, columns, rows, step);

    final left = (columns - _artWidth) ~/ 2;
    final top = (rows - _artHeight) ~/ 2;
    art.sprite(left + 56, top + 2, _moon, const {'#': NightPalette.moon});
    _paintWord(art, 'NIGHT', columns, top + 18);
    _paintWord(art, 'INN', columns, top + 28);

    final groundY = top + _artHeight - 14;
    art
      ..rect(0, groundY, columns, rows - groundY, NightPalette.ground)
      ..rect(0, groundY, columns, 1, NightPalette.grass);
    _paintInn(art, left + 14, groundY, step);
    canvas.restore();
  }

  void _paintSky(PixelCanvas art, int columns, int rows, int step) {
    art
      ..rect(0, 0, columns, rows, NightPalette.skyTop)
      ..rect(0, rows * 2 ~/ 5, columns, rows, NightPalette.skyMiddle)
      ..rect(0, rows * 3 ~/ 5, columns, rows, NightPalette.skyLow);
    // A fixed seed keeps every star in place between frames.
    final random = math.Random(7);
    final starCount = columns * rows ~/ 160;
    for (var i = 0; i < starCount; i++) {
      final x = random.nextInt(columns);
      final y = random.nextInt(rows);
      final twinkling = i % frameCount == step;
      art.rect(
        x,
        y,
        1,
        1,
        twinkling ? NightPalette.starDim : NightPalette.star,
      );
    }
  }

  void _paintWord(PixelCanvas art, String word, int columns, int y) {
    final glyphs = [for (final letter in word.split('')) _letters[letter]!];
    final width = glyphs.fold(-1, (sum, glyph) => sum + glyph[0].length + 1);
    var x = (columns - width) ~/ 2;
    for (final glyph in glyphs) {
      art
        ..sprite(x + 1, y + 1, glyph, const {'#': NightPalette.roof})
        ..sprite(x, y, glyph, const {'#': NightPalette.moon});
      x += glyph[0].length + 1;
    }
  }

  void _paintInn(PixelCanvas art, int x, int groundY, int step) {
    // Chimney, then a stepped roof that is widest at the eaves.
    art.rect(x + 32, groundY - 50, 5, 14, NightPalette.wallShade);
    for (var row = 0; row < 18; row++) {
      final inset = 18 - row;
      art.rect(
        x + inset,
        groundY - 48 + row,
        44 - inset * 2,
        1,
        row.isEven ? NightPalette.roof : NightPalette.roofShade,
      );
    }
    art
      ..rect(x + 3, groundY - 30, 38, 30, NightPalette.wall)
      ..rect(x + 38, groundY - 30, 3, 30, NightPalette.wallShade)
      ..rect(x + 3, groundY - 30, 38, 1, NightPalette.wood)
      ..rect(x + 3, groundY - 15, 38, 1, NightPalette.wood);

    _paintWindow(art, x + 8, groundY - 26, lit: true);
    _paintWindow(art, x + 19, groundY - 26, lit: step != 2);
    _paintWindow(art, x + 30, groundY - 26, lit: true);
    _paintWindow(art, x + 8, groundY - 11, lit: step != 0);
    _paintWindow(art, x + 30, groundY - 11, lit: true);

    art
      ..rect(x + 18, groundY - 12, 8, 12, NightPalette.wood)
      ..rect(x + 19, groundY - 11, 6, 11, NightPalette.roofShade)
      ..rect(x + 23, groundY - 6, 1, 1, NightPalette.lamp);
  }

  void _paintWindow(PixelCanvas art, int x, int y, {required bool lit}) {
    art
      ..rect(x, y, 6, 7, NightPalette.wood)
      ..rect(x + 1, y + 1, 4, 5, lit ? NightPalette.lamp : NightPalette.lampDim)
      ..rect(x + 1, y + 3, 4, 1, NightPalette.wood);
  }

  @override
  bool shouldRepaint(TitleScenePainter oldDelegate) =>
      oldDelegate.frame != frame ||
      oldDelegate.devicePixelRatio != devicePixelRatio;
}
