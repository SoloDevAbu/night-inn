import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/design.dart';

import 'harness.dart';

void main() {
  int buttonLip(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<PixelFramePainter>()
      .single
      .lip;

  group('PixelButton', () {
    testWidgets('looks pressed only while touched', (tester) async {
      var taps = 0;
      await pumpDesign(
        tester,
        PixelButton(label: 'Go', onPressed: () => taps++),
      );
      final raised = buttonLip(tester);

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Go')),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(buttonLip(tester), lessThan(raised));
      await gesture.up();
      await tester.pump();
      expect(buttonLip(tester), raised);
      expect(taps, 1);

      // Too quick for the press to show, which must not leave it stuck down.
      await tester.tap(find.text('Go'));
      await tester.pump();
      expect(buttonLip(tester), raised);
      expect(taps, 2);
    });

    testWidgets('works from a keyboard', (tester) async {
      var taps = 0;
      await pumpDesign(
        tester,
        PixelButton(label: 'Go', onPressed: () => taps++),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(taps, 1);
    });

    testWidgets('fires once however long a key is held', (tester) async {
      var taps = 0;
      Widget button({required bool repeats}) => PixelButton.icon(
        icon: PixelGlyph.up,
        semanticLabel: 'Up',
        repeatWhileHeld: repeats,
        onPressed: () => taps++,
      );
      Future<void> hold(LogicalKeyboardKey key) async {
        taps = 0;
        await tester.sendKeyDownEvent(key);
        for (var i = 0; i < 5; i++) {
          await tester.sendKeyRepeatEvent(key);
        }
        await tester.sendKeyUpEvent(key);
      }

      await pumpDesign(tester, button(repeats: false));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
        await hold(key);
        expect(taps, 1);
      }
      await pumpDesign(tester, button(repeats: true));
      await hold(LogicalKeyboardKey.enter);
      expect(taps, 6);
    });

    testWidgets('is described to screen readers', (tester) async {
      await pumpDesign(
        tester,
        Column(
          children: [
            PixelButton(label: 'Go', selected: true, onPressed: () {}),
            const PixelButton(label: 'Stop', onPressed: null),
            PixelButton.icon(
              icon: PixelGlyph.gear,
              semanticLabel: 'Settings',
              onPressed: () {},
            ),
          ],
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Go')),
        matchesSemantics(
          label: 'Go',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Stop')),
        matchesSemantics(label: 'Stop', isButton: true, hasEnabledState: true),
      );
      expect(find.bySemanticsLabel('Settings'), findsOneWidget);
    });

    testWidgets('repeats while held and always stops', (tester) async {
      var count = 0;
      Widget button({bool enabled = true}) => PixelButton.icon(
        icon: PixelGlyph.up,
        semanticLabel: 'Up',
        repeatWhileHeld: true,
        onPressed: enabled ? () => count++ : null,
      );
      Future<TestGesture> hold() async {
        count = 0;
        await pumpDesign(tester, button());
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(PixelButton)),
        );
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 480));
        expect(count, 5);
        return gesture;
      }

      Future<void> expectStopped() async {
        final before = count;
        await tester.pump(const Duration(seconds: 1));
        expect(count, before);
      }

      await (await hold()).up();
      await expectStopped();

      await (await hold()).cancel();
      await expectStopped();

      final disabled = await hold();
      await pumpDesign(tester, button(enabled: false));
      await expectStopped();
      await disabled.up();

      final removed = await hold();
      await pumpDesign(tester, const SizedBox());
      await expectStopped();
      await removed.up();
    });
  });

  group('PixelSwitch', () {
    testWidgets('toggles by tapping anywhere on its row', (tester) async {
      final changes = <bool>[];
      await pumpDesign(
        tester,
        PixelSwitchRow(title: 'Rain', value: false, onChanged: changes.add),
      );
      await tester.tap(find.text('Rain'));
      expect(changes, [true]);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Rain')),
        matchesSemantics(
          label: 'Rain',
          hasToggledState: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
    });

    testWidgets('does nothing when disabled', (tester) async {
      await pumpDesign(
        tester,
        const PixelSwitch(value: true, onChanged: null, semanticLabel: 'Rain'),
      );
      await tester.tap(find.byType(PixelSwitch));
      expect(tester.takeException(), isNull);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Rain')),
        matchesSemantics(
          label: 'Rain',
          hasToggledState: true,
          isToggled: true,
          hasEnabledState: true,
        ),
      );
    });
  });

  group('PixelSlider', () {
    late List<double> changes;
    late List<double> ends;

    Future<void> pumpSlider(WidgetTester tester, {double initial = 0.5}) {
      changes = [];
      ends = [];
      var value = initial;
      return pumpDesign(
        tester,
        StatefulBuilder(
          builder: (context, setState) => PixelSlider(
            value: value,
            semanticLabel: 'Volume',
            onChanged: (next) {
              changes.add(next);
              setState(() => value = next);
            },
            onChangeEnd: ends.add,
          ),
        ),
      );
    }

    testWidgets('drags in steps and reports the end once', (tester) async {
      await pumpSlider(tester);
      final box = tester.getRect(find.byType(PixelSlider));
      final gesture = await tester.startGesture(box.center);
      for (var i = 0; i < 20; i++) {
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
      }
      expect(ends, isEmpty);
      await gesture.up();

      expect(changes, [0.6, 0.7, 0.8, 0.9, 1.0]);
      expect(ends, [1.0]);
    });

    testWidgets('forgets a drag that was cut short', (tester) async {
      final changes = <double>[];
      final ends = <double>[];
      Future<void> pump({required bool enabled}) => pumpDesign(
        tester,
        PixelSlider(
          value: 0.5,
          semanticLabel: 'Volume',
          onChanged: enabled ? changes.add : null,
          onChangeEnd: ends.add,
        ),
      );
      await pump(enabled: true);
      final box = tester.getRect(find.byType(PixelSlider));
      final drag = await tester.startGesture(box.center);
      await drag.moveBy(const Offset(40, 0));
      await drag.moveBy(const Offset(400, 0));
      expect(changes.last, 1.0);
      await pump(enabled: false);
      await drag.up();
      expect(ends, isEmpty);

      await pump(enabled: true);
      changes.clear();
      await tester.tapAt(box.centerRight - const Offset(1, 0));
      expect(changes, [1.0]);
      expect(ends, [1.0]);
    });

    testWidgets('jumps to a tap', (tester) async {
      await pumpSlider(tester);
      final box = tester.getRect(find.byType(PixelSlider));
      await tester.tapAt(box.centerLeft + const Offset(1, 0));
      expect(changes, [0.0]);
      expect(ends, [0.0]);
    });

    testWidgets('works from a keyboard and stops at the end', (tester) async {
      await pumpSlider(tester, initial: 0.9);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      expect(changes, [1.0, 0.9]);
    });

    testWidgets('can be adjusted by a screen reader', (tester) async {
      await pumpSlider(tester);
      final slider = find.semantics.byLabel('Volume');
      expect(slider, isSemantics(value: '50%', increasedValue: '60%'));
      tester.semantics.increase(slider);
      await tester.pump();
      tester.semantics.decrease(slider);
      expect(changes, [0.6, 0.5]);
      expect(ends, [0.6, 0.5]);
    });

    testWidgets('scrolling past it changes nothing', (tester) async {
      await pumpDesign(
        tester,
        ListView(
          children: [
            PixelSlider(
              value: 0.5,
              semanticLabel: 'Volume',
              onChanged: (_) => fail('changed by scrolling'),
            ),
            const SizedBox(height: 2000),
          ],
        ),
      );
      await tester.dragFrom(
        tester.getTopLeft(find.byType(PixelSlider)) + const Offset(20, 20),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
    });
  });

  group('PixelProgressBar', () {
    for (final (value, words) in const [
      (0.0, '0%'),
      (0.29, '29%'),
      (0.999, '99%'),
      (1.0, '100%'),
      (7.0, '100%'),
      (-1.0, '0%'),
      (double.nan, '0%'),
    ]) {
      testWidgets('says $words for $value', (tester) async {
        await pumpDesign(
          tester,
          PixelProgressBar(value: value, semanticLabel: 'Repairs'),
        );
        expect(tester.takeException(), isNull);
        expect(find.semantics.byLabel('Repairs'), isSemantics(value: words));
      });
    }
  });

  testWidgets('every control is at least 48 dp and labeled', (tester) async {
    // At this ratio 48 dp is not a whole number of art pixels.
    await pumpDesign(
      tester,
      pixelRatio: 2.625,
      SingleChildScrollView(
        child: Column(
          children: [
            PixelButton(label: 'A', onPressed: () {}),
            PixelButton.icon(
              icon: PixelGlyph.close,
              semanticLabel: 'Close',
              onPressed: () {},
            ),
            PixelSwitch(value: true, semanticLabel: 'B', onChanged: (_) {}),
            PixelSwitchRow(title: 'C', value: true, onChanged: (_) {}),
            PixelListRow(title: 'D', onTap: () {}),
            PixelSlider(value: 0, semanticLabel: 'E', onChanged: (_) {}),
            PixelTimePicker(hour: 0, minute: 0, onChanged: (_, _) {}),
          ],
        ),
      ),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(
      tester.getSize(find.byType(PixelSlider)).height,
      greaterThanOrEqualTo(PixelMetrics.minTarget),
    );
  });

  testWidgets('lists build only the rows on screen', (tester) async {
    final built = <int>{};
    await pumpDesign(
      tester,
      PixelListView(
        itemCount: 1000,
        itemBuilder: (context, index) {
          built.add(index);
          return PixelListRow(title: 'Guest $index');
        },
      ),
    );
    expect(built.length, lessThan(30));
    await tester.drag(find.byType(PixelListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
