import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_night/ni_night.dart'
    show ClipPlayback, MicrophonePermission, NightRecorder;
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/recording/night_recording.dart';
import 'package:night_inn/features/recording/night_sounds.dart';
import 'package:night_inn/features/recording/recording_strings.dart';
import 'package:night_inn/features/settings/settings.dart';

final recordingRoute = GoRoute(
  path: 'recording',
  builder: (_, _) => const RecordingScreen(),
);

final recordingItem = SettingsItem(
  section: SettingsSection.privacy,
  builder: (context) => Consumer(
    builder: (_, ref, _) => PixelListRow(
      title: RecordingStrings.title,
      subtitle: RecordingStrings.status(ref.watch(nightRecordingProvider)),
      trailing: const PixelIcon(PixelGlyph.right),
      onTap: () => context.push('/recording'),
    ),
  ),
);

/// Every clip, oldest first.
final StreamProvider<List<SoundClip>> _clipsProvider =
    StreamProvider.autoDispose<List<SoundClip>>(
      (ref) => ref.watch(recordingRepositoryProvider).watchAll(),
    );

/// Turns recording on and off, and plays and deletes the clips.
class RecordingScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends ConsumerState<RecordingScreen> {
  late final NightRecorder _recorder = ref.read(nightRecorderProvider);
  String? _playingId;

  NightRecording get _recording => ref.read(nightRecordingProvider.notifier);

  @override
  void dispose() {
    if (_playingId != null) unawaited(_recorder.stopClip());
    super.dispose();
  }

  Future<void> _turnOn() async {
    final agreed = await showPixelConfirm(
      context: context,
      title: RecordingStrings.consentTitle,
      message: RecordingStrings.consent,
      confirmLabel: RecordingStrings.consentYes,
      cancelLabel: RecordingStrings.consentNo,
    );
    if (agreed) await _allowMicrophone();
  }

  Future<void> _allowMicrophone() async {
    final permission = await _recording.turnOn();
    if (!mounted) return;
    switch (permission) {
      case MicrophonePermission.granted:
        return;
      case MicrophonePermission.denied:
        showPixelToast(context, RecordingStrings.deniedToast);
      case MicrophonePermission.deniedForever:
        final open = await showPixelConfirm(
          context: context,
          title: RecordingStrings.deniedTitle,
          message: RecordingStrings.denied,
          confirmLabel: RecordingStrings.openSettings,
        );
        if (open) await _recorder.openAppSettings();
    }
  }

  Future<void> _allowNotice() async {
    if (await _recorder.requestNotice()) return await _recording.startAgain();
    if (!mounted) return;
    final open = await showPixelConfirm(
      context: context,
      title: RecordingStrings.noticeHiddenTitle,
      message: RecordingStrings.noticeHidden,
      confirmLabel: RecordingStrings.openSettings,
    );
    if (open) await _recorder.openAppSettings();
  }

  Future<void> _playOrStop(SoundClip clip) async {
    if (_playingId == clip.id) return await _recorder.stopClip();
    setState(() => _playingId = clip.id);
    final result = await _recorder.playClip(clip.id);
    if (!mounted) return;
    // Another clip may be playing by now.
    if (_playingId == clip.id) setState(() => _playingId = null);
    switch (result) {
      case ClipPlayback.finished || ClipPlayback.stopped:
        return;
      case ClipPlayback.missing ||
          ClipPlayback.failed ||
          ClipPlayback.unsupported:
        showPixelToast(context, RecordingStrings.playFailed);
    }
  }

  Future<void> _delete(SoundClip clip) async {
    final confirmed = await showPixelConfirm(
      context: context,
      title: RecordingStrings.deleteTitle,
      message: RecordingStrings.deleteMessage,
      confirmLabel: RecordingStrings.deleteYes,
      isDanger: true,
    );
    if (!confirmed) return;
    final deleted = await _recording.delete(clip);
    if (!deleted && mounted) {
      showPixelToast(context, RecordingStrings.deleteFailed);
    }
  }

  Future<void> _deleteAll() async {
    final confirmed = await showPixelConfirm(
      context: context,
      title: RecordingStrings.deleteAllTitle,
      message: RecordingStrings.deleteAllMessage,
      confirmLabel: RecordingStrings.deleteAllYes,
      isDanger: true,
    );
    if (!confirmed) return;
    final deleted = await _recording.deleteAll();
    if (!mounted) return;
    showPixelToast(
      context,
      deleted ? RecordingStrings.deletedAll : RecordingStrings.deleteFailed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final clips = ref.watch(_clipsProvider);
    // The latest night first, and each night from evening to morning.
    final nights = groupBy(
      clips.value ?? const <SoundClip>[],
      (clip) => clip.nightId,
    ).values.toList().reversed.toList();
    return PixelScreen(
      title: RecordingStrings.title,
      child: ListView.separated(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        itemCount: nights.length + 2,
        separatorBuilder: (_, _) => const SizedBox(height: PixelMetrics.gap),
        itemBuilder: (context, index) {
          if (index == 0) return _controls();
          if (index <= nights.length) {
            final night = nights[index - 1];
            return _NightPanel(
              key: ValueKey(night.first.nightId),
              clips: night,
              playingId: _playingId,
              onPlay: _playOrStop,
              onDelete: _delete,
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (clips.hasError || (clips.hasValue && nights.isEmpty)) ...[
                PixelText(
                  clips.hasError
                      ? RecordingStrings.loadFailed
                      : RecordingStrings.empty,
                  color: NightPalette.textMuted,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: PixelMetrics.gap),
              ],
              // Always there, because there can be notes without any clip.
              PixelButton(
                label: RecordingStrings.deleteAll,
                kind: PixelButtonKind.danger,
                onPressed: _deleteAll,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _controls() {
    final status = ref.watch(nightRecordingProvider);
    final action = switch (status) {
      RecordingStatus.needsMicrophone => (
        RecordingStrings.allowMicrophone,
        _allowMicrophone,
      ),
      RecordingStatus.needsNotice => (
        RecordingStrings.allowNotice,
        _allowNotice,
      ),
      RecordingStatus.stopped ||
      RecordingStatus.microphoneBusy ||
      RecordingStatus.storageFull => (
        RecordingStrings.listenAgain,
        _recording.startAgain,
      ),
      _ => null,
    };
    return PixelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelSwitchRow(
            title: RecordingStrings.listen,
            subtitle: RecordingStrings.status(status),
            value: ref.watch(recordingEnabledProvider),
            onChanged: (isOn) => isOn ? _turnOn() : _recording.turnOff(),
          ),
          if (action case (final label, final onPressed)) ...[
            const SizedBox(height: PixelMetrics.gapSmall),
            PixelButton(label: label, onPressed: onPressed),
          ],
          const SizedBox(height: PixelMetrics.gapSmall),
          const PixelText(
            RecordingStrings.about,
            color: NightPalette.textMuted,
          ),
        ],
      ),
    );
  }
}

class _NightPanel extends ConsumerWidget {
  const new({
    required this.clips,
    required this.playingId,
    required this.onPlay,
    required this.onDelete,
    super.key,
  });

  /// The clips of one night. Never empty.
  final List<SoundClip> clips;
  final String? playingId;
  final ValueChanged<SoundClip> onPlay;
  final ValueChanged<SoundClip> onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zone = ref.watch(timeZoneProvider);
    final sounds = ref.watch(nightSoundsProvider(clips.first.nightId)).value;
    final summary = sounds == null ? '' : RecordingStrings.summary(sounds);
    // A sound at 3 AM belongs to the evening before.
    final evening = zone.dateAt(
      clips.first.startedAt.subtract(const Duration(hours: 12)),
    );
    final is24Hour = MediaQuery.alwaysUse24HourFormatOf(context);
    return PixelPanel(
      title: RecordingStrings.night(evening),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (summary.isNotEmpty) ...[
            PixelText(summary),
            const SizedBox(height: PixelMetrics.gapSmall),
          ],
          for (final clip in clips) ...[
            const PixelDivider(),
            _ClipRow(
              clip: clip,
              time: _timeOf(
                clip.startedAt.add(zone.offsetAt(clip.startedAt)),
                is24Hour: is24Hour,
              ),
              isPlaying: clip.id == playingId,
              onPlay: () => onPlay(clip),
              onDelete: () => onDelete(clip),
            ),
          ],
        ],
      ),
    );
  }

  static String _timeOf(DateTime local, {required bool is24Hour}) =>
      RecordingStrings.time(local.hour, local.minute, is24Hour: is24Hour);
}

class _ClipRow extends StatelessWidget {
  const new({
    required this.clip,
    required this.time,
    required this.isPlaying,
    required this.onPlay,
    required this.onDelete,
  });

  static const _stop = PixelGlyph([
    '#######',
    '#######',
    '#######',
    '#######',
    '#######',
    '#######',
    '#######',
  ]);

  final SoundClip clip;
  final String time;
  final bool isPlaying;
  final VoidCallback onPlay;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final name = RecordingStrings.clip(clip.kind, time);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: PixelMetrics.gapSmall),
      child: Row(
        children: [
          PixelButton.icon(
            icon: isPlaying ? _stop : PixelGlyph.right,
            semanticLabel: isPlaying
                ? RecordingStrings.stop(name)
                : RecordingStrings.play(name),
            kind: PixelButtonKind.primary,
            onPressed: onPlay,
          ),
          const SizedBox(width: PixelMetrics.gap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PixelText(
                  RecordingStrings.kind(clip.kind),
                  style: PixelTextStyle.label,
                ),
                PixelText(
                  '$time, ${RecordingStrings.length(clip.length)}',
                  color: NightPalette.textMuted,
                ),
              ],
            ),
          ),
          const SizedBox(width: PixelMetrics.gapSmall),
          PixelButton.icon(
            icon: PixelGlyph.close,
            semanticLabel: RecordingStrings.delete(name),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
