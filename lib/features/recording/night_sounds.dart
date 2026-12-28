import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:ni_night/ni_night.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/features/native/native.dart';

/// What was heard in a night, as numbers only. Safe for the morning story.
final class NightSounds extends Value {
  const new({
    required this.snoring,
    required this.talks,
    required this.brokeOff,
  });

  final Duration snoring;

  /// How often the sleeper talked.
  final int talks;

  /// Whether part of the night is missing, so silence proves nothing.
  final bool brokeOff;

  @override
  List<Object?> get props => [snoring, talks, brokeOff];
}

const _littleMissed = Duration(minutes: 30);

/// [closedAt] is null while the inn is open, or if the night was discarded.
bool _stoppedEarly(DateTime endedAt, DateTime? closedAt) =>
    closedAt == null || closedAt.difference(endedAt) > _littleMissed;

/// The sounds of a night by its id, or null if it was not recorded.
/// `NightRecording` refreshes it when recording starts, ends or is deleted.
final FutureProviderFamily<NightSounds?, String> nightSoundsProvider =
    FutureProvider.autoDispose.family<NightSounds?, String>((
      ref,
      nightId,
    ) async {
      final recorder = ref.watch(nightRecorderProvider);
      final report = await recorder.report(nightId);
      if (report == null) return null;
      final sounds = await recorder.sounds(nightId);
      final night = await ref.watch(nightRepositoryProvider).load(nightId);
      return NightSounds(
        snoring: sounds
            .where((sound) => sound.kind == SoundKind.snoring)
            .fold(Duration.zero, (total, sound) => total + sound.duration),
        talks: sounds.where((sound) => sound.kind == SoundKind.speech).length,
        brokeOff:
            report.missed > _littleMissed ||
            switch (report.end) {
              RecordingEnd.interrupted ||
              RecordingEnd.permissionLost ||
              RecordingEnd.storageFull => true,
              // The app stops when the inn closes, but the user can do so
              // earlier.
              RecordingEnd.stopped => _stoppedEarly(
                report.endedAt!,
                night?.night.closedAt,
              ),
              RecordingEnd.finished || null => false,
            },
      );
    });
