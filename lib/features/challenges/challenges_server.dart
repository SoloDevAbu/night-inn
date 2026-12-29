import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/friends/friends.dart';

final class GroupMember extends Value {
  new({required this.id, required String name}) : name = shortName(name);

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

/// A group of people who take on a challenge every week.
final class ChallengeGroup extends Value {
  new({
    required this.id,
    required String name,
    required Iterable<GroupMember> members,
    required Iterable<Challenge> challenges,
  }) : name = shortName(name),
       members = List.unmodifiable(members),
       challenges = List.unmodifiable(challenges);

  final String id;
  final String name;

  /// In the order of their seats.
  final List<GroupMember> members;
  final List<Challenge> challenges;

  /// Alone it is no challenge, see `start_challenges()` on the server.
  bool get hasCompany => members.length >= 2;

  Challenge? challengeOf(LocalDate week) =>
      challenges.where((challenge) => challenge.week == week).firstOrNull;

  ChallengeGroup withChallenges(Iterable<Challenge> challenges) =>
      ChallengeGroup(
        id: id,
        name: name,
        members: members,
        challenges: challenges,
      );

  @override
  List<Object?> get props => [id, name, members, challenges];
}

/// What came of starting or joining a group. The names are those of the
/// server, in camel case.
enum GroupResult {
  created,
  joined,
  alreadyIn,
  unknownCode,

  /// Someone whom the user has blocked is in the group.
  blocked,
  full,
  tooManyGroups,
  tooManyTries,
}

/// Everything about group challenges that needs the server.
abstract interface class ChallengesServer {
  /// The user's groups, with their challenges from [firstWeek] on.
  Future<Reply<List<ChallengeGroup>>> loadGroups(LocalDate firstWeek);

  /// Gives groups that lack one a challenge for this week.
  Future<Reply<void>> startChallenges(LocalDate week);

  /// Tells a group how many nights of the user count.
  Future<Reply<void>> sendNights(String groupId, LocalDate week, int nights);

  Future<Reply<GroupResult>> create(String name);
  Future<Reply<GroupResult>> join(String code);
  Future<Reply<void>> leave(String groupId);

  /// Whoever has the code can join. With [renew], the old one stops working.
  Future<Reply<FriendCode>> loadCode(String groupId, {bool renew = false});
}
