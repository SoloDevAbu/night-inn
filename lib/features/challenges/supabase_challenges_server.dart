import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/challenges/challenges_server.dart';
import 'package:night_inn/features/friends/friends.dart';

/// The real server. supabase/README.md describes the tables and functions.
final class SupabaseChallengesServer extends SupabaseReader
    implements ChallengesServer {
  new(super.client, {super.patience});

  @override
  Future<Reply<List<ChallengeGroup>>> loadGroups(LocalDate firstWeek) => load(
    (_) => client
        .from('challenge_groups')
        .select(
          'id, name, '
          'challenge_group_members(user_id, seat, profiles(display_name)), '
          'challenges(week, kind, target, is_won, '
          'challenge_progress(user_id, nights))',
        )
        .gte('challenges.week', '$firstWeek')
        .order('name', ascending: true)
        .order('id', ascending: true),
    (rows) => [for (final row in rows) _group(row)],
  );

  static ChallengeGroup _group(Map<String, Object?> row) {
    final members = _rows(row['challenge_group_members'])
      ..sort((a, b) => (a['seat']! as int).compareTo(b['seat']! as int));
    return ChallengeGroup(
      id: row['id']! as String,
      name: row['name']! as String,
      members: [
        for (final member in members)
          if (member['profiles'] case {'display_name': final String name})
            GroupMember(id: member['user_id']! as String, name: name),
      ],
      challenges: [
        for (final challenge in _rows(row['challenges']))
          if (ChallengeKind.of(challenge['kind']! as String) case final kind?)
            Challenge(
              week: LocalDate.parse(challenge['week']! as String),
              kind: kind,
              target: challenge['target']! as int,
              stayedWon: challenge['is_won']! as bool,
              nights: {
                for (final progress in _rows(challenge['challenge_progress']))
                  progress['user_id']! as String: progress['nights']! as int,
              },
            ),
      ],
    );
  }

  static List<Map<String, Object?>> _rows(Object? list) =>
      (list! as List<Object?>).cast<Map<String, Object?>>().toList();

  @override
  Future<Reply<void>> startChallenges(LocalDate week) => ask(
    (_) => client.rpc<void>('start_challenges', params: {'this_week': '$week'}),
  );

  @override
  Future<Reply<void>> sendNights(String groupId, LocalDate week, int nights) =>
      ask(
        (me) => client.from('challenge_progress').upsert({
          'group_id': groupId,
          'week': '$week',
          'user_id': me,
          'nights': nights,
        }),
      );

  @override
  Future<Reply<GroupResult>> create(String name) => load(
    (_) => client.rpc<String>(
      'create_challenge_group',
      params: {'name': cleanName(name)},
    ),
    _result,
  );

  @override
  Future<Reply<GroupResult>> join(String code) => load(
    (_) => client.rpc<String>('join_challenge_group', params: {'code': code}),
    _result,
  );

  static GroupResult _result(String result) => switch (result) {
    'created' => GroupResult.created,
    'joined' => GroupResult.joined,
    'already_in' => GroupResult.alreadyIn,
    'unknown_code' => GroupResult.unknownCode,
    'blocked' => GroupResult.blocked,
    'full' => GroupResult.full,
    'too_many_groups' => GroupResult.tooManyGroups,
    'too_many_tries' => GroupResult.tooManyTries,
    _ => throw const FormatException('Not a result'),
  };

  @override
  Future<Reply<void>> leave(String groupId) => ask(
    (me) => client
        .from('challenge_group_members')
        .delete()
        .eq('group_id', groupId)
        .eq('user_id', me),
  );

  @override
  Future<Reply<FriendCode>> loadCode(String groupId, {bool renew = false}) =>
      load(
        (_) => client.rpc<List<Object?>>(
          'challenge_group_code',
          params: {'of_group': groupId, 'renew': renew},
        ),
        FriendCode.parse,
      );
}
