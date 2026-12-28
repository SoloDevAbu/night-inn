import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Counts through the frames of a pixel animation, over and over.
///
/// It stops while the app or this part of the screen is hidden, and stays on
/// frame 0 when the user asks for less motion. A slow timer instead of a
/// ticker: pixel art changes a few times a second, so waking up for every
/// display frame would only drain the battery.
class PixelFrames extends StatefulWidget {
  const new({
    required this.count,
    required this.frameTime,
    required this.builder,
    super.key,
  }) : assert(count > 0, 'needs at least one frame');

  final int count;
  final Duration frameTime;

  /// Called once, not for every frame. Repaint from the listenable.
  final Widget Function(BuildContext context, ValueListenable<int> frame)
  builder;

  @override
  State<PixelFrames> createState() => _PixelFramesState();
}

class _PixelFramesState extends State<PixelFrames> {
  final ValueNotifier<int> _frame = ValueNotifier(0);
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  late bool _appVisible;
  bool _onScreen = true;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _appVisible = switch (WidgetsBinding.instance.lifecycleState) {
      null || AppLifecycleState.resumed || AppLifecycleState.inactive => true,
      _ => false,
    };
    _lifecycle = AppLifecycleListener(
      onShow: () => _setAppVisible(visible: true),
      onHide: () => _setAppVisible(visible: false),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _onScreen = TickerMode.valuesOf(context).enabled;
    _syncTimer();
  }

  @override
  void didUpdateWidget(PixelFrames oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count ||
        oldWidget.frameTime != widget.frameTime) {
      _stop();
      _frame.value = 0;
      _syncTimer();
    }
  }

  void _setAppVisible({required bool visible}) {
    _appVisible = visible;
    _syncTimer();
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _syncTimer() {
    if (_reduceMotion) _frame.value = 0;
    if (!_appVisible || !_onScreen || _reduceMotion || widget.count == 1) {
      _stop();
      return;
    }
    _timer ??= Timer.periodic(widget.frameTime, (_) {
      _frame.value = (_frame.value + 1) % widget.count;
    });
  }

  @override
  void dispose() {
    _stop();
    _lifecycle.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _frame);
}
