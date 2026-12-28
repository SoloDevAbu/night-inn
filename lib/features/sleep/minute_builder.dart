import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';

/// Rebuilds with the current time whenever the clock shows a new minute, and
/// rests while the app is hidden.
class MinuteBuilder extends ConsumerStatefulWidget {
  const new({required this.builder, super.key, this.onMinute});

  final Widget Function(BuildContext context, DateTime now) builder;
  final VoidCallback? onMinute;

  @override
  ConsumerState<MinuteBuilder> createState() => _MinuteBuilderState();
}

class _MinuteBuilderState extends ConsumerState<MinuteBuilder> {
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onShow: () {
        setState(() {});
        _wait();
      },
      onHide: () => _timer?.cancel(),
    );
    _wait();
  }

  void _wait() {
    _timer?.cancel();
    const minute = Duration(minutes: 1);
    final now = ref.read(clockProvider)();
    final passed = Duration(
      milliseconds: now.millisecondsSinceEpoch % minute.inMilliseconds,
    );
    _timer = Timer(minute - passed, () {
      setState(() {});
      widget.onMinute?.call();
      _wait();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, ref.watch(clockProvider)());
}
