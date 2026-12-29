import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/features/home/home.dart';

const onboardingLocation = '/welcome';

/// The pages of the welcome, in order. Their names are saved on phones.
enum OnboardingStep { welcome, bedtime, apps, alarm, recording, privacy, ready }

/// Whether the user has been through the welcome or skipped it.
final NotifierProvider<SettingNotifier<bool>, bool> onboardingDoneProvider =
    settingProvider('onboarding.done', false);

/// The page to go on with, because Android may end the app while the user is
/// in the phone's settings.
final NotifierProvider<SettingNotifier<String>, String> onboardingStepProvider =
    settingProvider('onboarding.step', '');

/// Shows the welcome at the start of the app until it is done.
///
/// A night that is still open wins, because its screen opens a moment later.
final onboardingGuideProvider = Provider<void>((ref) {
  if (ref.read(onboardingDoneProvider)) return;
  ref.read(routerProvider).go(onboardingLocation);
});
