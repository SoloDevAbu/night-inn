import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_media/ni_media.dart';
import 'package:ni_media/ni_media_fake.dart';
import 'package:ni_media/src/messages.g.dart';

/// Runs the same expectations against the fake and against the native client,
/// whose Android side is played by the fake. So the two cannot drift apart, and
/// everything that crosses to Android and back is checked.
void main() {
  group('fake', () => _contract((phone) => phone));
  group('native', () {
    _contract((phone) => NativeRevealExporter(_Host(phone)));

    test('sends when each sound starts', () async {
      final host = _Host(FakeRevealExporter());
      await NativeRevealExporter(host).exportVideo(
        VideoFormat(width: 2, height: 4, framesPerSecond: 30),
        const Stream.empty(),
        audio: const [
          AudioCue(path: '/1.wav', start: Duration(milliseconds: 1500)),
        ],
      );
      expect(host.audio, [CueMessage(path: '/1.wav', startMs: 1500)]);
    });

    test('ends the video when Android breaks down', () async {
      final host = _Host(FakeRevealExporter())..isBroken = true;
      await expectLater(
        NativeRevealExporter(host).exportVideo(
          VideoFormat(width: 2, height: 4, framesPerSecond: 30),
          Stream.value(Uint8List(32)),
        ),
        throwsA(isA<PlatformException>()),
      );
      expect(host.isOpen, isFalse);
    });
  });
}

void _contract(RevealExporter Function(FakeRevealExporter phone) create) {
  late FakeRevealExporter phone;
  late RevealExporter exporter;

  final format = VideoFormat(width: 2, height: 4, framesPerSecond: 30);
  final frame = Uint8List(2 * 4 * 4);

  setUp(() {
    phone = FakeRevealExporter();
    exporter = create(phone);
  });

  Matcher failedWith(ExportProblem problem) => isA<ExportFailed>().having(
    (result) => result.problem,
    'problem',
    problem,
  );

  test('makes a video that can be shared and deleted', () async {
    final result = await exporter.exportVideo(
      format,
      Stream.fromIterable([frame, frame, frame]),
    );
    final file = result as ExportedFile;
    expect(file.mimeType, 'video/mp4');
    expect(phone.frameCount, 3);
    expect(await exporter.share(file), isTrue);
    expect(phone.shared, [file.path]);

    await exporter.deleteExports();
    expect(await exporter.share(file), isFalse);
  });

  test('makes an image', () async {
    final result = await exporter.exportImage(Uint8List(8));
    expect((result as ExportedFile).mimeType, 'image/png');
    phone.problem = ExportProblem.storageFull;
    expect(
      await exporter.exportImage(Uint8List(8)),
      failedWith(ExportProblem.storageFull),
    );
  });

  test('says why a video cannot start', () async {
    phone.problem = ExportProblem.encoderUnavailable;
    expect(
      await exporter.exportVideo(format, Stream.value(frame)),
      failedWith(ExportProblem.encoderUnavailable),
    );
    expect(phone.files, isEmpty);
  });

  test('makes one video at a time, and can be cancelled', () async {
    final frames = StreamController<Uint8List>();
    final first = exporter.exportVideo(format, frames.stream);
    frames.add(frame);
    await pumpEventQueue();

    expect(
      await exporter.exportVideo(format, Stream.value(frame)),
      failedWith(ExportProblem.busy),
    );
    await exporter.cancelVideo();
    frames.add(frame);
    expect(await first, failedWith(ExportProblem.cancelled));
    expect(phone.files, isEmpty);

    expect(
      await exporter.exportVideo(format, Stream.value(frame)),
      isA<ExportedFile>(),
    );
  });

  test('an error in the frames ends the video', () async {
    await expectLater(
      exporter.exportVideo(format, Stream.error(StateError('no frame'))),
      throwsStateError,
    );
    expect(phone.files, isEmpty);
    expect(
      await exporter.exportVideo(format, Stream.value(frame)),
      isA<ExportedFile>(),
    );
  });

  test('cancelling does nothing when no video is made', () async {
    await exporter.cancelVideo();
    expect(
      await exporter.exportVideo(format, Stream.value(frame)),
      isA<ExportedFile>(),
    );
  });

  test('refuses sizes that no encoder takes', () async {
    for (final (width, height, framesPerSecond) in [
      (3, 4, 30),
      (2, 5, 30),
      (0, 4, 30),
      (2, 4, 0),
    ]) {
      await expectLater(
        exporter.exportVideo(
          VideoFormat(
            width: width,
            height: height,
            framesPerSecond: framesPerSecond,
          ),
          Stream.value(frame),
        ),
        throwsArgumentError,
      );
    }
    await expectLater(
      exporter.exportVideo(format, Stream.value(Uint8List(3))),
      throwsArgumentError,
    );
  });
}

/// Plays Android's part of the frame by frame conversation, and leaves the rest
/// to the fake.
class _Host extends MediaHostApi {
  new(this._phone);

  final FakeRevealExporter _phone;
  StreamController<Uint8List>? _frames;
  Future<ExportResult>? _video;

  /// Makes Android throw for every frame.
  bool isBroken = false;
  List<CueMessage> audio = [];

  bool get isOpen => _frames != null;

  @override
  Future<ExportProblem?> beginVideo(
    VideoFormat format,
    List<CueMessage> audio,
  ) async {
    if (isOpen) return ExportProblem.busy;
    if (_phone.problem case final problem?) return problem;
    this.audio = audio;
    _frames = StreamController();
    _video = _phone.exportVideo(format, _frames!.stream);
    return null;
  }

  @override
  Future<ExportProblem?> addFrame(Uint8List rgba) async {
    if (isBroken) throw PlatformException(code: 'broken');
    if (!isOpen) return ExportProblem.cancelled;
    _frames!.add(rgba);
    return null;
  }

  @override
  Future<ExportMessage> finishVideo() async => isOpen
      ? _message(await _close())
      : ExportMessage(problem: ExportProblem.cancelled);

  @override
  Future<void> cancelVideo() async {
    if (!isOpen) return;
    await _phone.cancelVideo();
    await _close();
  }

  @override
  Future<ExportMessage> exportImage(Uint8List png) async =>
      _message(await _phone.exportImage(png));

  @override
  Future<bool> share(String path, String mimeType) =>
      _phone.share(ExportedFile(path: path, mimeType: mimeType));

  @override
  Future<void> deleteExports() => _phone.deleteExports();

  Future<ExportResult> _close() async {
    unawaited(_frames!.close());
    final result = await _video!;
    _frames = null;
    return result;
  }

  ExportMessage _message(ExportResult result) => switch (result) {
    ExportedFile(:final path, :final mimeType) => ExportMessage(
      path: path,
      mimeType: mimeType,
    ),
    ExportFailed(:final problem) => ExportMessage(problem: problem),
  };
}
