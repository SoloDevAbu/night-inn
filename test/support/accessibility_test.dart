import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/design.dart';

import '../design/harness.dart';
import 'accessibility.dart';

/// Every other test relies on these checks to notice a problem.
void main() {
  Future<Set<String>> problemsOf(WidgetTester tester, Widget child) async {
    await pumpDesign(tester, child);
    final view = tester.binding.renderViews.single;
    final ratio = view.flutterView.devicePixelRatio;
    return {
      ...brokenWords(view),
      ...accessibilityProblems(
        view.owner!.semanticsOwner!.rootSemanticsNode!,
        Offset.zero & view.size * ratio,
        ratio,
      ),
    };
  }

  Widget target(String label, {double size = 48}) => Semantics(
    container: true,
    label: label,
    onTap: () {},
    child: SizedBox.square(dimension: size),
  );

  testWidgets('finds nothing wrong with a good screen', (tester) async {
    final problems = await problemsOf(
      tester,
      PixelPanel(
        title: 'Lobby',
        child: Column(
          children: [const PixelText('Level 1'), target('Open'), target('Go')],
        ),
      ),
    );
    expect(problems, isEmpty);
  });

  for (final (name, child, problem) in [
    ('a control without a name', target(''), 'A control without a name'),
    ('a small target', target('Open', size: 40), 'A small target'),
    (
      'two controls with one name',
      Column(children: [target('Open'), target('Open')]),
      'Two controls with one name',
    ),
    (
      'a picture without a description',
      Semantics(
        container: true,
        image: true,
        child: const SizedBox.square(dimension: 48),
      ),
      'A picture without a description',
    ),
    (
      'a heading that takes in the text below',
      Semantics(
        container: true,
        child: Column(
          children: [
            Semantics(header: true, child: const PixelText('Lobby')),
            const PixelText('Level 1'),
          ],
        ),
      ),
      'A heading with other text in it',
    ),
    (
      'a heading that is read after its text',
      Semantics(
        container: true,
        child: Column(
          children: [
            Semantics(
              container: true,
              header: true,
              child: const PixelText('Lobby'),
            ),
            const PixelText('Level 1'),
          ],
        ),
      ),
      'A heading read after its text',
    ),
    (
      'a message that takes in the text below',
      Semantics(
        container: true,
        child: Column(
          children: [
            Semantics(liveRegion: true, child: const PixelText('Saved')),
            const PixelText('Level 1'),
          ],
        ),
      ),
      'A message with other text in it',
    ),
    (
      'a slider without a name',
      PixelSlider(value: 0.5, semanticLabel: '', onChanged: (_) {}),
      'A control without a name',
    ),
    (
      'two sliders with one name',
      Column(
        children: [
          for (final value in [0.2, 0.5])
            PixelSlider(value: value, semanticLabel: 'Rain', onChanged: (_) {}),
        ],
      ),
      'Two controls with one name',
    ),
    (
      'a word that breaks',
      const SizedBox(width: 50, child: PixelText('Mushroom')),
      'A word breaks in the middle',
    ),
  ]) {
    testWidgets('finds $name', (tester) async {
      final problems = await problemsOf(tester, child);
      expect(problems, [startsWith(problem)]);
    });
  }
}
