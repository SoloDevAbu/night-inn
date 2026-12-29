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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Someone who got up at three may still go back to sleep.
    if (record.result == null) return const SizedBox();
    final story = ref.watch(morningStoryProvider(record.night.id));
    return PixelPanel(
      title: MorningStrings.storyTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SpeechBubble(
            portrait: const InnkeeperPortrait(),
            child: Semantics(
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
          ],
        ],
      ),
    );
  }
}
