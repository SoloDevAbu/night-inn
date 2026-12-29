import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/design.dart';

import 'harness.dart';

void main() {
  late List<PixelTouch> touches;
  late List<String> events;

  Future<void> pump(WidgetTester tester, Widget child) {
    touches = [];
    events = [];
    return pumpDesign(
      tester,
      PixelTouchScope(
        onTouch: (touch) {
          touches.add(touch);
          events.add('touch');
        },
        child: child,
      ),
    );
  }

  testWidgets('a button reports a tap before it acts', (tester) async {
    await pump(
      tester,
      PixelButton(label: 'Go', onPressed: () => events.add('press')),
    );
    await tester.tap(find.text('Go'));
    expect(touches, [PixelTouch.tap]);
    expect(events, ['touch', 'press']);
  });

  testWidgets('keys and screen readers are heard too', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, PixelButton(label: 'Go', onPressed: () {}));
    tester.semantics.tap(find.semantics.byLabel('Go'));
    expect(touches, [PixelTouch.tap]);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(touches, [PixelTouch.tap, PixelTouch.tap]);
    semantics.dispose();
  });

  testWidgets('a disabled button reports nothing', (tester) async {
    await pump(tester, const PixelButton(label: 'Go', onPressed: null));
    await tester.tap(find.text('Go'));
    expect(touches, isEmpty);
  });

  testWidgets('a held button is one touch', (tester) async {
    var presses = 0;
    await pump(
      tester,
      PixelButton.icon(
        icon: PixelGlyph.up,
        semanticLabel: 'More',
        repeatWhileHeld: true,
        onPressed: () => presses++,
      ),
    );
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(PixelButton)),
    );
    await tester.pump(const Duration(seconds: 2));
    await finger.up();
    expect(presses, greaterThan(5));
    expect(touches, [PixelTouch.tap]);
  });

  testWidgets('a switch says which way it goes', (tester) async {
    var isOn = false;
    await pump(
      tester,
      StatefulBuilder(
        builder: (_, setState) => PixelSwitch(
          value: isOn,
          semanticLabel: 'Lamp',
          onChanged: (value) => setState(() => isOn = value),
        ),
      ),
    );
    await tester.tap(find.byType(PixelSwitch));
    await tester.pump();
    await tester.tap(find.byType(PixelSwitch));
    expect(touches, [PixelTouch.switchOn, PixelTouch.switchOff]);
  });

  testWidgets('a slider reports each step once', (tester) async {
    var value = 0.0;
    final steps = <double>[];
    await pump(
      tester,
      StatefulBuilder(
        builder: (_, setState) => PixelSlider(
          value: value,
          semanticLabel: 'Rain',
          onChanged: (next) => setState(() => steps.add(value = next)),
        ),
      ),
    );
    await tester.drag(find.byType(PixelSlider), const Offset(120, 0));
    expect(steps, isNotEmpty);
    expect(touches, List.filled(steps.length, PixelTouch.step));
  });

  testWidgets('without a listener controls work in silence', (tester) async {
    var presses = 0;
    await pumpDesign(
      tester,
      PixelButton(label: 'Go', onPressed: () => presses++),
    );
    await tester.tap(find.text('Go'));
    expect(presses, 1);
  });
}
