import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/privacy/privacy_strings.dart';
import 'package:night_inn/features/privacy/privacy_view.dart';
import 'package:night_inn/features/settings/settings.dart';

const privacyLocation = '/privacy';

final privacyRoute = GoRoute(
  path: 'privacy',
  builder: (_, _) => const PrivacyScreen(),
);

final privacyItem = SettingsItem(
  section: SettingsSection.privacy,
  builder: (context) => PixelListRow(
    title: PrivacyStrings.title,
    subtitle: PrivacyStrings.detail,
    trailing: const PixelIcon(PixelGlyph.right),
    onTap: () => context.push(privacyLocation),
  ),
);
