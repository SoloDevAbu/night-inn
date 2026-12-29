import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/morning/innkeeper_portrait.dart';
import 'package:night_inn/features/morning/morning_story.dart';
import 'package:night_inn/features/morning/morning_strings.dart';
import 'package:night_inn/features/morning/speech_bubble.dart';

/// The part of the morning in which the innkeeper tells about the night.
Widget storyMorningPart(NightRecord record) => StoryPanel(record);

class StoryPanel extends ConsumerWidget {
  const new(this.record, {super.key});

  final NightRecord record;

  Future<void> _report(
    BuildContext context,
    WidgetRef ref,
    String story,
  ) async {
    final server = ref.read(storyServerProvider.future);
    final isSure = await showPixelConfirm(
      context: context,
      title: MorningStrings.reportTitle,
      message: MorningStrings.reportDetail,
      confirmLabel: MorningStrings.reportConfirm,
    );
    if (!isSure) return;
    var isDone = false;
    try {
      isDone = await (await server)?.report(story) ?? false;
    } on Object catch (_) {
      // The provider reports it, and the user hears that it did not work.
    }
    if (!context.mounted) return;
    showPixelToast(
      context,
      isDone ? MorningStrings.reported : MorningStrings.reportFailed,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Someone who got up at three may still go back to sleep.
    if (record.result == null) return const SizedBox();
    final story = ref.watch(morningStoryProvider(record.night.id));
    // Nothing is sent before the user has agreed.
    final mayAsk =
        story.hasValue &&
        !ref.watch(aiStoriesAnsweredProvider) &&
        ref.watch(storyServerProvider).value != null;
    return PixelPanel(
      title: MorningStrings.storyTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SpeechBubble(
            portrait: const InnkeeperPortrait(),
            child: Semantics(
              // Or all that follows is announced with the story.
              container: true,
              liveRegion: true,
              child: PixelText(switch (story) {
                AsyncData(:final value) => value.text,
                AsyncError() => MorningStrings.noStory,
                _ => MorningStrings.thinking,
              }, color: SpeechBubble.ink),
            ),
          ),
          if (story.value?.isByAi ?? false) ...[
            const SizedBox(height: PixelMetrics.gapSmall),
            const PixelText(MorningStrings.byAi, color: NightPalette.textMuted),
            const SizedBox(height: PixelMetrics.gapSmall),
            PixelButton(
              label: MorningStrings.report,
              kind: PixelButtonKind.secondary,
              onPressed: () => _report(context, ref, story.requireValue.text),
            ),
          ],
          if (mayAsk) ...[
            const SizedBox(height: PixelMetrics.gap),
            const _Question(),
          ],
        ],
      ),
    );
  }
}

class _Question extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const PixelText(MorningStrings.askTitle, style: PixelTextStyle.label),
      const SizedBox(height: PixelMetrics.gapSmall),
      const PixelText(MorningStrings.ask),
      const SizedBox(height: PixelMetrics.gap),
      PixelButton(
        label: MorningStrings.askYes,
        kind: PixelButtonKind.secondary,
        onPressed: () => allowAiStories(ref, allowed: true),
      ),
      const SizedBox(height: PixelMetrics.gapSmall),
      PixelButton(
        label: MorningStrings.askNo,
        kind: PixelButtonKind.secondary,
        onPressed: () => allowAiStories(ref, allowed: false),
      ),
    ],
  );
}
