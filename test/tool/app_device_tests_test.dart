import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Answers like a phone. The app writes $LOG when it runs the test $BROKEN, and
/// passes every other test.
const _fakeAdb = r'''
#!/usr/bin/env bash
case "$*" in
  "uninstall "* | "install -t "* | "logcat -b all -c") ;;
  "shell am start "*) ;;
  "shell setprop debug.night_inn.test "*) echo "$4" > "$STATE" ;;
  "logcat -d -v brief -s flutter:I")
    if [[ "$(cat "$STATE")" == "$BROKEN" ]]; then
      echo -e "$LOG"
    else
      echo "I/flutter ( 100): 00:01 +1: All tests passed!"
    fi ;;
  "logcat -b crash -d")
    if [[ "$(cat "$STATE")" == "$BROKEN" ]]; then echo "$CRASH"; fi ;;
  *) echo "Unexpected: adb $*" >&2; exit 1 ;;
esac
''';

const _broken = 'data/database_test.dart';

/// CI relies on this script to notice a failing test on the emulator.
void main() {
  late Directory folder;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('app_device_tests');
    addTearDown(() => folder.deleteSync(recursive: true));
    final adb = File('${folder.path}/adb')
      ..writeAsStringSync(_fakeAdb.trimLeft());
    Process.runSync('chmod', ['+x', adb.path]);
  });

  ProcessResult run({String broken = '', String log = '', String crash = ''}) =>
      Process.runSync(
        'tool/app_device_tests.sh',
        ['run'],
        environment: {
          'PATH': '${folder.path}:${Platform.environment['PATH']}',
          'STATE': '${folder.path}/state',
          'BROKEN': broken,
          'LOG': log,
          'CRASH': crash,
          'TEST_SECONDS': '0',
        },
      );

  test('runs every test file', () {
    final result = run();
    expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
    final files = Directory('integration_test')
        .listSync(recursive: true)
        .map((file) => file.path)
        .where((path) => path.endsWith('_test.dart'));
    expect(files, isNotEmpty);
    for (final file in files) {
      final name = file.replaceFirst('integration_test/', '');
      expect(result.stdout, contains('Passed: $name\n'));
    }
  });

  const line = 'I/flutter ( 100): 00:01';
  final failures = {
    'a test fails': (log: '$line +1 -1: Some tests failed.', crash: ''),
    'nothing ran': (log: '$line +0 ~1: All tests skipped.', crash: ''),
    'an error comes after its test': (
      log: '$line +1: a test [E]\n$line +2: All tests passed!',
      crash: '',
    ),
    'there is no result': (log: '$line +0: a test', crash: ''),
    'the app crashes': (log: '', crash: 'Process: com.solodevabu.nightinn'),
  };
  for (final MapEntry(key: reason, value: (:log, :crash)) in failures.entries) {
    test('fails when $reason', () {
      final result = run(broken: _broken, log: log, crash: crash);
      expect(result.exitCode, 1);
      expect(result.stdout, contains('FAILED: $_broken\n'));
      expect(result.stdout, contains(' 1 failed. $_broken\n'));
    });
  }
}
