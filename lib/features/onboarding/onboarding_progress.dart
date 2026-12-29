import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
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
/// Whoever set up the inn without it does not need it any more. That is only
/// known a moment later, so they see it for that moment, once. A night that is
/// open or just over wins, because its screen also opens a moment later.
final onboardingGuideProvider = FutureProvider<void>((ref) async {
  if (ref.read(onboardingDoneProvider)) return;
  final router = ref.read(routerProvider)..go(onboardingLocation);
  // Further in, the bedtime may come from the welcome itself.
  final step = ref.read(onboardingStepProvider);
  if (step.isNotEmpty && step != OnboardingStep.welcome.name) return;
  if (await ref.read(scheduleRepositoryProvider).load() == null) return;
  if (!ref.mounted) return;
  // The user is faster than that only if the phone is very slow.
  if (ref.read(onboardingStepProvider) != step) return;
  await ref.read(onboardingDoneProvider.notifier).set(true);
  if (router.routeInformationProvider.value.uri.path == onboardingLocation) {
    router.go('/');
  }
}, retry: (_, _) => null);
