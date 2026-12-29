import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/challenges/challenges_server.dart';
import 'package:night_inn/features/friends/friends.dart';

/// Groups in memory, for tests and for `--dart-define=FAKE_BACKEND=true`.
/// Typing in [goodCode] joins a group with Mina in it.
class FakeChallengesServer implements ChallengesServer {
  new({String Function()? me}) : _me = me ?? (() => 'me');

  static const goodCode = 'GR0VPNAP';

  final String Function() _me;
  String get me => _me();

  /// Makes every request fail.
  BackendProblem? problem;

  /// What the next groups are refused with.
  GroupResult? nextResult;

  /// The kind of every challenge that starts.
  ChallengeKind kind = ChallengeKind.goodNights;
  final groups = <ChallengeGroup>[];

  /// What the app has told, in order.
  final sent = <(String groupId, LocalDate week, int nights)>[];
  int starts = 0;
  var _codes = 0;

  Future<Reply<T>> _answer<T>(T Function() work) async => switch (problem) {
    final problem? => Failed(problem),
    null => Done(work()),
  };

  void _change(ChallengeGroup Function(ChallengeGroup group) change) {
    for (final (index, group) in groups.indexed) {
      groups[index] = change(group);
    }
  }

  @override
  Future<Reply<List<ChallengeGroup>>> loadGroups(LocalDate firstWeek) =>
      _answer(
        () => [
          for (final group in groups)
            group.withChallenges(
              group.challenges.where(
                (challenge) => challenge.week >= firstWeek,
              ),
            ),
        ],
      );

  @override
  Future<Reply<void>> startChallenges(LocalDate week) => _answer(() {
    starts++;
    _change(
      (group) => group.hasCompany && group.challengeOf(week) == null
          ? group.withChallenges([
              ...group.challenges,
              Challenge(
                week: week,
                kind: kind,
                target: group.members.length * 4,
                nights: const {},
              ),
            ])
          : group,
    );
  });

  @override
  Future<Reply<void>> sendNights(String groupId, LocalDate week, int nights) =>
      _answer(() {
        sent.add((groupId, week, nights));
        _change(
          (group) => group.id != groupId
              ? group
              : group.withChallenges([
                  for (final challenge in group.challenges)
                    if (challenge.week == week)
                      challenge.withNights(me, nights)
                    else
                      challenge,
                ]),
        );
      });

  @override
  Future<Reply<GroupResult>> create(String name) => _answer(() {
    if (nextResult case final result?) return result;
    groups.add(
      ChallengeGroup(
        id: 'group${groups.length + 1}',
        name: name,
        members: [GroupMember(id: me, name: 'Innkeeper')],
        challenges: const [],
      ),
    );
    return GroupResult.created;
  });

  @override
  Future<Reply<GroupResult>> join(String code) => _answer(() {
    if (nextResult case final result?) return result;
    if (code.toUpperCase() != goodCode) return GroupResult.unknownCode;
    const id = 'owls';
    if (groups.any((group) => group.id == id)) return GroupResult.alreadyIn;
    groups.add(
      ChallengeGroup(
        id: id,
        name: 'Sleepy Owls',
        members: [
          GroupMember(id: 'mina', name: 'Mina'),
          GroupMember(id: me, name: 'Innkeeper'),
        ],
        challenges: const [],
      ),
    );
    return GroupResult.joined;
  });

  @override
  Future<Reply<void>> leave(String groupId) =>
      _answer(() => groups.removeWhere((group) => group.id == groupId));

  @override
  Future<Reply<FriendCode>> loadCode(String groupId, {bool renew = false}) =>
      _answer(() {
        if (renew) _codes++;
        return FriendCode(
          code: 'Z4B${_codes}M0PH',
          expiresAt: DateTime.utc(2027, 1, 4, 12),
        );
      });
}
