import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/balance/challenge_balance.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/features/challenges/challenges.dart';
import 'package:night_inn/features/challenges/challenges_providers.dart';
import 'package:night_inn/features/challenges/challenges_server.dart';
import 'package:night_inn/features/challenges/challenges_strings.dart';
import 'package:night_inn/features/challenges/fake_challenges_server.dart';
import 'package:night_inn/features/friends/fake_friends_server.dart';
import 'package:night_inn/features/friends/friends.dart';
import 'package:night_inn/features/home/home.dart';

import '../../data/telemetry/fake_telemetry_service.dart';
import '../../support/app_harness.dart';
import '../friends/support.dart';
import 'support.dart';

final _routes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const SizedBox(),
    routes: [challengesRoute],
  ),
];

void main() {
  late FakeChallengesServer server;
  late FakeFriendsServer friends;
  late DateTime now;
  setUp(() {
    now = friday;
    server = FakeChallengesServer();
    friends = FakeFriendsServer();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<ProviderContainer> open(
    WidgetTester tester,
    String location, {
    bool hasBackend = true,
    FakeTelemetryService<AnalyticsEvent>? analytics,
    Size size = const Size(360, 780),
    double textScale = 1,
  }) async {
    final container = await friendsContainer(
      friends,
      hasBackend: hasBackend,
      email: 'ann@example.com',
      now: () => now,
      routes: _routes,
      analytics: analytics,
      overrides: [challengesWith(server)],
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

  testWidgets('says so when there is no server', (tester) async {
    await open(tester, challengesLocation, hasBackend: false);
    expect(find.text(FriendsStrings.noServer), findsOneWidget);
  });

  testWidgets('starts a group', (tester) async {
    final container = await open(tester, challengesLocation);
    expect(find.text(ChallengesStrings.none), findsOneWidget);
    expect(find.text(ChallengesStrings.privacy), findsOneWidget);
    expect(container.read(groupFreeUserProvider), 'me');
    await tap(tester, ChallengesStrings.start);
    await tap(tester, ChallengesStrings.startConfirm);
    expect(find.text(FriendsStrings.nameEmpty), findsOneWidget);
    await tester.enterText(find.byType(EditableText).last, 'Bats');
    await tap(tester, ChallengesStrings.startConfirm);
    expect(find.text('Bats'), findsOneWidget);
    expect(find.text(ChallengesStrings.members(1)), findsOneWidget);
    // From now on, the nights are told without this screen.
    expect(container.read(groupFreeUserProvider), isEmpty);

    await tap(tester, 'Bats');
    expect(find.text(ChallengesStrings.alone), findsOneWidget);
  });

  testWidgets('says why a group cannot start', (tester) async {
    server.nextResult = GroupResult.tooManyGroups;
    await open(tester, challengesLocation);
    await tap(tester, ChallengesStrings.start);
    await tester.enterText(find.byType(EditableText).last, 'Bats');
    await tap(tester, ChallengesStrings.startConfirm);
    expect(
      find.text(ChallengesStrings.result(GroupResult.tooManyGroups)),
      findsOneWidget,
    );
  });

  testWidgets('joins a group by code', (tester) async {
    await open(tester, challengesLocation);
    Future<void> type(String code) async {
      await tester.enterText(find.byType(EditableText), code);
      await tap(tester, ChallengesStrings.join);
    }

    await type('AAAA-AAAA');
    expect(
      find.text(ChallengesStrings.result(GroupResult.unknownCode)),
      findsOneWidget,
    );
    server.problem = BackendProblem.unreachable;
    await type('gr0v-pnap');
    expect(
      find.text(FriendsStrings.problem(BackendProblem.unreachable)),
      findsOneWidget,
    );
    server.problem = null;
    await type('gr0v-pnap');
    expect(find.text('Sleepy Owls'), findsOneWidget);
    // The challenge started at once.
    expect(
      find.text(ChallengesStrings.goal(ChallengeKind.goodNights, 8)),
      findsOneWidget,
    );
  });

  testWidgets('shows the groups', (tester) async {
    server.groups.addAll([
      owls([
        challenge(nights: {'mina': 3, 'me': 2}),
      ]),
      ChallengeGroup(
        id: 'bats',
        name: 'Bats',
        members: owls().members,
        challenges: [
          challenge(
            kind: ChallengeKind.calmNights,
            target: 10,
            nights: {'mina': 6, 'me': 4},
          ),
        ],
      ),
    ]);
    await open(tester, challengesLocation);
    await expectImage('list');
  });

  testWidgets('shows a group, and who has slept how often', (tester) async {
    server.groups.add(
      owls([
        challenge(nights: {'mina': 3}),
        challenge(week: lastWeek, nights: {'mina': 2}),
      ]),
    );
    await open(tester, groupLocation('owls'));
    expect(find.text(ChallengesStrings.lost), findsOneWidget);
    await expectImage('group');
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await settle(tester);
    expect(
      find.bySemanticsLabel('${ChallengesStrings.codeTitle}: Z 4 B 0 M 0 P H'),
      findsOneWidget,
    );
    await tap(tester, FriendsStrings.newCode);
    await tap(tester, FriendsStrings.newCode);
    expect(find.text('Z4B1-M0PH'), findsOneWidget);
  });

  testWidgets('pays for a win of last week, once', (tester) async {
    server.groups.add(
      owls([
        challenge(),
        challenge(week: lastWeek, nights: {'mina': 5, 'me': 3}),
      ]),
    );
    final analytics = FakeTelemetryService<AnalyticsEvent>();
    final container = await open(
      tester,
      groupLocation('owls'),
      analytics: analytics,
    );
    await expectImage('won');
    await tap(tester, ChallengesStrings.collect(ChallengeBalance.reward));
    expect(await container.coins(), ChallengeBalance.reward);
    expect(find.text(ChallengesStrings.isCollected), findsOneWidget);
    expect(analytics.sent, contains(const AnalyticsEvent.questFinished()));
  });

  testWidgets('says in the list that a reward waits', (tester) async {
    server.groups.add(
      owls([
        challenge(),
        // Mina has left with her nights.
        challenge(week: lastWeek, nights: {'me': 3}, stayedWon: true),
      ]),
    );
    await open(tester, challengesLocation);
    expect(find.text(ChallengesStrings.lastRewardWaits), findsOneWidget);
    await expectImage('reward');
    await tap(tester, 'Sleepy Owls');
    expect(find.text('8 of 8 nights'), findsOneWidget);
    await tap(tester, ChallengesStrings.collect(ChallengeBalance.reward));
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text(ChallengesStrings.start), findsOneWidget);
    expect(find.text(ChallengesStrings.lastRewardWaits), findsNothing);
  });

  testWidgets('does not call a week lost while nights can arrive', (
    tester,
  ) async {
    now = DateTime.utc(2026, 12, 28, 7);
    server.groups.add(
      owls([
        challenge(),
        challenge(week: lastWeek, nights: {'mina': 7}),
      ]),
    );
    await open(tester, groupLocation('owls'));
    expect(find.text(ChallengesStrings.stillOpen), findsOneWidget);
    expect(find.text(ChallengesStrings.lost), findsNothing);
  });

  testWidgets('says when there are no more rewards for a week', (tester) async {
    final won = challenge(nights: {'mina': 5, 'me': 3});
    server.groups.add(owls([won]));
    final container = await open(tester, groupLocation('owls'));
    final sync = container.read(challengeSyncProvider)!;
    for (final id in ['a', 'b', 'c']) {
      final other = ChallengeGroup(
        id: id,
        name: id,
        members: owls().members,
        challenges: [won],
      );
      expect(await sync.collect(other, won, 'me'), isTrue);
    }
    await settle(tester);
    expect(find.text(ChallengesStrings.enoughCollected), findsOneWidget);
    expect(find.textContaining('Collect '), findsNothing);
  });

  testWidgets('gives no reward to someone without a night', (tester) async {
    server.groups.add(
      owls([
        challenge(nights: {'mina': 8}),
        challenge(week: lastWeek, nights: {'mina': 8}),
      ]),
    );
    await open(tester, groupLocation('owls'));
    expect(find.text(ChallengesStrings.noPart), findsOneWidget);
    expect(find.text(ChallengesStrings.missed), findsOneWidget);
    expect(find.textContaining('Collect'), findsNothing);
  });

  testWidgets('leaves after a yes', (tester) async {
    server.groups.add(owls([challenge()]));
    final container = await open(tester, groupLocation('owls'));
    await tap(tester, ChallengesStrings.leave);
    await tap(tester, 'Cancel');
    expect(server.groups, hasLength(1));

    server.problem = BackendProblem.unreachable;
    await tap(tester, ChallengesStrings.leave);
    await tap(tester, ChallengesStrings.leave);
    expect(locationOf(container), groupLocation('owls'));

    server.problem = null;
    await tap(tester, ChallengesStrings.leave);
    await tap(tester, ChallengesStrings.leave);
    expect(server.groups, isEmpty);
    expect(locationOf(container), challengesLocation);
    expect(find.text(ChallengesStrings.none), findsOneWidget);
  });

  testWidgets('blocks a member, who does not have to be a friend', (
    tester,
  ) async {
    friends.friends.add(Friend(id: 'mina', name: 'Mina'));
    server.groups.add(owls([challenge()]));
    final container = await open(tester, groupLocation('owls'));
    await tap(tester, 'Mina');
    // There may be no friendship to end.
    expect(find.text(FriendsStrings.remove), findsNothing);
    await expectImage('member');
    await tap(tester, FriendsStrings.block);
    expect(find.text(FriendsStrings.blockDetail), findsOneWidget);
    await tap(tester, FriendsStrings.block);
    expect(friends.blocked.single.id, 'mina');
    expect(locationOf(container), challengesLocation);
  });

  testWidgets('says when the user is not in a group any more', (tester) async {
    await open(tester, groupLocation('owls'));
    expect(find.text(ChallengesStrings.gone), findsOneWidget);
  });

  for (final location in [challengesLocation, groupLocation('owls')]) {
    testWidgets('$location fits a small phone with large text', (tester) async {
      final long = 'W' * 200;
      server.groups.add(
        ChallengeGroup(
          id: 'owls',
          name: long,
          members: [
            GroupMember(id: 'mina', name: long),
            GroupMember(id: 'me', name: long),
          ],
          challenges: [
            challenge(nights: {'mina': 8, 'me': 1}),
          ],
        ),
      );
      await open(tester, location, size: const Size(320, 568), textScale: 2);
      expect(tester.takeException(), isNull);
      if (location == challengesLocation) return;
      final member = find.widgetWithText(PixelListRow, '${'W' * 24}…');
      for (var i = 0; i < 20 && member.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -200));
        await settle(tester);
      }
      await tap(tester, '${'W' * 24}…');
      await tap(tester, FriendsStrings.block);
      expect(find.text(FriendsStrings.blockDetail), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
