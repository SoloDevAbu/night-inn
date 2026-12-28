import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/features/progress/grade_marks.dart';
import 'package:night_inn/features/progress/progress_strings.dart';
import 'package:night_inn/features/progress/week_progress.dart';

/// One bar for each night of a week, with the planned sleep marked on it.
class SleepChart extends StatelessWidget {
  const new(this.week, {super.key});

  static const _hoursPerLine = 4;
  static const _unitsPerLine = 26;
  static const PixelTextStyle _style = PixelTextStyle.body;

  final WeekProgress week;

  /// At least eight hours, so that short nights look short.
  int get _lines {
    final longest = week.nights.fold(
      const Duration(hours: 2 * _hoursPerLine),
      (longest, night) => [
        longest,
        night.asleep,
        night.planned,
      ].reduce((a, b) => a > b ? a : b),
    );
    return (longest.inMinutes / (_hoursPerLine * 60)).ceil();
  }

  @override
  Widget build(BuildContext context) {
    final unit = PixelMetrics.unitOf(context);
    final textSize = _style.scalerOf(context).scale(_style.size);
    // Half a line above the top one, so that its label fits.
    final textUnits = (textSize * 1.15 / unit).ceil();
    final top = textUnits ~/ 2 + 1;
    final lines = _lines;
    // The letters of the font are 0.4 em wide.
    final axis = (textSize * 0.4 * 3 / unit).ceil() + 3;
    final height = top + lines * _unitsPerLine + 4 + GradeMarks.height;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: ProgressStrings.sleepChart,
          image: true,
          container: true,
          child: ExcludeSemantics(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = (constraints.maxWidth / unit + 0.01).floor();
                final column = max(0, columns - axis) ~/ 7;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomPaint(
                      painter: _SleepPainter(
                        week: week,
                        unit: unit,
                        axis: axis,
                        column: column,
                        top: top,
                        lines: lines,
                      ),
                      child: SizedBox(
                        width: (axis + column * 7) * unit,
                        height: height * unit,
                        child: Stack(
                          children: [
                            for (var line = 1; line <= lines; line++)
                              Positioned(
                                top:
                                    (top +
                                        (lines - line) * _unitsPerLine -
                                        textUnits ~/ 2) *
                                    unit,
                                left: 0,
                                child: PixelText(
                                  ProgressStrings.hours(line * _hoursPerLine),
                                  color: NightPalette.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(left: axis * unit),
                      child: Row(
                        children: [
                          for (
                            var day = DateTime.monday;
                            day <= DateTime.sunday;
                            day++
                          )
                            SizedBox(
                              width: column * unit,
                              child: PixelText(
                                ProgressStrings.dayLetter(day),
                                textAlign: TextAlign.center,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: PixelMetrics.gapSmall),
        const ExcludeSemantics(child: _Legend()),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final unit = PixelMetrics.unitOf(context);
    return Wrap(
      spacing: PixelMetrics.gap,
      children: [
        for (final grade in NightGrade.values.reversed)
          _LegendEntry(GradeDots(grade), ProgressStrings.grade(grade)),
        _LegendEntry(
          SizedBox(
            width: GradeMarks.width * unit,
            height: unit,
            child: const ColoredBox(color: NightPalette.star),
          ),
          ProgressStrings.planned,
        ),
      ],
    );
  }
}

class _LegendEntry extends StatelessWidget {
  const new(this.mark, this.name);

  final Widget mark;
  final String name;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      PixelSnap(child: mark),
      const SizedBox(width: PixelMetrics.gapSmall),
      Flexible(child: PixelText(name, color: NightPalette.textMuted)),
    ],
  );
}

class _SleepPainter extends CustomPainter {
  const new({
    required this.week,
    required this.unit,
    required this.axis,
    required this.column,
    required this.top,
    required this.lines,
  });

  final WeekProgress week;
  final double unit;

  /// Sizes in art pixels: the space for the hours, the width of a day, and the
  /// space above the highest line.
  final int axis;
  final int column;
  final int top;
  final int lines;

  int _unitsFor(Duration time) =>
      time.inMinutes *
      SleepChart._unitsPerLine ~/
      (SleepChart._hoursPerLine * 60);

  @override
  void paint(Canvas canvas, Size size) {
    final art = PixelCanvas(canvas, scale: unit);
    final ground = top + lines * SleepChart._unitsPerLine;
    for (var line = 1; line <= lines; line++) {
      final y = ground - line * SleepChart._unitsPerLine;
      art.rect(axis, y, column * 7, 1, NightPalette.wall);
    }

    final width = min(GradeMarks.width, column - 2);
    if (width > 0) {
      for (var day = 0; day < 7; day++) {
        final night = week.nightOn(day + 1);
        if (night == null) continue;
        final x = axis + day * column + (column - width) ~/ 2;
        // Even a moment of sleep shows.
        final height = max(1, _unitsFor(night.asleep));
        art
          ..rect(
            x,
            ground - height,
            width,
            height,
            GradeMarks.colorOf(night.grade),
          )
          ..rect(x, ground - height, width, 1, NightPalette.star);
        final planned = ground - _unitsFor(night.planned);
        art
          ..rect(x - 2, planned - 1, width + 4, 3, NightPalette.outline)
          ..rect(x - 2, planned, width + 4, 1, NightPalette.star);
        GradeMarks.paint(art, x, ground + 3, night.grade);
      }
    }
    art.rect(axis, ground, column * 7, 1, NightPalette.controlEdge);
  }

  @override
  bool shouldRepaint(_SleepPainter oldDelegate) =>
      oldDelegate.week != week ||
      oldDelegate.unit != unit ||
      oldDelegate.axis != axis ||
      oldDelegate.column != column ||
      oldDelegate.top != top ||
      oldDelegate.lines != lines;
}
