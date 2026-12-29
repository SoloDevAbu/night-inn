import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/features/share/reveal.dart';
import 'package:night_inn/features/share/reveal_stage.dart';

import '../../game/inn/support.dart';
import 'support.dart';

const _talk = RevealTalk(
  words: 'Not the blue penguins, Susan. They were here first',
  length: Duration(seconds: 4),
  speaker: 'Elspeth, the First Innkeeper',
);

void main() {
  late RevealArt art;
  setUpAll(() async => art = await loadRevealArt());
  tearDownAll(() {
    art.inn.dispose();
    art.monsters.dispose();
  });

  Future<Image> paint(RevealStage stage) async {
    final recorder = PictureRecorder();
    stage.render(Canvas(recorder));
    final picture = recorder.endRecording();
    final image = await picture.toImage(RevealStage.width, RevealStage.height);
    picture.dispose();
    return image;
  }

  /// Frames side by side, at these seconds.
  Future<Image> strip(RevealStage stage, List<double> seconds) async {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    for (final (index, second) in seconds.indexed) {
      while (stage.frame < (second * RevealStage.framesPerSecond).round()) {
        stage.advance();
      }
      canvas
        ..save()
        ..translate(index * (RevealStage.width + 4.0), 0);
      stage.render(canvas);
      canvas.restore();
    }
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      seconds.length * (RevealStage.width + 4) - 4,
      RevealStage.height,
    );
    picture.dispose();
    return image;
  }

  Future<void> matches(
    WidgetTester tester,
    Future<Image> Function() make,
    String name,
  ) async {
    final image = (await tester.runAsync(make))!;
    addTearDown(image.dispose);
    await expectLater(image, matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('tells the night from dusk to the last guest', (tester) async {
    await matches(tester, () async {
      final stage = await RevealStage.film(
        revealOf(
          attacks: [attackOn(AreaId.kitchen), attackOn(AreaId.tower, 1)],
          talk: _talk,
        ),
        art,
      );
      final image = await strip(stage, [1, 4, 6.5, 9, 11, 16, 20, 23.5]);
      stage.dispose();
      return image;
    }, 'film');
  });

  testWidgets('shows the festival of the night', (tester) async {
    await matches(tester, () async {
      final stage = await RevealStage.film(
        revealOf(eventId: 'long_night_fair'),
        art,
      );
      final image = await strip(stage, [1, 4, 8, 14]);
      stage.dispose();
      return image;
    }, 'film_festival');
  });

  testWidgets('makes one image of it all', (tester) async {
    await matches(tester, () async {
      final stage = await RevealStage.still(revealOf(), art);
      final image = await paint(stage);
      stage.dispose();
      return image;
    }, 'still');
    await matches(tester, () async {
      final stage = await RevealStage.still(
        revealOf(
          inn: innWith({AreaId.lobby: 80}),
          grade: NightGrade.haunted,
          arrivals: const [],
          timeAsleep: null,
          talk: _talk,
        ),
        art,
      );
      final image = await paint(stage);
      stage.dispose();
      return image;
    }, 'still_talk');
  });
}
