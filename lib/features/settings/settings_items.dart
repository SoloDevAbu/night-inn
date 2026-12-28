import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/settings/inn_name_row.dart';
import 'package:night_inn/features/settings/settings_item.dart';
import 'package:night_inn/features/settings/settings_strings.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Stops animations, like the phone's own setting for it.
final NotifierProvider<SettingNotifier<bool>, bool> lessMotionProvider =
    settingProvider('display.less_motion', false);

final packageInfoProvider = FutureProvider<PackageInfo>(
  (_) => PackageInfo.fromPlatform(),
);

final innNameItem = SettingsItem(
  section: SettingsSection.inn,
  builder: (_) => const InnNameRow(),
);

final lessMotionItem = SettingsItem(
  section: SettingsSection.display,
  builder: (_) => Consumer(
    builder: (_, ref, _) => PixelSwitchRow(
      title: SettingsStrings.lessMotion,
      subtitle: SettingsStrings.lessMotionDetail,
      value: ref.watch(lessMotionProvider),
      onChanged: ref.read(lessMotionProvider.notifier).set,
    ),
  ),
);

final versionItem = SettingsItem(
  section: SettingsSection.about,
  builder: (_) => Consumer(
    builder: (_, ref, _) => PixelListRow(
      title: SettingsStrings.version,
      subtitle: switch (ref.watch(packageInfoProvider).value) {
        null => null,
        final info => SettingsStrings.versionOf(info.version, info.buildNumber),
      },
    ),
  ),
);

final licensesItem = SettingsItem(
  section: SettingsSection.about,
  builder: (context) => PixelListRow(
    title: SettingsStrings.licenses,
    subtitle: SettingsStrings.licensesDetail,
    trailing: const PixelIcon(PixelGlyph.right),
    onTap: () => context.push('/settings/licenses'),
  ),
);
