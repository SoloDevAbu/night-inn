import 'package:flutter/widgets.dart';
import 'package:night_inn/design/night_palette.dart';
import 'package:night_inn/design/pixel_canvas.dart';
import 'package:night_inn/design/pixel_metrics.dart';

/// A one-color picture made of rows of `#` and `.`.
class PixelGlyph {
  const new(this.rows);

  final List<String> rows;

  int get width => rows.first.length;
  int get height => rows.length;

  static const check = PixelGlyph([
    '.......',
    '......#',
    '.....##',
    '#...##.',
    '##.##..',
    '.###...',
    '..#....',
  ]);
  static const close = PixelGlyph([
    '##...##',
    '###.###',
    '.#####.',
    '..###..',
    '.#####.',
    '###.###',
    '##...##',
  ]);
  static const up = PixelGlyph([
    '....#....',
    '...###...',
    '..#####..',
    '.#######.',
    '#########',
  ]);
  static const down = PixelGlyph([
    '#########',
    '.#######.',
    '..#####..',
    '...###...',
    '....#....',
  ]);
  static const left = PixelGlyph([
    '....#',
    '...##',
    '..###',
    '.####',
    '#####',
    '.####',
    '..###',
    '...##',
    '....#',
  ]);
  static const right = PixelGlyph([
    '#....',
    '##...',
    '###..',
    '####.',
    '#####',
    '####.',
    '###..',
    '##...',
    '#....',
  ]);
  static const moon = PixelGlyph([
    '...###...',
    '..###....',
    '.###.....',
    '.###.....',
    '.###.....',
    '.####...#',
    '..#######',
    '...#####.',
  ]);
  static const bell = PixelGlyph([
    '....#....',
    '..#####..',
    '.#######.',
    '.#######.',
    '.#######.',
    '.#######.',
    '#########',
    '.........',
    '...###...',
  ]);
  static const coin = PixelGlyph([
    '..#####..',
    '.##...##.',
    '##..#..##',
    '#..###..#',
    '#..###..#',
    '#..###..#',
    '##..#..##',
    '.##...##.',
    '..#####..',
  ]);
  static const lock = PixelGlyph([
    '..#####..',
    '.##...##.',
    '.##...##.',
    '#########',
    '####.####',
    '###...###',
    '####.####',
    '####.####',
    '#########',
  ]);
  static const gear = PixelGlyph([
    '...###...',
    '.#.###.#.',
    '.#######.',
    '###...###',
    '###...###',
    '###...###',
    '.#######.',
    '.#.###.#.',
    '...###...',
  ]);
  static const warning = PixelGlyph([
    '....#....',
    '...###...',
    '...#.#...',
    '..##.##..',
    '..##.##..',
    '.###.###.',
    '.#######.',
    '####.####',
    '#########',
  ]);
}

/// Draws a [PixelGlyph]. Without a [semanticLabel] it counts as decoration and
/// screen readers skip it.
class PixelIcon extends StatelessWidget {
  const new(
    this.glyph, {
    super.key,
    this.color = NightPalette.text,
    this.scale = 1,
    this.semanticLabel,
  });

  final PixelGlyph glyph;
  final Color color;

  /// Whole number of art pixels per glyph pixel.
  final int scale;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final unit = PixelMetrics.unitOf(context) * scale;
    final art = CustomPaint(
      size: Size(glyph.width * unit, glyph.height * unit),
      painter: _GlyphPainter(glyph, color, unit),
    );
    final label = semanticLabel;
    if (label == null) return art;
    return Semantics(label: label, image: true, child: art);
  }
}

class _GlyphPainter extends CustomPainter {
  const new(this.glyph, this.color, this.unit);

  final PixelGlyph glyph;
  final Color color;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) =>
      PixelCanvas(canvas, scale: unit).sprite(0, 0, glyph.rows, {'#': color});

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph ||
      oldDelegate.color != color ||
      oldDelegate.unit != unit;
}
