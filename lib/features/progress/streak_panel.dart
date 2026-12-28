import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/streak/streak.dart';
import 'package:night_inn/features/progress/progress_strings.dart';

/// The streak, and how the spare candles protect it.
class StreakPanel extends StatelessWidget {
  const new(this.streak, {super.key});

  final Streak streak;

  @override
  Widget build(BuildContext context) {
    final Streak(:current, :best, :candles) = streak;
    return PixelPanel(
      title: ProgressStrings.streak,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: PixelMetrics.gap,
            children: [
              PixelText(
                ProgressStrings.nights(current),
                style: PixelTextStyle.display,
                color: NightPalette.lamp,
              ),
              Semantics(
                label: ProgressStrings.candles(candles),
                image: true,
                container: true,
                child: _Candles(candles),
              ),
            ],
          ),
          if (best > current)
            PixelText(
              ProgressStrings.best(best),
              color: NightPalette.textMuted,
            ),
          const SizedBox(height: PixelMetrics.gapSmall),
          PixelText(
            current == 0
                ? ProgressStrings.noStreak
                : candles > 0
                ? ProgressStrings.candleHelps
                : ProgressStrings.noCandle(
                    ProgressStrings.nightsToCandle(current),
                  ),
          ),
          const PixelText(
            ProgressStrings.roughIsFine,
            color: NightPalette.textMuted,
          ),
        ],
      ),
    );
  }
}

/// A burning candle for each spare one, and a stub for each empty place.
class _Candles extends StatelessWidget {
  const new(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    final unit = PixelMetrics.unitOf(context) * 2;
    // Never fewer than the user has, even if the limit is lowered one day.
    final places = max(count, Balance.maxCandles);
    return PixelSnap(
      child: CustomPaint(
        size: Size(
          (places * _CandlePainter.step - 2) * unit,
          _CandlePainter.height * unit,
        ),
        painter: _CandlePainter(count, places, unit),
      ),
    );
  }
}

class _CandlePainter extends CustomPainter {
  const new(this.count, this.places, this.unit);

  static const int step = 9;
  static const int height = 14;

  static const _burning = [
    '...o...',
    '...f...',
    '..ofo..',
    '..fmf..',
    '..omo..',
    '...w...',
    '..sss..',
    '..scc..',
    '..scc..',
    '..scc..',
    '..scc..',
    '..scc..',
    'rrrrrrr',
    '.ddddd.',
  ];
  static const _stub = [
    '.......',
    '.......',
    '.......',
    '.......',
    '.......',
    '.......',
    '.......',
    '.......',
    '.......',
    '...w...',
    '..eee..',
    '..eee..',
    'rrrrrrr',
    '.ddddd.',
  ];
  static const Map<String, Color> _colors = {
    'o': NightPalette.lampDim,
    'f': NightPalette.lamp,
    'm': NightPalette.moon,
    'w': NightPalette.outline,
    's': NightPalette.star,
    'c': NightPalette.textMuted,
    'e': NightPalette.starDim,
    'r': NightPalette.lampDim,
    'd': NightPalette.actionShade,
  };

  final int count;
  final int places;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    final art = PixelCanvas(canvas, scale: unit);
    for (var i = 0; i < places; i++) {
      art.sprite(i * step, 0, i < count ? _burning : _stub, _colors);
    }
  }

  @override
  bool shouldRepaint(_CandlePainter oldDelegate) =>
      oldDelegate.count != count ||
      oldDelegate.places != places ||
      oldDelegate.unit != unit;
}
