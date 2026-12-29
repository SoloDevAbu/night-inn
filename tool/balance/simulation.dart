import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/balance/building_prices.dart';
import 'package:night_inn/domain/balance/challenge_balance.dart';
import 'package:night_inn/domain/balance/friend_balance.dart';
import 'package:night_inn/domain/balance/plus_perks.dart';
import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/friends/friend_rules.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/building_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/repair_rules.dart';
import 'package:night_inn/domain/morning/morning_rules.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/quest/quest_rules.dart';
import 'package:night_inn/domain/streak/streak.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';

import 'content.dart';
import 'players.dart';

/// Plays the game for many days, with the rules and the content of the app.
final class Simulation {
  new(this.kind, {required this.content, required int seed})
    : _random = SeededRandom.from([seed, kind.index]),
      _firstDay = LocalDate(2027, 1, 1).addDays(seed * 37 % 365) {
    _state = GameState(
      inn: Inn.fresh(id: 'inn', name: 'Inn', seed: seed),
      wallet: Wallet(),
      streak: Streak(),
      book: GuestBook(),
    );
  }

  final PlayerKind kind;
  final Content content;
  final SeededRandom _random;

  /// Spread over the year, so that every festival comes up.
  final LocalDate _firstDay;

  static final _schedule = SleepSchedule.everyDay(
    SleepPlan(bedtime: WallTime(23, 0), wakeTime: WallTime(7, 0)),
  );

  late GameState _state;
  List<DailyQuest> _yesterday = const [];

  /// How many decorations were bought, from the cheapest on.
  int _decorations = 0;

  // What came of it.
  final Map<AreaId, int> openedOn = {};
  final Map<NightGrade, int> grades = {};

  /// The damage of the average room, on every morning before repairs.
  final List<double> damage = [];

  /// How many guests came for the first time, on each day.
  final List<int> newGuests = [];

  /// Coins by the end of each day, with what was spent.
  final List<int> earned = [];
  int fromNights = 0;
  int fromQuests = 0;
  int fromFriends = 0;
  int spentOnRepairs = 0;
  int longestDrought = 0;

  Inn get inn => _state.inn;
  GuestBook get book => _state.book;
  int get coins => _state.wallet.coins;
  int get total => earned.lastOrNull ?? 0;
  int get levels =>
      inn.areas.values.fold(0, (total, area) => total + area.level);

  /// Guests of the whole year, without those of festivals.
  int get yearRoundGuests => content.guests
      .where((guest) => guest.eventId == null && book.hasMet(guest.id))
      .length;

  int metOf(Rarity rarity) => content.guests
      .where((guest) => guest.rarity == rarity && book.hasMet(guest.id))
      .length;

  /// What is left to buy, in coins.
  int get leftToBuy {
    var left = content.decorationPrices
        .skip(_decorations)
        .fold(0, (total, price) => total + price);
    for (final id in AreaId.values) {
      final level = inn.areas[id]?.level;
      if (level == null) left += BuildingPrices.opening(id) ?? 0;
      left += BuildingPrices.upgrades
          .skip((level ?? 1) - 1)
          .fold(0, (total, price) => total + price);
    }
    return left;
  }

  void run(int days) {
    var drought = 0;
    for (var day = 0; day < days; day++) {
      final before = book.entries.length;
      _day(day);
      final met = book.entries.length - before;
      newGuests.add(met);
      drought = met > 0 ? 0 : drought + 1;
      if (drought > longestDrought) longestDrought = drought;
      earned.add(fromNights + fromQuests + fromFriends);
    }
  }

  void _day(int day) {
    final date = _firstDay.addDays(day);
    final plan = _schedule.nightOf(date, const _Utc());
    final evening = kind.evening(day, _random);

    var quests = const <DailyQuest>[];
    if (evening != null) {
      quests = _handOut(plan);
      final repaired = _repair();
      final placed = _build(day);
      for (final quest in quests) {
        final isDone = switch (quest.kind) {
          QuestKind.repairDamage => repaired,
          // Moving a piece that stands already counts as well.
          QuestKind.placeDecoration =>
            placed || (_decorations > 0 && _random.chance(kind.chores)),
          QuestKind.readGuestStory => _random.chance(kind.chores),
          _ => false,
        };
        if (isDone) fromQuests += _earn(quest.reward);
      }
      _sleep(plan, evening, quests);
    }
    _yesterday = quests;
    damage.add(
      inn.areas.values.fold(0, (total, area) => total + area.damage) /
          inn.areas.length,
    );
    if (kind == PlayerKind.social) _seeFriends(day, date);
  }

  int _earn(int coins) {
    _state = _with(wallet: _state.wallet.earn(coins));
    return coins;
  }

  GameState _with({Inn? inn, Wallet? wallet, GuestBook? book}) => GameState(
    inn: inn ?? _state.inn,
    wallet: wallet ?? _state.wallet,
    streak: _state.streak,
    book: book ?? _state.book,
  );

  List<DailyQuest> _handOut(PlannedNight plan) => QuestRules.missing(
    ideas: content.quests,
    night: plan,
    seed: inn.seed,
    chances: QuestChances(
      canRepair: coins > 0 && inn.areas.values.any((area) => area.damage > 0),
      decorations:
          _decorations + (coins >= content.decorationPrices.first ? 1 : 0),
      guestsMet: book.entries.length,
    ),
    today: const [],
    yesterday: _yesterday,
    isDaytime: true,
    canOpenOnTime: true,
  );

  /// Repairs everything, as far as the coins go.
  bool _repair() {
    var hasRepaired = false;
    for (final area in inn.areas.keys.toList()) {
      final result = RepairRules.repair(
        inn: inn,
        wallet: _state.wallet,
        areaId: area,
      );
      if (result case Repaired(:final inn, :final wallet, :final cost)) {
        _state = _with(inn: inn, wallet: wallet);
        spentOnRepairs += cost;
        hasRepaired = true;
      }
    }
    return hasRepaired;
  }

  /// Saves for the next area, with a small treat now and then. After that, buys
  /// what is cheapest. Returns whether there is a new decoration.
  bool _build(int day) {
    var hasDecoration = false;
    while (true) {
      final next = AreaId.values
          .where((area) => BuildingRules.canOpen(inn, area))
          .firstOrNull;
      final upgrade =
          (inn.areas.values.where(BuildingRules.canUpgrade).toList()..sort(
                (a, b) =>
                    BuildingRules.upgradePrice(a)!
                        .compareTo(BuildingRules.upgradePrice(b)!),
              ))
              .firstOrNull;
      final piece = content.decorationPrices.elementAtOrNull(_decorations);
      final wantsTreat = !hasDecoration && _random.chance(10);
      if (next != null && !wantsTreat) {
        final wallet = _state.wallet.spend(BuildingPrices.opening(next)!);
        if (wallet == null) return hasDecoration;
        _state = _with(inn: inn.unlock(next), wallet: wallet);
        openedOn[next] = day + 1;
      } else if (piece != null &&
          (upgrade == null || piece <= BuildingRules.upgradePrice(upgrade)!)) {
        final wallet = _state.wallet.spend(piece);
        if (wallet == null) return hasDecoration;
        _state = _with(wallet: wallet);
        _decorations++;
        hasDecoration = true;
      } else if (upgrade != null) {
        final wallet = _state.wallet.spend(
          BuildingRules.upgradePrice(upgrade)!,
        );
        if (wallet == null) return hasDecoration;
        _state = _with(inn: inn.levelUp(upgrade.id), wallet: wallet);
      } else {
        return hasDecoration;
      }
    }
  }

  void _sleep(PlannedNight plan, Evening evening, List<DailyQuest> quests) {
    final openedAt = plan.bedtime.add(Duration(minutes: evening.late));
    var night = Night.open(id: 'night-${plan.date}', plan: plan, at: openedAt);
    DateTime after(int minutes) => openedAt.add(Duration(minutes: minutes));
    for (var i = 1; i <= evening.slips; i++) {
      night = night.withEvent(BlockedAppOpened(after(10 * i)));
    }
    final unlockedAt = after(10 * evening.slips + 5);
    if (evening.scrolls != null) {
      night = night.withEvent(EmergencyUnlocked(unlockedAt));
    }
    night = night.close(
      plan.wakeTime.subtract(Duration(minutes: evening.early)),
    );
    if (evening.scrolls case final scrolls?) {
      night = night.withAppUse([
        (from: unlockedAt, to: unlockedAt.add(Duration(minutes: scrolls))),
      ]);
    }

    final attacks = AttackRules.pending(inn: inn, night: night, earlier: []);
    _state = _with(inn: AttackRules.apply(inn, attacks));
    final morning = MorningRules.settle(
      night: night,
      state: _state,
      catalog: content.guests,
      activeEventIds: {
        for (final event in content.events)
          if (event.isActiveOn(plan.date)) event.id,
      },
    )!;
    _state = morning.state;
    fromNights += morning.coins;
    grades.update(morning.score.grade, (count) => count + 1, ifAbsent: () => 1);
    for (final quest in quests.where((it) => QuestRules.isForNight(it.kind))) {
      final progress = QuestRules.progressOfNight(
        quest,
        score: morning.score,
        grade: morning.score.grade,
        asleep: night.timeAsleep,
        plan: plan,
      );
      if (progress == quest.target) fromQuests += _earn(quest.reward);
    }
  }

  /// The most that a friend, the groups and Plus bring.
  void _seeFriends(int day, LocalDate date) {
    final guests = content.guests.where(
      (guest) => FriendRules.canVisit(guest, openAreas: inn.areas.keys.toSet()),
    );
    final visitor = _random.pickWeighted(guests, (_) => 1)!;
    _state = _with(book: book.welcome(visitor.id, date));
    for (final kind in GiftKind.values) {
      fromFriends += _earn(FriendBalance.coins(kind));
    }
    if (day % DateTime.daysPerWeek == DateTime.daysPerWeek - 1) {
      fromFriends += _earn(
        ChallengeBalance.rewardsPerWeek * ChallengeBalance.reward +
            PlusPerks.weeklyCoins,
      );
    }
  }

  /// The most damage that a room can have.
  static const int worstDamage = Balance.maxAreaDamage;
}

final class _Utc extends LocalTimeZone {
  const new();

  @override
  Duration offsetAt(DateTime utc) => Duration.zero;
}
