import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ni_media/ni_media.dart';
import 'package:ni_media/ni_media_fake.dart';
import 'package:night_inn/features/share/reveal.dart';
import 'package:night_inn/features/share/reveal_maker.dart';
import 'package:night_inn/features/share/reveal_stage.dart';

import 'support.dart';

/// Has no encoder for videos wider than [widest].
class _SmallPhone extends FakeRevealExporter {
  new(this.widest);

  final int widest;
  final List<int> widths = [];
  Uint8List? png;

  @override
  Future<ExportResult> exportVideo(
    VideoFormat format,
    Stream<Uint8List> frames, {
    List<AudioCue> audio = const [],
  }) async {
    final width = format.width * format.scale;
    widths.add(width);
    if (width > widest) {
      return const ExportFailed(ExportProblem.encoderUnavailable);
    }
    return await super.exportVideo(format, frames, audio: audio);
  }

  @override
  Future<ExportResult> exportImage(Uint8List png) {
    this.png = png;
    return super.exportImage(png);
  }
}

Stream<Uint8List> _blankFrames(RevealStage stage) async* {
  for (var i = 0; i < stage.frames; i++) {
    yield Uint8List(RevealStage.width * RevealStage.height * 4);
  }
}

void main() {
  late RevealArt art;
  setUpAll(() async => art = await loadRevealArt());
  tearDownAll(() {
    art.inn.dispose();
    art.monsters.dispose();
  });

  const talk = RevealTalk(words: 'More soup', length: Duration(seconds: 4));

  testWidgets('draws every frame at the size of the video', (tester) async {
    await tester.runAsync(() async {
      final stage = await RevealStage.film(revealOf(arrivals: const []), art);
      final frames = await drawFrames(stage).toList();
      expect(frames, hasLength(stage.frames));
      for (final frame in frames) {
        expect(frame, hasLength(RevealStage.width * RevealStage.height * 4));
        // Nothing may shine through, because a video has no such thing.
        expect(frame[3], 255);
      }
      expect(frames.first, isNot(frames[20]));
      stage.dispose();
    });
  });

  testWidgets('starts the clip with its bubble', (tester) async {
    await tester.runAsync(() async {
      final phone = FakeRevealExporter();
      final progress = <double>[];
      final maker = RevealMaker(phone, _blankFrames);
      final result = await maker.video(
        revealOf(talk: talk),
        art,
        clipPath: '/clip.wav',
        onProgress: progress.add,
      );
      expect(result, isA<ExportedFile>());
      expect(progress.last, 1);
      expect(progress, hasLength(phone.frameCount));

      final AudioCue(:path, :start) = phone.audio.single;
      expect(path, '/clip.wav');
      final length = Duration(
        milliseconds: phone.frameCount * 1000 ~/ RevealStage.framesPerSecond,
      );
      expect(start, greaterThan(const Duration(seconds: 5)));
      expect(start + talk.length, lessThan(length));
    });
  });

  testWidgets('plays no sound that the video does not show', (tester) async {
    await tester.runAsync(() async {
      final phone = FakeRevealExporter();
      await RevealMaker(
        phone,
        _blankFrames,
      ).video(revealOf(), art, clipPath: '/clip.wav');
      expect(phone.audio, isEmpty);
    });
  });

  testWidgets('makes a smaller video if the phone needs it', (tester) async {
    await tester.runAsync(() async {
      final phone = _SmallPhone(720);
      final maker = RevealMaker(phone, _blankFrames);
      expect(await maker.video(revealOf(), art), isA<ExportedFile>());
      expect(phone.widths, [1080, 720]);

      final old = _SmallPhone(100);
      final result = await RevealMaker(
        old,
        _blankFrames,
      ).video(revealOf(), art);
      expect(
        result,
        isA<ExportFailed>().having(
          (failed) => failed.problem,
          'problem',
          ExportProblem.encoderUnavailable,
        ),
      );
      expect(old.widths, [1080, 720, 360]);
    });
  });

  testWidgets('hears a cancel while no video is open', (tester) async {
    await tester.runAsync(() async {
      Matcher cancelled() => isA<ExportFailed>().having(
        (failed) => failed.problem,
        'problem',
        ExportProblem.cancelled,
      );

      // While the cards are drawn.
      final phone = _SmallPhone(1080);
      expect(
        await RevealMaker(
          phone,
          _blankFrames,
        ).video(revealOf(), art, isCancelled: () => true),
        cancelled(),
      );
      expect(phone.widths, isEmpty);

      // After the first size did not work.
      final small = _SmallPhone(720);
      expect(
        await RevealMaker(
          small,
          _blankFrames,
        ).video(revealOf(), art, isCancelled: () => small.widths.isNotEmpty),
        cancelled(),
      );
      expect(small.widths, [1080]);
    });
  });

  testWidgets('makes a large image', (tester) async {
    await tester.runAsync(() async {
      final phone = _SmallPhone(0);
      final result = await RevealMaker(
        phone,
        _blankFrames,
      ).image(revealOf(), art);
      expect((result as ExportedFile).mimeType, 'image/png');
      // The size is at a fixed place in a PNG.
      final header = ByteData.sublistView(phone.png!);
      expect((header.getUint32(16), header.getUint32(20)), (1080, 1920));
    });
  });
}
