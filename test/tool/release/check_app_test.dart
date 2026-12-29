import 'package:flutter_test/flutter_test.dart';

import '../../../tool/release/check_app.dart';

final String _good = [
  "package: name='com.solodevabu.nightinn' versionCode='7' versionName='1.0.0'",
  "targetSdkVersion:'36'",
  for (final name in allowedPermissions) "uses-permission: name='$name'",
].join('\n');

void main() {
  test('a good build passes', () {
    expect(badgingProblems(_good, versionCode: 7), isEmpty);
  });

  final broken = {
    'another app id': (_good.replaceFirst('nightinn', 'other'), 'app id'),
    'another version code': (
      _good.replaceFirst("versionCode='7'", "versionCode='6'"),
      'version code is 6',
    ),
    'an old target': (_good.replaceFirst("'36'", "'35'"), 'API 35'),
    'no target': (_good.replaceFirst('targetSdk', ''), 'API 0'),
    'a debug build': ('$_good\napplication-debuggable', 'debugged'),
    'a new permission': (
      "$_good\nuses-permission: name='com.google.android.gms.permission.AD_ID'",
      'AD_ID, which is new',
    ),
    'a new permission for newer phones': (
      "$_good\nuses-permission-sdk-23: name='android.permission.CAMERA'",
      'CAMERA, which is new',
    ),
    'a permission that is gone': (
      _good.replaceFirst(
        "uses-permission: name='android.permission.VIBRATE'",
        '',
      ),
      'no longer asks for android.permission.VIBRATE',
    ),
  };
  for (final MapEntry(key: name, value: (badging, problem)) in broken.entries) {
    test('refuses $name', () {
      final problems = badgingProblems(badging, versionCode: 7);
      expect(problems, hasLength(1));
      expect(problems.single, contains(problem));
    });
  }
}
