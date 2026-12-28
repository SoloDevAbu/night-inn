import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/sleep/sleep_format.dart';
import 'package:night_inn/features/sleep/sleep_strings.dart';

/// Picks a bedtime and wake time, and the nights they are for.
class PlanEditor extends ConsumerStatefulWidget {
  /// Changes [weekday] of [schedule], and others if the user adds them.
  const new({
    required SleepSchedule this.schedule,
    required int this.weekday,
    super.key,
    this.onSaved,
  });

  /// Makes the first schedule, the same for every night.
  const new first({super.key})
    : schedule = null,
      weekday = null,
      onSaved = null;

  final SleepSchedule? schedule;
  final int? weekday;
  final VoidCallback? onSaved;

  @override
  ConsumerState<PlanEditor> createState() => _PlanEditorState();
}

class _PlanEditorState extends ConsumerState<PlanEditor> {
  late WallTime _bedtime;
  late WallTime _wakeTime;
  late final Set<int> _weekdays;

  @override
  void initState() {
    super.initState();
    final plan = widget.schedule?.plans[widget.weekday];
    _bedtime = plan?.bedtime ?? WallTime(23, 0);
    _wakeTime = plan?.wakeTime ?? WallTime(7, 0);
    _weekdays = {?widget.weekday};
  }

  Future<void> _save() async {
    final plan = SleepPlan(bedtime: _bedtime, wakeTime: _wakeTime);
    final schedule = switch (widget.schedule) {
      null => SleepSchedule.everyDay(plan),
      final schedule => _weekdays.fold(
        schedule,
        (schedule, weekday) => schedule.withPlan(weekday, plan),
      ),
    };
    await ref.read(scheduleRepositoryProvider).save(schedule);
    if (mounted) widget.onSaved?.call();
  }

  void _toggle(int weekday) => setState(() {
    if (!_weekdays.remove(weekday)) _weekdays.add(weekday);
  });

  @override
  Widget build(BuildContext context) {
    final isFirst = widget.schedule == null;
    final problem = SleepPlan.check(bedtime: _bedtime, wakeTime: _wakeTime);
    final canSave = problem == null && (isFirst || _weekdays.isNotEmpty);
    return ListView(
      padding: const EdgeInsets.all(PixelMetrics.gapSmall),
      children: [
        if (isFirst) ...[
          const PixelText(SleepStrings.firstBedtimeHint),
          const SizedBox(height: PixelMetrics.gap),
        ],
        _TimePanel(
          title: SleepStrings.bedtime,
          time: _bedtime,
          onChanged: (time) => setState(() => _bedtime = time),
        ),
        const SizedBox(height: PixelMetrics.gapSmall),
        _TimePanel(
          title: SleepStrings.wakeTime,
          time: _wakeTime,
          onChanged: (time) => setState(() => _wakeTime = time),
        ),
        const SizedBox(height: PixelMetrics.gap),
        Semantics(
          liveRegion: problem != null,
          child: PixelText(
            problem == null
                ? SleepStrings.sleepLength(
                    formatDuration(_bedtime.until(_wakeTime)),
                  )
                : SleepStrings.planProblem(problem),
            color: problem == null ? NightPalette.text : NightPalette.lamp,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: PixelMetrics.gap),
        if (!isFirst) ...[
          PixelPanel(
            title: SleepStrings.onTheseNights,
            child: Wrap(
              spacing: PixelMetrics.gapSmall,
              runSpacing: PixelMetrics.gapSmall,
              children: [
                for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                  PixelButton(
                    label: SleepStrings.shortDay(day),
                    semanticLabel: SleepStrings.dayNight(day),
                    selected: _weekdays.contains(day),
                    kind: _weekdays.contains(day)
                        ? PixelButtonKind.primary
                        : PixelButtonKind.secondary,
                    onPressed: () => _toggle(day),
                  ),
              ],
            ),
          ),
          const SizedBox(height: PixelMetrics.gap),
        ],
        PixelButton(
          label: SleepStrings.save,
          onPressed: canSave ? _save : null,
        ),
      ],
    );
  }
}

class _TimePanel extends StatelessWidget {
  const new({required this.title, required this.time, required this.onChanged});

  final String title;
  final WallTime time;
  final ValueChanged<WallTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: title,
      child: PixelPanel(
        title: title,
        child: PixelTimePicker(
          hour: time.hour,
          minute: time.minute,
          onChanged: (hour, minute) => onChanged(WallTime(hour, minute)),
        ),
      ),
    );
  }
}
