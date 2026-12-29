import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/features/share/reveal_words.dart';

void main() {
  Future<int> heightOf(WidgetTester tester, String text) async {
    final words = (await tester.runAsync(
      () => RevealWords.write(text, maxWidth: 150),
    ))!;
    addTearDown(words.dispose);
    return words.height;
  }

  testWidgets('high letters get the room that they need', (tester) async {
    expect(await heightOf(tester, 'More soup'), 14);
    expect(await heightOf(tester, 'More soup, and more bread, please'), 28);
    // The ring is above what other letters need. Tests have no font for
    // Hindi, whose letters are higher still.
    expect(await heightOf(tester, 'Åke'), 17);
    expect(await heightOf(tester, ''), greaterThan(0));
  });
}
