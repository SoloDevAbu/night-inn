import 'dart:io';

import 'page_size.dart';

const _appId = 'com.solodevabu.nightinn';

/// Since 31 August 2026, Google Play refuses new apps and updates below this
/// one. It goes up every year.
/// https://developer.android.com/google/play/requirements/target-sdk
const _lowestTarget = 36;

/// Everything the app may ask for. Libraries bring permissions of their own, so
/// an upgrade could add one that nobody noticed. Before adding one here, check
/// what Google Play wants for it and update docs/RELEASE.md.
const allowedPermissions = {
  'android.permission.ACCESS_NETWORK_STATE',
  'android.permission.FOREGROUND_SERVICE',
  'android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK',
  'android.permission.FOREGROUND_SERVICE_MICROPHONE',
  'android.permission.FOREGROUND_SERVICE_SPECIAL_USE',
  'android.permission.FOREGROUND_SERVICE_SYSTEM_EXEMPTED',
  'android.permission.INTERNET',
  'android.permission.PACKAGE_USAGE_STATS',
  'android.permission.POST_NOTIFICATIONS',
  'android.permission.RECEIVE_BOOT_COMPLETED',
  'android.permission.RECORD_AUDIO',
  'android.permission.SCHEDULE_EXACT_ALARM',
  'android.permission.SYSTEM_ALERT_WINDOW',
  'android.permission.USE_FULL_SCREEN_INTENT',
  'android.permission.VIBRATE',
  'android.permission.WAKE_LOCK',
  'android.permission.health.READ_SLEEP',
  'android.permission.health.WRITE_SLEEP',
  'com.android.vending.BILLING',
  // AndroidX makes this one for the app itself. Nobody is asked for it.
  '$_appId.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION',
};

/// What is wrong with an app that `aapt2 dump badging` describes as [badging].
List<String> badgingProblems(String badging, {required int versionCode}) {
  String? find(String pattern) =>
      RegExp(pattern, multiLine: true).firstMatch(badging)?.group(1);

  final id = find("^package: name='([^']*)'");
  final code = find("^package: .*versionCode='([^']*)'");
  final target = int.tryParse(find(r"^targetSdkVersion:'(\d+)'") ?? '') ?? 0;
  final permissions = {
    for (final match in RegExp(
      r"^uses-permission(?:-sdk-\d+)?: name='([^']*)'",
      multiLine: true,
    ).allMatches(badging))
      match.group(1)!,
  };
  return [
    if (id != _appId) 'The app id is $id, not $_appId.',
    if (code != '$versionCode') 'The version code is $code, not $versionCode.',
    if (target < _lowestTarget)
      'It targets Android API $target. Google Play wants $_lowestTarget.',
    if (badging.contains('application-debuggable')) 'It can be debugged.',
    for (final name in permissions.difference(allowedPermissions))
      'It asks for $name, which is new. See allowedPermissions.',
    for (final name in allowedPermissions.difference(permissions))
      'It no longer asks for $name. Take it out of allowedPermissions.',
  ];
}

/// What Google Play needs to make crash reports readable.
const _bundleParts = {
  'BUNDLE-METADATA/com.android.tools.build.obfuscation/proguard.map',
  'BUNDLE-METADATA/com.android.tools.build.debugsymbols/arm64-v8a/libapp.so.sym',
};

/// Checks a release build against the rules of Google Play that a computer can
/// check. The APK must be made from the bundle.
/// Usage: dart run tool/release/check_app.dart AAB APK VERSION_CODE
void main(List<String> arguments) {
  final [aab, apk, versionCode] = arguments;
  final tools = _buildTools();
  final problems = badgingProblems(
    _run('$tools/aapt2', ['dump', 'badging', apk]),
    versionCode: int.parse(versionCode),
  );

  final inBundle = _run('unzip', ['-Z1', aab]).split('\n').toSet();
  for (final part in _bundleParts.difference(inBundle)) {
    problems.add('The bundle lacks $part.');
  }

  final libraries = [
    for (final name in _run('unzip', ['-Z1', apk]).split('\n'))
      if (RegExp(r'^lib/(arm64-v8a|x86_64)/.*\.so$').hasMatch(name)) name,
  ];
  if (!libraries.contains('lib/arm64-v8a/libapp.so')) {
    problems.add('The APK lacks the app for 64-bit phones.');
  }
  final folder = Directory.systemTemp.createTempSync('check_app');
  try {
    _run('unzip', ['-q', apk, 'lib/*', '-d', folder.path]);
    for (final name in libraries) {
      final problem = pageSizeProblem(
        File('${folder.path}/$name').readAsBytesSync(),
      );
      if (problem != null) problems.add('$name $problem.');
    }
  } finally {
    folder.deleteSync(recursive: true);
  }

  if (problems.isNotEmpty) {
    problems.forEach(stderr.writeln);
    exitCode = 1;
    return;
  }
  stdout.writeln(
    'The build passes, with ${libraries.length} libraries for 64-bit phones.',
  );
}

String _buildTools() {
  final folder = Directory(
    '${Platform.environment['ANDROID_HOME']}/build-tools',
  );
  final versions = [
    for (final entry in folder.listSync())
      if (File('${entry.path}/aapt2').existsSync()) entry.path,
  ]..sort();
  return versions.last;
}

String _run(String command, List<String> arguments) {
  final result = Process.runSync(command, arguments);
  if (result.exitCode != 0) {
    throw ProcessException(
      command,
      arguments,
      '${result.stderr}',
      result.exitCode,
    );
  }
  return '${result.stdout}';
}
