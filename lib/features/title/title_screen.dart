import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:night_inn/features/title/title_scene_painter.dart';

class TitleScreen extends StatefulWidget {
  const new({super.key});

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> {
  static const _frameTime = Duration(milliseconds: 600);

  final ValueNotifier<int> _frame = ValueNotifier(0);
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  bool _visible = true;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onShow: () => _setVisible(visible: true),
      onHide: () => _setVisible(visible: false),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _syncTimer();
  }

  void _setVisible({required bool visible}) {
    _visible = visible;
    _syncTimer();
  }

  /// A slow timer instead of a ticker: the art changes less than twice a
  /// second, so waking up for every display frame would only drain battery.
  void _syncTimer() {
    final shouldRun = _visible && !_reduceMotion;
    if (!shouldRun) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(_frameTime, (_) {
      _frame.value = (_frame.value + 1) % TitleScenePainter.frameCount;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Night Inn. A small haunted inn under a starry sky.',
      image: true,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: TitleScenePainter(
            frame: _frame,
            devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
          ),
        ),
      ),
    );
  }
}
