import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ni_media/ni_media_fake.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/recording/recording_repository.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/share/share.dart';

import '../../domain/support.dart';
import '../arrivals/support.dart';

void main() {
  test('deletes exports at the start, and with any recording', () async {
    final folder = Directory.systemTemp.createTempSync('exports');
    addTearDown(() => folder.deleteSync(recursive: true));
    final night = finishedNight();
    final container = await arrivalsContainer(
      now: morningOf,
      nights: [night],
      overrides: [
        recordingRepositoryProvider.overrideWith(
          (ref) => RecordingRepository(ref.watch(databaseProvider), folder),
        ),
      ],
    );
    final phone = container.read(revealExporterProvider) as FakeRevealExporter;
    final clips = container.read(recordingRepositoryProvider);
    Future<SoundClip> say(String id) async {
      final clip = SoundClip(
        id: id,
        nightId: night.id,
        kind: SoundKind.sleepTalk,
        startedAt: night.plan.bedtime,
        length: const Duration(seconds: 1),
        fileName: '$id.wav',
      );
      clips.fileOf(clip).writeAsBytesSync([0]);
      await clips.add(clip);
      return clip;
    }

    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 20));

    phone.files.add('left behind');
    container.listen(exportKeeperProvider, (_, _) {});
    await settle();
    expect(phone.files, isEmpty);

    final clip = await say('one');
    await settle();
    phone.files.add('new');
    await say('two');
    await settle();
    expect(phone.files, ['new']);

    await clips.delete(clip);
    await settle();
    expect(phone.files, isEmpty);

    phone.files.add('newer');
    await clips.deleteAll();
    await settle();
    expect(phone.files, isEmpty);
  });
}
