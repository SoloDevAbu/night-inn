import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/sleep/plan_editor.dart';
import 'package:night_inn/features/sleep/sleep_format.dart';
import 'package:night_inn/features/sleep/sleep_providers.dart';
import 'package:night_inn/features/sleep/sleep_routes.dart';
import 'package:night_inn/features/sleep/sleep_strings.dart';

/// Bedtime and wake time for each night of the week.
class BedtimesScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(sleepScheduleProvider);
    final isOpen = ref.watch(openNightProvider).value != null;
    if (schedule case AsyncData(value: null)) {
      return const PixelScreen(
        title: SleepStrings.firstBedtimeTitle,
        child: PlanEditor.first(),
      );
    }
    final plans = schedule.value?.plans;
    return PixelScreen(
      title: SleepStrings.bedtimes,
      child: ListView(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        children: [
          const PixelText(
            SleepStrings.bedtimesHint,
            color: NightPalette.textMuted,
          ),
          if (isOpen) const PixelText(SleepStrings.openNightKeepsPlan),
          const SizedBox(height: PixelMetrics.gap),
          if (plans != null)
            PixelPanel(
              padding: const EdgeInsets.all(PixelMetrics.gapSmall),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (
                    var day = DateTime.monday;
                    day <= DateTime.sunday;
                    day++
                  ) ...[
                    if (day > DateTime.monday) const PixelDivider(),
                    PixelListRow(
                      title: SleepStrings.day(day),
                      subtitle: formatPlan(context, plans[day]!),
                      trailing: const PixelIcon(PixelGlyph.right),
                      onTap: () => context.push('$bedtimesLocation/$day'),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Changes the times of one night of the week.
class BedtimeScreen extends ConsumerWidget {
  const new({required this.weekday, super.key});

  final int weekday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PixelScreen(
      title: SleepStrings.dayNight(weekday),
      child: switch (ref.watch(sleepScheduleProvider)) {
        AsyncData(:final value?) => PlanEditor(
          schedule: value,
          weekday: weekday,
          onSaved: () => context.pop(),
        ),
        AsyncData() => const PlanEditor.first(),
        _ => const SizedBox(),
      },
    );
  }
}
