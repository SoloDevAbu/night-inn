import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/sleep/sleep_strings.dart';

/// A small picture of the inn: the moon crosses the sky during the night, and
/// the sun comes up in the morning.
class InnScene extends StatelessWidget {
  /// [progress] goes from 0 at bedtime to 1 at wake time.
  const new night({required this.progress, super.key}) : isMorning = false;

  const new morning({super.key}) : isMorning = true, progress = 1;

  static const _height = 144.0;

  final double progress;
  final bool isMorning;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: isMorning ? SleepStrings.morningScene : SleepStrings.nightScene,
      image: true,
      child: RepaintBoundary(
        child: PixelFrames(
          count: _InnScenePainter.frameCount,
          frameTime: const Duration(seconds: 1),
          builder: (context, frame) => CustomPaint(
            size: const Size(double.infinity, _height),
            painter: _InnScenePainter(
              frame: frame,
              progress: progress.clamp(0, 1),
              isMorning: isMorning,
              unit: PixelMetrics.unitOf(context),
            ),
          ),
        ),
      ),
    );
  }
}

class _InnScenePainter extends CustomPainter {
  new({
    required this.frame,
    required this.progress,
    required this.isMorning,
    required this.unit,
  }) : super(repaint: frame);

  static const frameCount = 4;

  static const _moon = [
    '..#####..',
    '.#######.',
    '####o####',
    '#########',
    '##o######',
    '######oo#',
    '######oo#',
    '.#######.',
    '..#####..',
  ];

  static const _sun = [
    '....#######....',
    '..###########..',
    '.#############.',
    '.#############.',
    '###############',
    '###############',
    '###############',
    '###############',
  ];

  static const _inn = [
    '.................cc...',
    '.......rrrrrr....cc...',
    '.....rrrrrrrrrr..cc...',
    '....rrrrrrrrrrrrrcc...',
    '...rrrrrrrrrrrrrrrr...',
    '..rrrrrrrrrrrrrrrrrr..',
    '.rrrrrrrrrrrrrrrrrrrr.',
    'rrrrrrrrrrrrrrrrrrrrrr',
    '..wwwwwwwwwwwwwwwwww..',
    '..wwAAwwwwBBwwwwCCww..',
    '..wwAAwwwwBBwwwwCCww..',
    '..wwAAwwwwBBwwwwCCww..',
    '..wwwwwwwwwwwwwwwwww..',
    '..wwwwwwwwwwwwwwwwww..',
    '..wwDDwwwddddwwwEEww..',
    '..wwDDwwwddddwwwEEww..',
    '..wwDDwwwdddLwwwEEww..',
    '..wwwwwwwddddwwwwwww..',
    '..wwwwwwwddddwwwwwww..',
  ];

  final ValueListenable<int> frame;
  final double progress;
  final bool isMorning;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    final columns = (size.width / unit + 0.01).floor();
    final rows = (size.height / unit + 0.01).floor();
    final step = frame.value % frameCount;
    final groundY = rows - 10;
    final art = PixelCanvas(canvas, scale: unit);

    _paintSky(art, columns, rows, step);
    if (isMorning) {
      art.sprite(columns * 3 ~/ 4 - 7, groundY - 8, _sun, const {
        '#': NightPalette.lamp,
      });
    } else {
      // A low arc from left to right.
      final x = ((columns - _moon.length - 8) * progress).round() + 4;
      final climb = math.sin(math.pi * progress) * (rows - 48);
      art.sprite(x, rows - 44 - climb.round(), _moon, const {
        '#': NightPalette.moon,
        'o': NightPalette.lampDim,
      });
    }
    art
      ..rect(0, groundY, columns, rows - groundY, NightPalette.ground)
      ..rect(0, groundY, columns, 1, NightPalette.grass);

    const dark = NightPalette.wood;
    Color window({required bool lit}) =>
        lit ? (step == 2 ? NightPalette.lampDim : NightPalette.lamp) : dark;
    art.sprite(
      (columns - _inn.first.length) ~/ 2,
      groundY - _inn.length,
      _inn,
      {
        'c': NightPalette.wallShade,
        'r': NightPalette.roof,
        'w': NightPalette.wall,
        'd': NightPalette.roofShade,
        'L': NightPalette.lamp,
        // One guest reads all night, and everyone is up in the morning.
        'A': window(lit: isMorning),
        'B': window(lit: isMorning),
        'C': window(lit: true),
        'D': window(lit: isMorning),
        'E': window(lit: isMorning),
      },
    );
  }

  void _paintSky(PixelCanvas art, int columns, int rows, int step) {
    final bands = isMorning
        ? const [
            NightPalette.skyLow,
            NightPalette.wall,
            NightPalette.starDim,
            NightPalette.dangerLight,
          ]
        : const [
            NightPalette.skyTop,
            NightPalette.skyMiddle,
            NightPalette.skyMiddle,
            NightPalette.skyLow,
          ];
    for (final (index, color) in bands.indexed) {
      final top = rows * index ~/ bands.length;
      art.rect(0, top, columns, rows - top, color);
    }
    // A fixed seed keeps every star in place between frames.
    final random = math.Random(11);
    final starRows = isMorning ? rows ~/ 4 : rows - 12;
    for (var i = 0; i < columns * starRows ~/ 170; i++) {
      art.rect(
        random.nextInt(columns),
        random.nextInt(starRows),
        1,
        1,
        i % frameCount == step ? NightPalette.starDim : NightPalette.star,
      );
    }
  }

  @override
  bool shouldRepaint(_InnScenePainter oldDelegate) =>
      oldDelegate.frame != frame ||
      oldDelegate.progress != progress ||
      oldDelegate.isMorning != isMorning ||
      oldDelegate.unit != unit;
}
