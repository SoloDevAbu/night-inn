import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/data/remote/supabase_backend.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Answers like the server does. The answers were copied from a local Supabase.
void main() {
  late HttpServer server;
  late SupabaseClient client;
  late SupabaseBackend backend;

  /// What the server answers, by method and path. Several answers are given one
  /// after the other, and the last one stays.
  late Map<String, List<(int, Object?)>> answers;
  late List<String> requests;
  late List<Object?> bodies;
  late List<String?> tokens;

  setUp(() async {
    answers = {};
    requests = [];
    bodies = [];
    tokens = [];
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
      ..listen((request) async {
        final body = await utf8.decodeStream(request);
        final name = '${request.method} ${request.uri.path}';
        requests.add(name);
        bodies.add(body.isEmpty ? null : jsonDecode(body));
        tokens.add(request.headers.value('authorization'));

        final waiting = answers[name] ?? [(404, <String, Object?>{})];
        final (status, answer) = waiting.length > 1
            ? waiting.removeAt(0)
            : waiting.single;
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
    backend = SupabaseBackend(client, patience: const Duration(seconds: 2));
    addTearDown(() async {
      await client.dispose();
      await server.close(force: true);
    });
  });

  const signUp = 'POST /auth/v1/signup';
  const user = 'PUT /auth/v1/user';
  const otp = 'POST /auth/v1/otp';
  const verify = 'POST /auth/v1/verify';
  const refresh = 'POST /auth/v1/token';
  const logOut = 'POST /auth/v1/logout';
  const delete = 'POST /rest/v1/rpc/delete_account';
  const saves = 'POST /rest/v1/saves';
  const email = 'ann@example.com';

  Future<void> beGuest() async {
    answers[signUp] = [(200, _session('guest'))];
    expect((await backend.signInAsGuest()).problem, isNull);
  }

  Future<CodeRequest> request() async =>
      ((await backend.requestCode(email)) as Done<CodeRequest>).value;

  test('a guest who adds a new email stays the same user', () async {
    final seen = <Account?>[];
    final sub = backend.accounts.listen(seen.add);
    addTearDown(sub.cancel);
    await beGuest();
    expect(backend.account, const Account(id: 'guest'));

    answers[user] = [(200, _user('guest'))];
    final code = await request();
    expect(code.purpose, CodePurpose.keepGuest);

    answers[verify] = [(200, _session('guest', email: email))];
    expect((await backend.confirmCode(code, '123456')).problem, isNull);
    expect(bodies.last, containsPair('type', 'email_change'));
    expect(requests, isNot(contains(delete)));
    await pumpEventQueue();
    expect(seen, const [
      null,
      Account(id: 'guest'),
      Account(id: 'guest', email: email),
    ]);
  });

  test('an email that has an account signs in and drops the guest', () async {
    await beGuest();
    answers
      ..[user] = [(422, _error('email_exists'))]
      ..[otp] = [(200, <String, Object?>{})]
      ..[verify] = [(200, _session('ann', email: email))]
      ..[delete] = [(204, null)];
    final code = await request();
    expect(code.purpose, CodePurpose.signIn);
    await backend.confirmCode(code, '123456');

    expect(backend.account, const Account(id: 'ann', email: email));
    // With the guest's pass, or it would delete the account just opened.
    expect(requests.last, delete);
    expect(tokens.last, 'Bearer ${_token('guest')}');
  });

  test('without a guest, the email signs in or makes an account', () async {
    answers[otp] = [(200, <String, Object?>{})];
    expect((await request()).purpose, CodePurpose.signIn);
    expect(bodies.last, containsPair('create_user', true));
  });

  test('says what went wrong with a code', () async {
    Future<BackendProblem?> tryCode(int status, String code) async {
      answers[otp] = [(status, _error(code))];
      return (await backend.requestCode(email)).problem;
    }

    expect(
      await tryCode(429, 'over_email_send_rate_limit'),
      BackendProblem.tooMany,
    );
    expect(await tryCode(400, 'validation_failed'), BackendProblem.badEmail);
    expect(await tryCode(500, 'unexpected'), BackendProblem.unreachable);
    expect(await tryCode(422, 'signup_disabled'), BackendProblem.refused);

    answers[verify] = [(403, _error('otp_expired'))];
    const code = CodeRequest(CodePurpose.signIn, email);
    expect(
      (await backend.confirmCode(code, '000000')).problem,
      BackendProblem.wrongCode,
    );
  });

  test('tells a refusal from trouble on the server', () async {
    await beGuest();
    Future<BackendProblem?> put(int status, String code) async {
      answers[saves] = [(status, _error(code))];
      return (await backend.putSave('guest', SaveTopic.wallet, {})).problem;
    }

    expect(await put(400, '23514'), BackendProblem.refused);
    expect(await put(409, '40P01'), BackendProblem.unreachable);
    expect(await put(500, '57014'), BackendProblem.unreachable);
    answers[saves] = [(502, null)];
    expect(
      (await backend.putSave('guest', SaveTopic.wallet, {})).problem,
      BackendProblem.unreachable,
    );
  });

  test('notices that the account was deleted on another phone', () async {
    await beGuest();
    answers
      ..[saves] = [(409, _error('23503'))]
      ..[refresh] = [(400, _error('refresh_token_not_found'))];
    final reply = await backend.putSave('guest', SaveTopic.wallet, {});
    expect(reply.problem, BackendProblem.signedOut);
    expect(backend.account, isNull);
  });

  test('notices that another phone took over', () async {
    await beGuest();
    answers
      ..[saves] = [(403, _error('42501'))]
      ..[refresh] = [(200, _session('guest'))];
    Future<Reply<void>> put() =>
        backend.putSave('guest', SaveTopic.wallet, const {});
    // Refused although the session is fine, so it is about the row.
    expect((await put()).problem, BackendProblem.refused);
    expect(backend.account, isNotNull);

    answers[refresh] = [(400, _error('refresh_token_not_found'))];
    expect((await put()).problem, BackendProblem.signedOut);
    expect(backend.account, isNull);
  });

  test('a phone that was replaced cannot sign out the others', () async {
    await beGuest();
    answers[refresh] = [(400, _error('refresh_token_not_found'))];
    expect(
      (await backend.signOutOtherPhones()).problem,
      BackendProblem.signedOut,
    );
    expect(requests, isNot(contains(logOut)));
  });

  test('signs out the other phones', () async {
    await beGuest();
    answers
      ..[refresh] = [(200, _session('guest'))]
      ..[logOut] = [(204, null)];
    expect((await backend.signOutOtherPhones()).problem, isNull);
    expect(requests.last, logOut);
    expect(backend.account, isNotNull);
  });

  test('reads the backup, without topics it does not know', () async {
    await beGuest();
    answers['GET /rest/v1/saves'] = [
      (
        200,
        [
          {
            'topic': 'wallet',
            'payload': {'coins': 3},
          },
          {'topic': 'quests', 'payload': <String, Object?>{}},
        ],
      ),
    ];
    final reply = await backend.loadSaves();
    expect((reply as Done<Map<SaveTopic, Map<String, Object?>>>).value, {
      SaveTopic.wallet: {'coins': 3},
    });
  });

  test('deletes again after a deadlock, then signs out', () async {
    await beGuest();
    answers
      ..[delete] = [(409, _error('40P01')), (204, null)]
      ..[logOut] = [(403, _error('user_not_found'))];
    expect((await backend.deleteAccount()).problem, isNull);
    expect(requests.where((name) => name == delete), hasLength(2));
    expect(backend.account, isNull);
  });

  test('stays signed in if the account could not be deleted', () async {
    await beGuest();
    answers[delete] = [(409, _error('40P01'))];
    expect((await backend.deleteAccount()).problem, BackendProblem.unreachable);
    expect(requests.where((name) => name == delete), hasLength(3));
    expect(backend.account, isNotNull);
  });

  test('works without a connection', () async {
    await beGuest();
    await server.close(force: true);
    expect(
      (await backend.requestCode(email)).problem,
      BackendProblem.unreachable,
    );
    expect(
      (await backend.putInn('guest', {})).problem,
      BackendProblem.unreachable,
    );
    await backend.signOut();
    expect(backend.account, isNull);
  });
}

Map<String, Object?> _error(String code) => {'code': code, 'message': 'No'};

Map<String, Object?> _user(String id, {String? email}) => {
  'id': id,
  'aud': 'authenticated',
  'role': 'authenticated',
  'email': email ?? '',
  'app_metadata': <String, Object?>{},
  'user_metadata': <String, Object?>{},
  'created_at': '2026-06-01T08:00:00Z',
  'is_anonymous': email == null,
};

/// Not signed, because only the server checks that.
String _token(String id) {
  String part(Object? json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  return [
    part({'alg': 'HS256', 'typ': 'JWT'}),
    part({'sub': id, 'exp': 4102444800}),
    part('signature'),
  ].join('.');
}

Map<String, Object?> _session(String id, {String? email}) => {
  'access_token': _token(id),
  'token_type': 'bearer',
  'expires_in': 3600,
  'refresh_token': 'refresh-$id',
  'user': _user(id, email: email),
};
