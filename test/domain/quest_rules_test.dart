import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/balance/quest_balance.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/quest/quest_rules.dart';

import 'support.dart';

final List<QuestIdea> _ideas = [
  for (final kind in QuestKind.values)
    for (var i = 1; i <= 3; i++)
      QuestIdea(
        id: '${kind.name}_$i',
        kind: kind,
        title: 'Title',
        note: 'Note',
        target: kind == QuestKind.readGuestStory ? i : 1,
      ),
];

const _everything = QuestChances(canRepair: true, decorations: 5, guestsMet: 5);
const _newInn = QuestChances(canRepair: false, decorations: 0, guestsMet: 0);

List<DailyQuest> _missing({
  int day = 0,
  int seed = 7,
  QuestChances chances = _everything,
  List<DailyQuest> today = const [],
  List<DailyQuest> yesterday = const [],
  bool isDaytime = true,
  bool? canOpenOnTime,
}) => QuestRules.missing(
  ideas: _ideas,
  night: plannedNight(day),
  seed: seed,
  chances: chances,
  today: today,
  yesterday: yesterday,
  isDaytime: isDaytime,
  canOpenOnTime: canOpenOnTime ?? isDaytime,
);

DailyQuest _quest(QuestKind kind, {int target = 1}) => DailyQuest(
  id: '2026-06-01-x',
  date: plannedNight().date,
  kind: kind,
  target: target,
  reward: 5,
);

int _progress(DailyQuest quest, Night night) {
  final score = NightScore.of(night);
  return QuestRules.progressOfNight(
    quest,
    score: score,
    grade: score.grade,
    asleep: night.timeAsleep,
    plan: night.plan,
  );
}

void main() {
  test('every day has one quest for the night and two for the day', () {
    var yesterday = const <DailyQuest>[];
    final kinds = <QuestKind>{};
    for (var day = 0; day < 200; day++) {
      final quests = _missing(day: day, yesterday: yesterday);
      expect(quests, _missing(day: day, yesterday: yesterday));
      expect({for (final quest in quests) quest.kind}, hasLength(3));
      expect(
        quests.where((quest) => QuestRules.isForNight(quest.kind)),
        hasLength(1),
      );
      for (final quest in quests) {
        expect(quest.date, plannedNight(day).date);
        expect(quest.progress, 0);
        expect(
          yesterday.map(QuestRules.ideaIdOf),
          isNot(contains(QuestRules.ideaIdOf(quest))),
        );
        kinds.add(quest.kind);
      }
      yesterday = quests;
    }
    expect(kinds, QuestKind.values.toSet());
  });

  test('two inns do not get the same quests every day', () {
    expect([
      for (var day = 0; day < 20; day++) _missing(day: day),
    ], isNot([for (var day = 0; day < 20; day++) _missing(day: day, seed: 8)]));
  });

  test('nobody gets a quest that they cannot finish', () {
    for (var day = 0; day < 100; day++) {
      final alone = _missing(day: day, chances: _newInn);
      expect(QuestRules.isForNight(alone.single.kind), isTrue);

      final reader = _missing(
        day: day,
        chances: const QuestChances(
          canRepair: false,
          decorations: 0,
          guestsMet: 2,
        ),
      ).last;
      expect(reader.kind, QuestKind.readGuestStory);
      expect(reader.target, lessThanOrEqualTo(2));
    }
  });

  test('more quests come as soon as there is more to do', () {
    final morning = _missing(chances: _newInn);
    final later = _missing(today: morning);
    expect(later, hasLength(2));
    expect(later.any((quest) => QuestRules.isForNight(quest.kind)), isFalse);
    expect(_missing(today: [...morning, ...later]), isEmpty);
  });

  test('from bedtime on, nothing is added that is too late to do', () {
    for (var day = 0; day < 100; day++) {
      expect(
        _missing(day: day, isDaytime: false).single.kind,
        isIn([QuestKind.sleepWithoutSlips, QuestKind.sleepMinutes]),
      );
    }
  });

  test('an inn still open from last night can open on time again', () {
    final kinds = {
      for (var day = 0; day < 100; day++)
        _missing(day: day, isDaytime: false, canOpenOnTime: true).single.kind,
    };
    expect(kinds, contains(QuestKind.openInnOnTime));
  });

  test('asks for a little less sleep than planned', () {
    expect(QuestRules.sleepTarget(plannedNight()), 430);
  });

  group('a night', () {
    final onTime = _quest(QuestKind.openInnOnTime);
    final calm = _quest(QuestKind.sleepWithoutSlips);
    final long = _quest(QuestKind.sleepMinutes, target: 430);

    test('finishes what went well', () {
      final perfect = finishedNight();
      expect(_progress(onTime, perfect), 1);
      expect(_progress(calm, perfect), 1);
      expect(_progress(long, perfect), 430);

      final late = finishedNight(late: const Duration(minutes: 40));
      expect(_progress(onTime, late), 0);
      expect(_progress(calm, late), 1);

      final slip = finishedNight(slips: 1);
      expect(_progress(onTime, slip), 1);
      expect(_progress(calm, slip), 0);

      final short = finishedNight(asleep: const Duration(hours: 7));
      expect(_progress(long, short), 420);
    });

    test('does nothing for the quests of the daytime', () {
      for (final kind in QuestKind.values) {
        if (QuestRules.isForNight(kind)) continue;
        expect(_progress(_quest(kind), finishedNight()), 0);
      }
    });

    test('pays nothing to somebody who stays up', () {
      for (final night in [
        // Opens on time, and closes again to go on scrolling.
        finishedNight(asleep: const Duration(minutes: 1)),
        // Goes to bed in the morning.
        finishedNight(late: const Duration(hours: 6)),
        // Is there, but on the phone.
        finishedNight(slips: Balance.slipsForRough),
      ]) {
        for (final quest in [onTime, calm, long]) {
          expect(_progress(quest, night), 0, reason: '$night ${quest.kind}');
        }
      }
    });

    test('is not worse after an emergency unlock', () {
      final plan = plannedNight();
      final night = Night.open(id: 'n', plan: plan, at: plan.bedtime)
          .withEvent(EmergencyUnlocked(plan.bedtime))
          .withEvent(
            BlockedAppOpened(plan.bedtime.add(const Duration(hours: 1))),
          )
          .close(plan.wakeTime);
      expect(_progress(calm, night), 1);
    });
  });

  test('letting monsters in never pays', () {
    expect(
      QuestBalance.reward(QuestKind.repairDamage),
      lessThan(Balance.firstAttackDamage),
    );
  });

  test('all quests of a day pay less than a good night', () {
    final rewards = [
      for (final kind in QuestKind.values) QuestBalance.reward(kind),
    ]..sort();
    expect(rewards.reversed.take(3).fold(0, (a, b) => a + b), lessThan(40));
    expect(rewards.first, greaterThan(0));
  });
}
