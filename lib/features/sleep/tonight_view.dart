import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/permissions/permissions.dart';
import 'package:night_inn/features/sleep/inn_scene.dart';
import 'package:night_inn/features/sleep/night_keeper.dart';
import 'package:night_inn/features/sleep/sleep_format.dart';
import 'package:night_inn/features/sleep/sleep_routes.dart';
import 'package:night_inn/features/sleep/sleep_strings.dart';

/// The next night, and the button that opens the inn for it.
class TonightView extends ConsumerWidget {
  const new({
    required this.plan,
    required this.recent,
    required this.now,
    super.key,
  });

  final PlannedNight plan;
  final List<NightRecord> recent;
  final DateTime now;

  /// The same night, if it was closed before it was over. Follows the rule of
  /// `NightRepository.open`, so the button does what it says.
  Night? get _paused => recent
      .where(
        (record) =>
            record.result == null &&
            record.night.plan.date == plan.date &&
            record.night.plan.bedtime.isBefore(plan.wakeTime) &&
            plan.bedtime.isBefore(record.night.plan.wakeTime),
      )
      .firstOrNull
      ?.night;

  Night? get _last =>
      recent.where((record) => record.night.canSettle(now)).lastOrNull?.night;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    // Read now, because this view may be gone when the dialog closes.
    final keeper = ref.read(nightKeeperProvider);
    final countsFrom = plan.bedtime.subtract(Night.earlyBed);
    if (_paused == null && now.isBefore(countsFrom)) {
      final confirmed = await showPixelConfirm(
        context: context,
        title: SleepStrings.earlyTitle,
        message: SleepStrings.earlyMessage(
          formatTime(context, plan.localBedtime),
          formatInstant(context, countsFrom, plan.bedtimeOffset),
        ),
        confirmLabel: SleepStrings.openInn,
        cancelLabel: SleepStrings.cancel,
      );
      if (!confirmed) return;
    }
    // Nobody who only goes back to sleep wants to be asked anything.
    if (_paused == null && context.mounted) await askBeforeNight(context, ref);
    await keeper.open();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The old plan, because that is what a night is reopened with.
    final paused = _paused;
    final plan = paused?.plan ?? this.plan;
    // Where the phone is now, which may not be where the night started.
    final zone = ref.watch(timeZoneProvider);
    String local(DateTime utc) =>
        formatInstant(context, utc, zone.offsetAt(utc));
    final wakeTime = local(plan.wakeTime);
    final last = _last;
    return ListView(
      padding: const EdgeInsets.all(PixelMetrics.gapSmall),
      children: [
        InnScene.night(
          progress:
              now.difference(plan.bedtime).inSeconds / plan.length.inSeconds,
        ),
        const SizedBox(height: PixelMetrics.gap),
        PixelText(
          SleepStrings.fromTo(local(plan.bedtime), wakeTime),
          style: PixelTextStyle.title,
          color: NightPalette.moon,
          textAlign: TextAlign.center,
        ),
        PixelText(
          paused == null
              ? _countdown()
              : plan.wakeTime.isAfter(now)
              ? SleepStrings.pausedHint(wakeTime)
              : SleepStrings.pausedLate,
          color: NightPalette.textMuted,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: PixelMetrics.gap),
        PixelButton(
          label: paused == null ? SleepStrings.openInn : SleepStrings.reopen,
          icon: PixelGlyph.moon,
          onPressed: () => _open(context, ref),
        ),
        const SizedBox(height: PixelMetrics.gap),
        PixelPanel(
          padding: const EdgeInsets.all(PixelMetrics.gapSmall),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (last != null) ...[
                PixelListRow(
                  title: this.plan.date.daysSince(last.plan.date) > 1
                      ? SleepStrings.dayNight(last.plan.date.weekday)
                      : SleepStrings.lastNight,
                  subtitle: SleepStrings.slept(formatDuration(last.timeAsleep)),
                  trailing: const PixelIcon(PixelGlyph.right),
                  onTap: () => context.push(morningLocation(last.id)),
                ),
                const PixelDivider(),
              ],
              PixelListRow(
                title: SleepStrings.change,
                trailing: const PixelIcon(PixelGlyph.right),
                onTap: () => context.push(bedtimesLocation),
              ),
              const PixelDivider(),
              const AlarmNotice(),
              const PermissionsNotice(),
            ],
          ),
        ),
      ],
    );
  }

  String _countdown() {
    const minute = Duration(minutes: 1);
    final left = plan.bedtime.difference(now);
    if (left > Duration.zero) {
      // Rounded up, so it reaches the bedtime and not a minute before.
      final rounded =
          minute * (left.inMicroseconds / minute.inMicroseconds).ceil();
      return SleepStrings.bedtimeIn(formatDuration(rounded));
    }
    if (left.abs() < minute) return SleepStrings.bedtimeNow;
    return SleepStrings.pastBedtime(formatDuration(left.abs()));
  }
}
