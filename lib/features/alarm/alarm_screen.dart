import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/alarm/alarm_choices.dart';
import 'package:night_inn/features/alarm/alarm_status.dart';
import 'package:night_inn/features/alarm/alarm_strings.dart';
import 'package:night_inn/features/native/native.dart';

class AlarmScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOn = ref.watch(alarmOnProvider);
    final missing = ref.watch(missingAlarmPermissionsProvider).value ?? {};
    final silences = ref.watch(alarmSilencesProvider).value ?? {};
    return PixelScreen(
      title: AlarmStrings.title,
      child: ListView(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        children: [
          PixelPanel(
            child: PixelSwitchRow(
              title: AlarmStrings.isOn,
              subtitle: AlarmStrings.isOnDetail,
              value: isOn,
              onChanged: ref.read(alarmOnProvider.notifier).set,
            ),
          ),
          if (isOn) ...[
            if (missing.isNotEmpty) ...[
              const SizedBox(height: PixelMetrics.gap),
              _MissingPermissions(missing),
            ],
            if (silences.isNotEmpty) ...[
              const SizedBox(height: PixelMetrics.gap),
              PixelPanel(
                title: AlarmStrings.silenced,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final silence in silences)
                      PixelText(AlarmStrings.silence(silence)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: PixelMetrics.gap),
            const _Choices(),
          ],
        ],
      ),
    );
  }
}

class _MissingPermissions extends ConsumerWidget {
  const new(this.missing);

  final Set<AlarmPermission> missing;

  Future<void> _request(
    BuildContext context,
    WidgetRef ref,
    AlarmPermission permission,
  ) async {
    final alarm = ref.read(gentleAlarmProvider);
    final opened = await alarm.requestPermission(permission);
    if (!context.mounted) return;
    if (opened) {
      ref.invalidate(missingAlarmPermissionsProvider);
    } else {
      showPixelToast(context, AlarmStrings.cannotOpen);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = [
      for (final permission in AlarmPermission.values)
        if (missing.contains(permission)) permission,
    ];
    return PixelPanel(
      title: AlarmStrings.permissions,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, permission) in rows.indexed) ...[
            if (index > 0) const PixelDivider(),
            PixelListRow(
              title: AlarmStrings.permission(permission),
              subtitle: AlarmStrings.permissionDetail(permission),
              leading: const PixelIcon(
                PixelGlyph.warning,
                color: NightPalette.action,
              ),
              trailing: const PixelIcon(PixelGlyph.right),
              onTap: () => _request(context, ref, permission),
            ),
          ],
        ],
      ),
    );
  }
}

class _Choices extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PixelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ChoiceSlider(
            label: AlarmStrings.ramp,
            choice: alarmRampProvider,
            min: 1,
            max: 5,
            describe: AlarmStrings.minutes,
          ),
          _ChoiceSlider(
            label: AlarmStrings.maxSnoozes,
            choice: alarmMaxSnoozesProvider,
            min: 0,
            max: 5,
            describe: AlarmStrings.times,
          ),
          if (ref.watch(alarmMaxSnoozesProvider) > 0)
            _ChoiceSlider(
              label: AlarmStrings.snoozeLength,
              choice: alarmSnoozeProvider,
              min: 3,
              max: 15,
              describe: AlarmStrings.minutes,
            ),
          PixelSwitchRow(
            title: AlarmStrings.vibrate,
            subtitle: AlarmStrings.vibrateDetail,
            value: ref.watch(alarmVibrateProvider),
            onChanged: ref.read(alarmVibrateProvider.notifier).set,
          ),
          const PixelDivider(),
          const Padding(
            padding: EdgeInsets.all(PixelMetrics.gapSmall),
            child: PixelText(
              AlarmStrings.volumeHint,
              color: NightPalette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Follows the finger, and saves when it lets go.
class _ChoiceSlider extends ConsumerStatefulWidget {
  const new({
    required this.label,
    required this.choice,
    required this.min,
    required this.max,
    required this.describe,
  });

  final String label;
  final NotifierProvider<SettingNotifier<int>, int> choice;
  final int min;
  final int max;
  final String Function(int value) describe;

  @override
  ConsumerState<_ChoiceSlider> createState() => _ChoiceSliderState();
}

class _ChoiceSliderState extends ConsumerState<_ChoiceSlider> {
  int? _dragged;

  Future<void> _save(double value) async {
    try {
      await ref.read(widget.choice.notifier).set(value.round());
    } finally {
      if (mounted) setState(() => _dragged = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(widget.choice);
    final value = _dragged ?? saved;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PixelMetrics.gapSmall),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The slider reads both out.
          ExcludeSemantics(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: PixelMetrics.gap,
              children: [
                PixelText(widget.label, style: PixelTextStyle.label),
                PixelText(
                  widget.describe(value),
                  color: NightPalette.textMuted,
                ),
              ],
            ),
          ),
          PixelSlider(
            semanticLabel: widget.label,
            value: value.toDouble(),
            min: widget.min.toDouble(),
            max: widget.max.toDouble(),
            divisions: widget.max - widget.min,
            formatValue: (value) => widget.describe(value.round()),
            onChanged: (value) => setState(() => _dragged = value.round()),
            onChangeEnd: _save,
          ),
        ],
      ),
    );
  }
}
