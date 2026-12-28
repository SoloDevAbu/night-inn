import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/design.dart';

/// WCAG 2 contrast ratio, from 1 to 21.
double contrast(Color a, Color b) {
  final (first, second) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(first, second) + 0.05) / (math.min(first, second) + 0.05);
}

void main() {
  const backgrounds = {
    'sky top': NightPalette.skyTop,
    'sky middle': NightPalette.skyMiddle,
    'sky low': NightPalette.skyLow,
    'panel': NightPalette.panel,
    'pressed row': NightPalette.panelShade,
  };

  for (final MapEntry(key: name, value: background) in backgrounds.entries) {
    test('text is readable on $name', () {
      for (final ink in [
        NightPalette.text,
        NightPalette.textMuted,
        NightPalette.moon,
        NightPalette.lamp,
        NightPalette.good,
      ]) {
        expect(contrast(ink, background), greaterThanOrEqualTo(4.5));
      }
    });

    test('control edges and focus rings stand out on $name', () {
      expect(contrast(NightPalette.controlEdge, background), greaterThan(3));
      expect(contrast(NightPalette.star, background), greaterThan(3));
    });
  }

  for (final kind in PixelButtonKind.values) {
    test('${kind.name} button text is readable', () {
      expect(contrast(kind.ink, kind.colors.fill), greaterThanOrEqualTo(4.5));
    });
  }

  test('disabled buttons can still be read', () {
    expect(
      contrast(
        PixelButtonKind.disabledInk,
        PixelButtonKind.disabledColors.fill,
      ),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('filled parts of controls stand out from their track', () {
    for (final fill in [NightPalette.good, NightPalette.action]) {
      expect(contrast(fill, NightPalette.panelShade), greaterThan(3));
    }
    expect(contrast(NightPalette.outline, NightPalette.star), greaterThan(3));
  });
}
