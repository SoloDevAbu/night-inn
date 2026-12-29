import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/shared_inn/invite_screen.dart';
import 'package:night_inn/features/shared_inn/shared_inn_screen.dart';
import 'package:night_inn/features/shared_inn/shared_inn_strings.dart';
import 'package:night_inn/features/shared_inn/shared_site.dart';

/// Two roofs that touch.
const _roofs = PixelGlyph([
  '..#...#..',
  '.###.###.',
  '#########',
  '#########',
  '##.###.##',
  '#########',
  '##.###.##',
  '##.###.##',
]);

const sharedInnLocation = '/shared';
const inviteLocation = '/shared/invite';

const sharedInnHomeAction = HomeAction(
  label: SharedInnStrings.title,
  icon: _roofs,
  location: sharedInnLocation,
);

final sharedInnRoute = GoRoute(
  path: 'shared',
  builder: (_, _) => const SharedInnScreen(),
  routes: [
    GoRoute(path: 'invite', builder: (_, _) => const InviteScreen()),
    buildSiteRoute(const SharedInnSite()),
  ],
);
