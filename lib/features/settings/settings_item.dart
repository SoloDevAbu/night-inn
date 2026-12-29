import 'package:flutter/widgets.dart';

/// The groups on the settings screen, in order. An empty one is not shown.
enum SettingsSection { inn, sleep, privacy, account, feedback, display, about }

/// What a feature adds to the settings screen, usually a `PixelListRow` that
/// opens a screen of its own or a `PixelSwitchRow`.
final class SettingsItem {
  const new({required this.section, required this.builder});

  final SettingsSection section;
  final WidgetBuilder builder;
}
