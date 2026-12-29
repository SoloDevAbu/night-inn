import 'dart:math';

import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/balance/quest_balance.dart';
import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';

/// A quest as written in the content files.
final class QuestIdea extends Value {
  const new({
    required this.id,
    required this.kind,
    required this.title,
    required this.note,
    this.target = 1,
  });

  final String id;
  final QuestKind kind;
  final String title;

  /// What the innkeeper says about it.
  final String note;

  /// How often to do it. How long to sleep depends on the user's own bedtimes
  /// instead, see [QuestRules.sleepTarget].
  final int target;

  @override
  List<Object?> get props => [id, kind, title, note, target];
}

/// What the user can do in the inn right now. Nobody gets a quest that they
/// cannot finish.
final class QuestChances extends Value {
  const new({
    required this.canRepair,
    required this.decorations,
    required this.guestsMet,
  });

  final bool canRepair;

  /// How many decorations they have or could buy.
  final int decorations;
  final int guestsMet;

  bool allow(QuestIdea idea) => switch (idea.kind) {
    QuestKind.repairDamage => canRepair,
    QuestKind.placeDecoration => decorations >= idea.target,
    QuestKind.readGuestStory => guestsMet >= idea.target,
    QuestKind.openInnOnTime ||
    QuestKind.sleepWithoutSlips ||
    QuestKind.sleepMinutes => true,
  };

  @override
  List<Object?> get props => [canRepair, decorations, guestsMet];
}

/// Which quests a day brings, and what a night does for them.
///
/// No quest may reward staying up. So those for the daytime can only be done
/// before bedtime, and those for the night only count after a good night.
abstract final class QuestRules {
  /// Whether the night decides about the quest.
  static bool isForNight(QuestKind kind) => switch (kind) {
    QuestKind.openInnOnTime ||
    QuestKind.sleepWithoutSlips ||
    QuestKind.sleepMinutes => true,
    QuestKind.repairDamage ||
    QuestKind.placeDecoration ||
    QuestKind.readGuestStory => false,
  };

  /// The quests that [night]'s day still lacks: one for the night, and some for
  /// the time before it. There can be fewer in a new inn, and more later on the
  /// same day, once there is more to do.
  ///
  /// [today] are those that the day has already, and [yesterday] those of the
  /// day before, which do not come again at once. Nothing is added that is too
  /// late to do: [isDaytime] says whether there is time for the daytime quests,
  /// and [canOpenOnTime] whether the inn can still open on time for [night].
  static List<DailyQuest> missing({
    required Iterable<QuestIdea> ideas,
    required PlannedNight night,
    required int seed,
    required QuestChances chances,
    required List<DailyQuest> today,
    required List<DailyQuest> yesterday,
    required bool isDaytime,
    required bool canOpenOnTime,
  }) {
    final kinds = {for (final quest in today) quest.kind};
    final added = <DailyQuest>[];

    void add(int slot, Iterable<QuestKind> from) {
      final possible = [
        for (final idea in ideas)
          if (from.contains(idea.kind) &&
              !kinds.contains(idea.kind) &&
              chances.allow(idea))
            idea,
      ];
      if (possible.isEmpty) return;
      final random = SeededRandom.from([
        seed,
        night.date.daysSince(_firstDay),
        slot,
      ]);
      // The kind first, or the one with the most ideas would come most often.
      final before = {for (final quest in yesterday) quest.kind};
      final kind = random.pickWeighted({
        for (final idea in possible) idea.kind,
      }, (kind) => before.contains(kind) ? 1 : 3)!;
      final ofKind = possible.where((idea) => idea.kind == kind);
      final fresh = ofKind.where(
        (idea) => !yesterday.any((quest) => ideaIdOf(quest) == idea.id),
      );
      final idea = random.pickWeighted(
        fresh.isEmpty ? ofKind : fresh,
        (_) => 1,
      )!;
      kinds.add(kind);
      added.add(
        DailyQuest(
          id: '${night.date}-${idea.id}',
          date: night.date,
          kind: kind,
          target: kind == QuestKind.sleepMinutes
              ? sleepTarget(night)
              : idea.target,
          reward: QuestBalance.reward(kind),
        ),
      );
    }

    if (!kinds.any(isForNight)) {
      add(0, [
        for (final kind in QuestKind.values)
          if (isForNight(kind) &&
              (canOpenOnTime || kind != QuestKind.openInnOnTime))
            kind,
      ]);
    }
    if (isDaytime) {
      final has = today.where((quest) => !isForNight(quest.kind)).length;
      for (var slot = has; slot < QuestBalance.daytimeQuests; slot++) {
        add(slot + 1, [
          for (final kind in QuestKind.values)
            if (!isForNight(kind)) kind,
        ]);
      }
    }
    return added;
  }

  static final _firstDay = LocalDate(2026, 1, 1);

  /// The [QuestIdea.id] that [quest] was made from. An app update may have
  /// removed it.
  static String ideaIdOf(DailyQuest quest) =>
      quest.id.substring('${quest.date}-'.length);

  /// How many minutes to sleep, a little less than planned.
  static int sleepTarget(PlannedNight night) {
    final minutes = night.length.inMinutes * QuestBalance.sleepShare ~/ 100;
    return minutes - minutes % 10;
  }

  /// How far a finished night takes [quest], from 0 to its target.
  ///
  /// Its sleep is compared with [plan], the plan it was slept by. The bedtimes
  /// may have changed since the quest was handed out.
  ///
  /// Only a good night counts. Otherwise somebody could open the inn on time,
  /// close it a minute later and stay up all night without a slip.
  static int progressOfNight(
    DailyQuest quest, {
    required NightScore score,
    required NightGrade grade,
    required Duration asleep,
    required PlannedNight plan,
  }) {
    if (!grade.isGood) return 0;
    final progress = switch (quest.kind) {
      QuestKind.openInnOnTime =>
        score.punctuality >= Balance.punctualityPoints ? quest.target : 0,
      QuestKind.sleepWithoutSlips => score.slips == 0 ? quest.target : 0,
      QuestKind.sleepMinutes =>
        asleep.inMinutes >= sleepTarget(plan)
            ? quest.target
            : min(asleep.inMinutes, quest.target - 1),
      QuestKind.repairDamage ||
      QuestKind.placeDecoration ||
      QuestKind.readGuestStory => 0,
    };
    return progress.clamp(0, quest.target);
  }
}
