import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Enforces the layering in docs/CODING_RULES.md, so parallel branches cannot
/// quietly grow dependencies on each other.
void main() {
  test('layers only import what they are allowed to', () {
    final violations = <String>[
      for (final file
          in Directory('lib')
              .listSync(recursive: true)
              .whereType<File>()
              .where((file) => file.path.endsWith('.dart')))
        ...findViolations(
          file.path.replaceAll(r'\', '/'),
          file.readAsStringSync(),
        ),
    ];

    expect(violations, isEmpty);
  });

  group('findViolations', () {
    List<String> check(String path, String import) =>
        findViolations(path, "import '$import';\n");

    test('keeps domain pure Dart', () {
      const path = 'lib/domain/night.dart';
      expect(check(path, 'package:flutter/widgets.dart'), hasLength(1));
      expect(check(path, 'package:night_inn/data/db.dart'), hasLength(1));
      expect(check(path, 'dart:ui'), hasLength(1));
      expect(check(path, 'package:night_inn/domain/guest.dart'), isEmpty);
      expect(check(path, 'package:meta/meta.dart'), isEmpty);
      expect(check(path, 'dart:math'), isEmpty);
      for (final banned in [
        'dart:io',
        'package:flame/game.dart',
        'package:drift/drift.dart',
        'package:supabase_flutter/supabase_flutter.dart',
        'package:ni_blocking/ni_blocking.dart',
      ]) {
        expect(check(path, banned), hasLength(1), reason: banned);
      }
    });

    test('keeps design free of app code', () {
      const path = 'lib/design/button.dart';
      expect(check(path, 'package:night_inn/domain/guest.dart'), hasLength(1));
      expect(check(path, 'package:night_inn/design/panel.dart'), isEmpty);
    });

    test('lets features use only the public file of another feature', () {
      const path = 'lib/features/sleep/sleep_screen.dart';
      const other = 'package:night_inn/features/alarm';
      expect(check(path, '$other/alarm_screen.dart'), hasLength(1));
      expect(check(path, '$other/alarm.dart'), isEmpty);
      expect(
        check(path, 'package:night_inn/features/sleep/timer.dart'),
        isEmpty,
      );
    });

    test('keeps lower layers out of features and app', () {
      const feature = 'package:night_inn/features/sleep/sleep.dart';
      expect(check('lib/data/db.dart', feature), hasLength(1));
      expect(check('lib/game/inn.dart', feature), hasLength(1));
      expect(
        check('lib/features/a/a.dart', 'package:night_inn/app/x.dart'),
        hasLength(1),
      );
    });

    test('lets only features and app use native plugins', () {
      const plugin = 'package:ni_blocking/ni_blocking.dart';
      expect(check('lib/design/button.dart', plugin), hasLength(1));
      expect(check('lib/game/inn.dart', plugin), hasLength(1));
      expect(check('lib/data/db.dart', plugin), hasLength(1));
      expect(check('lib/features/blocking/blocking.dart', plugin), isEmpty);
    });

    test('checks every branch of a conditional import', () {
      const source = '''
import 'package:night_inn/domain/a.dart'
    if (dart.library.io) 'package:night_inn/data/b.dart'
    if (dart.library.js_interop == 'true') 'package:night_inn/data/c.dart';
''';
      expect(findViolations('lib/domain/x.dart', source), hasLength(2));
    });

    test('catches exports and relative imports', () {
      expect(
        findViolations(
          'lib/domain/a.dart',
          "export 'package:night_inn/data/b.dart';\n",
        ),
        hasLength(1),
      );
      expect(check('lib/domain/a.dart', '../data/b.dart'), hasLength(1));
    });
  });
}

/// Which lib/ folders each layer may import, besides itself.
const _allowedLayers = <String, Set<String>>{
  'domain': {},
  'design': {},
  'data': {'domain'},
  'game': {'domain', 'design'},
  'features': {'domain', 'design', 'data', 'game'},
};

/// The only libraries outside lib/domain/ that domain may use. An allowlist, so
/// a new dependency is refused until someone decides that it is pure Dart.
const _domainLibraries = {
  'dart:async',
  'dart:collection',
  'dart:convert',
  'dart:math',
  'dart:typed_data',
  'package:collection/collection.dart',
  'package:meta/meta.dart',
};

final _directive = RegExp(r'^\s*(?:import|export)\s[^;]*;', multiLine: true);

/// Quoted strings, except the value that a conditional import compares with.
final _uri = RegExp(r'''(?<!==\s*)(['"])([^'"]+)\1''');

List<String> findViolations(String path, String source) {
  final segments = path.split('/');
  final layer = segments[1];
  final allowed = _allowedLayers[layer];
  if (allowed == null) return const [];

  final violations = <String>[];
  final uris = [
    for (final directive in _directive.allMatches(source))
      for (final match in _uri.allMatches(directive.group(0)!)) match.group(2)!,
  ];
  for (final uri in uris) {
    if (!uri.contains(':')) {
      violations.add('$path: use a package: import instead of $uri');
      continue;
    }
    if (!uri.startsWith('package:night_inn/')) {
      if (layer == 'domain' && !_domainLibraries.contains(uri)) {
        violations.add('$path: domain must be pure Dart, found $uri');
      } else if (layer != 'features' && uri.startsWith('package:ni_')) {
        violations.add('$path: only features and app may use $uri');
      }
      continue;
    }

    final target = uri.substring('package:night_inn/'.length).split('/');
    if (target.first != layer) {
      if (!allowed.contains(target.first)) {
        violations.add('$path: $layer may not import $uri');
      }
    } else if (layer == 'features' && target[1] != segments[2]) {
      final isPublicFile =
          target.length == 3 && target[2] == '${target[1]}.dart';
      if (!isPublicFile) {
        violations.add('$path: use the public file of ${target[1]}, not $uri');
      }
    }
  }
  return violations;
}
