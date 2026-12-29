import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/economy/build_screen.dart';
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

const buildLocation = '/build';
const coinHistoryLocation = '/build/coins';

/// Opens the room called [area], if it is open.
String decorateLocation(AreaId area) => '/build/decorate/${area.name}';

/// Closes with the `OwnedDecoration` that the user bought, if any.
String shopLocation(AreaId area) => '${decorateLocation(area)}/shop';

const buildHomeAction = HomeAction(
  label: EconomyStrings.buildAction,
  icon: _hammer,
  location: buildLocation,
);

/// [shopParts] are what other features add to the top of the shop.
GoRoute buildRoute(List<WidgetBuilder> shopParts) => GoRoute(
  path: 'build',
  builder: (_, _) => const BuildScreen(),
  routes: [
    GoRoute(path: 'coins', builder: (_, _) => const CoinHistoryScreen()),
    GoRoute(
      path: 'decorate/:area',
      builder: (_, state) => DecorateScreen(area: _area(state)),
      routes: [
        GoRoute(
          path: 'shop',
          builder: (_, state) =>
              ShopScreen(area: _area(state), parts: shopParts),
        ),
      ],
    ),
  ],
);

AreaId _area(GoRouterState state) =>
    AreaId.values.asNameMap()[state.pathParameters['area']] ?? AreaId.lobby;
