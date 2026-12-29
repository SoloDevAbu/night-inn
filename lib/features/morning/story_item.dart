import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/morning/morning_story.dart';
import 'package:night_inn/features/morning/morning_strings.dart';
import 'package:night_inn/features/settings/settings.dart';

/// Whether an AI may write the morning stories.
final aiStoriesItem = SettingsItem(
  section: SettingsSection.privacy,
  builder: (_) => Consumer(
    builder: (_, ref, _) {
      // Until that is certain, the switch works: it only saves a choice.
      final hasServer = switch (ref.watch(storyServerProvider)) {
        AsyncData(value: null) => false,
        _ => true,
      };
      return PixelSwitchRow(
        title: MorningStrings.aiStories,
        subtitle: hasServer
            ? MorningStrings.aiStoriesDetail
            : MorningStrings.noServer,
        value: hasServer && ref.watch(aiStoriesProvider),
        onChanged: hasServer
            ? (isOn) => allowAiStories(ref, allowed: isOn)
            : null,
      );
    },
  ),
);
