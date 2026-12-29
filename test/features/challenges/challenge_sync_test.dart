import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/balance/challenge_balance.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/challenges/challenge_sync.dart';
import 'package:night_inn/features/challenges/challenges_providers.dart';
import 'package:night_inn/features/challenges/challenges_server.dart';
import 'package:night_inn/features/challenges/fake_challenges_server.dart';
import 'package:night_inn/features/friends/fake_friends_server.dart';
import 'package:night_inn/features/friends/friends.dart';

import '../friends/support.dart';
import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeChallengesServer server;
  late ProviderContainer container;
  setUp(() async {
    server = FakeChallengesServer();
    container = await friendsContainer(
      FakeFriendsServer(),
      now: () => friday,
      overrides: [challengesWith(server)],
    );
  });

  Future<List<ChallengeGroup>> load() async {
    final reply = await container.read(challengeSyncProvider)!.load('me');
    return (reply as Done<List<ChallengeGroup>>).value;
  }

  test('starts a missing challenge and adds the nights to it', () async {
    server.groups.add(owls());
    await container.sleep([27, 28, 29]);
    final group = (await load()).single;
    expect(server.starts, 1);
    // The 27th was still last week.
    expect(group.challengeOf(thisWeek)!.nights, {'me': 2});
    expect(server.sent, [('owls', thisWeek, 2)]);

    // Nothing new, so nothing to tell.
    expect(await load(), [group]);
    expect(server.starts, 1);
    expect(server.sent, hasLength(1));
  });

  test('starts nothing for a group without company', () async {
    await server.create('Alone');
    expect((await load()).single.challenges, isEmpty);
    expect(server.starts, 0);
  });

  Future<ProviderContainer> on(DateTime day) => friendsContainer(
    FakeFriendsServer(),
    now: () => day,
    overrides: [challengesWith(server)],
  );

  test('fills in last week until the server closes it', () async {
    server.groups.add(owls([challenge(week: lastWeek), challenge()]));
    // A Wednesday.
    container = await on(DateTime.utc(2026, 12, 30));
    await container.sleep([20, 21, 27]);
    await load();
    expect(server.sent, isEmpty);

    container = await on(DateTime.utc(2026, 12, 29, 23));
    await container.sleep([20, 21, 27]);
    await load();
    expect(server.sent, [('owls', lastWeek, 2)]);
  });

  test('counts by the kind of the challenge', () async {
    server.groups.add(
      owls([
        challenge(kind: ChallengeKind.calmNights),
        challenge(week: lastWeek),
      ]),
    );
    await container.sleep([28]);
    await container.sleep([29], slips: 1);
    await load();
    expect(server.sent, [('owls', thisWeek, 1)]);
  });

  test('a night of scrolling after an unlock is not a calm one', () async {
    server.groups.add(owls([challenge(kind: ChallengeKind.calmNights)]));
    await container.sleep([28], inApps: const Duration(minutes: 5));
    await container.sleep([29], inApps: const Duration(hours: 2));
    await load();
    expect(server.sent, [('owls', thisWeek, 1)]);
  });

  test('adds to what an old phone has told', () async {
    server.groups.add(
      owls([
        challenge(nights: {'me': 3}),
      ]),
    );
    await container.sleep([28]);
    expect((await load()).single.challenges.single.nights, {'me': 4});
    // What this phone has told is not counted twice.
    expect((await load()).single.challenges.single.nights, {'me': 4});
    await container.sleep([29, 30]);
    expect((await load()).single.challenges.single.nights, {'me': 6});
    expect(server.sent, [('owls', thisWeek, 4), ('owls', thisWeek, 6)]);
  });

  test('never tells of more nights than a week has', () async {
    server.groups.add(
      owls([
        challenge(nights: {'me': 6}),
      ]),
    );
    await container.sleep([28, 29, 30]);
    expect((await load()).single.challenges.single.nights, {'me': 7});
  });

  test('loads one after the other, so that no note is lost', () async {
    server.groups.addAll([
      owls([challenge()]),
      ChallengeGroup(
        id: 'bats',
        name: 'Bats',
        members: owls().members,
        challenges: [
          challenge(nights: {'me': 1}),
        ],
      ),
    ]);
    await container.sleep([28, 29]);
    await (load(), load()).wait;
    expect(server.sent, [('owls', thisWeek, 2), ('bats', thisWeek, 3)]);
  });

  test('does not repeat what the server has refused', () async {
    final refusing = _Refusing();
    server = refusing
      ..groups.add(owls([challenge(week: lastWeek), challenge()]));
    container = await friendsContainer(
      FakeFriendsServer(),
      // A Tuesday, so that last week is still open.
      now: () => DateTime.utc(2026, 12, 29, 12),
      overrides: [challengesWith(server)],
    );
    await container.sleep([21]);
    refusing.answer = const Failed(BackendProblem.unreachable);
    expect((await load()).single.challengeOf(lastWeek)!.nights, isEmpty);
    await load();
    expect(refusing.asked, 2);
    refusing.answer = const Failed(BackendProblem.refused, '42501');
    expect((await load()).single.challengeOf(lastWeek)!.nights, isEmpty);
    await load();
    expect(refusing.asked, 3);

    // Whoever leaves and comes back in the same week has a part in it again.
    refusing
      ..groups.clear()
      ..groups.add(owls([challenge()]))
      ..asked = 0;
    await container.sleep([28]);
    await load();
    await load();
    expect(refusing.asked, 2);
  });

  test('pays a reward once, and only for a win', () async {
    final sync = container.read(challengeSyncProvider)!;
    final won = challenge(nights: {'mina': 6, 'me': 2});
    expect(await sync.collect(owls(), challenge(), 'me'), isFalse);
    expect(await container.coins(), 0);
    expect(await sync.collect(owls(), won, 'me'), isTrue);
    expect(await sync.collect(owls(), won, 'me'), isFalse);
    expect(await container.coins(), ChallengeBalance.reward);
    expect(
      await sync.collect(
        owls(),
        challenge(week: lastWeek, nights: {'me': 8}),
        'me',
      ),
      isTrue,
    );
    expect(await container.coins(), 2 * ChallengeBalance.reward);
  });

  test('pays three rewards a week at most', () async {
    final sync = container.read(challengeSyncProvider)!;
    // Two friends who start one new group after another.
    final won = challenge(nights: {'mina': 4, 'me': 4});
    ChallengeGroup group(int number) => ChallengeGroup(
      id: 'group$number',
      name: 'Again',
      members: owls().members,
      challenges: [won],
    );
    for (var i = 0; i < 10; i++) {
      expect(await sync.collect(group(i), won, 'me'), i < 3);
    }
    expect(await container.coins(), 3 * ChallengeBalance.reward);
    expect(await sync.loadReward('group2', thisWeek), RewardState.collected);
    expect(await sync.loadReward('group3', thisWeek), RewardState.tooMany);
    expect(await sync.loadReward('group3', lastWeek), RewardState.waiting);
  });

  test('tells the groups about a new night by itself', () async {
    // The fake account needs a moment to be there.
    server.groups.add(owls([challenge()]));
    final access = container.listen(friendsAccessProvider, (_, _) {});
    container.listen(challengeKeeperProvider, (_, _) {});
    await _until(() => access.read() == FriendsAccess.ready);
    await container.sleep([28]);
    await _until(() => server.sent.isNotEmpty);
    expect(server.sent, [('owls', thisWeek, 1)]);

    // After the last group is gone, it stops asking for this user.
    server.groups.clear();
    container.read(friendsRefreshProvider.notifier).now();
    await _until(() => container.read(groupFreeUserProvider).isNotEmpty);
  });
}

Future<void> _until(bool Function() holds) async {
  for (var i = 0; i < 100 && !holds(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(holds(), isTrue);
}

class _Refusing extends FakeChallengesServer {
  Reply<void> answer = const Failed(BackendProblem.refused, '42501');
  int asked = 0;

  @override
  Future<Reply<void>> sendNights(
    String groupId,
    LocalDate week,
    int nights,
  ) async {
    asked++;
    return answer;
  }
}
