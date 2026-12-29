import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/morning/morning.dart';
import 'package:night_inn/features/onboarding/onboarding_strings.dart';
import 'package:night_inn/features/permissions/permissions.dart';
import 'package:night_inn/features/privacy/privacy.dart';
import 'package:night_inn/features/recording/recording.dart';
import 'package:night_inn/features/settings/settings.dart';
import 'package:night_inn/features/sleep/sleep.dart';
import 'package:night_inn/features/telemetry/telemetry.dart';

/// What the innkeeper says, the choices, and the buttons below them.
class _Page extends StatelessWidget {
  const new({
    required this.says,
    required this.actions,
    this.children = const [],
  });

  final String says;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(PixelMetrics.gapSmall),
    children: [
      SpeechBubble(
        portrait: const InnkeeperPortrait(),
        child: PixelText(says, color: SpeechBubble.ink),
      ),
      for (final child in children) ...[
        const SizedBox(height: PixelMetrics.gap),
        child,
      ],
      const SizedBox(height: PixelMetrics.gap),
      for (final (index, action) in actions.indexed) ...[
        if (index > 0) const SizedBox(height: PixelMetrics.gapSmall),
        action,
      ],
    ],
  );
}

class _Rows extends StatelessWidget {
  const new(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => PixelPanel(
    padding: const EdgeInsets.all(PixelMetrics.gapSmall),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, row) in rows.indexed) ...[
          if (index > 0) const PixelDivider(),
          row,
        ],
      ],
    ),
  );
}

class WelcomePage extends StatelessWidget {
  const new({
    required this.scene,
    required this.onNext,
    required this.onSkip,
    super.key,
  });

  static const _sceneHeight = 200.0;

  final Widget scene;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) => _Page(
    says: OnboardingStrings.welcome,
    actions: [
      PixelButton(label: OnboardingStrings.begin, onPressed: onNext),
      PixelButton(
        label: OnboardingStrings.skip,
        kind: PixelButtonKind.secondary,
        onPressed: onSkip,
      ),
    ],
    children: [
      SizedBox(
        height: _sceneHeight,
        child: ClipRect(child: scene),
      ),
      _Rows([
        const PixelListRow(
          title: OnboardingStrings.guests,
          subtitle: OnboardingStrings.guestsDetail,
          leading: PixelIcon(PixelGlyph.moon, color: NightPalette.moon),
        ),
        const PixelListRow(
          title: OnboardingStrings.monsters,
          subtitle: OnboardingStrings.monstersDetail,
          leading: PixelIcon(PixelGlyph.warning, color: NightPalette.action),
        ),
        const PixelListRow(
          title: OnboardingStrings.safe,
          subtitle: OnboardingStrings.safeDetail,
          leading: PixelIcon(PixelGlyph.check, color: NightPalette.good),
        ),
        innNameItem.builder(context),
      ]),
    ],
  );
}

class BedtimePage extends ConsumerWidget {
  const new({required this.onNext, super.key});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(
    sleepScheduleProvider,
  )) {
    AsyncData(value: null) => PlanEditor.first(onSaved: onNext),
    AsyncData(:final value?) => _Page(
      says: OnboardingStrings.bedtimeKnown,
      actions: [PixelButton(label: OnboardingStrings.next, onPressed: onNext)],
      children: [
        _Rows([
          PixelListRow(
            title: OnboardingStrings.bedtimeChange,
            subtitle: switch (value.plans.values.toSet()) {
              final plans when plans.length == 1 => formatPlan(
                context,
                plans.single,
              ),
              _ => null,
            },
            trailing: const PixelIcon(PixelGlyph.right),
            onTap: () => context.push(bedtimesLocation),
          ),
        ]),
      ],
    ),
    // The app reports it. The night screen asks again.
    AsyncError() => _Page(
      says: OnboardingStrings.readyNoBedtime,
      actions: [PixelButton(label: OnboardingStrings.next, onPressed: onNext)],
    ),
    _ => const SizedBox(),
  };
}

class AppsPage extends ConsumerWidget {
  const new({required this.onNext, super.key});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(chosenAppsProvider).length;
    void choose() => chooseAppsToBlock(context, ref);
    return _Page(
      says: OnboardingStrings.apps,
      actions: count == 0
          ? [
              PixelButton(
                label: OnboardingStrings.appsChoose,
                onPressed: choose,
              ),
              PixelButton(
                label: OnboardingStrings.notNow,
                kind: PixelButtonKind.secondary,
                onPressed: onNext,
              ),
            ]
          : [
              PixelButton(
                label: OnboardingStrings.next,
                onPressed: () async {
                  await askForPermissions(context, ref, const {
                    InnPermission.usageAccess,
                    InnPermission.overlay,
                  });
                  onNext();
                },
              ),
              PixelButton(
                label: OnboardingStrings.appsChange,
                kind: PixelButtonKind.secondary,
                onPressed: choose,
              ),
            ],
      children: [
        if (count > 0)
          PixelText(
            OnboardingStrings.appsChosen(count),
            style: PixelTextStyle.label,
            textAlign: TextAlign.center,
          ),
        const PixelText(
          OnboardingStrings.appsUnlock,
          color: NightPalette.textMuted,
        ),
      ],
    );
  }
}

class AlarmPage extends ConsumerWidget {
  const new({required this.onNext, super.key});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Page(
    says: OnboardingStrings.alarm,
    actions: [
      PixelButton(
        label: OnboardingStrings.next,
        onPressed: () async {
          if (ref.read(alarmOnProvider)) {
            await askForPermissions(context, ref, const {
              InnPermission.exactAlarms,
              InnPermission.notifications,
            });
          }
          onNext();
        },
      ),
    ],
    children: [
      _Rows([
        PixelSwitchRow(
          title: OnboardingStrings.alarmSwitch,
          subtitle: OnboardingStrings.alarmDetail,
          value: ref.watch(alarmOnProvider),
          onChanged: ref.read(alarmOnProvider.notifier).set,
        ),
      ]),
    ],
  );
}

class RecordingPage extends ConsumerWidget {
  const new({required this.onNext, super.key});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOn = ref.watch(recordingEnabledProvider);
    return _Page(
      says: isOn ? OnboardingStrings.recordingOn : OnboardingStrings.recording,
      actions: [
        PixelButton(label: OnboardingStrings.next, onPressed: onNext),
        // Its screen explains everything and asks before it turns anything on.
        PixelButton(
          label: isOn
              ? OnboardingStrings.recordingChange
              : OnboardingStrings.recordingOpen,
          kind: PixelButtonKind.secondary,
          onPressed: () => context.push('/recording'),
        ),
      ],
      children: const [PixelText(OnboardingStrings.recordingPrivacy)],
    );
  }
}

class PrivacyPage extends ConsumerWidget {
  const new({required this.onNext, super.key});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Page(
    says: OnboardingStrings.privacy,
    actions: [PixelButton(label: OnboardingStrings.next, onPressed: onNext)],
    children: [
      _Rows([
        shareUsageItem.builder(context),
        shareCrashesItem.builder(context),
        privacyItem.builder(context),
      ]),
      if (ref.watch(accountKeeperProvider) is! NoServer)
        const PixelText(
          OnboardingStrings.privacyInn,
          color: NightPalette.textMuted,
        ),
    ],
  );
}

class ReadyPage extends ConsumerWidget {
  const new({required this.onDone, super.key});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref
        .watch(timeZoneProvider)
        .dateAt(ref.watch(clockProvider)());
    final plan = ref.watch(sleepScheduleProvider).value?.plans[today.weekday];
    return _Page(
      says: plan == null
          ? OnboardingStrings.readyNoBedtime
          : OnboardingStrings.ready(formatTime(context, plan.bedtime)),
      actions: [PixelButton(label: OnboardingStrings.toInn, onPressed: onDone)],
      children: const [
        PixelText(OnboardingStrings.readyMorning, textAlign: TextAlign.center),
      ],
    );
  }
}
