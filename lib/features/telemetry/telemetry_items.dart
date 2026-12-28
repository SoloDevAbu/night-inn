import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/settings/settings.dart';
import 'package:night_inn/features/telemetry/telemetry_strings.dart';

final shareUsageItem = SettingsItem(
  section: SettingsSection.privacy,
  builder: (_) => Consumer(
    builder: (_, ref, _) => PixelSwitchRow(
      title: TelemetryStrings.usage,
      subtitle: TelemetryStrings.usageDetail,
      value: ref.watch(shareUsageProvider),
      onChanged: ref.read(shareUsageProvider.notifier).set,
    ),
  ),
);

final shareCrashesItem = SettingsItem(
  section: SettingsSection.privacy,
  builder: (_) => Consumer(
    builder: (_, ref, _) => PixelSwitchRow(
      title: TelemetryStrings.crashes,
      subtitle: TelemetryStrings.crashesDetail,
      value: ref.watch(shareCrashesProvider),
      onChanged: ref.read(shareCrashesProvider.notifier).set,
    ),
  ),
);
