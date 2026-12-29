import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/design.dart';

import 'harness.dart';

void main() {
  late BuildContext context;

  Future<void> pumpHost(
    WidgetTester tester, {
    Size size = const Size(360, 640),
    double textScale = 1,
    VoidCallback? onTap,
  }) => pumpDesign(
    tester,
    Builder(
      builder: (inner) {
        context = inner;
        return Align(
          alignment: Alignment.bottomCenter,
          child: PixelButton(label: 'Under', onPressed: onTap ?? () {}),
        );
      },
    ),
    size: size,
    textScale: textScale,
  );

  Future<bool> ask() => showPixelConfirm(
    context: context,
    title: 'Delete?',
    message: 'It is gone for good.',
    confirmLabel: 'Delete',
    isDanger: true,
  );

  group('showPixelConfirm', () {
    testWidgets('returns the answer', (tester) async {
      await pumpHost(tester);
      final yes = ask();
      await tester.pump();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(await yes, isTrue);

      final no = ask();
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await no, isFalse);
    });

    testWidgets('counts tapping outside or going back as no', (tester) async {
      await pumpHost(tester);
      final outside = ask();
      await tester.pump();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(await outside, isFalse);

      final back = ask();
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(await back, isFalse);
      expect(find.byType(PixelDialog), findsNothing);
    });

    testWidgets('names itself to screen readers', (tester) async {
      await pumpHost(tester);
      final answer = ask();
      await tester.pump();
      final node = tester.getSemantics(
        find.descendant(
          of: find.byType(PixelDialog),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.namesRoute == true,
          ),
        ),
      );
      expect(node.label, 'Delete?');
      await tester.tap(find.text('Cancel'));
      await answer;
    });
  });

  testWidgets('a long dialog scrolls instead of overflowing', (tester) async {
    await pumpHost(tester, size: const Size(320, 320), textScale: 2);
    final answer = ask();
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(GlowingOverscrollIndicator), findsNothing);
    expect(find.byType(StretchingOverscrollIndicator), findsNothing);
    await tester.ensureVisible(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    expect(await answer, isFalse);
  });

  testWidgets('dialogs stay above the keyboard', (tester) async {
    await pumpHost(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    final answer = ask();
    await tester.pump();
    expect(tester.getRect(find.byType(PixelPanel)).bottom, lessThan(340));
    await tester.tapAt(const Offset(5, 5));
    await answer;
  });

  group('showPixelToast', () {
    testWidgets('goes away on its own', (tester) async {
      await pumpHost(tester);
      showPixelToast(context, 'Saved');
      await tester.pump();
      expect(find.text('Saved'), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Saved')).flagsCollection.isLiveRegion,
        isTrue,
      );
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(find.text('Saved'), findsNothing);
    });

    testWidgets('a long message stays longer', (tester) async {
      const long =
          'Without a permission the inn cannot do this. You can change that '
          'under Settings at any time.';
      await pumpHost(tester);
      showPixelToast(context, long);
      await tester.pump();
      await tester.pump(const Duration(seconds: 8));
      expect(find.text(long), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text(long), findsNothing);
    });

    testWidgets('a new one replaces the old one and gets its full time', (
      tester,
    ) async {
      await pumpHost(tester);
      showPixelToast(context, 'First');
      await tester.pump(const Duration(seconds: 3));
      showPixelToast(context, 'Second');
      await tester.pump();
      expect(find.text('First'), findsNothing);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Second'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('Second'), findsNothing);
    });

    testWidgets('can be replaced before it is ever drawn', (tester) async {
      await pumpHost(tester);
      showPixelToast(context, 'First');
      showPixelToast(context, 'Second');
      await tester.pump();
      expect(find.text('First'), findsNothing);
      expect(find.text('Second'), findsOneWidget);
    });

    testWidgets('never blocks what is under it', (tester) async {
      var taps = 0;
      await pumpHost(tester, onTap: () => taps++);
      showPixelToast(context, 'Saved');
      await tester.pump();
      final under = tester.getCenter(find.text('Under'));
      expect(tester.getRect(find.byType(PixelPanel)).contains(under), isTrue);
      await tester.tapAt(under);
      expect(taps, 1);
    });
  });
}
