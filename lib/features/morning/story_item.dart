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
      final hasServer = ref.watch(storyServerProvider).value != null;
      return PixelSwitchRow(
        title: MorningStrings.aiStories,
        subtitle: hasServer
            ? MorningStrings.aiStoriesDetail
            : MorningStrings.noServer,
        value: hasServer && ref.watch(aiStoriesProvider),
        onChanged: hasServer ? ref.read(aiStoriesProvider.notifier).set : null,
      );
    },
  ),
);
