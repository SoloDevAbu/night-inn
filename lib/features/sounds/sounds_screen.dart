import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_sounds/ni_sounds.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/sounds/sounds_controller.dart';
import 'package:night_inn/features/sounds/sounds_scene_painter.dart';
import 'package:night_inn/features/sounds/sounds_strings.dart';

class SoundsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(ambientStatusProvider).value;
    final mix = ref.watch(soundsControllerProvider);
    final isOn = status != null && status.state != AmbientState.stopped;
    final controller = ref.read(soundsControllerProvider.notifier);
    return PixelScreen(
      title: SoundsStrings.title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: PixelMetrics.gapSmall,
              ),
              children: [
                _Scene(
                  mix: status?.state == AmbientState.playing ? mix : const {},
                ),
                Padding(
                  padding: const EdgeInsets.all(PixelMetrics.gapSmall),
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    child: PixelText(
                      _describe(context, ref, status, mix),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                PixelPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final sound in AmbientSound.values)
                        _VolumeSlider(sound: sound),
                    ],
                  ),
                ),
                const SizedBox(height: PixelMetrics.gap),
                const _TimerPanel(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(PixelMetrics.gapSmall),
            child: isOn
                ? PixelButton(
                    label: SoundsStrings.stop,
                    kind: PixelButtonKind.secondary,
                    onPressed: controller.stop,
                  )
                : PixelButton(
                    label: SoundsStrings.play,
                    icon: PixelGlyph.right,
                    onPressed: SoundsController.isSilent(mix)
                        ? null
                        : () => _tell(context, controller.start()),
                  ),
          ),
        ],
      ),
    );
  }

  String _describe(
    BuildContext context,
    WidgetRef ref,
    AmbientStatus? status,
    Map<AmbientSound, double> mix,
  ) {
    switch (status?.state) {
      case AmbientState.stopped || null:
        return SoundsController.isSilent(mix)
            ? SoundsStrings.silentMix
            : SoundsStrings.quiet;
      case AmbientState.paused:
        return SoundsStrings.paused;
      case AmbientState.playing:
        final stopsAt = status!.stopsAt;
        if (stopsAt == null) return SoundsStrings.playing;
        final local = stopsAt.add(ref.read(timeZoneProvider).offsetAt(stopsAt));
        return SoundsStrings.playingUntil(
          SoundsStrings.time(
            local.hour,
            local.minute,
            is24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
          ),
        );
    }
  }
}

/// Says so if the phone refused to play.
Future<void> _tell(BuildContext context, Future<AmbientStart> start) async {
  final result = await start;
  if (result == AmbientStart.playing || !context.mounted) return;
  showPixelToast(
    context,
    SoundsStrings.problem(result),
    icon: PixelGlyph.warning,
  );
}

class _Scene extends StatelessWidget {
  const new({required this.mix});

  /// What can be heard right now.
  final Map<AmbientSound, double> mix;

  @override
  Widget build(BuildContext context) {
    final unit = PixelMetrics.unitOf(context);
    final rain = mix[AmbientSound.rain] ?? 0;
    final fire = mix[AmbientSound.fireplace] ?? 0;
    return Semantics(
      image: true,
      label: SoundsStrings.scene(rain: rain > 0, fire: fire > 0),
      child: RepaintBoundary(
        child: PixelFrames(
          count: rain > 0 || fire > 0 ? SoundsScenePainter.frameCount : 1,
          frameTime: const Duration(milliseconds: 110),
          builder: (context, frame) => CustomPaint(
            size: Size(double.infinity, SoundsScenePainter.rows * unit),
            painter: SoundsScenePainter(
              frame: frame,
              unit: unit,
              rain: rain,
              fire: fire,
            ),
          ),
        ),
      ),
    );
  }
}

class _VolumeSlider extends ConsumerWidget {
  const new({required this.sound});

  final AmbientSound sound;

  static String _format(double volume) => volume == 0
      ? SoundsStrings.off
      : SoundsStrings.percent((volume * 100).round());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final volume = ref.watch(
      soundsControllerProvider.select((mix) => mix[sound]!),
    );
    final controller = ref.read(soundsControllerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The slider reads out the same words.
        ExcludeSemantics(
          child: Row(
            children: [
              Expanded(
                child: PixelText(
                  SoundsStrings.sound(sound),
                  style: PixelTextStyle.label,
                ),
              ),
              PixelText(_format(volume), color: NightPalette.textMuted),
            ],
          ),
        ),
        PixelSlider(
          value: volume,
          semanticLabel: SoundsStrings.volume(sound),
          formatValue: _format,
          onChanged: (value) => _tell(context, controller.change(sound, value)),
          onChangeEnd: (_) => controller.save(sound),
        ),
      ],
    );
  }
}

class _TimerPanel extends ConsumerWidget {
  const new();

  static const _choices = [15, 30, 45, 60, 90, 0];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(timerMinutesProvider);
    final controller = ref.read(soundsControllerProvider.notifier);
    return PixelPanel(
      title: SoundsStrings.timer,
      child: Wrap(
        spacing: PixelMetrics.gapSmall,
        runSpacing: PixelMetrics.gapSmall,
        children: [
          for (final minutes in _choices)
            PixelButton(
              label: minutes == 0
                  ? SoundsStrings.timerOff
                  : SoundsStrings.minutes(minutes),
              kind: minutes == chosen
                  ? PixelButtonKind.primary
                  : PixelButtonKind.secondary,
              selected: minutes == chosen,
              onPressed: () => controller.setTimer(minutes),
            ),
        ],
      ),
    );
  }
}
