import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/features/friends/friends_server.dart';
import 'package:night_inn/features/friends/supabase_friends_server.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef _Request = ({String name, Map<String, String> query, Object? body});

/// Answers like the server does. The answers were copied from a local Supabase.
void main() {
  late HttpServer server;
  late SupabaseClient client;
  late SupabaseFriendsServer friends;
  late Map<String, (int, Object?)> answers;
  late List<_Request> requests;

  setUp(() async {
    answers = {'POST /auth/v1/signup': (200, _session)};
    requests = [];
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
      ..listen((request) async {
        final body = await utf8.decodeStream(request);
        final name = '${request.method} ${request.uri.path}';
        requests.add((
          name: name,
          query: request.uri.queryParameters,
          body: body.isEmpty ? null : jsonDecode(body),
        ));
        final (status, answer) = answers[name] ?? (404, <String, Object?>{});
        final response = request.response..statusCode = status;
        response.headers
          ..contentType = ContentType.json
          ..set('x-supabase-api-version', '2024-01-01');
        if (answer != null) response.write(jsonEncode(answer));
        await response.close();
      });
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(
        authFlowType: AuthFlowType.implicit,
        autoRefreshToken: false,
      ),
    );
    friends = SupabaseFriendsServer(
      client,
      patience: const Duration(seconds: 2),
    );
    addTearDown(() async {
      await client.dispose();
      await server.close(force: true);
    });
  });

  Future<void> signIn() async {
    await client.auth.signInAnonymously();
    requests.clear();
  }

  T value<T>(Reply<T> reply) => (reply as Done<T>).value;

  test('asks nothing while signed out', () async {
    expect((await friends.loadFriends()).problem, BackendProblem.signedOut);
    expect(requests, isEmpty);
  });

  test('loads the code, and asks for a new one', () async {
    await signIn();
    answers['POST /rest/v1/rpc/friend_code'] = (
      200,
      [
        {'code': 'TY7X3Y42', 'expires_at': '2027-01-05T06:56:49.709516+00:00'},
      ],
    );
    final code = value(await friends.loadCode());
    expect(code.code, 'TY7X3Y42');
    expect(code.expiresAt, DateTime.utc(2027, 1, 5, 6, 56, 49, 709, 516));
    await friends.loadCode(renew: true);
    expect(requests.map((request) => request.body), [
      {'renew': false},
      {'renew': true},
    ]);
  });

  test('knows every result of adding a friend', () async {
    await signIn();
    for (final (name, result) in [
      ('added', AddResult.added),
      ('already_friends', AddResult.alreadyFriends),
      ('own_code', AddResult.ownCode),
      ('unknown_code', AddResult.unknownCode),
      ('blocked', AddResult.blocked),
      ('full', AddResult.full),
      ('friend_full', AddResult.friendFull),
      ('too_many_tries', AddResult.tooManyTries),
    ]) {
      answers['POST /rest/v1/rpc/add_friend'] = (200, name);
      expect(value(await friends.addFriend('TY7X3Y42')), result);
    }
    answers['POST /rest/v1/rpc/add_friend'] = (200, 'something_new');
    expect(
      (await friends.addFriend('TY7X3Y42')).problem,
      BackendProblem.refused,
    );
  });

  test('lists friends', () async {
    await signIn();
    answers['GET /rest/v1/friend_list'] = (
      200,
      [
        {
          'id': 'mina',
          'display_name': 'Mina',
          'inn_name': 'The Yawn',
          'sent_kinds': ['guest', 'telegram'],
        },
        {
          'id': 'omar',
          'display_name': 'Omar',
          'inn_name': null,
          'sent_kinds': <Object?>[],
        },
      ],
    );
    expect(value(await friends.loadFriends()), [
      Friend(
        id: 'mina',
        name: 'Mina',
        innName: 'The Yawn',
        sent: const [GiftKind.guest],
      ),
      Friend(id: 'omar', name: 'Omar'),
    ]);
  });

  test('visits an inn', () async {
    await signIn();
    answers['GET /rest/v1/inns'] = (200, <Object?>[]);
    expect(value(await friends.loadInn('mina')), isNull);

    answers['GET /rest/v1/inns'] = (
      200,
      [
        {
          'name': 'The Yawn',
          'areas': [
            {'id': 'lobby', 'level': 1, 'damage': 20},
          ],
          'decorations': <Object?>[],
          'guests': ['bat'],
        },
      ],
    );
    expect(value(await friends.loadInn('mina'))!.inn.name, 'The Yawn');
    expect(requests.last.query['owner_id'], 'eq.mina');
    // Asking for more than this is refused, see the migration.
    expect(requests.last.query['select'], 'name,areas,decorations,guests');

    answers['GET /rest/v1/inns'] = (
      200,
      [
        {
          'name': 'Odd',
          'areas': <Object?>[],
          'decorations': <Object?>[],
          'guests': <Object?>[],
        },
      ],
    );
    expect((await friends.loadInn('mina')).problem, BackendProblem.refused);
  });

  test('sends a gift', () async {
    await signIn();
    Future<Reply<void>> send() => friends.send(
      id: 'g1',
      friendId: 'mina',
      kind: GiftKind.guest,
      contentId: 'bat',
    );
    answers['POST /rest/v1/gifts'] = (201, null);
    expect((await send()).problem, isNull);
    expect(requests.single.body, {
      'id': 'g1',
      'sender_id': 'me',
      'recipient_id': 'mina',
      'kind': 'guest',
      'content_id': 'bat',
    });

    answers['POST /rest/v1/gifts'] = (409, _error('23505'));
    final again = await send();
    expect(again.problem, BackendProblem.refused);
    expect((again as Failed<void>).code, FriendsServer.alreadySent);
  });

  test(
    'loads what waits, without the kinds that only the future knows',
    () async {
      await signIn();
      answers['GET /rest/v1/gifts'] = (
        200,
        [
          for (final kind in ['guest', 'telegram'])
            {
              'id': kind,
              'sender_id': 'mina',
              'kind': kind,
              'content_id': 'bat',
            },
        ],
      );
      expect(value(await friends.loadGifts()), const [
        Gift(
          id: 'guest',
          senderId: 'mina',
          kind: GiftKind.guest,
          contentId: 'bat',
        ),
      ]);
      final query = requests.single.query;
      expect(query['recipient_id'], 'eq.me');
      expect(query['opened_at'], 'is.null');
      // Nobody may see at what time it was sent.
      expect('$query', isNot(contains('sent_at')));
    },
  );

  test('blocks, and reports only with a reason', () async {
    await signIn();
    answers['POST /rest/v1/rpc/block_person'] = (204, null);
    await friends.block('mina');
    await friends.block('mina', reason: ReportReason.name);
    expect(requests.map((request) => request.body), [
      {'person': 'mina', 'report_reason': null},
      {'person': 'mina', 'report_reason': 'name'},
    ]);
  });

  test('notices that another phone took over', () async {
    await signIn();
    answers
      ..['POST /rest/v1/rpc/friend_code'] = (403, _error('42501'))
      ..['POST /auth/v1/token'] = (400, _error('session_not_found'));
    expect((await friends.loadCode()).problem, BackendProblem.signedOut);
    expect(client.auth.currentSession, isNull);
  });
}

Map<String, Object?> _error(String code) => {'code': code, 'message': 'No'};

String _part(Object? json) =>
    base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');

final Map<String, Object?> _session = {
  // Not signed, because only the server checks that.
  'access_token': [
    _part({'alg': 'HS256', 'typ': 'JWT'}),
    _part({'sub': 'me', 'exp': 4102444800}),
    _part('signature'),
  ].join('.'),
  'token_type': 'bearer',
  'expires_in': 3600,
  'refresh_token': 'refresh',
  'user': {
    'id': 'me',
    'aud': 'authenticated',
    'role': 'authenticated',
    'email': '',
    'app_metadata': <String, Object?>{},
    'user_metadata': <String, Object?>{},
    'created_at': '2026-06-01T08:00:00Z',
    'is_anonymous': true,
  },
};
