import 'dart:async';
import 'dart:math' as math;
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
    // Room for any script. What it needs of that is measured afterwards.
    const above = 28;
    const slot = above + 16;
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    for (final (index, line) in lines.indexed) {
      final left = isCentered ? (width - line.longestLine.ceil()) ~/ 2 : 0;
      // The font sits on whole pixels when its baseline does.
      final top = index * slot + above - line.alphabeticBaseline;
      canvas.drawParagraph(line, Offset(left.toDouble(), top));
      line.dispose();
    }
    final picture = recorder.endRecording();
    final drawn = await picture.toImage(
      width,
      math.max(1, lines.length) * slot,
    );
    picture.dispose();
    final ByteData soft;
    try {
      soft = (await drawn.toByteData())!;
    } finally {
      drawn.dispose();
    }

    final solid =
        (color.r * 255).round() << 24 |
        (color.g * 255).round() << 16 |
        (color.b * 255).round() << 8 |
        0xFF;
    final rows = <Uint32List>[];
    for (var index = 0; index < lines.length; index++) {
      final inSlot = [
        for (var y = index * slot; y < (index + 1) * slot; y++)
          _harden(soft, y, width, solid),
      ];
      // Jersey 10 needs 11 rows above its baseline and 3 below. Letters that it
      // does not have come from a font of the phone, which can need more.
      final first = inSlot.indexWhere(_hasInk);
      final last = inSlot.lastIndexWhere(_hasInk);
      rows.addAll(
        inSlot.sublist(
          first < 0 ? above - 11 : math.min(first, above - 11),
          math.max(last + 1, above + 3),
        ),
      );
    }
    if (rows.isEmpty) rows.add(Uint32List(width));
    return RevealWords._(await _imageOf(rows), width, rows.length);
  }

  static bool _hasInk(Uint32List row) => row.any((pixel) => pixel != 0);

  /// One row, with every pixel either [solid] or nothing. The limit is low so
  /// that thin strokes of other fonts stay whole. The dots of Jersey 10 fill
  /// their pixels anyway.
  static Uint32List _harden(ByteData soft, int y, int width, int solid) {
    final row = ByteData(width * 4);
    for (var x = 0; x < width; x++) {
      if (soft.getUint8((y * width + x) * 4 + 3) >= 96) {
        row.setUint32(x * 4, solid);
      }
    }
    return Uint32List.sublistView(row);
  }

  static Future<Image> _imageOf(List<Uint32List> rows) {
    final width = rows.first.length;
    final pixels = Uint32List(width * rows.length);
    for (final (y, row) in rows.indexed) {
      pixels.setAll(y * width, row);
    }
    final done = Completer<Image>();
    decodeImageFromPixels(
      Uint8List.sublistView(pixels),
      width,
      rows.length,
      PixelFormat.rgba8888,
      done.complete,
    );
    return done.future;
  }

  void draw(Canvas canvas, int x, int y) =>
      canvas.drawImage(_image, Offset(x.toDouble(), y.toDouble()), _paint);

  void dispose() => _image.dispose();
}
