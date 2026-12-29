import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/app/night_inn_app.dart';
import 'package:night_inn/app/recovery/app_starter.dart';
import 'package:night_inn/app/recovery/recovery_app.dart';

/// Shows the app, or the way out if it cannot start.
class StartedApp extends StatefulWidget {
  const new({required this.starter, required this.first, super.key});

  final AppStarter starter;
  final StartResult first;

  /// A start that lasts this long is no longer the reason for a crash.
  static const settled = Duration(seconds: 10);

  @override
  State<StartedApp> createState() => _StartedAppState();
}

class _StartedAppState extends State<StartedApp> {
  late StartResult _result = widget.first;
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _holds);
    widget.starter.onStuck = _show;
    _watch();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    widget.starter.onStuck = null;
    super.dispose();
  }

  void _watch() {
    _timer?.cancel();
    _timer = switch (_result) {
      Running() => Timer(StartedApp.settled, _holds),
      Stuck() => null,
    };
  }

  /// Not on the recovery screen, or leaving it would bring the crash back.
  void _holds() {
    if (_result is Running) widget.starter.holds();
  }

  void _show(StartResult next) {
    if (!mounted) return;
    final before = _result;
    setState(() => _result = next);
    _watch();
    if (before is Running) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(widget.starter.leave(before)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => switch (_result) {
    Running(:final container) => UncontrolledProviderScope(
      key: ObjectKey(container),
      container: container,
      child: const NightInnApp(),
    ),
    final Stuck stuck => RecoveryApp(
      starter: widget.starter,
      stuck: stuck,
      onResult: _show,
    ),
  };
}
