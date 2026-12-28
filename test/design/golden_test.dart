import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/design.dart';

import 'harness.dart';

const List<PixelGlyph> _glyphs = [
  PixelGlyph.check,
  PixelGlyph.close,
  PixelGlyph.up,
  PixelGlyph.down,
  PixelGlyph.left,
  PixelGlyph.right,
  PixelGlyph.moon,
  PixelGlyph.bell,
  PixelGlyph.coin,
  PixelGlyph.lock,
  PixelGlyph.gear,
  PixelGlyph.warning,
];

Widget _column(List<Widget> children) => SingleChildScrollView(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final child in children)
        Padding(padding: const EdgeInsets.only(bottom: 12), child: child),
    ],
  ),
);

Widget _controls() => _column([
  const PixelText('Night Inn', style: PixelTextStyle.display),
  const PixelText('A ghost checked in', style: PixelTextStyle.title),
  const PixelText(
    'Slept 7h 42m. The kitchen smells of toast, and nobody made any. ₹499',
  ),
  PixelButton(label: 'Open the Inn', icon: PixelGlyph.moon, onPressed: () {}),
  PixelButton(
    label: 'Set alarm',
    kind: PixelButtonKind.secondary,
    onPressed: () {},
  ),
  PixelButton(
    label: 'Delete recordings',
    kind: PixelButtonKind.danger,
    onPressed: () {},
  ),
  const PixelButton(label: 'Not enough coins, ₹99', onPressed: null),
  PixelPanel(
    title: 'Rain',
    child: Column(
      children: [
        PixelSlider(value: 0.6, semanticLabel: 'Volume', onChanged: (_) {}),
        const PixelSlider(value: 0.3, semanticLabel: 'Off', onChanged: null),
        const PixelProgressBar(value: 0.45, semanticLabel: 'Repairs'),
      ],
    ),
  ),
]);

void main() {
  Future<void> expectGolden(String name) => expectLater(
    find.byType(WidgetsApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  testWidgets('controls', (tester) async {
    await pumpDesign(tester, _controls());
    await expectGolden('controls');
  });

  testWidgets('controls with text at twice the size', (tester) async {
    await pumpDesign(
      tester,
      _controls(),
      textScale: 2,
      size: const Size(360, 1000),
    );
    expect(tester.takeException(), isNull);
    await expectGolden('controls_large_text');
  });

  testWidgets('icons', (tester) async {
    await pumpDesign(
      tester,
      Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [for (final glyph in _glyphs) PixelIcon(glyph, scale: 3)],
      ),
      size: const Size(360, 260),
    );
    await expectGolden('icons');
  });

  testWidgets('list', (tester) async {
    final rows = [
      PixelListRow(
        title: 'Alarm',
        subtitle: 'Every weekday at 7:00 AM',
        leading: const PixelIcon(PixelGlyph.bell),
        trailing: const PixelIcon(PixelGlyph.right),
        onTap: () {},
      ),
      PixelSwitchRow(title: 'Rain sounds', value: true, onChanged: (_) {}),
      PixelSwitchRow(
        title: 'Record sleep talk',
        subtitle: 'Stays on this phone',
        value: false,
        onChanged: (_) {},
      ),
      const PixelSwitchRow(
        title: 'Health Connect',
        subtitle: 'Not installed',
        value: false,
        onChanged: null,
      ),
    ];
    await pumpDesign(
      tester,
      PixelPanel(
        child: PixelListView(
          itemCount: rows.length,
          itemBuilder: (context, index) => rows[index],
        ),
      ),
      size: const Size(360, 360),
    );
    await expectGolden('list');
  });

  for (final use24Hour in [false, true]) {
    final name = use24Hour ? 'time_picker_24' : 'time_picker_12';
    testWidgets(name, (tester) async {
      await pumpDesign(
        tester,
        PixelPanel(
          child: PixelTimePicker(hour: 22, minute: 30, onChanged: (_, _) {}),
        ),
        size: const Size(360, 220),
        use24Hour: use24Hour,
      );
      await expectGolden(name);
    });
  }

  testWidgets('dialog and toast', (tester) async {
    late BuildContext context;
    await pumpDesign(
      tester,
      Builder(
        builder: (inner) {
          context = inner;
          return _controls();
        },
      ),
    );
    final answer = showPixelConfirm(
      context: context,
      title: 'Delete this clip?',
      message: 'The guest keeps the joke, but the sound is gone for good.',
      confirmLabel: 'Delete',
      isDanger: true,
    );
    showPixelToast(context, 'A bat broke a window', icon: PixelGlyph.warning);
    await tester.pump();
    await expectGolden('dialog_and_toast');

    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(await answer, isFalse);
  });
}
