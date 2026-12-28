import 'dart:math' as math;
import 'dart:typed_data';

/// Three shades of one material, from lit to shaded.
typedef Tone = ({int light, int mid, int dark});

/// A small picture that is drawn one hard-edged pixel at a time.
///
/// Colors are 0xAARRGGBB. Drawing outside the picture does nothing, so shapes
/// may hang over the edge.
class Art {
  new(this.width, this.height) : pixels = Uint32List(width * height);

  final int width;
  final int height;

  /// Row by row from the top left. Zero is see-through.
  final Uint32List pixels;

  bool contains(int x, int y) => x >= 0 && y >= 0 && x < width && y < height;

  int get(int x, int y) => contains(x, y) ? pixels[y * width + x] : 0;

  bool filled(int x, int y) => get(x, y) != 0;

  void px(int x, int y, int color) {
    if (contains(x, y)) pixels[y * width + x] = color;
  }

  /// Colors several pixels, given as (x, y).
  void dots(Iterable<(int, int)> points, int color) {
    for (final (x, y) in points) {
      px(x, y, color);
    }
  }

  void rect(int x, int y, int w, int h, int color) {
    for (var row = y; row < y + h; row++) {
      for (var column = x; column < x + w; column++) {
        px(column, row, color);
      }
    }
  }

  /// Makes a rectangle see-through again.
  void clear(int x, int y, int w, int h) => rect(x, y, w, h, 0);

  void line(int x0, int y0, int x1, int y1, int color, {int thick = 1}) {
    final steps = math.max((x1 - x0).abs(), (y1 - y0).abs());
    for (var i = 0; i <= steps; i++) {
      final t = steps == 0 ? 0.0 : i / steps;
      rect(
        (x0 + (x1 - x0) * t).round(),
        (y0 + (y1 - y0) * t).round(),
        thick,
        thick,
        color,
      );
    }
  }

  /// Joins the points one after the other.
  void path(List<(int, int)> points, int color, {int thick = 1}) {
    for (var i = 1; i < points.length; i++) {
      final (x0, y0) = points[i - 1];
      final (x1, y1) = points[i];
      line(x0, y0, x1, y1, color, thick: thick);
    }
  }

  /// Fills the oval that touches all four sides of a box.
  void oval(int x, int y, int w, int h, int color) {
    for (var row = 0; row < h; row++) {
      for (var column = 0; column < w; column++) {
        final dx = (column + 0.5) * 2 / w - 1;
        final dy = (row + 0.5) * 2 / h - 1;
        // A little under 1 avoids single pixels poking out on the four sides.
        if (dx * dx + dy * dy <= 0.98) px(x + column, y + row, color);
      }
    }
  }

  /// Fills the shape between the points.
  void poly(List<(int, int)> points, int color) {
    final ys = [for (final (_, y) in points) y];
    for (var y = ys.reduce(math.min); y <= ys.reduce(math.max); y++) {
      final crossings = <double>[];
      for (var i = 0; i < points.length; i++) {
        final (x0, y0) = points[i];
        final (x1, y1) = points[(i + 1) % points.length];
        final middle = y + 0.5;
        if ((y0 <= middle) != (y1 <= middle)) {
          crossings.add(x0 + (middle - y0) * (x1 - x0) / (y1 - y0));
        }
      }
      crossings.sort();
      for (var i = 0; i + 1 < crossings.length; i += 2) {
        final from = crossings[i].round();
        final to = crossings[i + 1].round();
        rect(from, y, to - from, 1, color);
      }
    }
  }

  /// Draws rows of characters. Each is looked up in [colors], and one without a
  /// color is left alone.
  void rows(int x, int y, List<String> rows, Map<String, int> colors) {
    for (final (row, text) in rows.indexed) {
      for (var column = 0; column < text.length; column++) {
        final color = colors[text[column]];
        if (color != null) px(x + column, y + row, color);
      }
    }
  }

  /// Puts another picture on this one. See-through pixels leave it as it is.
  void draw(Art other, int x, int y, {bool mirror = false}) {
    for (var row = 0; row < other.height; row++) {
      for (var column = 0; column < other.width; column++) {
        final color = other.get(
          mirror ? other.width - 1 - column : column,
          row,
        );
        if (color != 0) px(x + column, y + row, color);
      }
    }
  }

  /// Draws any shape as one solid body, lit from the top left: [shape] paints
  /// it in any color, and its edges then get the shades of [tone].
  void form(Tone tone, void Function(Art mask) shape, {int shade = 1}) {
    final mask = Art(width, height);
    shape(mask);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (!mask.filled(x, y)) continue;
        final dark =
            _open(mask, x + shade, y) ||
            _open(mask, x, y + shade) ||
            _open(mask, x + 1, y + 1);
        final light = _open(mask, x - 1, y) || _open(mask, x, y - 1);
        px(
          x,
          y,
          dark
              ? tone.dark
              : light
              ? tone.light
              : tone.mid,
        );
      }
    }
  }

  // The edge of the picture is not the edge of a shape that runs past it.
  bool _open(Art mask, int x, int y) =>
      mask.contains(x, y) && !mask.filled(x, y);

  void ball(int x, int y, int w, int h, Tone tone, {int shade = 1}) =>
      form(tone, (mask) => mask.oval(x, y, w, h, 1), shade: shade);

  void box(int x, int y, int w, int h, Tone tone, {int shade = 1}) =>
      form(tone, (mask) => mask.rect(x, y, w, h, 1), shade: shade);

  void shape(List<(int, int)> points, Tone tone, {int shade = 1}) =>
      form(tone, (mask) => mask.poly(points, 1), shade: shade);

  /// Puts a line around everything drawn so far.
  void outline(int color) {
    final edge = <(int, int)>[
      for (var y = 0; y < height; y++)
        for (var x = 0; x < width; x++)
          if (!filled(x, y) &&
              (filled(x - 1, y) ||
                  filled(x + 1, y) ||
                  filled(x, y - 1) ||
                  filled(x, y + 1)))
            (x, y),
    ];
    dots(edge, color);
  }

  /// The first row that has anything in it, or [height] if there is none.
  int get top {
    final index = pixels.indexWhere((color) => color != 0);
    return index < 0 ? height : index ~/ width;
  }

  /// The last row that has anything in it, or -1 if there is none.
  int get bottom {
    final index = pixels.lastIndexWhere((color) => color != 0);
    return index < 0 ? -1 : index ~/ width;
  }
}
