import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/features/morning/story_server.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support.dart';

/// Answers like the server does. supabase/functions/morning_story/handler.ts
/// makes the real answers.
void main() {
  late SupabaseClient client;
  late SupabaseStoryServer stories;
  late (int, String) answer;
  late Duration delay;
  late List<({String path, String? sender, String body})> requests;

  setUp(() async {
    requests = [];
    delay = Duration.zero;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
      ..listen((request) async {
        final body = await utf8.decodeStream(request);
        final isSignUp = request.uri.path == '/auth/v1/signup';
        if (!isSignUp) {
          requests.add((
            path: request.uri.path,
            sender: request.headers.value('authorization'),
            body: body,
          ));
          await Future<void>.delayed(delay);
        }
        final (status, text) = isSignUp ? (200, jsonEncode(_session)) : answer;
        request.response
          ..statusCode = status
          ..headers.contentType = ContentType.json
          ..write(text);
        await request.response.close();
      });
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(
        authFlowType: AuthFlowType.implicit,
        autoRefreshToken: false,
      ),
    );
    stories = SupabaseStoryServer(
      client,
      patience: const Duration(milliseconds: 500),
    );
    addTearDown(() async {
      await client.dispose();
      await server.close(force: true);
    });
  });

  String reply(String story, [String source = 'ai']) =>
      jsonEncode({'story': story, 'source': source});

  final stats = statsOf(NightGrade.good, slips: 2, streak: 4);

  test('sends the stats as the user, and returns the story', () async {
    await client.auth.signInAnonymously();
    answer = (200, reply('The kettle says hello.\n'));
    expect(await stories.write(stats), 'The kettle says hello.');
    final request = requests.single;
    expect(request.path, '/functions/v1/morning_story');
    expect(request.sender, 'Bearer ${_session['access_token']}');
    expect(jsonDecode(request.body), stats.toJson());
  });

  test('asks nothing while signed out', () async {
    answer = (200, reply('Hello.'));
    expect(await stories.write(stats), isNull);
    expect(requests, isEmpty);
  });

  test('returns nothing if there is no story by the AI', () async {
    await client.auth.signInAnonymously();
    for (final other in [
      (200, reply('From the server.', 'prewritten')),
      (200, reply('  ')),
      (200, reply('a' * 601)),
      (200, '{"story": 5, "source": "ai"}'),
      (200, '[]'),
      (200, '<html>Hotel Wi-Fi</html>'),
      (400, '{"error": "invalid_stats"}'),
      (401, '{"error": "unauthorized"}'),
      (503, ''),
    ]) {
      answer = other;
      expect(await stories.write(stats), isNull, reason: '$other');
    }
    expect(requests, hasLength(9));
  });

  test('reports a story, and nothing else', () async {
    answer = (200, 'true');
    expect(await stories.report('Rude.'), isFalse);
    expect(requests, isEmpty);

    await client.auth.signInAnonymously();
    expect(await stories.report('Rude.'), isTrue);
    expect(requests.single.path, '/rest/v1/rpc/report_story');
    expect(jsonDecode(requests.single.body), {'story': 'Rude.'});

    for (final other in [(200, 'false'), (500, '{}')]) {
      answer = other;
      expect(await stories.report('Rude.'), isFalse, reason: '$other');
    }
  });

  test('does not wait for ever', () async {
    await client.auth.signInAnonymously();
    answer = (200, reply('Too late.'));
    delay = const Duration(seconds: 2);
    expect(await stories.write(stats), isNull);
  });
}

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
