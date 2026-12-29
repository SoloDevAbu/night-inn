import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Sizes shared by every control.
abstract final class PixelMetrics {
  /// Smallest width and height of anything that can be touched.
  static const minTarget = 48.0;

  static const gapSmall = 8.0;
  static const gap = 16.0;

  /// Widest that text and controls get on tablets.
  static const maxContentWidth = 360.0;

  /// Whether the user's text is so large that things side by side need lines
  /// of their own.
  static bool hasLargeText(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(10) > 13;

  static const _nominalUnit = 2.0;

  /// Logical size of one art pixel in controls: about 2 dp, rounded to whole
  /// device pixels so that every edge has the same thickness.
  static double unitOf(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return math.max(1, (_nominalUnit * ratio).round()) / ratio;
  }
}
