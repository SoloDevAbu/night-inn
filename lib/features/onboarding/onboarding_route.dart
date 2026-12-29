import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/features/onboarding/onboarding_progress.dart';
import 'package:night_inn/features/onboarding/onboarding_screen.dart';

/// [scene] is the picture on the first page.
GoRoute onboardingRoute(Widget scene) => GoRoute(
  path: onboardingLocation.substring(1),
  builder: (_, _) => OnboardingScreen(scene: scene),
);
