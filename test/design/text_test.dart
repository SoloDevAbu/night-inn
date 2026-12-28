import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/design.dart';

import 'harness.dart';

void main() {
  for (final pixelRatio in [1.0, 1.5, 2.0, 2.625, 3.0, 4.0]) {
    testWidgets('font dots are whole pixels at $pixelRatio', (tester) async {
      await pumpDesign(tester, const SizedBox(), pixelRatio: pixelRatio);
      final context = tester.element(find.byType(SizedBox).last);

      for (final (style, dotsPerEm) in const [
        (PixelTextStyle.display, 1400 / 75),
        (PixelTextStyle.title, 1400 / 75),
        (PixelTextStyle.label, 1400 / 75),
        (PixelTextStyle.body, 1000 / 80),
      ]) {
        final size = style.scalerOf(context).scale(style.size);
        final dot = size * pixelRatio / dotsPerEm;
        expect(dot, closeTo(dot.roundToDouble(), 1e-6));
        expect(size, closeTo(style.size, dotsPerEm / 2 + 1e-6));
      }
      final unit = PixelMetrics.unitOf(context) * pixelRatio;
      expect(unit, closeTo(unit.roundToDouble(), 1e-6));
    });
  }

  /// Device pixels of [finder] that are not exactly one of [allowed].
  Future<int> blended(
    WidgetTester tester,
    Finder finder,
    Set<Color> allowed,
    double pixelRatio,
  ) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(finder);
    final bytes = (await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final bytes = await image.toByteData();
      image.dispose();
      return bytes;
    }))!;
    final colors = {
      for (final color in allowed)
        (color.toARGB32() << 8 | color.toARGB32() >> 24) & 0xFFFFFFFF,
    };
    var count = 0;
    for (var i = 0; i < bytes.lengthInBytes; i += 4) {
      if (!colors.contains(bytes.getUint32(i))) count++;
    }
    return count;
  }

  for (final pixelRatio in [2.0, 2.625, 2.75, 3.0]) {
    for (final style in PixelTextStyle.values) {
      testWidgets('centering keeps ${style.name} sharp at $pixelRatio', (
        tester,
      ) async {
        final key = GlobalKey();
        Future<int> count(TextAlign align, double width) async {
          await pumpDesign(
            tester,
            pixelRatio: pixelRatio,
            size: const Size(480, 900),
            RepaintBoundary(
              key: key,
              child: Container(
                // Whole pixels, so that the background has hard edges too.
                width: 861 / pixelRatio,
                height: 1584 / pixelRatio,
                color: NightPalette.skyTop,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: align == TextAlign.center
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    PixelText('Open', style: style),
                    PixelText('Set alarm', style: style),
                    PixelText('Congratulations', style: style),
                    SizedBox(
                      width: width,
                      child: PixelText(
                        'A very sleepy ghost, gone by 7:05',
                        style: style,
                        textAlign: align,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          return await blended(tester, find.byKey(key), {
            NightPalette.skyTop,
            NightPalette.text,
          }, pixelRatio);
        }

        // Some widths put the center between two pixels.
        for (final width in [300.0, 217.0, 151.0]) {
          final left = await count(TextAlign.left, width);
          expect(await count(TextAlign.center, width), left);
          // VT323 imitates an old screen: some of its dots end partway through
          // a pixel, so a few edges are soft wherever it is drawn.
          if (style != PixelTextStyle.body) expect(left, 0);
        }
      });
    }
  }

  testWidgets('follows the text size setting', (tester) async {
    const text = PixelText('Boo');
    await pumpDesign(tester, text);
    final normal = tester.getSize(find.text('Boo')).height;
    await pumpDesign(tester, text, textScale: 2);

    expect(
      tester.getSize(find.text('Boo')).height,
      closeTo(normal * 2, normal * 0.35),
    );
  });

  test('ships the font licenses', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    LicenseRegistry.reset();
    addTearDown(LicenseRegistry.reset);
    registerFontLicenses();

    final entries = await LicenseRegistry.licenses.toList();
    expect(entries.expand((entry) => entry.packages), ['Jersey 10', 'VT323']);
    for (final entry in entries) {
      final text = entry.paragraphs.map((part) => part.text).join(' ');
      expect(text, contains('SIL Open Font License'));
    }
  });
}
