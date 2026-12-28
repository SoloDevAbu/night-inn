import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/settings/licenses_screen.dart';
import 'package:night_inn/features/settings/settings_item.dart';
import 'package:night_inn/features/settings/settings_screen.dart';
import 'package:night_inn/features/settings/settings_strings.dart';

const settingsHomeAction = HomeAction(
  label: SettingsStrings.title,
  icon: PixelGlyph.gear,
  location: '/settings',
);

GoRoute settingsRoute(List<SettingsItem> items) => GoRoute(
  path: 'settings',
  builder: (_, _) => SettingsScreen(items: items),
  routes: [
    GoRoute(
      path: 'licenses',
      builder: (_, _) => const LicensesScreen(),
      routes: [
        GoRoute(
          path: ':package',
          builder: (_, state) =>
              LicenseTextScreen(package: state.pathParameters['package']!),
        ),
      ],
    ),
  ],
);
