import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:night_inn/design/design.dart';

/// A room at the inn that shows what can be heard: rain on the window and a
/// fire in the fireplace.
class SoundsScenePainter extends CustomPainter {
  new({
    required this.frame,
    required this.unit,
    required this.rain,
    required this.fire,
  }) : super(repaint: frame);

  /// One round of the rain, which falls two rows in each frame.
  static const int frameCount = _glassHeight ~/ 2;
  static const rows = 72;

  static const _glassWidth = 34;
  static const _glassHeight = 28;
  static const _floor = 58;

  final ValueListenable<int> frame;
  final double unit;

  /// From 0 (off) to 1.
  final double rain;
  final double fire;

  static const _moon = [
    '...###',
    '.###..',
    '.##...',
    '###...',
    '.##...',
    '.###..',
    '...###',
  ];

  static const _flames = [
    [
      '......r.........',
      '.....rr....r....',
      '..r..rrr...rr...',
      '..rr.rorr.rrr...',
      '.rrorroorrrorr..',
      '.roorooyorroorr.',
      'rrooyoyyooroyorr',
      'rooyyyyyyoyyyoor',
      'rooyywwyyyywyyor',
      '.royywwwyywwyor.',
    ],
    [
      '.........r......',
      '...r....rr......',
      '...rr..rrr..r...',
      '..rrr..rorr.rr..',
      '.rrorrrroorrror.',
      '.roororoyoroorr.',
      'rroyooyyyooyoorr',
      'rooyyyyyyyyyyoor',
      'royywwyyywwyyyor',
      '.royywwyywwwyor.',
    ],
    [
      '....r...........',
      '....rr....r.....',
      '.r..rrr..rr..r..',
      '.rr.rorr.rrr.r..',
      '.rorroorrrorrrr.',
      'rrooroyoorooror.',
      'rooyoyyyoooyoorr',
      'rooyyyyyyyyyyoor',
      'royyywwyyywwyyor',
      '.royywwwywwwyor.',
    ],
  ];

  /// Which flame each frame shows. Uneven, as a real fire is.
  static const _flameOrder = [0, 0, 1, 1, 2, 2, 1, 1, 0, 0, 2, 2, 1, 2];

  static const Map<String, Color> _flameColors = {
    'r': NightPalette.dangerLight,
    'o': NightPalette.lampDim,
    'y': NightPalette.lamp,
    'w': NightPalette.moon,
  };

  static const _cat = [
    '..#.#...........',
    '..###....####...',
    '.#####.########.',
    '.#e#e##########.',
    '.##############s',
    '..############ss',
    '....sssssssssss.',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final columns = (size.width / unit + 0.01).floor();
    if (columns < 1) return;
    final step = frame.value % frameCount;
    final art = PixelCanvas(canvas, scale: unit);
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    _paintRoom(art, columns);
    final left = (columns - 128) ~/ 2;
    _paintWindow(art, left + 6, 10, step);
    _paintFireplace(art, left + 68, 14, step);
    _paintRug(art, left + 14);
    canvas.restore();
  }

  void _paintRoom(PixelCanvas art, int columns) {
    art
      ..rect(0, 0, columns, rows, NightPalette.wallShade)
      ..rect(0, _floor - 8, columns, 8, NightPalette.panel)
      ..rect(0, _floor - 8, columns, 1, NightPalette.wall);
    for (var x = 4; x < columns; x += 12) {
      // Faint stripes on the wallpaper, and boards on the floor.
      art.rect(x, 0, 2, _floor - 8, NightPalette.panel);
    }
    art
      ..rect(0, _floor, columns, rows - _floor, NightPalette.wood)
      ..rect(0, _floor, columns, 1, NightPalette.outline)
      ..rect(0, _floor + 6, columns, 1, NightPalette.outline);
    for (var x = 9; x < columns; x += 26) {
      art
        ..rect(x, _floor + 1, 1, 5, NightPalette.outline)
        ..rect(x + 13, _floor + 7, 1, 7, NightPalette.outline);
    }
  }

  void _paintWindow(PixelCanvas art, int x, int y, int step) {
    const width = _glassWidth;
    const height = _glassHeight;
    final glassX = x + 2;
    final glassY = y + 2;
    art
      ..rect(x, y, width + 4, height + 4, NightPalette.wood)
      ..rect(x, y, width + 4, 1, NightPalette.panelLight)
      ..rect(glassX, glassY, width, height, NightPalette.skyTop)
      ..rect(glassX, glassY + 16, width, height - 16, NightPalette.skyMiddle);

    final random = math.Random(5);
    if (rain > 0) {
      // A fixed seed keeps every drop on its own path between frames.
      final drops = 8 + (rain * 26).round();
      for (var i = 0; i < drops; i++) {
        final column = random.nextInt(width);
        final row = (random.nextInt(height) + step * 2) % height;
        final length = math.min(2 + random.nextInt(3), height - row);
        art.rect(
          glassX + column,
          glassY + row,
          1,
          length,
          i.isEven ? NightPalette.controlEdge : NightPalette.starDim,
        );
      }
    } else {
      art.sprite(glassX + 22, glassY + 4, _moon, const {
        '#': NightPalette.moon,
      });
      for (var i = 0; i < 9; i++) {
        art.rect(
          glassX + random.nextInt(20),
          glassY + random.nextInt(height),
          1,
          1,
          i.isEven ? NightPalette.star : NightPalette.starDim,
        );
      }
    }
    art
      ..rect(glassX + width ~/ 2 - 1, glassY, 2, height, NightPalette.wood)
      ..rect(glassX, glassY + 13, width, 2, NightPalette.wood)
      ..rect(x - 3, y + height + 4, width + 10, 3, NightPalette.panelLight)
      ..rect(x - 3, y + height + 7, width + 10, 1, NightPalette.outline);
  }

  void _paintFireplace(PixelCanvas art, int x, int y, int step) {
    const width = 48;
    const height = _floor - 14;
    art.rect(x, y, width, height, NightPalette.starDim);
    for (var row = 0; row < height; row += 5) {
      art.rect(x, y + row + 4, width, 1, NightPalette.panelLight);
      for (var column = row.isEven ? 6 : 1; column < width; column += 10) {
        art.rect(x + column, y + row, 1, 4, NightPalette.panelLight);
      }
    }
    art
      // The shelf, with a candle and a book.
      ..rect(x - 3, y - 3, width + 6, 4, NightPalette.roof)
      ..rect(x - 3, y, width + 6, 1, NightPalette.roofShade)
      ..rect(x + 6, y - 8, 2, 5, NightPalette.star)
      ..rect(x + 6, y - 10, 2, 2, NightPalette.lamp)
      ..rect(x + 30, y - 6, 9, 3, NightPalette.goodShade)
      ..rect(x + 30, y - 5, 9, 1, NightPalette.star)
      // The opening.
      ..rect(x + 9, y + 15, 30, height - 15, NightPalette.outline)
      ..rect(x + 11, y + 13, 26, 2, NightPalette.outline);

    final hearth = y + height;
    final isBurning = fire > 0;
    if (isBurning) {
      art
        ..rect(x + 11, y + 21, 26, height - 21, NightPalette.dangerShade)
        ..rect(x + 13, y + 18, 22, 3, NightPalette.dangerShade);
      final flame = _flames[_flameOrder[step]];
      // A quiet fire is a small one.
      final hidden = ((1 - fire) * 5).floor();
      art
        ..sprite(
          x + 16,
          hearth - 4 - flame.length + hidden,
          flame.sublist(hidden),
          _flameColors,
        )
        ..rect(x + 4, _floor + 1, 40, 2, NightPalette.dangerShade)
        ..rect(x + 12, _floor + 1, 24, 1, NightPalette.lampDim);
    }
    // Logs.
    art
      ..rect(x + 14, hearth - 4, 20, 2, NightPalette.roofShade)
      ..rect(x + 12, hearth - 2, 24, 2, NightPalette.wall)
      ..rect(x + 12, hearth - 2, 2, 2, NightPalette.lampDim)
      ..rect(x + 32, hearth - 4, 2, 2, NightPalette.lampDim);
  }

  void _paintRug(PixelCanvas art, int x) {
    art
      ..rect(x + 2, _floor + 3, 52, 8, NightPalette.roofShade)
      ..rect(x, _floor + 5, 56, 4, NightPalette.roofShade)
      ..rect(x + 5, _floor + 5, 46, 1, NightPalette.roof)
      ..rect(x + 5, _floor + 9, 46, 1, NightPalette.roof)
      ..sprite(x + 20, _floor, _cat, const {
        '#': NightPalette.controlEdge,
        's': NightPalette.starDim,
        'e': NightPalette.outline,
      });
  }

  @override
  bool shouldRepaint(SoundsScenePainter oldDelegate) =>
      oldDelegate.frame != frame ||
      oldDelegate.unit != unit ||
      oldDelegate.rain != rain ||
      oldDelegate.fire != fire;
}
