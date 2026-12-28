/// Everything that a feature adds to the app: one line in each list it needs.
///
/// Git merges this file by keeping the lines of both sides, so parallel
/// branches do not conflict here. Keep every entry on a line of its own, and
/// build it in the feature. docs/CODING_RULES.md has an example.
library;

import 'package:flutter_riverpod/misc.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/app/first_inn.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/settings/settings.dart';

/// The screens. Paths are relative to the home screen, such as `alarm`.
final List<RouteBase> featureRoutes = [settingsRoute(settingsItems)];

/// The buttons on the home screen, in order.
final List<HomeAction> homeActions = [settingsHomeAction];

/// The rows of the settings screen, in order within their section.
final List<SettingsItem> settingsItems = [
  innNameItem,
  lessMotionItem,
  versionItem,
  licensesItem,
];

/// What must run from the start, even if no screen uses it, such as ending the
/// night when the alarm is stopped.
final List<ProviderListenable<Object?>> startupProviders = [firstInnProvider];
