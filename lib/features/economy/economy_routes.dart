import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/economy/build_screen.dart';
import 'package:night_inn/features/economy/build_site.dart';
import 'package:night_inn/features/economy/coin_history_screen.dart';
import 'package:night_inn/features/economy/decorate_screen.dart';
import 'package:night_inn/features/economy/economy_strings.dart';
import 'package:night_inn/features/economy/shop_screen.dart';
import 'package:night_inn/features/home/home.dart';

const _hammer = PixelGlyph([
  '.######..',
  '########.',
  '########.',
  '...##....',
  '...##....',
  '...##....',
  '...##....',
  '...##....',
  '...##....',
]);

const _own = OwnInnSite();

const buildLocation = '/build';

/// Opens the room called [area], if it is open.
String decorateLocation(AreaId area) => _own.decorateLocation(area);

const buildHomeAction = HomeAction(
  label: EconomyStrings.buildAction,
  icon: _hammer,
  location: buildLocation,
);

/// [shopParts] are what other features add to the top of the shop.
GoRoute buildRoute(List<WidgetBuilder> shopParts) => GoRoute(
  path: 'build',
  builder: (_, _) => const BuildScreen(site: _own),
  routes: [
    GoRoute(path: 'coins', builder: (_, _) => const CoinHistoryScreen()),
    _decorateRoute(_own, shopParts),
  ],
);

/// The building screens for another inn than the user's own. Its
/// [BuildSite.location] has to end in `/build`.
GoRoute buildSiteRoute(BuildSite site) => GoRoute(
  path: 'build',
  builder: (_, _) => BuildScreen(site: site),
  routes: [_decorateRoute(site, const [])],
);

GoRoute _decorateRoute(BuildSite site, List<WidgetBuilder> shopParts) =>
    GoRoute(
      path: 'decorate/:area',
      builder: (_, state) => DecorateScreen(site: site, area: _area(state)),
      routes: [
        GoRoute(
          path: 'shop',
          builder: (_, state) =>
              ShopScreen(site: site, area: _area(state), parts: shopParts),
        ),
      ],
    );

AreaId _area(GoRouterState state) =>
    AreaId.values.asNameMap()[state.pathParameters['area']] ?? AreaId.lobby;
