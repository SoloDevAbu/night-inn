import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/app/registry.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/features/friends/friends.dart';

import 'journey.dart';

/// Opens every screen from the home screen and by its address, and looks at all
/// of it. New screens and buttons are included by themselves.
Future<void> seeEveryScreen(Journey journey) async {
  for (final action in homeActions) {
    await journey.goTo('/');
    await journey.tap(find.text(action.label));
    expect(journey.location, action.location);
    await journey.expectNoError('the button ${action.label}');
  }
  for (final location in _locations(featureRoutes, '')) {
    await journey.goTo(location);
    expect(journey.location, location);
    await journey.scrollThrough();
    await journey.expectNoError(location);
  }
  await journey.goTo('/');
}

/// Those that need nothing else to be shown. The others, such as `/guests/:id`,
/// belong to journeys of their own.
Iterable<String> _locations(List<RouteBase> routes, String parent) sync* {
  for (final route in routes.whereType<GoRoute>()) {
    final location = '$parent/${route.path}';
    // Closes again without an alarm. It has a journey of its own.
    if (location.contains(':') || location == '/ringing') continue;
    // Only on the first start.
    if (location == '/welcome') continue;
    yield location;
    yield* _locations(route.routes, location);
  }
}

/// Buys Plus and a decoration pack from the pretend shop of debug builds.
Future<void> goShopping(Journey journey) async {
  final wallet = journey.container.read(walletRepositoryProvider);
  final before = (await wallet.load()).coins;
  await journey.goTo('/plus');
  await journey.scrollTo(find.text('Try it free for 7 days'));
  await journey.tap(find.text('Try it free for 7 days'));
  await journey.see(find.text('Your plan is on'));
  var coins = before;
  for (var i = 0; i < 50 && coins == before; i++) {
    await journey.wait(const Duration(milliseconds: 200));
    coins = (await wallet.load()).coins;
  }
  expect(coins, before + 100);

  final decorations = journey.container.read(decorationRepositoryProvider);
  final owned = (await decorations.load()).length;
  await journey.goTo('/packs');
  await journey.scrollTo(find.text(r'Buy for $2.99'));
  await journey.tap(find.text(r'Buy for $2.99'));
  var now = owned;
  for (var i = 0; i < 50 && now < owned + 6; i++) {
    await journey.wait(const Duration(milliseconds: 200));
    now = (await decorations.load()).length;
  }
  expect(now, owned + 6);
  await journey.expectNoError('shopping');
}

/// Agrees to the house rules, adds a friend by code, looks at their inn, and
/// sends a prank there.
Future<void> visitFriend(Journey journey) async {
  await journey.goTo(friendsLocation);
  await journey.scrollTo(find.text(FriendsStrings.rulesYes));
  await journey.tap(find.text(FriendsStrings.rulesYes));
  await journey.scrollTo(find.byType(EditableText));
  await journey.type('MNGHT0WL');
  await journey.tap(find.text(FriendsStrings.add));
  await journey.scrollTo(find.text('Mina'));
  await journey.tap(find.text('Mina'));
  await journey.tap(find.text('Prank'));
  await journey.tap(find.text('Scroll Goblin'));
  await journey.tap(find.text(FriendsStrings.sendNow));
  await journey.see(find.text('On the way!'));
  await journey.expectNoError('visiting a friend');
}
