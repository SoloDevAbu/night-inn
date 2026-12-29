import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/quest/quest_rules.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/quests/quest_providers.dart';
import 'package:night_inn/features/quests/quests_strings.dart';
import 'package:night_inn/features/sleep/sleep.dart';

/// One quest: what to do, how far it is, and its reward.
class QuestCard extends ConsumerWidget {
  const new(
    this.quest, {
    required this.isDaytime,
    super.key,
    this.title,
    this.night,
  });

  final DailyQuest quest;

  /// Rewards are only handed out in the daytime.
  final bool isDaytime;

  /// The night that decides about it, if it is known. Its plan can be newer
  /// than the quest.
  final PlannedNight? night;

  /// Stands above the quest.
  final String? title;

  Future<void> _collect(BuildContext context, WidgetRef ref) async {
    final isPaid = await ref.read(questKeeperProvider.notifier).collect(quest);
    if (!context.mounted) return;
    if (isPaid) {
      showPixelToast(
        context,
        QuestsStrings.collected(quest.reward),
        icon: PixelGlyph.coin,
      );
    } else {
      // Bedtime has come, or this is the second half of a double tap.
      unawaited(ref.read(questKeeperProvider.notifier).update());
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DailyQuest(:kind, :target, :progress, :reward) = quest;
    final idea = ref.watch(questBookProvider).value?.ideaOf(quest);
    final isForNight = QuestRules.isForNight(kind);
    final goal = kind == QuestKind.sleepMinutes
        ? switch (night) {
            final night? => QuestsStrings.sleepFor(
              formatDuration(Duration(minutes: QuestRules.sleepTarget(night))),
            ),
            null => QuestsStrings.sleepAsPlanned,
          }
        : QuestsStrings.goal(kind, target);
    // Each text is a node of its own, so that they are read from top to bottom.
    return PixelPanel(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PixelText(
                  idea?.title ?? QuestsStrings.unnamed,
                  style: PixelTextStyle.label,
                  color: NightPalette.lamp,
                ),
                if (idea != null)
                  PixelText(idea.note, color: NightPalette.textMuted),
                const SizedBox(height: PixelMetrics.gapSmall),
                PixelText(goal),
              ],
            ),
          ),
          if (target > 1 && !isForNight && !quest.isComplete) ...[
            const SizedBox(height: PixelMetrics.gapSmall),
            PixelProgressBar(
              value: progress / target,
              semanticLabel: QuestsStrings.progress(progress, target),
              color: NightPalette.lamp,
            ),
            const SizedBox(height: PixelMetrics.gapSmall),
            ExcludeSemantics(
              child: PixelText(
                QuestsStrings.progress(progress, target),
                color: NightPalette.textMuted,
              ),
            ),
          ],
          if (isForNight && !quest.isComplete)
            Semantics(
              container: true,
              child: const PixelText(
                QuestsStrings.countsWhenGood,
                color: NightPalette.textMuted,
              ),
            ),
          const SizedBox(height: PixelMetrics.gapSmall),
          if (quest.isClaimed)
            Semantics(
              container: true,
              child: const PixelText(
                QuestsStrings.isCollected,
                color: NightPalette.good,
              ),
            )
          else if (quest.isComplete && isDaytime)
            PixelButton(
              label: QuestsStrings.collect(reward),
              icon: PixelGlyph.coin,
              onPressed: () => unawaited(_collect(context, ref)),
            )
          else ...[
            Semantics(
              container: true,
              child: PixelText(QuestsStrings.reward(reward)),
            ),
            if (!quest.isComplete && isDaytime) ...[
              const SizedBox(height: PixelMetrics.gapSmall),
              PixelButton(
                label: QuestsStrings.goTo(kind),
                kind: PixelButtonKind.secondary,
                onPressed: () => unawaited(context.push(_locationOf(kind))),
              ),
            ],
          ],
        ],
      ),
    );
  }

  static String _locationOf(QuestKind kind) => switch (kind) {
    QuestKind.repairDamage || QuestKind.placeDecoration => buildLocation,
    QuestKind.readGuestStory => guestsHomeAction.location,
    QuestKind.openInnOnTime ||
    QuestKind.sleepWithoutSlips ||
    QuestKind.sleepMinutes => nightLocation,
  };
}
