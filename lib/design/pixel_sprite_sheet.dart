import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:night_inn/design/pixel_frames.dart';
import 'package:night_inn/design/pixel_metrics.dart';

/// Where one sprite sits in a sheet. Its frames are side by side, left to
/// right, all of the same size.
class PixelSpriteData {
  const new({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.frames,
    required this.frameTime,
  });

  final int x;
  final int y;
  final int width;
  final int height;
  final int frames;
  final Duration frameTime;

  Rect source(int frame) => Rect.fromLTWH(
    (x + width * (frame % frames)).toDouble(),
    y.toDouble(),
    width.toDouble(),
    height.toDouble(),
  );
}

/// One image that holds many sprites, described by a JSON file next to it:
///
/// ```json
/// {
///   "image": "guests.png",
///   "sprites": {
///     "ghost_idle": {
///       "x": 0, "y": 0, "width": 16, "height": 16, "frames": 4, "frameMs": 200
///     }
///   }
/// }
/// ```
///
/// `frames` is 1 when left out; `frameMs` is needed for more than one frame.
class PixelSpriteSheet {
  new _(this.image, this.sprites);

  final ui.Image image;
  final Map<String, PixelSpriteData> sprites;

  /// Loads a sheet from the asset path of its JSON file. Throws a
  /// [FormatException] that names the problem if the file is wrong. Whoever
  /// loads a sheet calls [dispose] when nothing draws it anymore.
  static Future<PixelSpriteSheet> load(
    String path, {
    AssetBundle? bundle,
  }) async {
    final assets = bundle ?? rootBundle;
    final json = jsonDecode(await assets.loadString(path));
    if (json case {
      'image': final String imageName,
      'sprites': final Map<String, Object?> entries,
    }) {
      final sprites = {
        for (final MapEntry(:key, :value) in entries.entries)
          key: _parse(path, key, value),
      };
      final folder = path.substring(0, path.lastIndexOf('/') + 1);
      final image = await _decode(await assets.load('$folder$imageName'));
      for (final MapEntry(:key, value: sprite) in sprites.entries) {
        if (sprite.x + sprite.width * sprite.frames > image.width ||
            sprite.y + sprite.height > image.height) {
          image.dispose();
          throw FormatException('$path: "$key" reaches outside $imageName');
        }
      }
      return PixelSpriteSheet._(image, Map.unmodifiable(sprites));
    }
    throw FormatException('$path: needs "image" and "sprites"');
  }

  static PixelSpriteData _parse(String path, String name, Object? value) {
    if (value
        case {
          'x': final int x,
          'y': final int y,
          'width': final int width,
          'height': final int height,
        }
        when x >= 0 && y >= 0 && width > 0 && height > 0) {
      final frames = value['frames'] ?? 1;
      final frameMs = value['frameMs'] ?? 0;
      if (frames is int &&
          frameMs is int &&
          frames > 0 &&
          (frames == 1 || frameMs > 0)) {
        return PixelSpriteData(
          x: x,
          y: y,
          width: width,
          height: height,
          frames: frames,
          frameTime: Duration(milliseconds: frameMs),
        );
      }
    }
    throw FormatException('$path: "$name" has a missing or invalid number');
  }

  static Future<ui.Image> _decode(ByteData data) async {
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  /// Looks up a sprite, or throws an [ArgumentError] if there is none.
  PixelSpriteData operator [](String name) =>
      sprites[name] ??
      (throw ArgumentError.value(name, 'name', 'no such sprite'));

  void dispose() => image.dispose();
}

/// Shows a sprite and plays its animation. Without a [semanticLabel] it counts
/// as decoration and screen readers skip it.
class PixelSprite extends StatelessWidget {
  const new({
    required this.sheet,
    required this.name,
    super.key,
    this.scale = 1,
    this.semanticLabel,
  });

  final PixelSpriteSheet sheet;
  final String name;

  /// Whole number of art pixels per sprite pixel.
  final int scale;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final sprite = sheet[name];
    final unit = PixelMetrics.unitOf(context) * scale;
    final art = PixelFrames(
      // A different sprite starts from its first frame.
      key: ValueKey(name),
      count: sprite.frames,
      frameTime: sprite.frameTime,
      builder: (context, frame) => RepaintBoundary(
        child: CustomPaint(
          size: Size(sprite.width * unit, sprite.height * unit),
          painter: _SpritePainter(sheet.image, sprite, frame),
        ),
      ),
    );
    final label = semanticLabel;
    if (label == null) return art;
    return Semantics(label: label, image: true, child: art);
  }
}

class _SpritePainter extends CustomPainter {
  new(this.image, this.sprite, this.frame) : super(repaint: frame);

  final ui.Image image;
  final PixelSpriteData sprite;
  final ValueListenable<int> frame;

  // Nearest neighbor: a pixel stays a pixel. See PixelCanvas.
  static final _paint = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawImageRect(
    image,
    sprite.source(frame.value),
    Offset.zero & size,
    _paint,
  );

  @override
  bool shouldRepaint(_SpritePainter oldDelegate) =>
      oldDelegate.image != image ||
      oldDelegate.sprite != sprite ||
      oldDelegate.frame != frame;
}
