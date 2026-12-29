import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:night_inn/design/pixel_touch.dart';

/// How a control should look right now.
typedef PixelTapState = ({bool pressed, bool focused, bool enabled});

/// Touch, keyboard and screen reader behavior shared by everything that can be
/// tapped. A null [onPressed] disables it.
class PixelTappable extends StatefulWidget {
  const new({
    required this.onPressed,
    required this.builder,
    super.key,
    this.semanticLabel,
    this.selected,
    this.toggled,
    this.repeatWhileHeld = false,
  });

  final VoidCallback? onPressed;
  final Widget Function(BuildContext context, PixelTapState state) builder;

  /// Replaces the text inside when set.
  final String? semanticLabel;
  final bool? selected;

  /// Makes this a switch instead of a button.
  final bool? toggled;
  final bool repeatWhileHeld;

  @override
  State<PixelTappable> createState() => _PixelTappableState();
}

class _PixelTappableState extends State<PixelTappable> {
  static const _repeatTime = Duration(milliseconds: 120);

  static final Set<LogicalKeyboardKey> _activationKeys = {
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.select,
    LogicalKeyboardKey.gameButtonA,
  };

  bool _pressed = false;
  bool _focused = false;
  Timer? _repeat;

  bool get _enabled => widget.onPressed != null;

  @override
  void didUpdateWidget(PixelTappable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled) {
      _pressed = false;
      _stopRepeating();
    }
  }

  @override
  void dispose() {
    _stopRepeating();
    super.dispose();
  }

  void _setPressed({required bool pressed}) {
    // A finger can lift after a button that removed itself is gone.
    if (mounted && _pressed != pressed) setState(() => _pressed = pressed);
  }

  /// Flutter activates a control again for every repeat of a held key. One
  /// press must count once, or holding Enter could buy something twice.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) =>
      event is KeyRepeatEvent &&
          !widget.repeatWhileHeld &&
          _activationKeys.contains(event.logicalKey)
      ? KeyEventResult.handled
      : KeyEventResult.ignored;

  void _press() {
    final onPressed = widget.onPressed;
    if (onPressed == null) return;
    // First, because the control may be gone afterwards.
    PixelTouchScope.report(context, switch (widget.toggled) {
      null => PixelTouch.tap,
      false => PixelTouch.switchOn,
      true => PixelTouch.switchOff,
    });
    onPressed();
  }

  void _startRepeating() {
    _setPressed(pressed: true);
    _press();
    _repeat?.cancel();
    _repeat = Timer.periodic(
      _repeatTime,
      // Only the first one is a touch.
      (_) => widget.onPressed?.call(),
    );
  }

  void _stopRepeating() {
    _repeat?.cancel();
    _repeat = null;
  }

  void _release() {
    _stopRepeating();
    _setPressed(pressed: false);
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.semanticLabel;
    final repeats = _enabled && widget.repeatWhileHeld;
    return Semantics(
      container: true,
      button: widget.toggled == null,
      toggled: widget.toggled,
      selected: widget.selected,
      enabled: _enabled,
      label: label,
      onTap: _enabled ? _press : null,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: _onKey,
        child: FocusableActionDetector(
          enabled: _enabled,
          mouseCursor: _enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onShowFocusHighlight: (focused) => setState(() => _focused = focused),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                _press();
                return null;
              },
            ),
          },
          // Seen even after a gesture has won or been cancelled by the system,
          // so a held button can never keep firing on its own.
          child: Listener(
            onPointerUp: (_) => _release(),
            onPointerCancel: (_) => _release(),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapDown: _enabled ? (_) => _setPressed(pressed: true) : null,
              onTapUp: _enabled ? (_) => _setPressed(pressed: false) : null,
              onTapCancel: _enabled ? () => _setPressed(pressed: false) : null,
              onTap: _enabled ? _press : null,
              onLongPress: repeats ? _startRepeating : null,
              child: ExcludeSemantics(
                excluding: label != null,
                child: widget.builder(context, (
                  pressed: _pressed,
                  focused: _focused && _enabled,
                  enabled: _enabled,
                )),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
