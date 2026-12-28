import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/progress/progress_strings.dart';
import 'package:night_inn/features/progress/week_progress.dart';

/// A tower for each week, with a lit window for every good night.
class WeeksChart extends StatelessWidget {
  const new(this.weeks, {super.key});

  /// Oldest first. The last one is the week on the screen.
  final List<WeekProgress> weeks;

  @override
  Widget build(BuildContext context) {
    final unit = PixelMetrics.unitOf(context);
    final counts = [for (final week in weeks) week.goodDays];
    return Semantics(
      label: ProgressStrings.weeksChart(weeks.first.monday, counts),
      image: true,
      container: true,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = (constraints.maxWidth / unit + 0.01).floor();
            final column = columns ~/ weeks.length;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomPaint(
                  size: Size(
                    column * weeks.length * unit,
                    _TowersPainter.height * unit,
                  ),
                  painter: _TowersPainter(counts, column, unit),
                ),
                Row(
                  children: [
                    for (final (index, count) in counts.indexed)
                      SizedBox(
                        width: column * unit,
                        child: PixelText(
                          '$count',
                          style: PixelTextStyle.label,
                          color: index == counts.length - 1
                              ? NightPalette.lamp
                              : NightPalette.text,
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
                SizedBox(
                  width: column * weeks.length * unit,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final week in [weeks.first, weeks.last])
                        Flexible(
                          child: PixelText(
                            ProgressStrings.date(week.monday),
                            color: NightPalette.textMuted,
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
    );
  }
}

class _TowersPainter extends CustomPainter {
  const new(this.counts, this.column, this.unit);

  static const _floors = 7;
  static const _floorHeight = 6;
  static const _roof = 6;
  static const _width = 13;
  static const int height = _roof + _floors * _floorHeight + 2;

  final List<int> counts;

  /// Width of a week, in art pixels.
  final int column;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    final art = PixelCanvas(canvas, scale: unit);
    const ground = height - 1;
    for (final (index, count) in counts.indexed) {
      final x = index * column + (column - _width) ~/ 2;
      final isShown = index == counts.length - 1;
      for (var row = 0; row < _roof; row++) {
        art.rect(
          x + _roof - 1 - row,
          row,
          _width - 2 * (_roof - 1 - row),
          1,
          isShown ? NightPalette.roof : NightPalette.roofShade,
        );
      }
      art
        ..rect(
          x + 1,
          _roof,
          _width - 2,
          ground - _roof,
          isShown ? NightPalette.wall : NightPalette.wallShade,
        )
        ..rect(x + _width - 3, _roof, 2, ground - _roof, NightPalette.wood);
      for (var floor = 0; floor < _floors; floor++) {
        // Lit from the ground up, like a bar.
        final y = ground - (floor + 1) * _floorHeight + 1;
        final isLit = floor < count;
        art
          ..rect(
            x + 3,
            y,
            5,
            4,
            isLit ? NightPalette.lamp : NightPalette.outline,
          )
          ..rect(x + 3, y, 5, 1, isLit ? NightPalette.moon : NightPalette.wood);
      }
    }
    art.rect(0, ground, column * counts.length, 1, NightPalette.controlEdge);
  }

  @override
  bool shouldRepaint(_TowersPainter oldDelegate) =>
      !_sameCounts(oldDelegate.counts, counts) ||
      oldDelegate.column != column ||
      oldDelegate.unit != unit;

  static bool _sameCounts(List<int> a, List<int> b) =>
      a.length == b.length &&
      a.indexed.every((entry) => b[entry.$1] == entry.$2);
}
