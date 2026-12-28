import 'dart:ui' show BoxHeightStyle;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Paints its child at a whole device pixel. Centering often leaves a fraction
/// of a pixel, which would blur the edges of pixel letters.
///
/// The position is measured from the nearest repaint boundary, because that can
/// move without painting again. So wrap a centered boundary, such as a list, in
/// a [PixelSnap] too.
class PixelSnap extends SingleChildRenderObjectWidget {
  const new({required Widget super.child, super.key});

  @override
  RenderPixelSnap createRenderObject(BuildContext context) =>
      RenderPixelSnap(MediaQuery.devicePixelRatioOf(context));

  @override
  void updateRenderObject(BuildContext context, RenderPixelSnap renderObject) =>
      renderObject.pixelRatio = MediaQuery.devicePixelRatioOf(context);
}

class RenderPixelSnap extends RenderProxyBox {
  new(this._pixelRatio);

  double _pixelRatio;
  double get pixelRatio => _pixelRatio;
  set pixelRatio(double value) {
    if (value == _pixelRatio) return;
    _pixelRatio = value;
    markNeedsPaint();
  }

  double snap(double position) =>
      (position * _pixelRatio).roundToDouble() / _pixelRatio;

  @override
  void paint(PaintingContext context, Offset offset) =>
      super.paint(context, Offset(snap(offset.dx), snap(offset.dy)));
}

/// Snaps every word of a [Text] on its own. Centered lines of different lengths
/// have different centers, and the engine rounds font sizes slightly, so the
/// end of a long line drifts away from whole pixels.
class PixelTextSnap extends PixelSnap {
  const new({required Text super.child, super.key});

  @override
  RenderPixelSnap createRenderObject(BuildContext context) =>
      _RenderTextSnap(MediaQuery.devicePixelRatioOf(context));
}

class _RenderTextSnap extends RenderPixelSnap {
  new(super._pixelRatio);

  /// Shifts are rounded to this part of a device pixel. The engine places
  /// letters in quarter pixels, so what is left over does not show, and the
  /// text is painted a handful of times at most.
  static const _stepsPerPixel = 16;

  static final _word = RegExp(r'\S+');

  /// The areas of the text that need each shift, in steps. Null until painted.
  Map<int, Path>? _areas;

  // Called for any change to the text too, even one like its alignment that
  // moves words without a new layout.
  @override
  void markNeedsPaint() {
    _areas = null;
    super.markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final paragraph = child;
    if (paragraph is! RenderParagraph) return super.paint(context, offset);

    final origin = Offset(snap(offset.dx), snap(offset.dy));
    final areas = _areas ??= _findAreas(paragraph);
    Offset shifted(int steps) =>
        origin + Offset(steps / _stepsPerPixel / pixelRatio, 0);

    if (areas.length < 2) {
      return context.paintChild(
        paragraph,
        shifted(areas.keys.firstOrNull ?? 0),
      );
    }
    for (final MapEntry(key: steps, value: area) in areas.entries) {
      context.canvas
        ..save()
        ..clipPath(area.shift(origin), doAntiAlias: false);
      context.paintChild(paragraph, shifted(steps));
      context.canvas.restore();
    }
  }

  /// Splits the text into areas that tile it completely.
  Map<int, Path> _findAreas(RenderParagraph paragraph) {
    final text = paragraph.text.toPlainText();
    final lines = <double, List<TextBox>>{};
    for (final word in _word.allMatches(text)) {
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: word.start, extentOffset: word.end),
        // Gives every box in a line the same top, whatever its font.
        boxHeightStyle: BoxHeightStyle.max,
      );
      for (final box in boxes) {
        (lines[box.top] ??= []).add(box);
      }
    }

    final areas = <int, Path>{};
    for (final boxes in lines.values) {
      boxes.sort((a, b) => a.left.compareTo(b.left));
      for (final (index, box) in boxes.indexed) {
        // The true width is a whole number of pixels. Sharing the drift between
        // both ends of the word keeps it too small to see.
        final width = box.right - box.left;
        final start = box.left - (snap(width) - width) / 2;
        final steps = ((snap(start) - start) * pixelRatio * _stepsPerPixel)
            .round();
        // Cut between words, where there is no ink: some renderers soften the
        // edge of a clip. The outer edges leave room for tall accents and for
        // letters that reach past their box.
        final height = box.bottom - box.top;
        (areas[steps] ??= Path()).addRect(
          Rect.fromLTRB(
            index == 0 ? -height : (boxes[index - 1].right + box.left) / 2,
            box.top == lines.keys.first ? box.top - height : box.top,
            index == boxes.length - 1
                ? size.width + height
                : (box.right + boxes[index + 1].left) / 2,
            box.top == lines.keys.last ? box.bottom + height : box.bottom,
          ),
        );
      }
    }
    return areas;
  }
}
