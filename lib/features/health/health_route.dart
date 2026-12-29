import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/health/health_screen.dart';
import 'package:night_inn/features/health/health_strings.dart';
import 'package:night_inn/features/privacy/privacy.dart';
import 'package:night_inn/features/settings/settings.dart';

final healthRoute = GoRoute(
  path: 'health',
  builder: (_, _) => const HealthScreen(),
  routes: [
    GoRoute(
      path: 'privacy',
      builder: (_, _) =>
          const PrivacyScreen(first: HealthStrings.policySection),
    ),
  ],
);

final healthItem = SettingsItem(
  section: SettingsSection.sleep,
  builder: (context) => PixelListRow(
    title: HealthStrings.title,
    subtitle: HealthStrings.itemDetail,
    trailing: const PixelIcon(PixelGlyph.right),
    onTap: () => context.push('/health'),
  ),
);
