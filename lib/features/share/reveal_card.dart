import 'dart:ui';

import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/features/share/reveal_words.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// Who is shown on a card, or next to what they say.
typedef RevealPortrait = ({PixelSpriteSheet sheet, String sprite});

/// A line or more of a card.
typedef RevealLine = ({String text, Color color, int maxLines});

RevealLine headline(String text, {Color color = NightPalette.moon}) =>
    (text: text, color: color, maxLines: 2);

RevealLine detail(String text, {Color? color, int maxLines = 2}) =>
    (text: text, color: color ?? NightPalette.text, maxLines: maxLines);

/// The box at the bottom of the picture that says what is going on.
class RevealCard {
  new _(
    this._words,
    this._portrait,
    this._cast,
    this._grade,
    this._portraitScale,
  );

  static const _padding = 6;
  static const _gap = 6;
  static const _portraitWidth = 24;
  static const _portraitHeight = 32;
  static const _moonScale = 2;
  static final int _moonHeight = PixelGlyph.moon.height * _moonScale;

  static final Paint _paint = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none;

  final List<RevealWords> _words;
  final RevealPortrait? _portrait;

  /// Side by side above the words.
  final List<RevealPortrait> _cast;
  final NightGrade? _grade;
  final int _portraitScale;

  /// Whoever calls this disposes the card.
  static Future<RevealCard> make({
    required int width,
    required List<RevealLine> lines,
    RevealPortrait? portrait,
    List<RevealPortrait> cast = const [],
    NightGrade? grade,
    int portraitScale = 2,
  }) async {
    final room =
        width -
        2 * _padding -
        (portrait == null ? 0 : _portraitWidth * portraitScale + _gap);
    return RevealCard._(
      [
        for (final line in lines)
          await RevealWords.write(
            line.text,
            maxWidth: room,
            color: line.color,
            maxLines: line.maxLines,
            isCentered: portrait == null,
          ),
      ],
      portrait,
      cast,
      grade,
      portraitScale,
    );
  }

  int get _textHeight =>
      _words.fold(0, (sum, words) => sum + words.height) +
      (_grade == null ? 0 : _moonHeight + _gap) +
      (_cast.isEmpty ? 0 : _portraitHeight + _gap);

  int get height {
    final portrait = _portrait == null ? 0 : _portraitHeight * _portraitScale;
    return 2 * _padding + (_textHeight > portrait ? _textHeight : portrait);
  }

  void draw(
    Canvas canvas, {
    required int left,
    required int bottom,
    required int width,
    required int height,
    Duration elapsed = Duration.zero,
  }) {
    final top = bottom - height;
    PixelCanvas(
      canvas,
      scale: 1,
    ).frame(left, top, width, height, PixelPanel.colors);

    var x = left + _padding;
    if (_portrait case (:final sheet, :final sprite)) {
      final size = _portraitHeight * _portraitScale;
      canvas
        ..save()
        ..translate(x.toDouble(), (top + (height - size) ~/ 2).toDouble())
        ..scale(_portraitScale.toDouble());
      sheet.draw(canvas, sprite, 0, 0, _paint, elapsed: elapsed);
      canvas.restore();
      x += _portraitWidth * _portraitScale + _gap;
    }

    var y = top + (height - _textHeight) ~/ 2;
    final right = left + width - _padding;
    if (_grade case final grade?) {
      _drawMoons(canvas, grade, (x + right) ~/ 2, y);
      y += _moonHeight + _gap;
    }
    if (_cast.isNotEmpty) {
      const step = _portraitWidth + 2;
      var left = (x + right) ~/ 2 - (_cast.length * step - 2) ~/ 2;
      for (final (:sheet, :sprite) in _cast) {
        sheet.draw(canvas, sprite, left, y, _paint, elapsed: elapsed);
        left += step;
      }
      y += _portraitHeight + _gap;
    }
    for (final words in _words) {
      words.draw(
        canvas,
        _portrait == null ? x + (right - x - words.width) ~/ 2 : x,
        y,
      );
      y += words.height;
    }
  }

  static void _drawMoons(Canvas canvas, NightGrade grade, int center, int y) {
    const gap = 4;
    const count = 4;
    final step = PixelGlyph.moon.width * _moonScale + gap;
    final left = center - (step * count - gap) ~/ 2;
    for (final value in NightGrade.values) {
      PixelCanvas(
        canvas,
        scale: _moonScale.toDouble(),
        origin: Offset((left + value.index * step).toDouble(), y.toDouble()),
      ).sprite(0, 0, PixelGlyph.moon.rows, {
        '#': value.index <= grade.index
            ? NightPalette.moon
            : NightPalette.panelLight,
      });
    }
  }

  void dispose() {
    for (final words in _words) {
      words.dispose();
    }
  }
}
