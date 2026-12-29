import 'dart:ui' show SemanticsAction, Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// These lead to different pages, but their names are a secret on purpose.
final _secretNames = RegExp('^Guest not met yet, ');

/// The problems of the test that is running. Null when no test is watched.
Set<String>? _found;
WidgetsBinding? _watched;

/// Looks at every frame until the test ends, and then fails it if a screen
/// reader or a finger would have had trouble with one of them. So every state
/// that any test shows is checked, not only the first look of a screen.
void watchAccessibility(WidgetTester tester) {
  if (_found != null) return;
  final found = _found = {};
  addTearDown(() {
    _found = null;
    expect(found, isEmpty, reason: 'See docs/ACCESSIBILITY.md');
  });
  // A frame callback stays for good, so there is one for all tests.
  if (_watched == tester.binding) return;
  _watched = tester.binding
    ..addPersistentFrameCallback((_) {
      final found = _found;
      if (found == null) return;
      for (final view in tester.binding.renderViews) {
        found.addAll(brokenWords(view));
        final root = view.owner?.semanticsOwner?.rootSemanticsNode;
        if (root == null) continue;
        final ratio = view.flutterView.devicePixelRatio;
        found.addAll(
          accessibilityProblems(root, Offset.zero & view.size * ratio, ratio),
        );
      }
    });
}

/// What is wrong with the screen that [root] describes. [screen] is in device
/// pixels, of which [ratio] make a dp.
Set<String> accessibilityProblems(
  SemanticsNode root,
  Rect screen,
  double ratio,
) {
  // Allows for rounding to device pixels.
  const smallest = 47.9;
  final problems = <String>{};
  final controls = <String>{};
  var title = 'an unnamed screen';

  // [around] is the text of the nodes that [node] is in. It is read first.
  void visit(SemanticsNode node, Matrix4 parent, Rect clip, String around) {
    final data = node.getSemanticsData();
    final flags = data.flagsCollection;
    if (flags.isHidden || node.isInvisible) return;
    final transform = parent.multiplied(node.transform ?? Matrix4.identity());
    final rect = MatrixUtils.transformRect(transform, node.rect);
    if (flags.namesRoute) {
      title = '"${data.label}"';
      // A dialog may repeat the names of the screen below it.
      controls.clear();
    }
    if (!node.isMergedIntoParent) {
      final name = data.label.trim();
      final says = '$name${data.value}${data.hint}${data.tooltip}'.trim();
      final canTap =
          data.hasAction(SemanticsAction.tap) ||
          data.hasAction(SemanticsAction.longPress);
      final canAdjust =
          flags.isSlider ||
          data.hasAction(SemanticsAction.increase) ||
          data.hasAction(SemanticsAction.decrease);
      final isControl = canTap || canAdjust;
      // Its value alone does not tell what a slider changes.
      if (canAdjust ? name.isEmpty : says.isEmpty && canTap) {
        problems.add('A control without a name on $title');
      }
      if (says.isEmpty && flags.isImage) {
        problems.add('A picture without a description on $title');
      }
      if (flags.isHeader && name.contains('\n')) {
        problems.add('A heading with other text in it on $title: $name');
      }
      if (flags.isHeader && around.isNotEmpty) {
        problems.add('A heading read after its text on $title: $name, $around');
      }
      // A widget that joins its texts on purpose uses MergeSemantics.
      if (flags.isLiveRegion &&
          name.contains('\n') &&
          !node.mergeAllDescendantsIntoThisNode) {
        problems.add('A message with other text in it on $title: $name');
      }
      if (isControl) {
        // Partly scrolled out of sight, it only looks small.
        final isCut =
            rect.left <= clip.left ||
            rect.top <= clip.top ||
            rect.right >= clip.right ||
            rect.bottom >= clip.bottom;
        final size = rect.size / ratio;
        // The number of a time picker only adjusts for a screen reader. Fingers
        // use the arrows next to it.
        final isTouched = canTap || flags.isSlider;
        if (isTouched && !isCut && size.shortestSide < smallest) {
          problems.add('A small target on $title: $name, $size');
        }
        if (flags.isEnabled != Tristate.isFalse &&
            !controls.add(name) &&
            !_secretNames.hasMatch(name)) {
          problems.add('Two controls with one name on $title: $name');
        }
      }
    }
    if (node.mergeAllDescendantsIntoThisNode) return;
    final inside = flags.hasImplicitScrolling ? rect.intersect(clip) : clip;
    // The name of a screen is meant to be read first.
    final textAround = flags.namesRoute || data.label.trim().isEmpty
        ? around
        : data.label.trim();
    node.visitChildren((child) {
      visit(child, transform, inside, textAround);
      return true;
    });
  }

  visit(root, Matrix4.identity(), screen, '');
  return problems;
}

/// Texts below [root] that are too narrow for one of their words, so that it
/// breaks in the middle. Longer words than 20 letters are left out,
/// because only names that users type have them.
Set<String> brokenWords(RenderObject root) {
  final broken = <String>{};
  void visit(RenderObject object) {
    if (object is RenderParagraph && object.hasSize) {
      final text = object.text.toPlainText();
      // The last is what Flutter shows when a test is over.
      final isChecked =
          !text.split(RegExp(r'\s')).any((word) => word.length > 20) &&
          text != 'Test finished.';
      if (isChecked &&
          object.softWrap &&
          object.getMinIntrinsicWidth(double.infinity) >
              object.size.width + 1) {
        broken.add('A word breaks in the middle: $text');
      }
    }
    object.visitChildrenForSemantics(visit);
  }

  visit(root);
  return broken;
}
