import 'dart:async';
import 'dart:io';
import 'dart:ui';

/// Tests draw boxes instead of letters unless the real fonts are loaded.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  for (final (family, file) in const [
    ('Jersey10', 'Jersey10-Regular.ttf'),
    ('VT323', 'VT323-Regular.ttf'),
  ]) {
    await loadFontFromList(
      File('assets/fonts/$file').readAsBytesSync(),
      fontFamily: family,
    );
  }
  await testMain();
}
