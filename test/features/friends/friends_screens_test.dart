import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/account/account.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/friends/fake_friends_server.dart';
import 'package:night_inn/features/friends/friends.dart';
import 'package:night_inn/features/friends/gift_dialog.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';
import 'package:night_inn/game/inn/inn_view.dart';

import '../../data/telemetry/fake_telemetry_service.dart';
import '../../domain/support.dart';
import '../../game/inn/support.dart';
import '../../support/app_harness.dart';
import '../economy/support.dart' show readCatalog;
import '../events/support.dart';
import '../guests/support.dart';
import 'support.dart';

/// Only the screens of this feature, so that no other one changes these tests.
final _routes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const Align(child: FriendsMorning()),
    routes: [friendsRoute, accountRoute],
  ),
];

void main() {
  late InnSprites sprites;
  late PixelSpriteSheet guests;
  late PixelSpriteSheet monsters;
  setUpAll(() async {
    sprites = await loadSprites();
    guests = await PixelSpriteSheet.load(
      'assets/sprites/guests.json',
      bundle: await testGuestAssets(),
    );
    monsters = await PixelSpriteSheet.load(
      'assets/sprites/monsters.json',
      bundle: DiskAssets(),
    );
  });
  tearDownAll(() {
    sprites.dispose();
    guests.dispose();
    monsters.dispose();
  });

  late FakeFriendsServer server;
  setUp(() => server = serverWithMina());

  /// Waiting until nothing moves would never end next to an inn.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<ProviderContainer> open(
    WidgetTester tester,
    String location, {
    bool hasBackend = true,
    bool isSignedIn = true,
    bool hasAcceptedRules = true,
    String? email = 'ann@example.com',
    int coins = 0,
    Iterable<String> met = const [],
    Inn? inn,
    FakeTelemetryService<AnalyticsEvent>? analytics,
    Size size = const Size(360, 780),
    double textScale = 1,
    DecorationCatalog Function() decorations = readCatalog,
    EventCalendar? calendar,
  }) async {
    final container = await friendsContainer(
      server,
      hasBackend: hasBackend,
      isSignedIn: isSignedIn,
      hasAcceptedRules: hasAcceptedRules,
      email: email,
      coins: coins,
      met: met,
      inn: inn,
      routes: _routes,
      analytics: analytics,
      overrides: [
        innSpritesProvider.overrideWith((_) => sprites),
        guestSheetProvider.overrideWith((_) => guests),
        monsterSheetProvider.overrideWith((_) => monsters),
        decorationCatalogProvider.overrideWith((_) => decorations()),
        eventCalendarProvider.overrideWith(
          (_) => calendar ?? EventCalendar([]),
        ),
      ],
    );
    // Before the test ends, because toasts and the keeper have timers running.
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

  final minasLocation = visitLocation('mina');

  group('the list', () {
    testWidgets('says so when there is no server', (tester) async {
      await open(tester, friendsLocation, hasBackend: false);
      expect(find.text(FriendsStrings.noServer), findsOneWidget);
      expect(find.text(FriendsStrings.account), findsNothing);
    });

    testWidgets('sends someone who signed out to Account', (tester) async {
      final container = await open(
        tester,
        friendsLocation,
        isSignedIn: false,
        email: null,
      );
      expect(find.text(FriendsStrings.noAccount), findsOneWidget);
      await tap(tester, FriendsStrings.account);
      expect(locationOf(container), accountLocation);
    });

    testWidgets('shows friends, gifts and the own code', (tester) async {
      server
        ..friends.add(Friend(id: 'omar', name: 'Omar'))
        ..gifts.addAll([
          gift(GiftKind.prank, 'ping_imp'),
          gift(GiftKind.guest, 'crumb', id: 'g2'),
        ]);
      await open(tester, friendsLocation);
      await expectImage('list');
      expect(find.text(FriendsStrings.noInn), findsOneWidget);
      expect(find.text(FriendsStrings.guestHint), findsNothing);

      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await settle(tester);
      expect(find.text('7KB0-QX4T'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Your friend code: 7 K B 0 Q X 4 T'),
        findsOneWidget,
      );
      expect(find.text('Works for 6 more days'), findsOneWidget);
      await expectImage('list_end');
    });

    testWidgets('adds a friend by code', (tester) async {
      server = FakeFriendsServer();
      final analytics = FakeTelemetryService<AnalyticsEvent>();
      await open(tester, friendsLocation, email: null, analytics: analytics);
      expect(find.text(FriendsStrings.nobody), findsOneWidget);
      // Guests hear that friends need an email to survive.
      expect(find.text(FriendsStrings.guestHint), findsOneWidget);

      Future<void> type(String code) async {
        await tester.enterText(find.byType(EditableText), code);
        await tap(tester, FriendsStrings.add);
      }

      await type('MNGH');
      expect(find.text(FriendsStrings.codeTooShort), findsOneWidget);
      await type('AAAA-AAAA');
      expect(
        find.text(FriendsStrings.result(AddResult.unknownCode)),
        findsOneWidget,
      );
      server.problem = BackendProblem.unreachable;
      await type('mngh-t0wl');
      expect(
        find.text(FriendsStrings.problem(BackendProblem.unreachable)),
        findsOneWidget,
      );
      expect(
        analytics.sent,
        isNot(contains(const AnalyticsEvent.friendAdded())),
      );

      server.problem = null;
      await type('mngh-t0wl');
      expect(find.text('Mina'), findsOneWidget);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        isEmpty,
      );
      expect(analytics.sent, contains(const AnalyticsEvent.friendAdded()));
    });

    testWidgets('copies the code, and gets a new one after a yes', (
      tester,
    ) async {
      final copied = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') copied.add(call.arguments);
          return null;
        },
      );
      await open(tester, friendsLocation);
      await tap(tester, FriendsStrings.copy);
      expect(copied, [
        {'text': '7KB0-QX4T'},
      ]);

      await tap(tester, FriendsStrings.newCode);
      expect(find.text(FriendsStrings.newCodeDetail), findsOneWidget);
      await tap(tester, FriendsStrings.newCode);
      expect(find.text('7KB1-QX4T'), findsOneWidget);
    });

    testWidgets('changes the own name', (tester) async {
      await open(tester, friendsLocation);
      await tap(tester, FriendsStrings.yourName);
      await tester.enterText(find.byType(EditableText).last, '  ');
      await tap(tester, FriendsStrings.save);
      expect(find.text(FriendsStrings.nameEmpty), findsOneWidget);
      await expectImage('name');
      await tester.enterText(find.byType(EditableText).last, ' Ann ');
      await tap(tester, FriendsStrings.save);
      expect(server.name, 'Ann');
      expect(find.text('Ann'), findsOneWidget);
    });

    testWidgets('can try again without a connection', (tester) async {
      server.problem = BackendProblem.unreachable;
      await open(tester, friendsLocation);
      expect(
        find.text(FriendsStrings.problem(BackendProblem.unreachable)),
        findsOneWidget,
      );
      server.problem = null;
      await tap(tester, FriendsStrings.tryAgain);
      expect(find.text('Mina'), findsOneWidget);
    });
  });

  testWidgets('coming back without a connection keeps the screen', (
    tester,
  ) async {
    await open(tester, friendsLocation);
    await tester.enterText(find.byType(EditableText), 'MNGH');
    server.problem = BackendProblem.unreachable;
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await settle(tester);
    expect(find.text('Mina'), findsOneWidget);
    expect(find.text('MNGH'), findsOneWidget);
    // Said once, in place of the code.
    expect(
      find.text(FriendsStrings.problem(BackendProblem.unreachable)),
      findsOneWidget,
    );

    server.problem = null;
    server.friends.clear();
    await tap(tester, FriendsStrings.tryAgain);
    expect(find.text('Mina'), findsNothing);
    expect(find.text('MNGH'), findsOneWidget);
  });

  for (final (index, name) in [
    'W' * 200,
    // One character each, and one that is just short enough.
    '\u1100' * 200,
    '👻\u200d' * 100,
    '${'\u1100' * 47}W' * 4,
  ].indexed) {
    testWidgets('very long name ${index + 1} is not in the way of a block', (
      tester,
    ) async {
      server
        ..friends[0] = Friend(id: 'mina', name: name, innName: name)
        ..gifts.add(gift(GiftKind.guest, 'mothilda'));
      final container = await open(
        tester,
        friendsLocation,
        size: const Size(320, 568),
        textScale: 2,
      );
      await tap(tester, FriendsStrings.gift(GiftKind.guest));
      await tap(tester, FriendsStrings.lovely);
      container.read(routerProvider).go(sendLocation('mina', GiftKind.prank));
      await tap(tester, 'Scroll Goblin');
      await tap(tester, FriendsStrings.sendNow);
      expect(tester.takeException(), isNull);

      container.read(routerProvider).go(minasLocation);
      await tap(tester, FriendsStrings.more);
      await tap(tester, FriendsStrings.remove);
      await tap(tester, 'Cancel');
      await tap(tester, FriendsStrings.more);
      await tap(tester, FriendsStrings.block);
      await tap(tester, FriendsStrings.block);
      expect(server.friends, isEmpty);
      expect(tester.takeException(), isNull);

      container.read(routerProvider).go(blockedLocation);
      await tap(tester, FriendsStrings.unblock);
      await tap(tester, FriendsStrings.unblockConfirm);
      expect(server.blocked, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('who was blocked is gone, also without a connection after it', (
    tester,
  ) async {
    server = _LastGasp()
      ..friends.addAll(server.friends)
      ..inns.addAll(server.inns);
    await open(tester, minasLocation);
    await tap(tester, FriendsStrings.more);
    await tap(tester, FriendsStrings.block);
    await tap(tester, FriendsStrings.block);
    expect(server.blocked, hasLength(1));
    expect(find.text('Mina'), findsNothing);
    expect(find.text(FriendsStrings.tryAgain), findsWidgets);
  });

  group('the house rules', () {
    for (final location in [friendsLocation, pastPeopleLocation]) {
      testWidgets('come before $location', (tester) async {
        final container = await open(tester, location, hasAcceptedRules: false);
        expect(find.text(FriendsStrings.rulesTitle), findsOneWidget);
        expect(find.text('Mina'), findsNothing);
        expect(find.text(FriendsStrings.pastAbout), findsNothing);
        if (location == friendsLocation) await expectImage('rules');

        await tap(tester, FriendsStrings.rulesYes);
        expect(container.read(acceptedRulesProvider), HouseRules.version);
        expect(find.text(FriendsStrings.rulesYes), findsNothing);
      });
    }

    testWidgets('can be read again', (tester) async {
      await open(tester, friendsLocation);
      await tap(tester, FriendsStrings.rulesTitle);
      expect(find.text(FriendsStrings.rulesEnd), findsOneWidget);
      expect(find.text(FriendsStrings.rulesYes), findsNothing);
    });
  });

  group('people from before', () {
    testWidgets('can still be reported', (tester) async {
      final container = await open(tester, minasLocation);
      await tap(tester, FriendsStrings.more);
      await tap(tester, FriendsStrings.remove);
      await tap(tester, FriendsStrings.remove);
      await tap(tester, FriendsStrings.pastTitle);
      expect(locationOf(container), pastPeopleLocation);
      await expectImage('past');

      await tap(tester, 'Mina');
      expect(find.text(FriendsStrings.pastDetail), findsOneWidget);
      expect(find.text(FriendsStrings.remove), findsNothing);
      await tap(tester, FriendsStrings.report);
      await tap(tester, FriendsStrings.reason(ReportReason.harassment));
      expect(server.reports, [('mina', ReportReason.harassment)]);
      expect(server.past, isEmpty);
      expect(server.blocked.single.name, 'Mina');
    });

    testWidgets('may be nobody', (tester) async {
      await open(tester, pastPeopleLocation);
      expect(find.text(FriendsStrings.nobodyPast), findsOneWidget);
    });
  });

  group('a gift', () {
    testWidgets('opens and leaves the list', (tester) async {
      server.gifts.add(gift(GiftKind.guest, 'mothilda'));
      final container = await open(tester, friendsLocation);
      await tap(tester, FriendsStrings.gift(GiftKind.guest));
      expect(find.text(testCatalog['mothilda']!.guest.name), findsOneWidget);
      expect(find.text('Paid 5 coins'), findsOneWidget);
      await expectImage('guest');
      await tap(tester, FriendsStrings.lovely);
      expect(find.text(FriendsStrings.waiting), findsNothing);
      expect((await container.book()).hasMet('mothilda'), isTrue);
    });

    testWidgets('may be a prank, which only makes a scene', (tester) async {
      server.gifts.add(gift(GiftKind.prank, 'scroll_goblin'));
      await open(tester, friendsLocation);
      await tap(tester, FriendsStrings.gift(GiftKind.prank));
      expect(find.text('Scroll Goblin!'), findsOneWidget);
      expect(find.text('It dropped 2 coins'), findsOneWidget);
      await expectImage('prank');
    });

    testWidgets('that is stuck can be tried again', (tester) async {
      server.gifts.add(gift(GiftKind.present, 'round_rug'));
      var isBroken = true;
      final container = await open(
        tester,
        friendsLocation,
        decorations: () =>
            isBroken ? throw StateError('broken') : readCatalog(),
      );
      await tap(tester, FriendsStrings.gift(GiftKind.present));
      expect(tester.takeException(), isStateError);
      expect(find.text(FriendsStrings.stuck), findsOneWidget);
      expect(server.gifts, hasLength(1));

      isBroken = false;
      await tap(tester, FriendsStrings.tryAgain);
      expect(find.text(FriendsStrings.lovely), findsOneWidget);
      expect(await container.decorations(), hasLength(1));
    });
  });

  group('a visit', () {
    testWidgets('shows the inn and what can be sent', (tester) async {
      await open(tester, minasLocation);
      expect(
        find.bySemanticsLabel(RegExp('The Drowsy Owl. 2 guests are staying')),
        findsOneWidget,
      );
      for (final kind in GiftKind.values) {
        expect(find.text(FriendsStrings.send(kind)), findsOneWidget);
      }
      await expectImage('visit');
    });

    testWidgets('dresses it up for the festival that is on', (tester) async {
      await open(tester, minasLocation, calendar: testCalendar);
      expect(
        find.bySemanticsLabel(RegExp('dressed up for Long Night Fair')),
        findsOneWidget,
      );
      final scene = tester.widget<InnView>(find.byType(InnView)).state;
      expect(scene.eventId, 'long_night_fair');
    });

    testWidgets('offers no repairs when nothing is broken', (tester) async {
      server.inns['mina'] = FriendInn(
        inn: newInn(),
        decorations: const [],
        guestIds: const [],
      );
      await open(tester, minasLocation);
      expect(find.text(FriendsStrings.send(GiftKind.repair)), findsNothing);
      expect(find.text(FriendsStrings.send(GiftKind.prank)), findsOneWidget);
    });

    testWidgets('says when there is no inn, or no friend', (tester) async {
      server.inns.clear();
      final container = await open(tester, minasLocation);
      expect(find.text(FriendsStrings.innMissing), findsOneWidget);
      expect(find.text(FriendsStrings.send(GiftKind.prank)), findsNothing);
      container.read(routerProvider).go(visitLocation('stranger'));
      await settle(tester);
      expect(find.text(FriendsStrings.notAFriend), findsOneWidget);
    });

    testWidgets('can end the friendship after a yes', (tester) async {
      final container = await open(tester, minasLocation);
      await tap(tester, FriendsStrings.more);
      await tap(tester, FriendsStrings.remove);
      await tap(tester, 'Cancel');
      expect(server.friends, hasLength(1));

      await tap(tester, FriendsStrings.more);
      await tap(tester, FriendsStrings.remove);
      await tap(tester, FriendsStrings.remove);
      expect(server.friends, isEmpty);
      expect(server.blocked, isEmpty);
      expect(locationOf(container), friendsLocation);
    });

    testWidgets('can end in a block, which can be taken back', (tester) async {
      final container = await open(tester, minasLocation);
      await tap(tester, FriendsStrings.more);
      await tap(tester, FriendsStrings.block);
      await tap(tester, FriendsStrings.block);
      expect(server.blocked.single.name, 'Mina');
      expect(server.reports, isEmpty);
      expect(locationOf(container), friendsLocation);

      await tap(tester, FriendsStrings.blockedTitle);
      await tap(tester, 'Mina');
      await tap(tester, FriendsStrings.unblockConfirm);
      expect(find.text(FriendsStrings.nobodyBlocked), findsOneWidget);
      expect(server.blocked, isEmpty);
    });

    testWidgets('can end in a report', (tester) async {
      await open(tester, minasLocation);
      await tap(tester, FriendsStrings.more);
      await tap(tester, FriendsStrings.report);
      await expectImage('report');
      await tap(tester, FriendsStrings.cancel);
      expect(server.friends, hasLength(1));

      await tap(tester, FriendsStrings.more);
      await tap(tester, FriendsStrings.report);
      await tap(tester, FriendsStrings.reason(ReportReason.harassment));
      expect(server.reports, [('mina', ReportReason.harassment)]);
      expect(server.friends, isEmpty);
    });

    testWidgets('stays when the block did not get through', (tester) async {
      final container = await open(tester, minasLocation);
      await tap(tester, FriendsStrings.more);
      server.problem = BackendProblem.unreachable;
      await tap(tester, FriendsStrings.block);
      await tap(tester, FriendsStrings.block);
      expect(locationOf(container), minasLocation);
      expect(
        find.text(FriendsStrings.problem(BackendProblem.unreachable)),
        findsWidgets,
      );
      server.problem = null;
      expect(server.blocked, isEmpty);
    });
  });

  group('sending', () {
    testWidgets('a present costs its price', (tester) async {
      final analytics = FakeTelemetryService<AnalyticsEvent>();
      final container = await open(
        tester,
        minasLocation,
        coins: 26,
        analytics: analytics,
      );
      await tap(tester, FriendsStrings.send(GiftKind.present));
      await expectImage('presents');
      final fern = readCatalog().items.firstWhere(
        (item) => item.id == 'potted_fern',
      );
      await tap(tester, fern.name);
      expect(find.text('Send to Mina for 25 coins?'), findsOneWidget);
      await tap(tester, FriendsStrings.cancel);
      expect(server.sent, isEmpty);
      // The rug costs 30.
      await tap(tester, 'You need 4 coins more');
      expect(find.text(FriendsStrings.sendNow), findsNothing);

      await tester.drag(find.byType(PixelListView), const Offset(0, 500));
      await tap(tester, fern.name);
      await tap(tester, FriendsStrings.sendNow);
      expect(server.sent, [('mina', GiftKind.present, 'potted_fern')]);
      expect(await container.coins(), 1);
      expect(analytics.sent, contains(const AnalyticsEvent.giftSent()));
      expect(locationOf(container), minasLocation);
      expect(find.text(FriendsStrings.sentHint), findsOneWidget);

      await tap(tester, FriendsStrings.send(GiftKind.present));
      expect(locationOf(container), minasLocation);
    });

    testWidgets('only guests one has met, and never the rarest', (
      tester,
    ) async {
      await open(
        tester,
        sendLocation('mina', GiftKind.guest),
        met: ['mothilda', 'crumb', 'duchess_ottoline', 'flapjack'],
      );
      String name(String id) => testCatalog[id]!.guest.name;
      expect(find.text(name('mothilda')), findsOneWidget);
      expect(find.text(name('crumb')), findsOneWidget);
      // Too rare, no tower, and never met.
      expect(find.text(name('duchess_ottoline')), findsNothing);
      expect(find.text(name('flapjack')), findsNothing);
      expect(find.text(name('barnaby_sheet')), findsNothing);
    });

    testWidgets('no guest without having met one', (tester) async {
      await open(tester, sendLocation('mina', GiftKind.guest));
      expect(find.text(FriendsStrings.nothing(GiftKind.guest)), findsOneWidget);
    });

    testWidgets('a prankster', (tester) async {
      await open(tester, sendLocation('mina', GiftKind.prank));
      await expectImage('pranks');
      await tap(tester, 'Tab Hydra');
      await tap(tester, FriendsStrings.sendNow);
      expect(server.sent, [('mina', GiftKind.prank, 'tab_hydra')]);
    });

    testWidgets('help to a damaged room', (tester) async {
      await open(tester, sendLocation('mina', GiftKind.repair));
      await tap(tester, 'Kitchen');
      await tap(tester, FriendsStrings.help);
      expect(server.sent, [('mina', GiftKind.repair, 'kitchen')]);
    });

    testWidgets('gives no hint of a basement', (tester) async {
      server.inns['mina'] = FriendInn(
        inn: innWith({AreaId.basement: 40}),
        decorations: const [],
        guestIds: const [],
      );
      await open(tester, sendLocation('mina', GiftKind.repair));
      expect(find.text('Basement'), findsNothing);
      expect(
        find.text(FriendsStrings.nothing(GiftKind.repair)),
        findsOneWidget,
      );
    });
  });

  testWidgets('the morning tells of gifts, and opens the list', (tester) async {
    server.gifts.add(gift(GiftKind.prank, 'ping_imp'));
    final container = await open(tester, '/');
    expect(find.text(FriendsStrings.morning(1)), findsOneWidget);
    await tap(tester, FriendsStrings.morningOpen);
    expect(locationOf(container), friendsLocation);
  });

  testWidgets('the morning stays quiet without gifts or a server', (
    tester,
  ) async {
    await open(tester, '/');
    expect(find.text(FriendsStrings.waiting), findsNothing);
  });

  for (final (name, location) in [
    ('the list', friendsLocation),
    ('people from before', pastPeopleLocation),
    ('the house rules', houseRulesLocation),
    ('a visit', minasLocation),
    for (final kind in GiftKind.values)
      ('sending a ${kind.name}', sendLocation('mina', kind)),
  ]) {
    testWidgets('$name fits a small phone with text at twice the size', (
      tester,
    ) async {
      server.gifts.add(gift(GiftKind.guest, 'mothilda'));
      await open(
        tester,
        location,
        met: ['mothilda'],
        size: const Size(320, 480),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      if (location != friendsLocation) return;
      await tap(tester, FriendsStrings.gift(GiftKind.guest));
      expect(find.byType(GiftDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

/// Loses the connection right after a block.
class _LastGasp extends FakeFriendsServer {
  @override
  Future<Reply<void>> block(String id, {ReportReason? reason}) async {
    final reply = await super.block(id, reason: reason);
    problem = BackendProblem.unreachable;
    return reply;
  }
}
