import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/balance/challenge_balance.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/domain/time/local_date.dart';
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

  test('fills in last week when the phone was offline', () async {
    server.groups.add(owls([challenge(week: lastWeek), challenge()]));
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

  test('never takes away what an old phone has told', () async {
    server.groups.add(
      owls([
        challenge(nights: {'me': 3}),
      ]),
    );
    await container.sleep([28]);
    expect((await load()).single.challenges.single.nights, {'me': 3});
    expect(server.sent, isEmpty);
  });

  test('shows only what the server has taken', () async {
    server = _Refusing()..groups.add(owls([challenge()]));
    container = await friendsContainer(
      FakeFriendsServer(),
      now: () => friday,
      overrides: [challengesWith(server)],
    );
    await container.sleep([28]);
    expect((await load()).single.challenges.single.nights, isEmpty);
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

  test('tells the groups about a new night by itself', () async {
    // The fake account needs a moment to be there.
    server.groups.add(owls([challenge()]));
    await container.read(hasGroupsProvider.notifier).set(true);
    final access = container.listen(friendsAccessProvider, (_, _) {});
    container.listen(challengeKeeperProvider, (_, _) {});
    await _until(() => access.read() == FriendsAccess.ready);
    await container.sleep([28]);
    await _until(() => server.sent.isNotEmpty);
    expect(server.sent, [('owls', thisWeek, 1)]);

    // After the last group is gone, it stops asking.
    server.groups.clear();
    container.read(friendsRefreshProvider.notifier).now();
    await _until(() => !container.read(hasGroupsProvider));
  });
}

Future<void> _until(bool Function() holds) async {
  for (var i = 0; i < 100 && !holds(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(holds(), isTrue);
}

class _Refusing extends FakeChallengesServer {
  @override
  Future<Reply<void>> sendNights(
    String groupId,
    LocalDate week,
    int nights,
  ) async => const Failed(BackendProblem.refused, '42501');
}
