import 'dart:ui';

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
}
