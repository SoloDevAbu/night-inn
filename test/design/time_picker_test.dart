import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/design.dart';

import 'harness.dart';

void main() {
  late (int, int) time;

  Future<void> pumpPicker(
    WidgetTester tester,
    (int, int) initial, {
    bool use24Hour = false,
    int minuteStep = 5,
    double textScale = 1,
  }) {
    time = initial;
    return pumpDesign(
      tester,
      StatefulBuilder(
        builder: (context, setState) => PixelTimePicker(
          hour: time.$1,
          minute: time.$2,
          minuteStep: minuteStep,
          onChanged: (hour, minute) => setState(() => time = (hour, minute)),
        ),
      ),
      use24Hour: use24Hour,
      textScale: textScale,
    );
  }

  Future<void> press(WidgetTester tester, String label) async {
    await tester.tap(find.bySemanticsLabel(label));
    await tester.pump();
  }

  testWidgets('hours wrap around midnight', (tester) async {
    await pumpPicker(tester, (23, 30));
    await press(tester, 'Hour up');
    expect(time, (0, 30));
    expect(find.text('12'), findsOneWidget);
    await press(tester, 'Hour down');
    expect(time, (23, 30));
    expect(find.text('11'), findsOneWidget);
  });

  testWidgets('minutes wrap without changing the hour', (tester) async {
    await pumpPicker(tester, (7, 55));
    await press(tester, 'Minute up');
    expect(time, (7, 0));
    await press(tester, 'Minute down');
    expect(time, (7, 55));
  });

  testWidgets('minutes between two steps snap to a step', (tester) async {
    await pumpPicker(tester, (7, 32));
    await press(tester, 'Minute up');
    expect(time, (7, 35));

    await pumpPicker(tester, (7, 32));
    await press(tester, 'Minute down');
    expect(time, (7, 30));

    await pumpPicker(tester, (7, 0), minuteStep: 1);
    await press(tester, 'Minute down');
    expect(time, (7, 59));
  });

  testWidgets('AM and PM keep the shown hour', (tester) async {
    await pumpPicker(tester, (0, 15));
    await press(tester, 'PM');
    expect(time, (12, 15));
    await press(tester, 'PM');
    expect(time, (12, 15));
    await press(tester, 'AM');
    expect(time, (0, 15));
  });

  testWidgets('follows the 24-hour setting', (tester) async {
    await pumpPicker(tester, (22, 5), use24Hour: true);
    expect(find.text('22'), findsOneWidget);
    expect(find.text('05'), findsOneWidget);
    expect(find.text('PM'), findsNothing);
  });

  testWidgets('can be adjusted by a screen reader', (tester) async {
    await pumpPicker(tester, (11, 0));
    final hour = find.semantics.byLabel('Hour');
    expect(hour, isSemantics(value: '11 AM', increasedValue: '12 PM'));
    tester.semantics.increase(hour);
    await tester.pump();
    expect(time, (12, 0));
  });

  testWidgets('fits with text at twice the size', (tester) async {
    await pumpPicker(tester, (22, 30), textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
