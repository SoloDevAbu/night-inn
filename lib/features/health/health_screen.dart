import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_health/ni_health.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/health/health_settings.dart';
import 'package:night_inn/features/health/health_status.dart';
import 'package:night_inn/features/health/health_strings.dart';
import 'package:night_inn/features/health/night_saver.dart';
import 'package:night_inn/features/native/native.dart';

class HealthScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(healthStatusProvider);
    final canRead =
        status.value?.granted?.contains(HealthPermission.readSleep) ?? false;
    return PixelScreen(
      title: HealthStrings.title,
      child: ListView(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        children: [
          PixelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PixelText(HealthStrings.intro),
                const SizedBox(height: PixelMetrics.gap),
                switch (status) {
                  AsyncValue(
                    value: (
                      availability: HealthAvailability.available,
                      :final granted?,
                    ),
                  ) =>
                    _Choices(granted),
                  AsyncValue(
                    value: (
                      availability: HealthAvailability.needsInstall,
                      granted: _,
                    ),
                  ) =>
                    const _Install(),
                  AsyncValue(
                    value: (
                      availability: HealthAvailability.unsupported,
                      granted: _,
                    ),
                  ) =>
                    const PixelText(HealthStrings.unsupported),
                  // It did not say what is allowed, or failed altogether.
                  AsyncValue(hasValue: true) || AsyncError() => _Message(
                    text: HealthStrings.statusFailed,
                    action: HealthStrings.tryAgain,
                    onAction: () => ref.invalidate(healthStatusProvider),
                  ),
                  _ => const PixelText(HealthStrings.loading),
                },
              ],
            ),
          ),
          if (canRead && ref.watch(showOtherSleepProvider)) ...[
            const SizedBox(height: PixelMetrics.gap),
            const PixelPanel(
              title: HealthStrings.othersTitle,
              child: _OtherSleep(),
            ),
          ],
          const SizedBox(height: PixelMetrics.gap),
          PixelPanel(
            child: PixelListRow(
              title: HealthStrings.privacy,
              subtitle: HealthStrings.privacyDetail,
              trailing: const PixelIcon(PixelGlyph.right),
              onTap: () => context.push('/health/privacy'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const new({required this.text, required this.action, required this.onAction});

  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PixelText(text),
      const SizedBox(height: PixelMetrics.gap),
      PixelButton(label: action, onPressed: onAction),
    ],
  );
}

class _Install extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Message(
    text: HealthStrings.needsInstall,
    action: HealthStrings.install,
    onAction: () async {
      final opened = await ref.read(sleepHealthProvider).openInstallPage();
      if (!opened && context.mounted) {
        showPixelToast(context, HealthStrings.installFailed);
      }
    },
  );
}

class _Choices extends ConsumerWidget {
  const new(this.granted);

  final Set<HealthPermission> granted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The choice itself is turned off when its permission is gone, but that
    // takes a moment.
    Widget choice(
      String title,
      String detail,
      NotifierProvider<SettingNotifier<bool>, bool> setting,
      HealthPermission permission,
    ) => PixelSwitchRow(
      title: title,
      subtitle: detail,
      value: ref.watch(setting) && granted.contains(permission),
      onChanged: (on) => on
          ? _turnOn(context, ref, setting, permission)
          : ref.read(setting.notifier).set(false),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        choice(
          HealthStrings.saveNights,
          HealthStrings.saveNightsDetail,
          saveNightsProvider,
          HealthPermission.writeSleep,
        ),
        const PixelDivider(),
        choice(
          HealthStrings.showOthers,
          HealthStrings.showOthersDetail,
          showOtherSleepProvider,
          HealthPermission.readSleep,
        ),
        if (granted.contains(HealthPermission.writeSleep)) ...[
          const PixelDivider(),
          PixelListRow(
            title: HealthStrings.delete,
            subtitle: HealthStrings.deleteDetail,
            onTap: () => _delete(context, ref),
          ),
        ],
      ],
    );
  }

  Future<void> _turnOn(
    BuildContext context,
    WidgetRef ref,
    NotifierProvider<SettingNotifier<bool>, bool> setting,
    HealthPermission permission,
  ) async {
    // Read now, because this screen may be gone when the user has answered.
    final choice = ref.read(setting.notifier);
    final health = ref.read(sleepHealthProvider);
    final grants = await health.requestPermissions({permission});
    final isAllowed =
        grants is HealthGranted && grants.permissions.contains(permission);
    if (isAllowed) await choice.set(true);
    if (!context.mounted) return;
    ref.invalidate(healthStatusProvider);
    if (isAllowed) return;
    if (grants is HealthGrantsFailed) {
      showPixelToast(context, HealthStrings.statusFailed);
      return;
    }

    // The phone stops asking after two refusals, so show another way.
    final open = await showPixelConfirm(
      context: context,
      title: HealthStrings.refusedTitle,
      message: HealthStrings.refused,
      confirmLabel: HealthStrings.openSettings,
      cancelLabel: HealthStrings.notNow,
    );
    if (open && !await health.openSettings() && context.mounted) {
      showPixelToast(context, HealthStrings.settingsFailed);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final saver = ref.read(nightSaverProvider);
    final confirmed = await showPixelConfirm(
      context: context,
      title: HealthStrings.deleteTitle,
      message: HealthStrings.deleteMessage,
      confirmLabel: HealthStrings.deleteConfirm,
      isDanger: true,
    );
    if (!confirmed) return;
    final problem = await saver.deleteAll();
    if (!context.mounted) return;
    showPixelToast(
      context,
      problem == null ? HealthStrings.deleted : HealthStrings.deleteFailed,
    );
  }
}

class _OtherSleep extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zone = ref.watch(timeZoneProvider);
    return switch (ref.watch(otherSleepProvider)) {
      AsyncValue(value: HealthSleep(:final sessions)) =>
        sessions.isEmpty
            ? const PixelText(HealthStrings.othersNone)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final session in sessions)
                    PixelText(
                      HealthStrings.session(
                        session.end.add(
                          session.endOffset ?? zone.offsetAt(session.end),
                        ),
                        session.asleep,
                      ),
                    ),
                ],
              ),
      AsyncValue(value: HealthReadFailed()) || AsyncError() => _Message(
        text: HealthStrings.othersFailed,
        action: HealthStrings.tryAgain,
        onAction: () => ref.invalidate(otherSleepProvider),
      ),
      _ => const PixelText(HealthStrings.loading),
    };
  }
}
