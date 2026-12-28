import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/health/health_privacy_screen.dart';

/// Starts instead of `main` when the user taps the privacy link on the
/// permission screen of Health Connect. Android then shows this page above that
/// screen, without the rest of the app, and going back leads there again.
///
/// PrivacyActivity.kt in ni_health names this function and this file.
@pragma('vm:entry-point')
void healthPrivacyMain() => runApp(
  WidgetsApp(
    title: 'Night Inn',
    color: NightPalette.skyTop,
    debugShowCheckedModeBanner: false,
    builder: (_, _) => const HealthPrivacyScreen(),
  ),
);
