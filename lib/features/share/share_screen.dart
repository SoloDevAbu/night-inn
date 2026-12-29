import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_media/ni_media.dart';
import 'package:ni_night/ni_night.dart' show ClipPlayback, NightRecorder;
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/features/morning/morning.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/share/reveal.dart';
import 'package:night_inn/features/share/reveal_maker.dart';
import 'package:night_inn/features/share/reveal_preview.dart';
import 'package:night_inn/features/share/reveal_providers.dart';
import 'package:night_inn/features/share/reveal_stage.dart';
import 'package:night_inn/features/share/share_strings.dart';
import 'package:night_inn/features/sleep/sleep.dart';

/// Makes a video or an image of a morning, and hands it to another app.
class ShareScreen extends ConsumerWidget {
  const new({required this.nightId, super.key});

  final String nightId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reveal = ref.watch(revealProvider(nightId));
    final art = ref.watch(revealArtProvider);
    return PixelScreen(
      title: ShareStrings.title,
      child: switch ((reveal, art)) {
        (AsyncValue(value: final reveal?), AsyncValue(value: final art?)) =>
          _Options(nightId: nightId, reveal: reveal, art: art),
        (AsyncLoading(), _) || (_, AsyncLoading()) => const Padding(
          padding: EdgeInsets.all(PixelMetrics.gap),
          child: PixelText(ShareStrings.loading),
        ),
        _ => const Padding(
          padding: EdgeInsets.all(PixelMetrics.gap),
          child: PixelText(ShareStrings.nothing),
        ),
      },
    );
  }
}

class _Options extends ConsumerStatefulWidget {
  const new({required this.nightId, required this.reveal, required this.art});

  final String nightId;
  final Reveal reveal;
  final RevealArt art;

  @override
  ConsumerState<_Options> createState() => _OptionsState();
}

class _OptionsState extends ConsumerState<_Options> {
  late final NightRecorder _recorder = ref.read(nightRecorderProvider);
  late final RevealExporter _exporter = ref.read(revealExporterProvider);

  RevealFormat _format = RevealFormat.video;
  bool _showsTimeAsleep = true;

  /// The clip that the user added. Never kept: each time starts without one.
  String? _clipId;
  bool _isPlaying = false;

  /// How much of the video is done. Null while nothing is being made.
  double? _progress;

  /// Set if a video that is being made is not wanted anymore.
  bool _isCancelled = false;

  /// Ends the wait of a finished file for the user to come back.
  Completer<void>? _return;
  late final AppLifecycleListener _lifecycle;

  bool get _isBusy => _progress != null;
  bool get _isVideo => _format == RevealFormat.video;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onShow: _endWait);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    if (_isPlaying) unawaited(_recorder.stopClip());
    if (_isBusy) unawaited(_exporter.cancelVideo());
    _isCancelled = true;
    _endWait();
    super.dispose();
  }

  /// The clips that can be added. An image can only show words.
  List<SoundClip> _choicesIn(List<SoundClip> clips) => [
    for (final clip in clips)
      if (_isVideo || (clip.transcript ?? '').isNotEmpty) clip,
  ];

  Reveal _revealWith(SoundClip? clip) {
    final speaker = clip == null
        ? null
        : ref.read(speakerProvider(widget.nightId)).value?.call(clip);
    return widget.reveal.sharing(
      timeAsleep: _showsTimeAsleep,
      talk: clip == null
          ? null
          : RevealTalk(
              words: clip.transcript ?? '',
              length: clip.length,
              speakerId: speaker?.id,
              speaker: speaker?.name,
            ),
    );
  }

  void _stopClip() {
    if (_isPlaying) unawaited(_recorder.stopClip());
  }

  Future<void> _playOrStop(String clipId) async {
    if (_isPlaying) return _stopClip();
    setState(() => _isPlaying = true);
    final result = await _recorder.playClip(clipId);
    if (!mounted) return;
    setState(() => _isPlaying = false);
    switch (result) {
      case ClipPlayback.finished || ClipPlayback.stopped:
        return;
      case ClipPlayback.missing ||
          ClipPlayback.failed ||
          ClipPlayback.unsupported:
        showPixelToast(context, ShareStrings.playFailed);
    }
  }

  void _cancel() {
    _isCancelled = true;
    unawaited(_exporter.cancelVideo());
    _endWait();
  }

  void _endWait() {
    _return?.complete();
    _return = null;
  }

  /// Android opens nothing for an app that is not on the screen, and does not
  /// say so.
  Future<void> _untilOnScreen() async {
    switch (WidgetsBinding.instance.lifecycleState) {
      case null || AppLifecycleState.resumed || AppLifecycleState.inactive:
        return;
      case AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached:
        await (_return = Completer<void>()).future;
    }
  }

  Future<void> _share(SoundClip? clip) async {
    _stopClip();
    final format = _format;
    final reveal = _revealWith(clip);
    final maker = ref.read(revealMakerProvider);
    final telemetry = ref.read(telemetryProvider);
    setState(() {
      _progress = 0;
      _isCancelled = false;
    });
    String? message;
    try {
      // The last one, which may hold something that this one does not.
      await _exporter.deleteExports();
      if (_isCancelled) return;
      final result = switch (format) {
        RevealFormat.image => await maker.image(reveal, widget.art),
        RevealFormat.video => await maker.video(
          reveal,
          widget.art,
          clipPath: clip == null
              ? null
              : ref.read(recordingRepositoryProvider).fileOf(clip).path,
          onProgress: (done) {
            if (mounted) setState(() => _progress = done);
          },
          isCancelled: () => _isCancelled,
        ),
      };
      if (result is ExportedFile && !_isCancelled) await _untilOnScreen();
      // The user left, or deleted the recording, just before it was done.
      if (_isCancelled) return await _exporter.deleteExports();
      switch (result) {
        case final ExportedFile file:
          if (await _exporter.share(file)) {
            telemetry.track(AnalyticsEvent.revealShared(format));
          } else {
            message = ShareStrings.fileGone;
          }
        case ExportFailed(problem: ExportProblem.cancelled):
          break;
        case ExportFailed(:final problem):
          message = ShareStrings.problem(problem);
      }
    } on Object catch (error, stack) {
      message = ShareStrings.problem(ExportProblem.failed);
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'night_inn',
          context: ErrorDescription('while sharing a morning'),
        ),
      );
    } finally {
      if (mounted) setState(() => _progress = null);
    }
    if (mounted && message != null) showPixelToast(context, message);
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..watch(speakerProvider(widget.nightId))
      ..listen(sleepTalkProvider(widget.nightId), (_, now) {
        if (_clipId == null || !now.hasValue) return;
        if (now.requireValue.any((clip) => clip.id == _clipId)) return;
        // The user deleted it, or it had to make room.
        setState(() => _clipId = null);
        if (_isBusy) _cancel();
      });
    final clips = _choicesIn(
      ref.watch(sleepTalkProvider(widget.nightId)).value ?? const [],
    );
    final clip = clips.where((clip) => clip.id == _clipId).firstOrNull;
    final reveal = _revealWith(clip);
    final progress = _progress;
    return ListView(
      padding: const EdgeInsets.all(PixelMetrics.gapSmall),
      children: [
        RevealPreview(
          reveal: reveal,
          art: widget.art,
          isVideo: _isVideo,
          isPaused: _isBusy,
          semanticLabel: ShareStrings.describe(
            reveal.inn.name,
            ShareStrings.grade(reveal.grade),
            reveal.arrivals.length,
          ),
        ),
        const SizedBox(height: PixelMetrics.gap),
        if (progress == null)
          PixelButton(label: ShareStrings.share, onPressed: () => _share(clip))
        else ...[
          PixelText(ShareStrings.making(_format), textAlign: TextAlign.center),
          const SizedBox(height: PixelMetrics.gapSmall),
          PixelProgressBar(
            value: progress,
            semanticLabel: ShareStrings.making(_format),
          ),
          const SizedBox(height: PixelMetrics.gapSmall),
          PixelButton(
            label: ShareStrings.cancel,
            kind: PixelButtonKind.secondary,
            onPressed: _cancel,
          ),
        ],
        const SizedBox(height: PixelMetrics.gap),
        Row(
          children: [
            for (final (index, format) in RevealFormat.values.indexed) ...[
              if (index > 0) const SizedBox(width: PixelMetrics.gapSmall),
              Expanded(
                child: PixelButton(
                  label: switch (format) {
                    RevealFormat.video => ShareStrings.video,
                    RevealFormat.image => ShareStrings.image,
                  },
                  kind: format == _format
                      ? PixelButtonKind.primary
                      : PixelButtonKind.secondary,
                  selected: format == _format,
                  onPressed: _isBusy
                      ? null
                      : () {
                          _stopClip();
                          setState(() {
                            _format = format;
                            // Hearing it and reading it are two decisions.
                            _clipId = null;
                          });
                        },
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: PixelMetrics.gap),
        PixelPanel(
          title: ShareStrings.shows,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PixelText(
                ShareStrings.showsAbout,
                color: NightPalette.textMuted,
              ),
              const SizedBox(height: PixelMetrics.gapSmall),
              PixelSwitchRow(
                title: ShareStrings.timeAsleep,
                value: _showsTimeAsleep,
                onChanged: _isBusy
                    ? null
                    : (value) => setState(() => _showsTimeAsleep = value),
              ),
            ],
          ),
        ),
        if (clips.isNotEmpty) ...[
          const SizedBox(height: PixelMetrics.gap),
          _talk(clips, clip),
        ],
      ],
    );
  }

  Widget _talk(List<SoundClip> clips, SoundClip? chosen) {
    final zone = ref.watch(timeZoneProvider);
    return PixelPanel(
      title: ShareStrings.talkTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelText(
            _isVideo
                ? ShareStrings.talkAboutVideo
                : ShareStrings.talkAboutImage,
            color: NightPalette.textMuted,
          ),
          for (final clip in clips) ...[
            const SizedBox(height: PixelMetrics.gapSmall),
            PixelSwitchRow(
              title: switch (clip.transcript) {
                null || '' => ShareStrings.noWords,
                final words => ShareStrings.quote(words),
              },
              subtitle: ShareStrings.clip(
                formatInstant(
                  context,
                  clip.startedAt,
                  zone.offsetAt(clip.startedAt),
                ),
                clip.length.inSeconds < 1 ? 1 : clip.length.inSeconds,
              ),
              value: clip.id == chosen?.id,
              onChanged: _isBusy
                  ? null
                  : (value) {
                      _stopClip();
                      setState(() => _clipId = value ? clip.id : null);
                    },
            ),
            if (clip.id == chosen?.id)
              PixelButton(
                label: _isPlaying
                    ? ShareStrings.stopListening
                    : ShareStrings.listen,
                kind: PixelButtonKind.secondary,
                onPressed: _isBusy ? null : () => _playOrStop(clip.id),
              ),
          ],
        ],
      ),
    );
  }
}
