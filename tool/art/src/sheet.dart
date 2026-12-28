import 'dart:convert';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

import 'art.dart';

/// One named sprite: a still picture or a short animation.
class Sprite {
  new(this.name, this.frames, {this.frameMs = 0}) {
    if (frames.length > 1 && frameMs <= 0) {
      throw ArgumentError('$name moves, so it needs a speed');
    }
    final first = frames.first;
    if (frames.any(
      (frame) => frame.width != first.width || frame.height != first.height,
    )) {
      throw ArgumentError('$name has frames of different sizes');
    }
  }

  new still(String name, Art art) : this(name, [art]);

  final String name;
  final List<Art> frames;
  final int frameMs;

  int get width => frames.first.width;
  int get height => frames.first.height;
  int get stripWidth => width * frames.length;
}

/// Many sprites in one image, in the format that `PixelSpriteSheet` reads.
class Sheet {
  new _(this.name, this.art, this._entries);

  /// Lays out the sprites in rows, tallest first, so the same sprites always
  /// give the same sheet.
  factory pack(String name, List<Sprite> sprites, {int width = 1024}) {
    final names = {for (final sprite in sprites) sprite.name};
    if (names.length != sprites.length) {
      throw ArgumentError('$name has two sprites with the same name');
    }
    final sorted = [...sprites]
      ..sort((a, b) {
        final byHeight = b.height.compareTo(a.height);
        return byHeight != 0 ? byHeight : a.name.compareTo(b.name);
      });
    final positions = <Sprite, (int, int)>{};
    var x = 0;
    var y = 0;
    var rowHeight = 0;
    var usedWidth = 0;
    for (final sprite in sorted) {
      if (sprite.stripWidth > width) {
        throw ArgumentError('${sprite.name} is wider than the sheet');
      }
      if (x + sprite.stripWidth > width) {
        x = 0;
        y += rowHeight;
        rowHeight = 0;
      }
      positions[sprite] = (x, y);
      x += sprite.stripWidth;
      usedWidth = math.max(usedWidth, x);
      rowHeight = math.max(rowHeight, sprite.height);
    }
    final height = y + rowHeight;
    if (height > maxSize) throw ArgumentError('$name is too tall: $height');

    final art = Art(usedWidth, height);
    for (final MapEntry(key: sprite, value: (left, top)) in positions.entries) {
      for (final (index, frame) in sprite.frames.indexed) {
        art.draw(frame, left + index * sprite.width, top);
      }
    }
    final entries = <String, Map<String, int>>{
      for (final sprite in [
        ...sprites,
      ]..sort((a, b) => a.name.compareTo(b.name)))
        sprite.name: {
          'x': positions[sprite]!.$1,
          'y': positions[sprite]!.$2,
          'width': sprite.width,
          'height': sprite.height,
          if (sprite.frames.length > 1) ...{
            'frames': sprite.frames.length,
            'frameMs': sprite.frameMs,
          },
        },
    };
    return Sheet._(name, art, entries);
  }

  /// Every Android phone can show a texture of this size.
  static const maxSize = 2048;

  final String name;
  final Art art;
  final Map<String, Map<String, int>> _entries;

  Iterable<String> get spriteNames => _entries.keys;

  /// Where all frames of a sprite are in [art].
  ({int x, int y, int width, int height}) place(String name) {
    final entry = _entries[name]!;
    return (
      x: entry['x']!,
      y: entry['y']!,
      width: entry['width']! * (entry['frames'] ?? 1),
      height: entry['height']!,
    );
  }

  /// One sprite per line, so that a change is easy to review.
  String get json {
    final lines = [
      for (final MapEntry(:key, :value) in _entries.entries)
        '    ${jsonEncode(key)}: ${jsonEncode(value)}',
    ];
    return '{\n  "image": "$name.png",\n  "sprites": {\n'
        '${lines.join(',\n')}\n  }\n}\n';
  }

  /// The image as PNG, with a color table to keep the app small.
  List<int> get png {
    final colors = {0, ...art.pixels}.toList()..sort();
    if (colors.length > 256) {
      throw StateError('$name has ${colors.length} colors, at most 256 fit');
    }
    final palette = img.PaletteUint8(colors.length, 4);
    for (final (index, color) in colors.indexed) {
      palette.setRgba(
        index,
        color >> 16 & 0xFF,
        color >> 8 & 0xFF,
        color & 0xFF,
        color >> 24 & 0xFF,
      );
    }
    final indexes = {for (final (index, color) in colors.indexed) color: index};
    final image = img.Image(
      width: art.width,
      height: art.height,
      numChannels: 4,
      withPalette: true,
      palette: palette,
    );
    for (final pixel in image) {
      pixel.index = indexes[art.get(pixel.x, pixel.y)]!;
    }
    return img.encodePng(image, level: 9);
  }
}
