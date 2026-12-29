import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/permissions/permissions_screen.dart';
import 'package:night_inn/features/permissions/permissions_strings.dart';
import 'package:night_inn/features/settings/settings.dart';

const permissionsLocation = '/permissions';

final permissionsRoute = GoRoute(
  path: 'permissions',
  builder: (_, _) => const PermissionsScreen(),
);

final permissionsItem = SettingsItem(
  section: SettingsSection.privacy,
  builder: (context) => PixelListRow(
    title: PermissionsStrings.title,
    subtitle: PermissionsStrings.subtitle,
    trailing: const PixelIcon(PixelGlyph.right),
    onTap: () => context.push(permissionsLocation),
  ),
);
