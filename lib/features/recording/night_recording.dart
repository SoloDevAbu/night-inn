import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_night/ni_night.dart' as native;
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/recording/recording_repository.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/recording/night_sounds.dart';
import 'package:night_inn/features/recording/recording_strings.dart';

/// Whether the user turned recording on. Off until they do.
final NotifierProvider<SettingNotifier<bool>, bool> recordingEnabledProvider =
    settingProvider('recording.enabled', false);

/// Nights whose clips may not all be in the database yet.
final NotifierProvider<SettingNotifier<List<String>>, List<String>>
_pendingNightsProvider = settingProvider(_pendingNightsKey, const []);
const _pendingNightsKey = 'recording.pending_nights';

/// Has the next start bring the clips of [nightIds] into the database again,
/// because it was replaced or because nobody knows which ones were pending.
Future<void> findClipsAgain(
  SettingsStore store,
  Iterable<String> nightIds,
) async {
  final pending = switch (store.read(_pendingNightsKey)) {
    final List<Object?> nights => nights.cast<String>(),
    _ => const <String>[],
  };
  await store.write(_pendingNightsKey, [
    ...{...pending, ...nightIds},
  ]);
}

/// The night that the user stopped recording for, and when its inn was opened
/// last. Kept apart from the recorder's report, which can be deleted.
final NotifierProvider<SettingNotifier<List<String>>, List<String>>
_stoppedNightProvider = settingProvider('recording.stopped_night', const []);

/// The night that the app itself stopped because its notice was hidden, in the
/// same form. To the recorder that looks like a stop by the user.
final NotifierProvider<SettingNotifier<List<String>>, List<String>>
_hiddenNightProvider = settingProvider('recording.hidden_night', const []);

enum RecordingStatus {
  off,

  /// Waits for the inn to open.
  ready,
  recording,

  /// Something else has the microphone. Goes on by itself.
  paused,

  /// The user stopped it for this night.
  stopped,
  needsMicrophone,

  /// Notices are switched off, so nothing would show that it is recording.
  needsNotice,
  microphoneBusy,
  storageFull,
  unsupported,
}

/// Records while the inn is open, if the user turned that on, and brings the
/// clips into the database. Runs from the start of the app.
final nightRecordingProvider =
    NotifierProvider<NightRecording, RecordingStatus>(NightRecording.new);

class NightRecording extends Notifier<RecordingStatus> {
  /// The space that the clips of all nights may take: almost an hour.
  static const int maxClipBytes = 100 * 1000 * 1000;

  /// The last piece of work. Each one waits for the one before, so that
  /// starting, saving and deleting never overlap.
  Future<void> _work = Future.value();

  /// Completes when all work so far is done.
  @visibleForTesting
  Future<void> get idle => _work;

  native.NightRecorder get _recorder => ref.read(nightRecorderProvider);
  RecordingRepository get _clips => ref.read(recordingRepositoryProvider);

  @override
  RecordingStatus build() {
    final recorder = ref.watch(nightRecorderProvider);
    final openNight = ref
        .watch(nightRepositoryProvider)
        .watchOpen()
        .listen((_) => _refresh());
    final states = recorder.states().listen((_) => _refresh());
    final lifecycle = AppLifecycleListener(onResume: _refresh);
    ref
      ..listen(recordingEnabledProvider, (_, _) => _refresh())
      ..onDispose(openNight.cancel)
      ..onDispose(states.cancel)
      ..onDispose(lifecycle.dispose);
    return ref.read(recordingEnabledProvider)
        ? RecordingStatus.ready
        : RecordingStatus.off;
  }

  /// Turns recording on, after asking for the microphone if needed. The user
  /// must have agreed to being recorded. Returns what the phone answered.
  Future<native.MicrophonePermission> turnOn() async {
    final permission = await _recorder.requestMicrophone();
    if (permission == native.MicrophonePermission.granted) {
      await ref.read(recordingEnabledProvider.notifier).set(true);
      await startAgain();
    }
    return permission;
  }

  /// Turns recording off, also for a night that is under way. Keeps the clips.
  Future<void> turnOff() =>
      ref.read(recordingEnabledProvider.notifier).set(false);

  /// Records on, even if the user stopped it earlier this night.
  Future<void> startAgain() => _enqueue(() async {
    await ref.read(_stoppedNightProvider.notifier).set(const []);
    await _update(evenIfStopped: true);
  });

  /// Deletes one clip. Returns false if the phone refused.
  Future<bool> delete(SoundClip clip) => _enqueue(() async {
    try {
      // Also stops the clip if it is playing.
      await _recorder.deleteClip(clip.id);
    } on PlatformException {
      return false;
    }
    return await _clips.delete(clip);
  });

  /// Deletes every clip and all that is known about the sounds. A night that is
  /// being recorded starts afresh. Returns false if some clips are left.
  Future<bool> deleteAll() => _enqueue(() async {
    // The report that is about to go says whether the user stopped this night.
    final night = await ref.read(nightRepositoryProvider).loadOpen();
    if (night != null) await _wasStoppedByUser(night);
    var allGone = true;
    try {
      await _recorder.deleteAll();
    } on PlatformException {
      allGone = false;
    }
    if (!await _clips.deleteAll()) allGone = false;
    if (allGone) await _setPending(const []);
    await _update();
    return allGone;
  });

  void _refresh() => unawaited(_enqueue(_update));

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _work.then((_) => action());
    // An error belongs to whoever asked, not to the work that comes next.
    _work = result.then((_) {}, onError: (_, _) {});
    return result;
  }

  Future<void> _update({bool evenIfStopped = false}) async {
    if (!ref.mounted) return;
    final status = await _startOrStop(evenIfStopped: evenIfStopped);
    if (!ref.mounted) return;
    await _saveClips();
    if (!ref.mounted) return;
    ref.invalidate(nightSoundsProvider);
    state = status;
  }

  Future<RecordingStatus> _startOrStop({bool evenIfStopped = false}) async {
    final now = ref.read(clockProvider)();
    final isOn = ref.read(recordingEnabledProvider);
    final open = await ref.read(nightRepositoryProvider).loadOpen();
    final night =
        isOn &&
            open != null &&
            open.plan.wakeTime.isAfter(now) &&
            !open.isFromWrongClock(now)
        ? open
        : null;

    final active = await _recorder.activeNight();
    if (active != null && active != night?.id) await _recorder.stop();
    if (!isOn) return RecordingStatus.off;
    if (night == null) {
      final permission = await _recorder.microphonePermission();
      if (permission != native.MicrophonePermission.granted) {
        return RecordingStatus.needsMicrophone;
      }
      return await _recorder.canShowNotice()
          ? RecordingStatus.ready
          : RecordingStatus.needsNotice;
    }
    if (!await _recorder.canShowNotice()) {
      if (active == night.id) {
        // Notices were switched off during the night.
        if (!await _wasStoppedByUser(night)) {
          await ref.read(_hiddenNightProvider.notifier).set(_stretchOf(night));
        }
        await _recorder.stop();
      }
      return RecordingStatus.needsNotice;
    }
    if (active == night.id) {
      final current = await _recorder.states().first;
      return current == native.RecorderState.paused
          ? RecordingStatus.paused
          : RecordingStatus.recording;
    }
    if (!evenIfStopped && await _wasStoppedByUser(night)) {
      return RecordingStatus.stopped;
    }
    return await _start(night);
  }

  Future<RecordingStatus> _start(Night night) async {
    // First, so that the clips are found even if the app is killed right after.
    final pending = ref.read(_pendingNightsProvider);
    if (!pending.contains(night.id)) await _setPending([...pending, night.id]);
    final result = await _recorder.start(
      native.RecordingPlan(
        nightId: night.id,
        until: night.plan.wakeTime,
        maxClipBytes: maxClipBytes,
        notice: native.RecordingNotice(
          title: RecordingStrings.noticeTitle,
          message: RecordingStrings.noticeMessage,
          actionLabel: RecordingStrings.noticeStop,
        ),
      ),
    );
    if (result == native.RecordingStart.started) {
      await ref.read(_hiddenNightProvider.notifier).set(const []);
    }
    return switch (result) {
      native.RecordingStart.started => RecordingStatus.recording,
      native.RecordingStart.permissionMissing =>
        RecordingStatus.needsMicrophone,
      native.RecordingStart.noticeHidden => RecordingStatus.needsNotice,
      native.RecordingStart.microphoneBusy => RecordingStatus.microphoneBusy,
      native.RecordingStart.storageFull => RecordingStatus.storageFull,
      native.RecordingStart.unsupported => RecordingStatus.unsupported,
      // It is tried again when the app comes to the front.
      native.RecordingStart.notInFront ||
      native.RecordingStart.alreadyOver => RecordingStatus.ready,
    };
  }

  /// Whether the button on the notice ended this night's recording. If the inn
  /// was closed and opened again since, it was only the app that stopped.
  Future<bool> _wasStoppedByUser(Night night) async {
    final stretch = _stretchOf(night);
    if (listEquals(ref.read(_stoppedNightProvider), stretch)) return true;
    if (listEquals(ref.read(_hiddenNightProvider), stretch)) return false;
    final report = await _recorder.report(night.id);
    final endedAt = report?.endedAt;
    if (report?.end != native.RecordingEnd.stopped ||
        endedAt == null ||
        endedAt.isBefore(night.stretches.last.from)) {
      return false;
    }
    await ref.read(_stoppedNightProvider.notifier).set(stretch);
    return true;
  }

  static List<String> _stretchOf(Night night) => [
    night.id,
    night.stretches.last.from.toIso8601String(),
  ];

  /// Brings the database in line with the clips that are really there.
  Future<void> _saveClips() async {
    for (final clip in await _clips.loadAll()) {
      // The recorder deletes the oldest clips when they take too much space.
      if (!_clips.fileOf(clip).existsSync()) await _clips.delete(clip);
    }
    final active = await _recorder.activeNight();
    if (!ref.mounted) return;
    for (final nightId in ref.read(_pendingNightsProvider)) {
      try {
        await _saveNight(nightId);
      } on RecordingNotSaved catch (error, stackTrace) {
        // The night stays pending, so it is tried again. The error holds
        // nothing that was said.
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'night_inn',
            context: ErrorDescription('while saving clips'),
          ),
        );
        continue;
      }
      if (!ref.mounted) return;
      if (nightId != active) {
        await _setPending([
          for (final id in ref.read(_pendingNightsProvider))
            if (id != nightId) id,
        ]);
      }
    }
  }

  Future<void> _saveNight(String nightId) async {
    final saved = {for (final clip in await _clips.loadNight(nightId)) clip.id};
    for (final sound in await _recorder.sounds(nightId)) {
      final path = sound.clipPath;
      if (path == null || saved.contains(sound.id)) continue;
      final length = _lengthOf(File(path));
      if (length == null) continue;
      await _clips.add(
        SoundClip(
          id: sound.id,
          nightId: nightId,
          kind: switch (sound.kind) {
            native.SoundKind.snoring => SoundKind.snoring,
            native.SoundKind.speech => SoundKind.sleepTalk,
          },
          startedAt: sound.start,
          length: length,
          fileName: path.split('/').last,
        ),
      );
    }
  }

  /// How long a clip plays. Snoring can go on much longer than its clip. Null
  /// if the clip was deleted in the meantime.
  static Duration? _lengthOf(File clip) {
    final file = clip.statSync();
    if (file.type == FileSystemEntityType.notFound) return null;
    // The format is fixed: 44 bytes of header, then 16,000 samples a second of
    // two bytes each.
    final length = Duration(milliseconds: (file.size - 44) ~/ 32);
    return length > Duration.zero ? length : null;
  }

  Future<void> _setPending(List<String> nights) =>
      ref.read(_pendingNightsProvider.notifier).set(nights);
}
