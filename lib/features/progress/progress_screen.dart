import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/progress/grade_marks.dart';
import 'package:night_inn/features/progress/progress_providers.dart';
import 'package:night_inn/features/progress/progress_strings.dart';
import 'package:night_inn/features/progress/sleep_chart.dart';
import 'package:night_inn/features/progress/streak_panel.dart';
import 'package:night_inn/features/progress/week_progress.dart';
import 'package:night_inn/features/progress/weeks_chart.dart';
import 'package:night_inn/features/sleep/sleep.dart';

/// The streak, one week night by night, and the weeks before it.
class ProgressScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Days may have passed while the app was hidden.
    _lifecycle = AppLifecycleListener(
      onShow: () => ref.invalidate(progressTimeProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keep showing the old values while new ones load.
    final streak = ref.watch(currentStreakProvider).value;
    final progress = ref.watch(progressProvider).value;
    return PixelScreen(
      title: ProgressStrings.title,
      child: streak == null || progress == null
          ? const SizedBox()
          : ListView(
              padding: const EdgeInsets.all(PixelMetrics.gapSmall),
              children: [
                StreakPanel(streak),
                const SizedBox(height: PixelMetrics.gap),
                if (progress.isEmpty)
                  const PixelPanel(child: PixelText(ProgressStrings.nothingYet))
                else ...[
                  _WeekPicker(progress),
                  const SizedBox(height: PixelMetrics.gapSmall),
                  _WeekPanel(progress),
                  const SizedBox(height: PixelMetrics.gap),
                  PixelPanel(
                    title: ProgressStrings.weekByWeek,
                    padding: _chartPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const PixelText(
                          ProgressStrings.weekByWeekHint,
                          color: NightPalette.textMuted,
                        ),
                        const SizedBox(height: PixelMetrics.gapSmall),
                        WeeksChart(progress.weeks),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

const _chartPadding = EdgeInsets.symmetric(
  horizontal: PixelMetrics.gapSmall,
  vertical: PixelMetrics.gap,
);

class _WeekPicker extends ConsumerWidget {
  const new(this.progress);

  final Progress progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monday = progress.week.monday;
    void go(int weeks) => ref
        .read(pickedWeekProvider.notifier)
        .show(monday.addDays(7 * weeks), newest: progress.newest);
    return Row(
      children: [
        PixelButton.icon(
          icon: PixelGlyph.left,
          semanticLabel: ProgressStrings.earlier,
          onPressed: progress.hasOlder ? () => go(-1) : null,
        ),
        Expanded(
          child: Semantics(
            container: true,
            header: true,
            liveRegion: true,
            child: PixelText(
              _name(monday),
              style: PixelTextStyle.label,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        PixelButton.icon(
          icon: PixelGlyph.right,
          semanticLabel: ProgressStrings.later,
          onPressed: progress.hasNewer ? () => go(1) : null,
        ),
      ],
    );
  }

  String _name(LocalDate monday) =>
      switch (progress.thisWeek.daysSince(monday)) {
        0 => ProgressStrings.thisWeek,
        7 => ProgressStrings.lastWeek,
        _ => ProgressStrings.week(monday),
      };
}

class _WeekPanel extends StatelessWidget {
  const new(this.progress);

  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final week = progress.week;
    final average = week.averageSleep;
    if (average == null) {
      return PixelPanel(
        child: PixelText(
          week.monday < progress.thisWeek
              ? ProgressStrings.emptyWeek
              : ProgressStrings.noNightYet,
        ),
      );
    }
    return PixelPanel(
      title: ProgressStrings.timeAsleep,
      padding: _chartPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SleepChart(week),
          const SizedBox(height: PixelMetrics.gap),
          _Fact(ProgressStrings.average, formatDuration(average)),
          _Fact(
            ProgressStrings.goodNights,
            ProgressStrings.countOf(week.goodDays, week.days),
          ),
          _Fact(
            ProgressStrings.onTime,
            ProgressStrings.countOf(week.onTimeNights, week.nights.length),
          ),
          if (progress.weekBefore.averageSleep case final before?)
            PixelText(_compare(average, before), color: NightPalette.textMuted),
          const SizedBox(height: PixelMetrics.gapSmall),
          for (final night in week.nights.reversed) ...[
            const PixelDivider(),
            _NightRow(night),
          ],
        ],
      ),
    );
  }

  static String _compare(Duration average, Duration before) {
    final change = average - before;
    if (change.abs() < const Duration(minutes: 5)) {
      return ProgressStrings.aboutTheSame;
    }
    final amount = formatDuration(change.abs());
    return change.isNegative
        ? ProgressStrings.less(amount)
        : ProgressStrings.more(amount);
  }
}

class _NightRow extends StatelessWidget {
  const new(this.night);

  final NightSummary night;

  @override
  Widget build(BuildContext context) => PixelListRow(
    title: ProgressStrings.night(night.date),
    subtitle: ProgressStrings.nightDetail(
      formatDuration(night.asleep),
      night.grade,
    ),
    leading: PixelSnap(child: GradeDots(night.grade)),
    trailing: const PixelIcon(PixelGlyph.right),
    onTap: () => context.push(morningLocation(night.id)),
  );
}

class _Fact extends StatelessWidget {
  const new(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: PixelText(label, color: NightPalette.textMuted)),
        const SizedBox(width: PixelMetrics.gapSmall),
        PixelText(value),
      ],
    ),
  );
}
