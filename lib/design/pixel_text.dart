import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:night_inn/design/night_palette.dart';
import 'package:night_inn/design/pixel_snap.dart';

/// The text styles of the app: chunky Jersey 10 for short text, and VT323 for
/// anything longer.
enum PixelTextStyle {
  display(_jersey, 38, _jerseyDotsPerEm),
  title(_jersey, 28, _jerseyDotsPerEm),
  label(_jersey, 20, _jerseyDotsPerEm),
  body(_vt323, 20, _vt323DotsPerEm);

  new(this.family, this.size, this._dotsPerEm);

  static const _jersey = 'Jersey10';
  static const _vt323 = 'VT323';

  // Read from the font files: units per em divided by units per dot.
  static const double _jerseyDotsPerEm = 1400 / 75;
  static const double _vt323DotsPerEm = 1000 / 80;

  final String family;
  final double size;
  final double _dotsPerEm;

  TextStyle resolve(Color color) => TextStyle(
    inherit: false,
    color: color,
    fontFamily: family,
    // Jersey 10 has no rupee sign, and prices need one.
    fontFamilyFallback: const [_vt323],
    fontSize: size,
    height: 1.15,
    leadingDistribution: TextLeadingDistribution.even,
    textBaseline: TextBaseline.alphabetic,
    decoration: TextDecoration.none,
  );

  /// Applies the user's text size, then rounds so that each dot of the font
  /// covers whole device pixels. Anything else blurs the letters.
  TextScaler scalerOf(BuildContext context) => _DotScaler(
    MediaQuery.textScalerOf(context),
    _dotsPerEm / MediaQuery.devicePixelRatioOf(context),
  );
}

/// Text in one of the pixel fonts. Wraps instead of being cut off, unless
/// [maxLines] is set.
class PixelText extends StatelessWidget {
  const new(
    this.text, {
    super.key,
    this.style = PixelTextStyle.body,
    this.color = NightPalette.text,
    this.textAlign,
    this.maxLines,
  });

  final String text;
  final PixelTextStyle style;
  final Color color;
  final TextAlign? textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return PixelTextSnap(
      child: Text(
        text,
        style: style.resolve(color),
        textScaler: style.scalerOf(context),
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
      ),
    );
  }
}

@immutable
class _DotScaler extends TextScaler {
  const new(this._userScaler, this._step);

  final TextScaler _userScaler;

  /// Font size at which one dot is exactly one device pixel.
  final double _step;

  @override
  double scale(double fontSize) =>
      math.max(1, (_userScaler.scale(fontSize) / _step).round()) * _step;

  // The base class still requires this deprecated member.
  @override
  double get textScaleFactor => scale(100) / 100;

  @override
  bool operator ==(Object other) =>
      other is _DotScaler &&
      other._userScaler == _userScaler &&
      other._step == _step;

  @override
  int get hashCode => Object.hash(_userScaler, _step);
}
