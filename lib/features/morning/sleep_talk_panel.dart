import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_night/ni_night.dart' show ClipPlayback, NightRecorder;
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/morning/innkeeper_portrait.dart';
import 'package:night_inn/features/morning/morning_strings.dart';
import 'package:night_inn/features/morning/sleep_talk.dart';
import 'package:night_inn/features/morning/speech_bubble.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/sleep/sleep.dart';
import 'package:night_inn/features/transcripts/transcripts.dart';

/// The part of the morning in which guests repeat what the user said.
Widget sleepTalkMorningPart(NightRecord record) => SleepTalkPanel(record);

/// Shows nothing if the user did not talk or was not recorded.
class SleepTalkPanel extends ConsumerStatefulWidget {
  const new(this.record, {super.key});

  final NightRecord record;

  /// How many clips are shown before the user asks for the rest.
  static const shownAtFirst = 3;

  @override
  ConsumerState<SleepTalkPanel> createState() => _SleepTalkPanelState();
}

class _SleepTalkPanelState extends ConsumerState<SleepTalkPanel> {
  late final NightRecorder _recorder = ref.read(nightRecorderProvider);
  String? _playingId;
  bool _showsAll = false;

  @override
  void dispose() {
    if (_playingId != null) unawaited(_recorder.stopClip());
    super.dispose();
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
        showPixelToast(context, MorningStrings.playFailed);
    }
  }

  void _openRecordings() {
    // The button to stop it would be out of sight.
    if (_playingId != null) unawaited(_recorder.stopClip());
    unawaited(context.push('/recording'));
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    // Who came is not known before that.
    if (record.result == null) return const SizedBox();
    final clips = ref.watch(sleepTalkProvider(record.night.id)).value;
    if (clips == null || clips.isEmpty) return const SizedBox();
    final catalog = ref.watch(guestCatalogProvider);
    final book = ref.watch(guestBookProvider);
    // Or the innkeeper would speak first and a guest a moment later.
    if (catalog.isLoading || book.isLoading) return const SizedBox();

    final listeners = listenersOf(
      record,
      catalog: catalog.value?.guests ?? const [],
      book: book.value ?? GuestBook(),
    );
    final shown = _showsAll ? clips : clips.take(SleepTalkPanel.shownAtFirst);
    final isWriting = ref.watch(sleepTalkWriterProvider);
    final zone = ref.watch(timeZoneProvider);
    return PixelPanel(
      title: MorningStrings.talkTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PixelText(
            MorningStrings.talkAbout,
            color: NightPalette.textMuted,
          ),
          for (final clip in shown) ...[
            const SizedBox(height: PixelMetrics.gap),
            _Quote(
              key: ValueKey(clip.id),
              clip: clip,
              speaker: speakerOf(clip, listeners),
              time: formatInstant(
                context,
                clip.startedAt,
                zone.offsetAt(clip.startedAt),
              ),
              isWriting: isWriting,
              isPlaying: clip.id == _playingId,
              onPlay: () => _playOrStop(clip),
            ),
          ],
          const SizedBox(height: PixelMetrics.gap),
          if (shown.length < clips.length) ...[
            PixelButton(
              label: MorningStrings.more(clips.length - shown.length),
              kind: PixelButtonKind.secondary,
              onPressed: () => setState(() => _showsAll = true),
            ),
            const SizedBox(height: PixelMetrics.gapSmall),
          ],
          PixelButton(
            label: MorningStrings.recordings,
            kind: PixelButtonKind.secondary,
            onPressed: _openRecordings,
          ),
        ],
      ),
    );
  }
}

/// One guest who repeats one clip.
class _Quote extends ConsumerWidget {
  const new({
    required this.clip,
    required this.speaker,
    required this.time,
    required this.isWriting,
    required this.isPlaying,
    required this.onPlay,
    super.key,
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

  /// Null for the innkeeper.
  final Guest? speaker;
  final String time;

  /// Whether some clip is being turned into text.
  final bool isWriting;
  final bool isPlaying;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final speaker = this.speaker;
    final words = switch (clip.transcript) {
      null when isWriting => MorningStrings.writing,
      null || '' => MorningStrings.noWords,
      final transcript => MorningStrings.quote(transcript),
    };
    final seconds = clip.length.inSeconds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelText(
          MorningStrings.heard(speaker?.name ?? MorningStrings.innkeeper, time),
          style: PixelTextStyle.label,
        ),
        const SizedBox(height: PixelMetrics.gapSmall),
        SpeechBubble(
          portrait: speaker == null
              ? const InnkeeperPortrait()
              : switch (ref.watch(guestSheetProvider).value) {
                  final sheet? => PixelSnap(
                    child: GuestPortrait(
                      sheet: sheet,
                      guest: speaker,
                      met: true,
                    ),
                  ),
                  null => null,
                },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PixelText(words, color: SpeechBubble.ink),
              const SizedBox(height: PixelMetrics.gapSmall),
              PixelButton(
                icon: isPlaying ? _stop : PixelGlyph.right,
                label: isPlaying
                    ? MorningStrings.stop
                    : MorningStrings.play(seconds < 1 ? 1 : seconds),
                semanticLabel: isPlaying
                    ? MorningStrings.stopLabel(time)
                    : MorningStrings.playLabel(time),
                onPressed: onPlay,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
