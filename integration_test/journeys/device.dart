import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Plays the person who holds the phone, through adb outside of it: gives
/// permissions, goes to another app, and taps where Flutter cannot.
///
/// The app asks with a line in the log and tool/app_device_tests.sh answers
/// with a system property, so these tests only run with that script.
abstract final class Device {
  static const app = 'com.solodevabu.nightinn';

  static var _requests = 0;

  /// Runs [command] in the phone's shell.
  static Future<void> shell(String command) => _ask('shell', command);

  /// Taps the button that says [text], in whichever app is in front. Waits for
  /// it for a while.
  static Future<void> tap(String text) => _ask('tap', text);

  static Future<void> allow(List<String> permissions) async {
    for (final permission in permissions) {
      await shell('pm grant $app $permission');
    }
  }

  /// Allows what the user switches on in the phone's settings.
  static Future<void> allowInSettings(List<String> operations) async {
    for (final operation in operations) {
      await shell('appops set $app $operation allow');
    }
  }

  /// Starts [app] as a tap on its icon does.
  static Future<void> open(String app) =>
      shell('monkey -p $app -c android.intent.category.LAUNCHER 1');

  /// Fails unless the user sees [screen] soon, such as an app's id or a part
  /// of the name of an Android activity.
  static Future<void> expectInFront(String screen) => shell(
    'for i in 1 2 3 4 5 6 7 8 9 10; do '
    'dumpsys activity activities | grep "ResumedActivity.*$screen" && exit 0; '
    'sleep 1; done; exit 1',
  );

  /// Fails unless the button that says [text] goes away soon, in every app and
  /// window. A screen that cannot be read does not count as gone.
  static Future<void> expectGone(String text) {
    const file = '/data/local/tmp/screen.xml';
    return shell(
      'for i in 1 2 3 4 5 6 7 8 9 10; do '
      'rm -f $file; uiautomator dump $file > /dev/null; '
      "[ -s $file ] && ! grep -qF 'text=\"$text\"' $file && exit 0; "
      'sleep 1; done; exit 1',
    );
  }

  static Future<void> _ask(String verb, String what) async {
    final number = ++_requests;
    // The script reads the log.
    // ignore: avoid_print
    print('DEVICE $number $verb $what');
    for (var i = 0; i < 300; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      final answer = await Process.run('getprop', ['debug.night_inn.answer']);
      switch ((answer.stdout as String).trim()) {
        case final text when text == '$number-ok':
          return;
        case final text when text == '$number-failed':
          fail('The phone could not do this: $verb $what');
      }
    }
    fail('Nobody answered. Run this with tool/app_device_tests.sh');
  }
}
