import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/feedback/feedback_strings.dart';
import 'package:night_inn/features/feedback/game_feedback.dart';
import 'package:night_inn/features/settings/settings.dart';

/// Whether the game makes sounds. Rain, fire and the alarm have their own
/// settings.
final NotifierProvider<SettingNotifier<bool>, bool> soundEffectsProvider =
    settingProvider('feedback.sounds', true);

/// Whether the phone ticks under the finger, if its own settings allow it.
final NotifierProvider<SettingNotifier<bool>, bool> vibrationProvider =
    settingProvider('feedback.vibration', true);

final SettingsItem soundEffectsItem = _item(
  FeedbackStrings.sounds,
  FeedbackStrings.soundsDetail,
  soundEffectsProvider,
  (feedback) => unawaited(feedback.sampleSound()),
);

final SettingsItem vibrationItem = _item(
  FeedbackStrings.vibration,
  FeedbackStrings.vibrationDetail,
  vibrationProvider,
  (feedback) => feedback.sampleTick(),
);

SettingsItem _item(
  String title,
  String subtitle,
  NotifierProvider<SettingNotifier<bool>, bool> provider,
  void Function(GameFeedback feedback) sample,
) => SettingsItem(
  section: SettingsSection.feedback,
  builder: (_) => Consumer(
    builder: (_, ref, _) => PixelSwitchRow(
      title: title,
      subtitle: subtitle,
      value: ref.watch(provider),
      onChanged: (isOn) async {
        final feedback = ref.read(feedbackProvider);
        await ref.read(provider.notifier).set(isOn);
        // The touch itself came while it was still off.
        if (isOn) sample(feedback);
      },
    ),
  ),
);
