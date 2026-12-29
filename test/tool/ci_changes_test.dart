import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The script decides what the required CI check covers, so a mistake in it
/// could let a broken change through.
void main() {
  final script = File('tool/ci_changes.sh').absolute.path;
  late Directory repo;

  String run(String command, List<String> arguments) {
    final result = Process.runSync(
      command,
      arguments,
      workingDirectory: repo.path,
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return result.stdout as String;
  }

  void git(List<String> arguments) => run('git', [
    '-c',
    'user.name=Test',
    '-c',
    'user.email=test@example.com',
    '-c',
    'commit.gpgsign=false',
    ...arguments,
  ]);

  void write(String path) => File('${repo.path}/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync('The contents of a file that is moved unchanged.\n');

  void commit() {
    git(['add', '--all']);
    git(['commit', '--quiet', '--message', 'Change']);
  }

  setUp(() {
    repo = Directory.systemTemp.createTempSync('ci_changes');
    addTearDown(() => repo.deleteSync(recursive: true));
    git(['init', '--quiet']);
    ['lib/a.dart', 'android/app/a.kt', 'docs/a.md'].forEach(write);
    commit();
  });

  String outputs({
    required bool app,
    required bool full,
    bool speech = false,
    bool supabase = false,
  }) => 'app=$app\nfull=$full\nspeech=$speech\nsupabase=$supabase\n';

  String changes([String event = 'pull_request']) {
    commit();
    return run('bash', [script, event]);
  }

  test('docs only', () {
    write('docs/b.md');
    expect(changes(), outputs(app: false, full: false));
  });

  test('the privacy policy, which is part of the app', () {
    write('docs/PRIVACY.md');
    expect(changes(), outputs(app: true, full: false));
  });

  test('Dart only', () {
    write('lib/b.dart');
    expect(changes(), outputs(app: true, full: false));
  });

  for (final path in [
    'lib/data/remote/supabase_backend.dart',
    'lib/features/friends/supabase_friends_server.dart',
    'test/journeys/on_server.dart',
    'test/support/app_harness.dart',
  ]) {
    test('$path has to fit the backend', () {
      write(path);
      expect(changes(), outputs(app: true, full: false, supabase: true));
    });
  }

  test('native code', () {
    write('packages/ni_night/android/b.kt');
    expect(changes(), outputs(app: true, full: true));
  });

  test('an unknown path gets every app check', () {
    write('something/new.txt');
    expect(changes(), outputs(app: true, full: true, speech: true));
  });

  for (final path in [
    'packages/ni_speech/android/b.cpp',
    'assets/models/whisper/model.bin',
    'pubspec.lock',
  ]) {
    test('$path can change what the speech model hears', () {
      write(path);
      expect(changes(), outputs(app: true, full: true, speech: true));
    });
  }

  test('a test of the app on the emulator', () {
    write('integration_test/b_test.dart');
    expect(changes(), outputs(app: true, full: true));
  });

  test('backend only', () {
    write('supabase/migrations/1.sql');
    expect(changes(), outputs(app: false, full: false, supabase: true));
  });

  test('the backend checks themselves', () {
    write('.github/workflows/supabase.yml');
    expect(changes(), outputs(app: false, full: false, supabase: true));
  });

  test('a name that Git would put in quotes', () {
    write('supabase/migrations/1_é "x".sql');
    expect(changes(), outputs(app: false, full: false, supabase: true));
  });

  for (final path in ['.github/workflows/ci.yml', 'tool/ci_changes.sh']) {
    test('$path decides which checks run, so all of them do', () {
      write(path);
      expect(
        changes(),
        outputs(app: true, full: true, speech: true, supabase: true),
      );
    });
  }

  test('backend and Dart', () {
    write('supabase/migrations/1.sql');
    write('lib/b.dart');
    expect(changes(), outputs(app: true, full: false, supabase: true));
  });

  test('code moved into docs', () {
    git(['mv', 'lib/a.dart', 'docs/moved.md']);
    expect(changes(), outputs(app: true, full: false));
  });

  test('native code moved into lib', () {
    git(['mv', 'android/app/a.kt', 'lib/a.kt']);
    expect(changes(), outputs(app: true, full: true, speech: true));
  });

  test('deleted native code', () {
    git(['rm', '--quiet', 'android/app/a.kt']);
    expect(changes(), outputs(app: true, full: true, speech: true));
  });

  // A run on main also covers earlier commits whose own runs were skipped.
  for (final event in ['push', 'workflow_dispatch']) {
    test('$event checks everything, even after a docs change', () {
      write('docs/b.md');
      expect(
        changes(event),
        outputs(app: true, full: true, speech: true, supabase: true),
      );
    });
  }
}
