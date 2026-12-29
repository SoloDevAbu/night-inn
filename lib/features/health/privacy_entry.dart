import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/health/health_strings.dart';
import 'package:night_inn/features/privacy/privacy.dart';

/// What PrivacyActivity.kt in ni_health passes to `main`.
const healthPrivacyArgument = 'health-privacy';

/// Runs instead of the app when the user taps the privacy link on the
/// permission screen of Health Connect. Android then shows this page above that
/// screen, and going back leads there again.
void startHealthPrivacy() => runApp(
  WidgetsApp(
    title: 'Night Inn',
    color: NightPalette.skyTop,
    debugShowCheckedModeBanner: false,
    builder: (_, _) => const PrivacyScreen(first: HealthStrings.policySection),
  ),
);
