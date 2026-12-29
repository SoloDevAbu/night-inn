import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Answers like a phone on which the app starts well. A test makes one answer
/// wrong with the variables, and the state file remembers that a call was made.
const _fakeAdb = r'''
#!/usr/bin/env bash
case "$*" in
  "install -r app.apk") ;;
  "logcat -b all -c")
    echo x >> "$STATE.clears"
    (($(wc -l < "$STATE.clears") > FAILED_CLEARS)) ;;
  "shell am start -n com.solodevabu.nightinn/.MainActivity") ;;
  "logcat -b crash -d") echo "$CRASH" ;;
  "logcat -d -s ActivityTaskManager:I") echo "$DRAWN" ;;
  "logcat -d -s flutter:I") echo "$FLUTTER" ;;
  "shell pidof com.solodevabu.nightinn")
    if [[ -e "$STATE" ]]; then echo "$LATER_PID"; else echo 100; fi
    touch "$STATE" ;;
  "shell dumpsys activity activities") echo "$SCREEN" ;;
  "shell dumpsys activity exit-info com.solodevabu.nightinn") echo "$EXITS" ;;
  "logcat -b all -d") echo "$EXITS" ;;
  "logcat -d -t 300" | "logcat -d -s ActivityTaskManager:I flutter:V") ;;
  *) echo "Unexpected: adb $*" >&2; exit 1 ;;
esac
''';

const _healthy = {
  'CRASH': '',
  'FAILED_CLEARS': '0',
  'DRAWN':
      'I ActivityTaskManager: Fully drawn '
      'com.solodevabu.nightinn/.MainActivity: +1s200ms',
  'FLUTTER': 'I flutter : Hello',
  'LATER_PID': '100',
  'EXITS': '',
  'SCREEN':
      '  topResumedActivity=ActivityRecord{1 u0 '
      'com.solodevabu.nightinn/.MainActivity t9}',
};

/// CI relies on this script to notice a release app that doesn't start.
void main() {
  late Directory folder;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('release_start');
    addTearDown(() => folder.deleteSync(recursive: true));
    final adb = File('${folder.path}/adb')
      ..writeAsStringSync(_fakeAdb.trimLeft());
    Process.runSync('chmod', ['+x', adb.path]);
  });

  ProcessResult start([Map<String, String> changes = const {}]) =>
      Process.runSync(
        'tool/release_start_test.sh',
        ['app.apk'],
        environment: {
          ..._healthy,
          ...changes,
          'PATH': '${folder.path}:${Platform.environment['PATH']}',
          'STATE': '${folder.path}/state',
          'DRAW_SECONDS': '1',
          'STAY_SECONDS': '0',
        },
      );

  test('an app that starts and stays open passes', () {
    final result = start();
    expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
  });

  test('clearing the log may fail at first', () {
    final result = start({'FAILED_CLEARS': '1'});
    expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
  });

  final broken = {
    'the log could not be cleared': {'FAILED_CLEARS': '99'},
    'the app crashed': {'CRASH': 'Process: com.solodevabu.nightinn, PID: 100'},
    'nothing was drawn': {'DRAWN': ''},
    'the app stopped or restarted': {'LATER_PID': ''},
    'the app is no longer on the screen': {
      'SCREEN': '  topResumedActivity=ActivityRecord{2 u0 launcher/.Home t1}',
    },
    'the app has an error': {'FLUTTER': 'I flutter : #0      main (a.dart:1)'},
  };
  for (final MapEntry(key: reason, value: changes) in broken.entries) {
    test('fails when $reason', () {
      final result = start(changes);
      expect(result.exitCode, 1);
      expect(result.stdout, contains('FAILED: $reason'));
    });
  }

  test('fails when Flutter hides the first frame of an error', () {
    final result = start({
      'FLUTTER': 'I flutter : #1      NightKeeper.end (a)',
    });
    expect(result.exitCode, 1);
    expect(result.stdout, contains('FAILED: the app has an error'));
  });

  test('fails when the app comes back after stopping', () {
    final result = start({'LATER_PID': '200'});
    expect(result.exitCode, 1);
    expect(result.stdout, contains('FAILED: the app stopped or restarted'));
  });

  test('says why Android ended the app', () {
    final result = start({'LATER_PID': '200', 'EXITS': 'reason=LOW_MEMORY'});
    expect(result.stdout, contains('pid at first: 100, now: 200'));
    expect(result.stdout, contains('reason=LOW_MEMORY'));
  });

  test('fails when the APK cannot be installed', () {
    File('${folder.path}/adb').writeAsStringSync('#!/usr/bin/env bash\nexit 1');
    expect(start().exitCode, isNot(0));
  });
}
