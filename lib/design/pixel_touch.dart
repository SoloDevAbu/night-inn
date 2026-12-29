import 'package:flutter/widgets.dart';

/// What a control felt.
enum PixelTouch {
  tap,
  switchOn,
  switchOff,

  /// One step of a slider.
  step,
}

/// Hears about every touch of a control below it, to answer with a sound or a
/// tick of the phone. Without one the controls are silent.
class PixelTouchScope extends InheritedWidget {
  const new({required this.onTouch, required super.child, super.key});

  final ValueChanged<PixelTouch> onTouch;

  /// Call it from an event, not while building.
  static void report(BuildContext context, PixelTouch touch) =>
      context.getInheritedWidgetOfExactType<PixelTouchScope>()?.onTouch(touch);

  // Only read at the moment of a touch, so nobody has to build again.
  @override
  bool updateShouldNotify(PixelTouchScope oldWidget) => false;
}
