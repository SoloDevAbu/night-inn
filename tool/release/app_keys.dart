import 'dart:convert';
import 'dart:io';

/// The public keys that the release app is built with. Anyone can read them in
/// the app, so a secret key must never be among them.
final Map<String, (bool Function(String), String)> _rules = {
  'SUPABASE_URL': (_isHttps, 'an address that starts with https://'),
  'SUPABASE_PUBLISHABLE_KEY': (
    _isPublishable,
    'a key that starts with sb_publishable_, or the older anon key',
  ),
  'REVENUECAT_ANDROID_KEY': (
    (value) => value.startsWith('goog_'),
    'the public key of the Play Store app, which starts with goog_',
  ),
  'POSTHOG_KEY': (
    (value) => value.startsWith('phc_'),
    'the project token, which starts with phc_',
  ),
  'POSTHOG_HOST': (_isHttps, 'an address that starts with https://'),
  'SENTRY_DSN': (
    (value) =>
        _isHttps(value) &&
        Uri.parse(value).userInfo.isNotEmpty &&
        !Uri.parse(value).userInfo.contains(':'),
    'a DSN such as https://key@host/number',
  ),
};

bool _isHttps(String value) {
  final uri = Uri.tryParse(value);
  return uri != null && uri.isScheme('https') && uri.host.isNotEmpty;
}

bool _isPublishable(String value) {
  if (value.startsWith('sb_publishable_')) return true;
  // The older keys are JWTs. The secret one looks the same from the outside.
  final parts = value.split('.');
  if (parts.length != 3) return false;
  try {
    final claims = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    return claims is Map && claims['role'] == 'anon';
  } on FormatException {
    return false;
  }
}

/// The keys in [environment] that have a value, and what is wrong with them.
/// The messages never repeat a value, because it could be a secret.
({Map<String, String> keys, List<String> problems}) readAppKeys(
  Map<String, String> environment,
) {
  final keys = <String, String>{};
  final problems = <String>[];
  for (final MapEntry(key: name, value: (isValid, expected))
      in _rules.entries) {
    final value = environment[name]?.trim() ?? '';
    // An empty value would replace the default in the app.
    if (value.isEmpty) continue;
    keys[name] = value;
    if (!isValid(value)) problems.add('$name must be $expected.');
  }
  if (keys.containsKey('SUPABASE_URL') !=
      keys.containsKey('SUPABASE_PUBLISHABLE_KEY')) {
    problems.add('SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY go together.');
  }
  return (keys: keys, problems: problems);
}

/// Writes the keys from the environment to a file for --dart-define-from-file.
/// Usage: dart run tool/release/app_keys.dart FILE
void main(List<String> arguments) {
  final (:keys, :problems) = readAppKeys(Platform.environment);
  if (problems.isNotEmpty) {
    problems.forEach(stderr.writeln);
    stderr.writeln(
      'If one of these was a secret key, replace it where you got it from.',
    );
    exitCode = 1;
    return;
  }
  File(arguments.single).writeAsStringSync(jsonEncode(keys));
  final missing = _rules.keys.where((name) => !keys.containsKey(name));
  stdout.writeln(
    missing.isEmpty
        ? 'All app keys are set.'
        : 'Built without ${missing.join(', ')}.',
  );
}
