import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/domain/quest/quest_rules.dart';
import 'package:night_inn/features/quests/quest_card.dart';
import 'package:night_inn/features/quests/quest_providers.dart';
import 'package:night_inn/features/quests/quests_strings.dart';

/// The part of the morning that hands out the reward of the night's quest.
Widget questsMorningPart(NightRecord record) => QuestsMorning(record);

/// Says nothing about a quest that did not work out. There is a new one today.
class QuestsMorning extends ConsumerWidget {
  const new(this.record, {super.key});

  final NightRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (record.result == null) return const SizedBox.shrink();
    final date = record.night.plan.date;
    final quest = ref
        .watch(questsProvider(date))
        .value
        ?.where(
          (quest) =>
              quest.date == date &&
              QuestRules.isForNight(quest.kind) &&
              quest.isComplete,
        )
        .firstOrNull;
    if (quest == null) return const SizedBox.shrink();
    return QuestCard(
      quest,
      title: QuestsStrings.morning,
      night: record.night.plan,
      isDaytime: ref.watch(questKeeperProvider).day?.isDaytime ?? false,
    );
  }
}
