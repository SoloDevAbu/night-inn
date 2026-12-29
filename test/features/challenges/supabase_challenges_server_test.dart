import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/features/challenges/challenges_server.dart';
import 'package:night_inn/features/challenges/supabase_challenges_server.dart';

import '../friends/rest_server.dart';
import 'support.dart';

/// The answers were copied from a local Supabase.
void main() {
  late RestServer server;
  late SupabaseChallengesServer challenges;
  setUp(() async {
    server = await RestServer.start();
    challenges = SupabaseChallengesServer(
      server.client,
      patience: const Duration(seconds: 2),
    );
  });

  T value<T>(Reply<T> reply) => (reply as Done<T>).value;

  test('asks nothing while signed out', () async {
    final reply = await challenges.loadGroups(thisWeek);
    expect(reply.problem, BackendProblem.signedOut);
    expect(server.requests, isEmpty);
  });

  test('loads groups with members, challenges and progress', () async {
    await server.signIn();
    server.answers['GET /rest/v1/challenge_groups'] = (
      200,
      [
        {
          'id': 'owls',
          'name': 'Owls',
          'challenge_group_members': [
            {
              'seat': 2,
              'user_id': 'me',
              'profiles': {'display_name': 'Ann'},
            },
            {
              'seat': 1,
              'user_id': 'mina',
              'profiles': {'display_name': 'W' * 200},
            },
          ],
          'challenges': [
            {
              'kind': 'good_nights',
              'week': '2026-12-28',
              'target': 8,
              'is_won': true,
              'challenge_progress': [
                {'nights': 3, 'user_id': 'mina'},
              ],
            },
            {
              'kind': 'loud_nights',
              'week': '2026-12-21',
              'target': 8,
              'is_won': false,
              'challenge_progress': <Object?>[],
            },
          ],
        },
      ],
    );
    final group = value(await challenges.loadGroups(lastWeek)).single;
    expect(group.members.map((member) => member.id), ['mina', 'me']);
    // A name must not push anything off the screen.
    expect(group.members.first.name, '${'W' * 24}…');
    expect(group.challenges, [
      challenge(nights: {'mina': 3}, stayedWon: true),
    ]);
    final query = server.requests.single.query;
    expect(query['challenges.week'], 'gte.2026-12-21');
    // Nobody may see at what time somebody joined.
    expect('$query', isNot(contains('_at')));
  });

  test('starts challenges and sends nights', () async {
    await server.signIn();
    server.answers
      ..['POST /rest/v1/rpc/start_challenges'] = (204, null)
      ..['POST /rest/v1/challenge_progress'] = (201, null);
    expect((await challenges.startChallenges(thisWeek)).problem, isNull);
    expect((await challenges.sendNights('owls', thisWeek, 3)).problem, isNull);
    expect(server.requests.map((request) => request.body), [
      {'this_week': '2026-12-28'},
      {'group_id': 'owls', 'week': '2026-12-28', 'user_id': 'me', 'nights': 3},
    ]);
  });

  test('knows every result', () async {
    await server.signIn();
    for (final (name, result) in [
      ('created', GroupResult.created),
      ('joined', GroupResult.joined),
      ('already_in', GroupResult.alreadyIn),
      ('unknown_code', GroupResult.unknownCode),
      ('blocked', GroupResult.blocked),
      ('full', GroupResult.full),
      ('too_many_groups', GroupResult.tooManyGroups),
      ('too_many_tries', GroupResult.tooManyTries),
    ]) {
      server.answers['POST /rest/v1/rpc/join_challenge_group'] = (200, name);
      expect(value(await challenges.join('TY7X3Y42')), result);
    }
    server.answers['POST /rest/v1/rpc/create_challenge_group'] = (200, 'new');
    expect((await challenges.create('Owls')).problem, BackendProblem.refused);
  });

  test('leaves alone, and loads the code', () async {
    await server.signIn();
    server.answers
      ..['DELETE /rest/v1/challenge_group_members'] = (204, null)
      ..['POST /rest/v1/rpc/challenge_group_code'] = (
        200,
        [
          {
            'code': 'TY7X3Y42',
            'expires_at': '2027-01-05T06:56:49.709516+00:00',
          },
        ],
      );
    expect((await challenges.leave('owls')).problem, isNull);
    expect(server.requests.single.query, {
      'group_id': 'eq.owls',
      'user_id': 'eq.me',
    });
    expect(value(await challenges.loadCode('owls')).code, 'TY7X3Y42');
    expect(server.requests.last.body, {'of_group': 'owls', 'renew': false});
  });
}
