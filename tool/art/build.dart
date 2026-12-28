import 'dart:io';

import 'src/sheets.dart';

/// Draws every sheet and writes it to assets/sprites/. Run from the project
/// folder: `dart run tool/art/build.dart`.
void main() {
  for (final sheet in buildSheets()) {
    File('assets/sprites/${sheet.name}.json').writeAsStringSync(sheet.json);
    File('assets/sprites/${sheet.name}.png').writeAsBytesSync(sheet.png);
    stdout.writeln(
      '${sheet.name}: ${sheet.spriteNames.length} sprites, '
      '${sheet.art.width}x${sheet.art.height}',
    );
  }
}
