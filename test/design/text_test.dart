import 'package:flutter/foundation.dart';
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
