import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../../tool/release/app_keys.dart';

String _jwt(String role) => [
  'header',
  base64Url.encode(utf8.encode(jsonEncode({'role': role}))).replaceAll('=', ''),
  'signature',
].join('.');

/// These keys end up in the app, where anyone can read them.
void main() {
  test('nothing set is fine, and empty values are left out', () {
    final result = readAppKeys({'POSTHOG_HOST': '', 'SENTRY_DSN': ' '});
    expect(result.problems, isEmpty);
    expect(result.keys, isEmpty);
  });

  test('takes the public keys and nothing else', () {
    final keys = {
      'SUPABASE_URL': 'https://abc.supabase.co',
      'SUPABASE_PUBLISHABLE_KEY': 'sb_publishable_abc',
      'REVENUECAT_ANDROID_KEY': 'goog_abc',
      'POSTHOG_KEY': 'phc_abc',
      'POSTHOG_HOST': 'https://eu.i.posthog.com',
      'SENTRY_DSN': 'https://abc@o1.ingest.de.sentry.io/2',
    };
    final result = readAppKeys({...keys, 'PATH': '/bin'});
    expect(result.problems, isEmpty);
    expect(result.keys, keys);
  });

  test('takes the older anon key of Supabase', () {
    final result = readAppKeys({
      'SUPABASE_URL': 'https://abc.supabase.co',
      'SUPABASE_PUBLISHABLE_KEY': _jwt('anon'),
    });
    expect(result.problems, isEmpty);
  });

  final wrong = {
    'SUPABASE_PUBLISHABLE_KEY': [
      'sb_secret_abc',
      _jwt('service_role'),
      'a.b.c',
    ],
    'SUPABASE_URL': ['http://abc.supabase.co', 'abc.supabase.co'],
    'REVENUECAT_ANDROID_KEY': ['sk_abc', 'test_abc', 'appl_abc'],
    'POSTHOG_KEY': ['phx_abc'],
    'SENTRY_DSN': [
      'https://o1.ingest.sentry.io/2',
      'https://abc:secret@o1.ingest.sentry.io/2',
    ],
  };
  for (final MapEntry(key: name, :value) in wrong.entries) {
    test('refuses a wrong $name without repeating it', () {
      for (final key in value) {
        final problems = readAppKeys({name: key}).problems.join('\n');
        expect(problems, contains('$name must be'), reason: key);
        expect(problems, isNot(contains(key)));
      }
    });
  }

  test('refuses half of the Supabase keys', () {
    expect(
      readAppKeys({'SUPABASE_URL': 'https://abc.supabase.co'}).problems,
      hasLength(1),
    );
  });
}
