import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/economy/economy_strings.dart';
import 'package:night_inn/features/economy/room_picture.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/friends/fake_friends_server.dart';
import 'package:night_inn/features/friends/friends.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/shared_inn/fake_shared_inn_server.dart';
import 'package:night_inn/features/shared_inn/shared_inn_routes.dart';
import 'package:night_inn/features/shared_inn/shared_inn_server.dart';
import 'package:night_inn/features/shared_inn/shared_inn_strings.dart';
import 'package:night_inn/features/shared_inn/shared_payments.dart';
import 'package:night_inn/game/inn/inn_scene_state.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';
import 'package:night_inn/game/inn/inn_view.dart';

import '../../game/inn/support.dart';
import '../../support/app_harness.dart';
import '../economy/support.dart' show readCatalog;
import '../events/support.dart';
import '../friends/support.dart';
import 'support.dart';

final _routes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const SizedBox(),
    routes: [sharedInnRoute, friendsRoute],
  ),
];

void main() {
  late InnSprites sprites;
  setUpAll(() async => sprites = await loadSprites());
  tearDownAll(() => sprites.dispose());

  late FakeSharedInnServer server;
  late FakeFriendsServer friends;
  setUp(() {
    server = FakeSharedInnServer()..friendsSayYes = false;
    friends = serverWithMina();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<ProviderContainer> open(
    WidgetTester tester, {
    String location = sharedInnLocation,
    bool hasBackend = true,
    Size size = const Size(360, 780),
    double textScale = 1,
    EventCalendar? calendar,
  }) async {
    final container = await friendsContainer(
      friends,
      hasBackend: hasBackend,
      email: 'ann@example.com',
      coins: 120,
      met: ['barnaby_sheet'],
      now: () => DateTime.utc(2027, 1, 1, 12),
      routes: _routes,
      overrides: [
        sharedInnWith(server),
        innSpritesProvider.overrideWith((_) => sprites),
        decorationCatalogProvider.overrideWith((_) => readCatalog()),
        eventCalendarProvider.overrideWith(
          (_) => calendar ?? EventCalendar([]),
        ),
      ],
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
    await pumpApp(
      tester,
      container,
      location: location,
      size: size,
      textScale: textScale,
    );
    await settle(tester);
    return container;
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await settle(tester);
    final target = find.text(label).last;
    await tester.ensureVisible(target);
    await settle(tester);
    await tester.tap(target);
    await settle(tester);
  }

  Future<void> expectImage(String name) => expectLater(
    find.byType(WidgetsApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  String locationOf(ProviderContainer container) =>
      container.read(routerProvider).state.uri.path;

  InnSceneState scene(WidgetTester tester) =>
      tester.widget<InnView>(find.byType(InnView)).state;

  testWidgets('says so when there is no server', (tester) async {
    await open(tester, hasBackend: false);
    expect(find.text(FriendsStrings.noServer), findsOneWidget);
  });

  testWidgets('dresses the inn up for a festival', (tester) async {
    server.inn = sharedInn();
    await open(tester, calendar: testCalendar);
    expect(scene(tester).eventId, 'long_night_fair');
    expect(
      find.bySemanticsLabel(RegExp('dressed up for Long Night Fair')),
      findsOneWidget,
    );
  });

  testWidgets('opens an inn and asks a friend', (tester) async {
    final container = await open(tester);
    await expectImage('intro');
    await tap(tester, SharedInnStrings.open);
    await tester.enterText(find.byType(EditableText), 'Two Pillows');
    await tap(tester, SharedInnStrings.openConfirm);
    expect(find.text('Two Pillows'), findsOneWidget);
    expect(find.text(SharedInnStrings.alone), findsOneWidget);

    await tap(tester, SharedInnStrings.invite);
    await tap(tester, 'Mina');
    // What a partner can find out is said before it is shared.
    expect(find.text(SharedInnStrings.privacy), findsOneWidget);
    await tap(tester, SharedInnStrings.inviteConfirm);
    expect(locationOf(container), sharedInnLocation);
    expect(find.text(SharedInnStrings.waiting('Mina')), findsOneWidget);

    await tap(tester, SharedInnStrings.uninvite);
    expect(server.inn!.invited, isNull);
    expect(find.text(SharedInnStrings.alone), findsOneWidget);
  });

  testWidgets('says why a friend cannot be asked', (tester) async {
    server
      ..inn = sharedInn()
      ..nextInvite = InviteResult.tooManyTries;
    await open(tester, location: inviteLocation);
    await tap(tester, 'Mina');
    await tap(tester, SharedInnStrings.inviteConfirm);
    expect(
      find.text(
        SharedInnStrings.inviteResult(InviteResult.tooManyTries, 'Mina'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows the way to friends to someone without any', (
    tester,
  ) async {
    friends.friends.clear();
    server.inn = sharedInn();
    final container = await open(tester, location: inviteLocation);
    await tap(tester, SharedInnStrings.friends);
    expect(locationOf(container), friendsLocation);
  });

  testWidgets('joins a friend', (tester) async {
    server.invitations.add(mina);
    await open(tester);
    await tap(tester, SharedInnStrings.invitedBy('Mina'));
    expect(find.text(SharedInnStrings.moveIn), findsNothing);
    await expectImage('invitation');
    await tap(tester, SharedInnStrings.later);
    expect(server.invitations, hasLength(1));

    await tap(tester, SharedInnStrings.invitedBy('Mina'));
    await tap(tester, SharedInnStrings.join);
    expect(find.text(SharedInnStrings.joined('Mina')), findsOneWidget);
    expect(find.text(SharedInnStrings.partner('Mina')), findsOneWidget);
  });

  testWidgets('says no to a friend', (tester) async {
    server.invitations.add(mina);
    await open(tester);
    await tap(tester, SharedInnStrings.invitedBy('Mina'));
    await tap(tester, SharedInnStrings.decline);
    expect(server.invitations, isEmpty);
    expect(find.text(SharedInnStrings.invitedBy('Mina')), findsNothing);
  });

  testWidgets('tells someone with a partner to leave first', (tester) async {
    server
      ..inn = sharedInn(
        partner: Partner(id: 'ben', name: 'Ben'),
      )
      ..invitations.add(mina);
    await open(tester);
    await tap(tester, SharedInnStrings.invitedBy('Mina'));
    expect(find.text(SharedInnStrings.leaveFirst('Ben')), findsOneWidget);
    expect(find.text(SharedInnStrings.moveIn), findsNothing);
    expect(find.text(SharedInnStrings.join), findsNothing);
    await tap(tester, SharedInnStrings.later);
    expect(server.invitations, hasLength(1));
  });

  testWidgets('says what happens to the inn that the user has', (tester) async {
    server
      ..inn = sharedInn()
      ..invitations.add(mina)
      ..nextJoin = JoinResult.gone;
    await open(tester);
    await tap(tester, SharedInnStrings.invitedBy('Mina'));
    expect(find.text(SharedInnStrings.moveIn), findsOneWidget);
    await tap(tester, SharedInnStrings.join);
    expect(
      find.text(SharedInnStrings.joinResult(JoinResult.gone, 'Mina')),
      findsOneWidget,
    );
  });

  testWidgets('shows the inn with the guests of both', (tester) async {
    server.inn = sharedInn(partner: mina);
    await open(tester);
    await expectImage('shared');
    expect(find.text('The Two Pillows'), findsOneWidget);
    expect(scene(tester).guestIds, ['barnaby_sheet', 'sir_rustleby']);
    expect(scene(tester).decorations, [lamp]);
  });

  testWidgets('puts coins into the purse', (tester) async {
    server.inn = sharedInn(partner: mina);
    final container = await open(tester);
    await tap(tester, SharedInnStrings.give);
    await expectImage('give');
    // More than the user has.
    await tap(tester, SharedInnStrings.coins(250));
    expect(server.inn!.coins, 300);
    await tap(tester, SharedInnStrings.coins(100));
    expect(
      find.text(SharedInnStrings.giveResult(GiveResult.given, 100)),
      findsOneWidget,
    );
    expect(find.text('400 coins'), findsOneWidget);
    expect(await container.coins(), 20);
  });

  testWidgets('leaves after a yes', (tester) async {
    server.inn = sharedInn(partner: mina);
    await open(tester);
    await tap(tester, SharedInnStrings.leave);
    await tap(tester, 'Cancel');
    expect(server.inn!.partner, mina);
    server.problem = BackendProblem.unreachable;
    await tap(tester, SharedInnStrings.leave);
    await tap(tester, SharedInnStrings.leave);
    expect(
      find.text(FriendsStrings.problem(BackendProblem.unreachable)),
      findsOneWidget,
    );
    server.problem = null;
    await tap(tester, SharedInnStrings.leave);
    await tap(tester, SharedInnStrings.leave);
    expect(find.text(SharedInnStrings.left), findsOneWidget);
    expect(find.text(SharedInnStrings.alone), findsOneWidget);
    expect(find.text('150 coins'), findsOneWidget);
  });

  testWidgets('builds with the coins of both', (tester) async {
    server.inn = sharedInn(partner: mina);
    final container = await open(tester);
    await tap(tester, SharedInnStrings.build);
    await expectImage('build');
    expect(find.text(SharedInnStrings.earnHint), findsOneWidget);
    // The list of payments is that of the user's own wallet.
    expect(find.text(EconomyStrings.history), findsNothing);
    await tap(tester, EconomyStrings.upgrade(120));
    await tap(tester, EconomyStrings.upgrade(120));
    expect(server.inn!.inn.areas[AreaId.lobby]!.level, 3);
    expect(server.inn!.coins, 180);
    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await settle(tester);
    expect(find.text('180 coins'), findsOneWidget);
    expect(await container.coins(), 120);
  });

  testWidgets('buys a decoration and puts it into the room', (tester) async {
    server.inn = sharedInn(partner: mina, decorations: []);
    await open(tester, location: '/shared/build/decorate/lobby');
    await tap(tester, EconomyStrings.shop);
    final item = readCatalog().forCoins.firstWhere(
      (item) => item.decoration.areas.contains(AreaId.lobby),
    );
    await tap(tester, item.name);
    await tap(tester, EconomyStrings.buy(item.price));
    expect(server.inn!.coins, 300 - item.price);
    await tap(tester, EconomyStrings.putHere);
    expect(server.inn!.decorations.single.placement?.area, AreaId.lobby);
    expect(server.inn!.decorations.single.decorationId, item.id);
  });

  testWidgets('keeps pieces in view while a slow server saves them', (
    tester,
  ) async {
    const portrait = OwnedDecoration(
      id: 'portrait',
      decorationId: 'ghost_portrait',
      placement: Placement(area: AreaId.lobby, x: 4, y: 1),
    );
    server.inn = sharedInn(partner: mina, decorations: [lamp, portrait]);
    await open(tester, location: '/shared/build/decorate/lobby');
    final answers = Completer<void>();
    server.delay = answers.future;
    final names = readCatalog();
    for (final piece in [lamp, portrait]) {
      await tap(tester, names[piece.decorationId]!.name);
      await tester.ensureVisible(find.bySemanticsLabel(EconomyStrings.right));
      await tester.tap(find.bySemanticsLabel(EconomyStrings.right));
      await tap(tester, EconomyStrings.putHere);
    }
    final moved = [
      lamp.placeAt(const Placement(area: AreaId.lobby, x: 3, y: 4)),
      portrait.placeAt(const Placement(area: AreaId.lobby, x: 5, y: 1)),
    ];
    List<OwnedDecoration> shown() =>
        tester.widget<RoomPicture>(find.byType(RoomPicture)).decorations;
    expect(server.inn!.decorations, [lamp, portrait]);
    expect(shown(), moved);

    answers.complete();
    await settle(tester);
    expect(server.inn!.decorations, moved);
    expect(shown(), moved);
    expect(find.text(EconomyStrings.changed), findsNothing);
  });

  testWidgets('follows the partner after a piece was put back in its place', (
    tester,
  ) async {
    server.inn = sharedInn(partner: mina);
    final container = await open(
      tester,
      location: '/shared/build/decorate/lobby',
    );
    await tap(tester, EconomyStrings.move);
    await tap(tester, EconomyStrings.putHere);
    final moved = lamp.placeAt(const Placement(area: AreaId.lobby, x: 6, y: 4));
    server.inn = server.inn!.change(price: 0, piece: moved);
    container.read(friendsRefreshProvider.notifier).now();
    await settle(tester);
    expect(tester.widget<RoomPicture>(find.byType(RoomPicture)).decorations, [
      moved,
    ]);
  });

  testWidgets('puts a piece back where the partner has moved it', (
    tester,
  ) async {
    server.inn = sharedInn(partner: mina);
    await open(tester, location: '/shared/build/decorate/lobby');
    final moved = lamp.placeAt(const Placement(area: AreaId.lobby, x: 6, y: 4));
    server.inn = server.inn!.change(price: 0, piece: moved);
    await tap(tester, EconomyStrings.move);
    await tap(tester, EconomyStrings.store);
    expect(find.text(EconomyStrings.changed), findsOneWidget);
    expect(server.inn!.decorations, [moved]);
    // Now the user sees where it is, and can still store it.
    await tap(tester, EconomyStrings.move);
    await tap(tester, EconomyStrings.store);
    expect(server.inn!.decorations.single.placement, isNull);
  });

  testWidgets('the building screen survives a lost connection', (tester) async {
    server
      ..inn = sharedInn(partner: mina)
      ..problem = BackendProblem.unreachable;
    await open(tester, location: '/shared/build');
    expect(find.text(EconomyStrings.failed), findsOneWidget);
    server.problem = null;
    await tap(tester, EconomyStrings.tryAgain);
    expect(find.text('300 coins'), findsOneWidget);
  });

  for (final location in [sharedInnLocation, inviteLocation]) {
    testWidgets('$location fits a small phone with large text', (tester) async {
      final long = Partner(id: 'mina', name: 'W' * 200);
      server
        ..inn = sharedInn(partner: long, coins: 1000000)
        ..invitations.add(long);
      friends.friends
        ..clear()
        ..add(Friend(id: 'mina', name: 'W' * 200, innName: 'M' * 200));
      await open(
        tester,
        location: location,
        size: const Size(320, 568),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      if (location == inviteLocation) return;
      await tap(tester, SharedInnStrings.give);
      expect(tester.takeException(), isNull);
      await tap(tester, SharedInnStrings.later);
      await tap(tester, SharedInnStrings.leave);
      expect(tester.takeException(), isNull);
    });
  }
}
