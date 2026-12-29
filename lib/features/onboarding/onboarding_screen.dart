import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/onboarding/onboarding_pages.dart';
import 'package:night_inn/features/onboarding/onboarding_progress.dart';
import 'package:night_inn/features/onboarding/onboarding_strings.dart';

/// Leads a new innkeeper to their first night, one choice at a time. Every page
/// can be passed without saying yes to anything.
class OnboardingScreen extends ConsumerStatefulWidget {
  const new({required this.scene, super.key});

  /// The picture on the first page.
  final Widget scene;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  /// Kept here and not read back from the setting, so that the welcome goes on
  /// even if the phone cannot save.
  late OnboardingStep _step;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(onboardingStepProvider);
    _step = OnboardingStep.values.firstWhere(
      (step) => step.name == saved,
      orElse: () => OnboardingStep.welcome,
    );
  }

  void _show(OnboardingStep step) {
    setState(() => _step = step);
    unawaited(ref.read(onboardingStepProvider.notifier).set(step.name));
  }

  /// Does nothing if the user has already left [from], such as by going back
  /// while a question was open.
  void _next(OnboardingStep from) {
    if (!mounted || _step != from) return;
    _show(OnboardingStep.values[from.index + 1]);
  }

  Future<void> _finish({bool skipped = false}) async {
    final telemetry = ref.read(telemetryProvider);
    try {
      await ref.read(onboardingDoneProvider.notifier).set(true);
      if (!skipped) telemetry.track(const AnalyticsEvent.onboardingFinished());
    } finally {
      if (mounted) context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = _step;
    void next() => _next(step);
    return PopScope(
      canPop: step.index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _show(OnboardingStep.values[step.index - 1]);
      },
      child: PixelScreen(
        // Each page is announced, and starts at its top.
        key: ValueKey(step),
        title: switch (step) {
          OnboardingStep.welcome => OnboardingStrings.welcomeTitle,
          OnboardingStep.bedtime => OnboardingStrings.bedtimeTitle,
          OnboardingStep.apps => OnboardingStrings.appsTitle,
          OnboardingStep.alarm => OnboardingStrings.alarmTitle,
          OnboardingStep.recording => OnboardingStrings.recordingTitle,
          OnboardingStep.privacy => OnboardingStrings.privacyTitle,
          OnboardingStep.ready => OnboardingStrings.readyTitle,
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PixelMetrics.gapSmall,
              ),
              child: PixelProgressBar(
                value: (step.index + 1) / OnboardingStep.values.length,
                semanticLabel: OnboardingStrings.progress(
                  step.index + 1,
                  OnboardingStep.values.length,
                ),
                color: NightPalette.lamp,
              ),
            ),
            Expanded(
              child: switch (step) {
                OnboardingStep.welcome => WelcomePage(
                  scene: widget.scene,
                  onNext: next,
                  onSkip: () => _finish(skipped: true),
                ),
                OnboardingStep.bedtime => BedtimePage(onNext: next),
                OnboardingStep.apps => AppsPage(onNext: next),
                OnboardingStep.alarm => AlarmPage(onNext: next),
                OnboardingStep.recording => RecordingPage(onNext: next),
                OnboardingStep.privacy => PrivacyPage(onNext: next),
                OnboardingStep.ready => ReadyPage(onDone: _finish),
              },
            ),
          ],
        ),
      ),
    );
  }
}
