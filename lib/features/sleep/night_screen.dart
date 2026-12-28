import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/sleep/minute_builder.dart';
import 'package:night_inn/features/sleep/night_keeper.dart';
import 'package:night_inn/features/sleep/night_mode_view.dart';
import 'package:night_inn/features/sleep/plan_editor.dart';
import 'package:night_inn/features/sleep/sleep_providers.dart';
import 'package:night_inn/features/sleep/sleep_strings.dart';
import 'package:night_inn/features/sleep/tonight_view.dart';

/// Leads through the night: choosing a bedtime the first time, opening the inn,
/// and closing it again.
class NightScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MinuteBuilder(
      // Ends a forgotten night, even if this screen stays on.
      onMinute: ref.read(nightKeeperProvider).tend,
      builder: (context, now) {
        final today = ref.watch(timeZoneProvider).dateAt(now);
        final open = ref.watch(openNightProvider);
        final schedule = ref.watch(sleepScheduleProvider);
        final lastSettled = ref.watch(lastSettledNightProvider);
        final recent = ref.watch(recentNightsProvider(today));

        if (open.value case final night?) {
          return PixelScreen(
            title: SleepStrings.inn,
            child: NightModeView(night: night, now: now),
          );
        }
        if (!open.hasValue ||
            !schedule.hasValue ||
            !lastSettled.hasValue ||
            !recent.hasValue) {
          return const PixelScreen(
            title: SleepStrings.tonight,
            child: SizedBox(),
          );
        }
        return switch (schedule.requireValue) {
          null => const PixelScreen(
            title: SleepStrings.firstBedtimeTitle,
            child: PlanEditor.first(),
          ),
          final schedule => PixelScreen(
            title: SleepStrings.tonight,
            child: TonightView(
              plan: schedule.currentOrNext(
                now,
                ref.watch(timeZoneProvider),
                lastSettled: lastSettled.requireValue,
              ),
              recent: recent.requireValue,
              now: now,
            ),
          ),
        };
      },
    );
  }
}
