import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/attacks/attacks.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/sleep/inn_scene.dart';
import 'package:night_inn/features/sleep/night_keeper.dart';
import 'package:night_inn/features/sleep/sleep_format.dart';
import 'package:night_inn/features/sleep/sleep_strings.dart';

/// What the user sees while the inn is open.
class NightModeView extends ConsumerWidget {
  const new({required this.night, required this.now, super.key});

  final Night night;
  final DateTime now;

  /// Whether getting up now ends the night.
  bool get _isMorning =>
      !now.isBefore(night.plan.wakeTime.subtract(Night.earlyWake));

  /// Where the phone is now, like the clock above it, even if the night started
  /// somewhere else.
  String _wakeTime(BuildContext context, WidgetRef ref) {
    final wakeTime = night.plan.wakeTime;
    final zone = ref.watch(timeZoneProvider);
    return formatInstant(context, wakeTime, zone.offsetAt(wakeTime));
  }

  Future<void> _close(
    BuildContext context,
    WidgetRef ref,
    String wakeTime,
  ) async {
    // Read now, because this view may be gone when the dialog closes.
    final keeper = ref.read(nightKeeperProvider);
    if (!_isMorning) {
      final confirmed = await showPixelConfirm(
        context: context,
        title: SleepStrings.closeTitle,
        message: SleepStrings.closeMessage(wakeTime),
        confirmLabel: SleepStrings.closeInn,
        cancelLabel: SleepStrings.keepOpen,
      );
      if (!confirmed) return;
    }
    await keeper.close(night.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = night.plan;
    final wakeTime = _wakeTime(context, ref);
    final left = plan.wakeTime.difference(now);
    final isOver = left <= Duration.zero;
    return ListView(
      padding: const EdgeInsets.all(PixelMetrics.gapSmall),
      children: [
        if (isOver)
          const InnScene.morning()
        else
          InnScene.night(
            progress:
                now.difference(plan.bedtime).inSeconds / plan.length.inSeconds,
          ),
        const SizedBox(height: PixelMetrics.gap),
        PixelText(
          formatInstant(
            context,
            now,
            ref.watch(timeZoneProvider).offsetAt(now),
          ),
          style: PixelTextStyle.display,
          color: NightPalette.moon,
          textAlign: TextAlign.center,
        ),
        PixelText(
          isOver
              ? SleepStrings.goodMorningKeeper
              : _isMorning
              ? SleepStrings.almostMorning
              : SleepStrings.sleepWell,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: PixelMetrics.gap),
        MonsterNotice(
          isMorning: isOver,
          margin: const EdgeInsets.only(bottom: PixelMetrics.gap),
        ),
        if (!isOver) ...[
          PixelPanel(
            child: Column(
              children: [
                PixelText(
                  SleepStrings.wakeAt(wakeTime),
                  style: PixelTextStyle.label,
                  textAlign: TextAlign.center,
                ),
                PixelText(
                  SleepStrings.timeLeft(formatDuration(left)),
                  color: NightPalette.textMuted,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: PixelMetrics.gap),
        ],
        // Opened after the wake time, a night needs no alarm.
        if (ref.watch(alarmKeeperProvider).value !=
            AlarmScheduling.alreadyPassed) ...[
          const PixelPanel(
            padding: EdgeInsets.all(PixelMetrics.gapSmall),
            child: AlarmNotice(),
          ),
          const SizedBox(height: PixelMetrics.gap),
        ],
        PixelButton(
          label: _isMorning ? SleepStrings.wake : SleepStrings.closeInn,
          kind: _isMorning
              ? PixelButtonKind.primary
              : PixelButtonKind.secondary,
          onPressed: () => _close(context, ref, wakeTime),
        ),
        if (ref.watch(nightBlockingProvider).canUnlock) ...[
          const SizedBox(height: PixelMetrics.gap),
          const EmergencyUnlockButton(),
        ],
      ],
    );
  }
}
