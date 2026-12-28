import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/night/night_score.dart';

/// How a grade looks in a chart: a color, and one to four dots so that nobody
/// has to tell the colors apart.
abstract final class GradeMarks {
  static const _dot = 2;
  static const _gap = 1;
  static const int height = _dot;
  static final int width = NightGrade.values.length * (_dot + _gap) - _gap;

  static Color colorOf(NightGrade grade) => switch (grade) {
    NightGrade.wonderful => NightPalette.lamp,
    NightGrade.good => NightPalette.good,
    NightGrade.rough => NightPalette.controlEdge,
    NightGrade.haunted => NightPalette.dangerLight,
  };

  static void paint(PixelCanvas art, int x, int y, NightGrade grade) {
    for (var i = 0; i < NightGrade.values.length; i++) {
      art.rect(
        x + i * (_dot + _gap),
        y,
        _dot,
        _dot,
        i <= grade.index ? colorOf(grade) : NightPalette.outline,
      );
    }
  }
}

/// The dots of one grade, as decoration beside its name.
class GradeDots extends StatelessWidget {
  const new(this.grade, {super.key});

  final NightGrade grade;

  @override
  Widget build(BuildContext context) {
    final unit = PixelMetrics.unitOf(context);
    return CustomPaint(
      size: Size(GradeMarks.width * unit, GradeMarks.height * unit),
      painter: _DotsPainter(grade, unit),
    );
  }
}

class _DotsPainter extends CustomPainter {
  const new(this.grade, this.unit);

  final NightGrade grade;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) =>
      GradeMarks.paint(PixelCanvas(canvas, scale: unit), 0, 0, grade);

  @override
  bool shouldRepaint(_DotsPainter oldDelegate) =>
      oldDelegate.grade != grade || oldDelegate.unit != unit;
}
