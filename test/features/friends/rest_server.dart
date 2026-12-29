import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef RestRequest = ({String name, Map<String, String> query, Object? body});

/// Answers like Supabase does. The user is called `me`.
final class RestServer {
  new _(this._server) {
    client = SupabaseClient(
      'http://127.0.0.1:${_server.port}',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(
        authFlowType: AuthFlowType.implicit,
        autoRefreshToken: false,
      ),
    );
    _server.listen(_answer);
    addTearDown(() async {
      await client.dispose();
      await _server.close(force: true);
    });
  }

  static Future<RestServer> start() async =>
      RestServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _server;
  late final SupabaseClient client;

  /// Status and body by method and path, such as `GET /rest/v1/friend_list`.
  final Map<String, (int, Object?)> answers = {
    'POST /auth/v1/signup': (200, _session),
  };
  final List<RestRequest> requests = [];

  Future<void> _answer(HttpRequest request) async {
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
  }

  Future<void> signIn() async {
    await client.auth.signInAnonymously();
    requests.clear();
  }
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
