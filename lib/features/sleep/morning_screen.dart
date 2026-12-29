import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/features/sleep/inn_scene.dart';
import 'package:night_inn/features/sleep/sleep_format.dart';
import 'package:night_inn/features/sleep/sleep_providers.dart';
import 'package:night_inn/features/sleep/sleep_routes.dart';
import 'package:night_inn/features/sleep/sleep_strings.dart';

/// How a night went.
class MorningScreen extends ConsumerWidget {
  const new({required this.nightId, required this.parts, super.key});

  final String nightId;
  final List<MorningPart> parts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PixelScreen(
      title: SleepStrings.morning,
      child: switch (ref.watch(nightRecordProvider(nightId))) {
        AsyncData(:final value?) when !value.night.isOpen => _Result(
          value,
          parts,
        ),
        AsyncData() => const Padding(
          padding: EdgeInsets.all(PixelMetrics.gap),
          child: PixelText(SleepStrings.noNight),
        ),
        _ => const SizedBox(),
      },
    );
  }
}

class _Result extends StatelessWidget {
  const new(this.record, this.parts);

  final NightRecord record;
  final List<MorningPart> parts;

  @override
  Widget build(BuildContext context) {
    final NightRecord(:night, :result) = record;
    // Once a night is settled, its saved result is the one that counts.
    final score = result?.score ?? NightScore.of(night);
    final grade = result?.grade ?? score.grade;
    final plan = night.plan;
    return ListView(
      padding: const EdgeInsets.all(PixelMetrics.gapSmall),
      children: [
        const InnScene.morning(),
        const SizedBox(height: PixelMetrics.gap),
        _Moons(grade),
        const SizedBox(height: PixelMetrics.gapSmall),
        PixelText(
          SleepStrings.grade(grade),
          style: PixelTextStyle.title,
          color: NightPalette.moon,
          textAlign: TextAlign.center,
        ),
        PixelText(SleepStrings.gradeDetail(grade), textAlign: TextAlign.center),
        const SizedBox(height: PixelMetrics.gap),
        for (final part in parts) ...[
          part(record),
          const SizedBox(height: PixelMetrics.gap),
        ],
        PixelPanel(
          title: SleepStrings.timeAsleep,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PixelText(
                formatDuration(night.timeAsleep),
                style: PixelTextStyle.display,
                color: NightPalette.lamp,
              ),
              _Fact(
                SleepStrings.opened,
                formatInstant(context, night.openedAt, plan.bedtimeOffset),
              ),
              _Fact(
                SleepStrings.closed,
                formatInstant(context, night.closedAt!, plan.wakeOffset),
              ),
              _Fact(
                SleepStrings.wentToBed,
                night.lateness <= Balance.onTimeGrace
                    ? SleepStrings.onTime
                    : SleepStrings.late(formatDuration(night.lateness)),
              ),
              _Fact(SleepStrings.slips, '${score.slips}'),
              if (night.timeInApps > Duration.zero)
                _Fact(SleepStrings.inApps, formatDuration(night.timeInApps)),
            ],
          ),
        ),
        const SizedBox(height: PixelMetrics.gap),
        PixelPanel(
          title: SleepStrings.score,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PixelText(
                SleepStrings.scoreOf(result?.total ?? score.total),
                style: PixelTextStyle.label,
              ),
              _Points(
                SleepStrings.punctuality,
                score.punctuality / Balance.punctualityPoints,
              ),
              _Points(SleepStrings.sleep, score.sleep / Balance.sleepPoints),
              _Points(SleepStrings.calm, score.calm / Balance.calmPoints),
            ],
          ),
        ),
        const SizedBox(height: PixelMetrics.gap),
        PixelButton(label: SleepStrings.home, onPressed: () => context.go('/')),
      ],
    );
  }
}

/// One to four moons, from a haunted night to a wonderful one.
class _Moons extends StatelessWidget {
  const new(this.grade);

  final NightGrade grade;

  @override
  Widget build(BuildContext context) {
    final count = grade.index + 1;
    return Semantics(
      label: SleepStrings.moons(count, NightGrade.values.length),
      image: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < NightGrade.values.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PixelMetrics.gapSmall / 2,
              ),
              child: PixelSnap(
                child: PixelIcon(
                  PixelGlyph.moon,
                  scale: 2,
                  color: i < count ? NightPalette.moon : NightPalette.panel,
                ),
              ),
            ),
        ],
      ),
    );
  }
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
        Flexible(child: PixelText(value, textAlign: TextAlign.end)),
      ],
    ),
  );
}

class _Points extends StatelessWidget {
  const new(this.label, this.share);

  final String label;
  final double share;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: PixelMetrics.gapSmall),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: PixelText(label, color: NightPalette.textMuted),
        ),
        PixelProgressBar(value: share, semanticLabel: label),
      ],
    ),
  );
}
