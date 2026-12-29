import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ni_media/ni_media.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/features/share/reveal.dart';
import 'package:night_inn/features/share/reveal_maker.dart';
import 'package:night_inn/features/share/reveal_stage.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// Draws a morning with the phone's own graphics and turns it into real files.
/// What is in such a file is checked in packages/ni_media/android/src/androidTest.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final exporter = NativeRevealExporter();
  final maker = RevealMaker(exporter, drawFrames);
  late RevealArt art;
  late File clip;

  final reveal = Reveal(
    inn: Inn(
      id: 'inn',
      name: 'Night Inn',
      seed: 7,
      areas: [Area(AreaId.lobby), Area(AreaId.bedrooms, damage: 40)],
    ),
    grade: NightGrade.good,
    arrivals: const [
      RevealGuest(id: 'agnes_moss', name: 'A guest', isNew: true),
    ],
    attacks: const [
      MonsterAttack(
        nightId: 'night',
        index: 0,
        monster: MonsterKind.scrollGoblin,
        area: AreaId.bedrooms,
        damage: 40,
      ),
    ],
    timeAsleep: const Duration(hours: 7),
    talk: const RevealTalk(words: 'More soup', length: Duration(seconds: 1)),
  );

  setUpAll(() async {
    art = (
      inn: await InnSprites.load(),
      monsters: await PixelSpriteSheet.load('assets/sprites/monsters.json'),
    );
    final folder = await Directory.systemTemp.createTemp('share_test');
    clip = File('${folder.path}/clip.wav')..writeAsBytesSync(_beep());
  });
  tearDownAll(() async {
    art.inn.dispose();
    art.monsters.dispose();
    await clip.parent.delete(recursive: true);
    await exporter.deleteExports();
  });

  testWidgets('makes a video with what the user said', (_) async {
    final watch = Stopwatch()..start();
    final progress = <double>[];
    final result = await maker.video(
      reveal,
      art,
      clipPath: clip.path,
      onProgress: progress.add,
    );
    // For the log, to see how long people would wait.
    // ignore: avoid_print
    print('${progress.length} frames took ${watch.elapsedMilliseconds} ms');
    expect(result, isA<ExportedFile>());
    expect(progress.last, 1);
    final file = File((result as ExportedFile).path);
    expect(file.lengthSync(), greaterThan(50000));
    expect(String.fromCharCodes(file.readAsBytesSync(), 4, 8), 'ftyp');

    await exporter.deleteExports();
    expect(file.existsSync(), isFalse);
  });

  testWidgets('makes an image', (_) async {
    final result = await maker.image(reveal, art);
    final file = File((result as ExportedFile).path);
    final header = ByteData.sublistView(file.readAsBytesSync());
    expect((header.getUint32(16), header.getUint32(20)), (1080, 1920));
  });
}

/// A second of a tone, in the format of the recordings.
Uint8List _beep() {
  const rate = 16000;
  final file = ByteData(44 + 2 * rate);
  void text(int at, String text) {
    for (final (index, unit) in text.codeUnits.indexed) {
      file.setUint8(at + index, unit);
    }
  }

  text(0, 'RIFF');
  file.setUint32(4, 36 + 2 * rate, Endian.little);
  text(8, 'WAVEfmt ');
  file
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, 2 * rate, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  text(36, 'data');
  file.setUint32(40, 2 * rate, Endian.little);
  for (var i = 0; i < rate; i++) {
    final value = 9000 * math.sin(2 * math.pi * 440 * i / rate);
    file.setInt16(44 + 2 * i, value.round(), Endian.little);
  }
  return file.buffer.asUint8List();
}
