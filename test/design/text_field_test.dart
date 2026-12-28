import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/design.dart';

import 'harness.dart';

void main() {
  late TextEditingController controller;
  late List<String> submitted;

  setUp(() {
    controller = TextEditingController();
    submitted = [];
  });
  tearDown(() => controller.dispose());

  Widget field({
    bool enabled = true,
    String? error,
    List<TextInputFormatter> formatters = const [],
  }) => PixelTextField(
    controller: controller,
    label: 'Invite code',
    hint: 'BOO123',
    error: error,
    enabled: enabled,
    inputFormatters: formatters,
    onSubmitted: submitted.add,
  );

  final editor = find.byType(EditableText);

  /// Fakes the clipboard and returns what is copied to it.
  String? Function() useClipboard(WidgetTester tester, String? text) {
    var content = text;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        switch (call.method) {
          case 'Clipboard.setData':
            content =
                (call.arguments as Map<Object?, Object?>)['text'] as String?;
          case 'Clipboard.getData':
            return {'text': content};
          case 'Clipboard.hasStrings':
            return {'value': content?.isNotEmpty ?? false};
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    return () => content;
  }

  testWidgets('opens the keyboard from anywhere in the box', (tester) async {
    await pumpDesign(tester, field());
    expect(find.text('BOO123'), findsOneWidget);
    final box = tester.getRect(
      find
          .ancestor(
            of: editor,
            matching: find.byType(TextSelectionGestureDetector),
          )
          .first,
    );
    expect(box.height, greaterThanOrEqualTo(PixelMetrics.minTarget));

    await tester.tapAt(box.bottomRight - const Offset(2, 2));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.enterText(editor, 'GHOST7');
    await tester.pump();
    expect(find.text('BOO123'), findsNothing);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(submitted, ['GHOST7']);
  });

  testWidgets('applies formatters', (tester) async {
    await pumpDesign(
      tester,
      field(formatters: [LengthLimitingTextInputFormatter(3)]),
    );
    await tester.enterText(editor, 'GHOST7');
    expect(controller.text, 'GHO');
  });

  testWidgets('cannot be focused when disabled', (tester) async {
    await pumpDesign(tester, field());
    await tester.tap(editor);
    await tester.pump();
    await pumpDesign(tester, field(enabled: false));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.tap(find.byType(PixelTextField), warnIfMissed: false);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('is described to screen readers', (tester) async {
    controller.text = 'GHOST7';
    await pumpDesign(tester, field(error: 'No inn has this code'));
    expect(
      find.semantics.byLabel('Invite code'),
      isSemantics(isTextField: true, value: 'GHOST7', isEnabled: true),
    );
    expect(
      find.semantics.byLabel('No inn has this code'),
      isSemantics(isLiveRegion: true),
    );
  });

  testWidgets('can be opened by a screen reader unless disabled', (
    tester,
  ) async {
    final node = find.semantics.byLabel('Invite code');
    await pumpDesign(tester, field(enabled: false));
    expect(node, isSemantics(isEnabled: false, hasTapAction: false));

    await pumpDesign(tester, field());
    tester.semantics.tap(node);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('copies and pastes from the menu', (tester) async {
    final clipboard = useClipboard(tester, null);
    controller.text = 'GHOST7';
    await pumpDesign(tester, field());
    await tester.longPressAt(tester.getTopLeft(editor) + const Offset(20, 10));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/text_field_menu.png'),
    );
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(clipboard(), 'GHOST7');
    expect(find.text('Copy'), findsNothing);

    controller.clear();
    await tester.longPress(editor);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();
    expect(controller.text, 'GHOST7');
  });

  testWidgets('selects by dragging a handle, and typing hides it', (
    tester,
  ) async {
    controller.text = 'BOO GHOST';
    await pumpDesign(tester, field());
    final start = tester.getTopLeft(editor);
    await tester.longPressAt(start + const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(controller.selection.textInside(controller.text), 'BOO');

    final handles = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint &&
          widget.painter is PixelFramePainter &&
          widget.size == const Size(18, 18),
    );
    expect(handles, findsNWidgets(2));
    expect(
      tester
          .element(handles.last)
          .findAncestorWidgetOfExactType<FadeTransition>()!
          .opacity
          .value,
      1,
    );
    await tester.drag(handles.last, const Offset(80, 0));
    await tester.pumpAndSettle();
    expect(controller.selection.textInside(controller.text), 'BOO GHOST');

    await tester.enterText(editor, 'HI');
    await tester.pumpAndSettle();
    // A hidden handle stays in the tree, fully transparent.
    for (final handle in handles.evaluate()) {
      final fade = handle.findAncestorWidgetOfExactType<FadeTransition>()!;
      expect(fade.opacity.value, 0);
    }
  });

  testWidgets('looks right in every state', (tester) async {
    controller.text = 'GHOST7';
    final empty = TextEditingController();
    addTearDown(empty.dispose);
    await pumpDesign(
      tester,
      Column(
        spacing: 16,
        children: [
          PixelTextField(controller: empty, label: 'Search', hint: 'App name'),
          field(error: 'No inn has this code'),
          PixelTextField(
            controller: controller,
            label: 'Password',
            obscureText: true,
            enabled: false,
          ),
        ],
      ),
      size: const Size(360, 340),
    );
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/text_field.png'),
    );
  });

  testWidgets('fits with text at twice the size', (tester) async {
    controller.text = 'A very long name for a small haunted inn';
    await pumpDesign(tester, field(error: 'Too long'), textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
