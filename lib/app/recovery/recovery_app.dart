import 'package:flutter/widgets.dart';
import 'package:night_inn/app/recovery/app_starter.dart';
import 'package:night_inn/app/recovery/recovery_screen.dart';
import 'package:night_inn/design/design.dart';

/// A small app of its own, because the real one needs what is broken.
class RecoveryApp extends StatelessWidget {
  const new({
    required this.starter,
    required this.stuck,
    required this.onResult,
    super.key,
  });

  final AppStarter starter;
  final Stuck stuck;
  final void Function(StartResult result) onResult;

  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'Night Inn',
    color: NightPalette.skyTop,
    debugShowCheckedModeBanner: false,
    pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, _, _) => builder(context),
    ),
    home: RecoveryScreen(starter: starter, stuck: stuck, onResult: onResult),
  );
}
