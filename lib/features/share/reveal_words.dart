import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:night_inn/design/design.dart';

/// Text with one art pixel for each dot of Jersey 10. A video enlarges it, so a
/// half transparent edge would show as a big gray block. VT323 has dots half as
/// wide as they are high, which turn into blots at this size.
class RevealWords {
  new _(this._image, this.width, this.height);

  final Image _image;
  final int width;
  final int height;

  static final Paint _paint = Paint()..filterQuality = FilterQuality.none;

  /// Whoever calls this disposes the words. The last of [maxLines] ends in
  /// dots if there is more.
  static Future<RevealWords> write(
    String text, {
    required int maxWidth,
    Color color = NightPalette.text,
    int maxLines = 2,
    bool isCentered = false,
  }) async {
    // The size at which a dot is one pixel, from the font file: units per em
    // divided by units per dot.
    const size = 1400 / 75;
    const lineHeight = 14;
    Paragraph layOut(String text, double width, {int? lines}) {
      final builder =
          ParagraphBuilder(
              ParagraphStyle(
                maxLines: lines,
                // It would keep even text without a limit on one line.
                ellipsis: lines == null ? null : '...',
              ),
            )
            ..pushStyle(
              PixelTextStyle.label
                  .resolve(NightPalette.star)
                  .copyWith(
                    fontSize: size,
                    // Joined letters are hard to read this small.
                    fontFeatures: const [FontFeature.disable('liga')],
                  )
                  .getTextStyle(),
            )
            ..addText(text);
      return builder.build()..layout(ParagraphConstraints(width: width));
    }

    // Lines are drawn one by one, so that each starts at a whole pixel.
    final whole = layOut(text, maxWidth.toDouble());
    final lines = <Paragraph>[];
    var start = 0;
    while (start < text.length && lines.length < maxLines) {
      final isLast = lines.length == maxLines - 1;
      final end = whole.getLineBoundary(TextPosition(offset: start)).end;
      final line = isLast ? text.substring(start) : text.substring(start, end);
      lines.add(layOut(line.trim(), maxWidth.toDouble(), lines: 1));
      start = end > start ? end : text.length;
      // A line break belongs to no line.
      while (start < text.length && text[start].trim().isEmpty) {
        start++;
      }
    }
    whole.dispose();

    final width = lines.isEmpty
        ? 1
        : lines
              .map((line) => line.longestLine.ceil())
              .reduce((a, b) => a > b ? a : b)
              .clamp(1, maxWidth);
    final height = (lines.length * lineHeight).clamp(1, 1000);
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    for (final (index, line) in lines.indexed) {
      final left = isCentered ? (width - line.longestLine.ceil()) ~/ 2 : 0;
      // The fonts sit on whole pixels when their baseline does.
      final top = index * lineHeight + lineHeight - 3 - line.alphabeticBaseline;
      canvas.drawParagraph(line, Offset(left.toDouble(), top));
      line.dispose();
    }
    final picture = recorder.endRecording();
    final soft = await picture.toImage(width, height);
    picture.dispose();
    try {
      return RevealWords._(await _harden(soft, color), width, height);
    } finally {
      soft.dispose();
    }
  }

  /// Makes every pixel either [color] or nothing.
  static Future<Image> _harden(Image soft, Color color) async {
    final pixels = (await soft.toByteData())!;
    final solid =
        (color.r * 255).round() << 24 |
        (color.g * 255).round() << 16 |
        (color.b * 255).round() << 8 |
        0xFF;
    for (var i = 0; i < pixels.lengthInBytes; i += 4) {
      pixels.setUint32(i, pixels.getUint8(i + 3) >= 128 ? solid : 0);
    }
    final done = Completer<Image>();
    decodeImageFromPixels(
      Uint8List.sublistView(pixels),
      soft.width,
      soft.height,
      PixelFormat.rgba8888,
      done.complete,
    );
    return await done.future;
  }

  void draw(Canvas canvas, int x, int y) =>
      canvas.drawImage(_image, Offset(x.toDouble(), y.toDouble()), _paint);

  void dispose() => _image.dispose();
}
