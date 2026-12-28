import 'dart:ui';

/// The colors of a raised or sunken box.
class PixelFrameColors {
  const new({
    required this.fill,
    required this.light,
    required this.shade,
    required this.outline,
  });

  final Color fill;
  final Color light;
  final Color shade;
  final Color outline;
}

/// Draws on a [Canvas] in whole art pixels, so edges always stay crisp.
class PixelCanvas {
  new(this._canvas, {required this.scale, this.origin = Offset.zero});

  final Canvas _canvas;

  /// Logical size of one art pixel.
  final double scale;

  /// Where art pixel (0, 0) sits on the canvas.
  final Offset origin;

  final Paint _paint = Paint()..isAntiAlias = false;

  void rect(int x, int y, int width, int height, Color color) {
    _canvas.drawRect(
      Rect.fromLTWH(
        origin.dx + x * scale,
        origin.dy + y * scale,
        width * scale,
        height * scale,
      ),
      _paint..color = color,
    );
  }

  /// Draws [rows], where each character is looked up in [colors] and any
  /// character without a color is transparent.
  void sprite(int x, int y, List<String> rows, Map<String, Color> colors) {
    for (final (rowIndex, row) in rows.indexed) {
      for (var column = 0; column < row.length; column++) {
        final color = colors[row[column]];
        if (color != null) rect(x + column, y + rowIndex, 1, 1, color);
      }
    }
  }

  /// Draws a box with an outline, clipped corners, a lit top edge and a shaded
  /// bottom edge that is [lip] pixels thicker, which makes it look raised.
  void frame(
    int x,
    int y,
    int width,
    int height,
    PixelFrameColors colors, {
    int lip = 0,
  }) {
    if (width < 4 || height < 4 + lip) {
      if (width > 0 && height > 0) rect(x, y, width, height, colors.outline);
      return;
    }
    rect(x + 1, y, width - 2, height, colors.outline);
    rect(x, y + 1, width, height - 2, colors.outline);
    rect(x + 1, y + 1, width - 2, height - 2, colors.fill);
    rect(x + 1, y + 1, width - 2, 1, colors.light);
    rect(x + 1, y + height - 2 - lip, width - 2, 1 + lip, colors.shade);
  }
}
