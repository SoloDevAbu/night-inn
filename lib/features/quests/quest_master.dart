import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/guest/guest_book_repository.dart';
import 'package:night_inn/data/inn/decoration_repository.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/quest/quest_repository.dart';
import 'package:night_inn/data/schedule/schedule_repository.dart';
import 'package:night_inn/data/settings/settings_store.dart';
import 'package:night_inn/data/streak/streak_repository.dart';
import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/repair_rules.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/quest/quest_rules.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/quests/quest_book.dart';

/// The day that quests belong to. It begins when the night before is over and
/// not at midnight, so nobody stays up for new quests.
final class QuestDay extends Value {
  const new({
    required this.night,
    required this.startsAt,
    required this.isDaytime,
    required this.canOpenOnTime,
  });

  /// The night that ends the day.
  final PlannedNight night;

  /// What the user did before belongs to an earlier day.
  final DateTime startsAt;

  /// False from bedtime on, and while the inn is open. Then the quests rest.
  final bool isDaytime;

  /// Whether [night] can still begin on time. That also holds when the inn is
  /// still open from the night before.
  final bool canOpenOnTime;

  LocalDate get date => night.date;

  /// When the quests begin to rest, or the next day begins.
  DateTime get changesAt => isDaytime ? night.bedtime : night.wakeTime;

  @override
  List<Object?> get props => [night, startsAt, isDaytime, canOpenOnTime];
}

/// Hands out the quests of each day and sees what the user has done for them.
///
/// Call its methods one after the other, never at the same time.
final class QuestMaster {
  const new({
    required this._quests,
    required this._schedule,
    required this._streak,
    required this._nights,
    required this._inns,
    required this._wallet,
    required this._guests,
    required this._decorations,
    required this._settings,
    required this._clock,
    required this._zone,
  });

  /// Rewards wait for this many days, and so do nights that settle late.
  static const daysKept = 7;

  /// What the user did today that leaves no trace in the game itself: the date,
  /// then one entry for each deed. Only on this phone.
  static const _diary = 'quests.diary';

  /// The day as it was last seen: the start, then the date, bedtime, wake time
  /// and offsets of its night. Only on this phone.
  static const _lastDay = 'quests.last_day';

  final QuestRepository _quests;
  final ScheduleRepository _schedule;
  final StreakRepository _streak;
  final NightRepository _nights;
  final InnRepository _inns;
  final WalletRepository _wallet;
  final GuestBookRepository _guests;
  final DecorationRepository _decorations;
  final SettingsStore _settings;
  final UtcClock _clock;
  final LocalTimeZone _zone;

  /// Null until the user has chosen a bedtime.
  ///
  /// Once the bedtime that [update] last saw has passed, that night stays the
  /// one that counts until it is over, whatever the schedule says by then. Or a
  /// later bedtime, or an earlier morning, would bring the quests back in the
  /// middle of the night. After a flight the quests can rest too long for once.
  Future<QuestDay?> loadDay() async {
    final schedule = await _schedule.load();
    if (schedule == null) return null;
    final now = _clock();
    final lastSettled = (await _streak.load()).lastNight;
    final last = _readLastDay();
    final night = last != null && _isUnderWay(last.night, now, lastSettled)
        ? last.night
        : schedule.currentOrNext(now, _zone, lastSettled: lastSettled);
    final open = await _nights.loadOpen();
    final isBeforeBedtime = now.isBefore(night.bedtime);
    return QuestDay(
      night: night,
      startsAt: _startOf(night, schedule, last, now),
      isDaytime: isBeforeBedtime && open == null,
      canOpenOnTime: isBeforeBedtime && open?.plan.date != night.date,
    );
  }

  static bool _isUnderWay(
    PlannedNight night,
    DateTime now,
    PlannedNight? lastSettled,
  ) {
    if (now.isBefore(night.bedtime) || !now.isBefore(night.wakeTime)) {
      return false;
    }
    // Who gets up a little early has a day that starts early. A night that was
    // opened by a changed schedule may settle long before that.
    final isSettled =
        lastSettled != null &&
        lastSettled.date == night.date &&
        !now.isBefore(night.wakeTime.subtract(Night.earlyWake));
    return !isSettled;
  }

  DateTime _startOf(
    PlannedNight night,
    SleepSchedule schedule,
    ({DateTime startsAt, PlannedNight night})? last,
    DateTime now,
  ) {
    if (last != null && last.night.date == night.date) return last.startsAt;
    final planned = schedule
        .nightOf(night.date.addDays(-1), _zone)
        .wakeTime
        .subtract(Night.earlyWake);
    // Earlier than planned if the user got up early, and never before the night
    // that was really under way had ended.
    if (last == null || last.night.date > night.date) return planned;
    final ended = _earliest(now, last.night.wakeTime);
    return ended.isAfter(planned) ? ended : planned;
  }

  static DateTime _earliest(DateTime a, DateTime b) => a.isBefore(b) ? a : b;

  ({DateTime startsAt, PlannedNight night})? _readLastDay() =>
      switch (_settings.read(_lastDay)) {
        [
          final String startsAt,
          final String date,
          final String bedtime,
          final String wakeTime,
          final String bedtimeOffset,
          final String wakeOffset,
        ] =>
          (
            startsAt: DateTime.parse(startsAt),
            night: PlannedNight(
              date: LocalDate.parse(date),
              bedtime: DateTime.parse(bedtime),
              wakeTime: DateTime.parse(wakeTime),
              bedtimeOffset: Duration(minutes: int.parse(bedtimeOffset)),
              wakeOffset: Duration(minutes: int.parse(wakeOffset)),
            ),
          ),
        _ => null,
      };

  Future<void> _saveLastDay(QuestDay day) async {
    final QuestDay(:startsAt, :night) = day;
    if (_readLastDay() == (startsAt: startsAt, night: night)) return;
    await _settings.write(_lastDay, [
      startsAt.toIso8601String(),
      '${night.date}',
      night.bedtime.toIso8601String(),
      night.wakeTime.toIso8601String(),
      '${night.bedtimeOffset.inMinutes}',
      '${night.wakeOffset.inMinutes}',
    ]);
  }

  /// Brings the quests up to date. [cheapestDecoration] is what the shop asks
  /// for its cheapest piece. Calling it again does no harm.
  Future<QuestDay?> update(
    QuestBook book, {
    required int cheapestDecoration,
  }) async {
    final day = await loadDay();
    if (day == null) return null;
    await _saveLastDay(day);
    final inn = await _inns.load();
    if (inn == null) return day;
    await _countNights(day.date);
    await _handOut(day, book, inn, cheapestDecoration);
    await _countDeeds(day);
    return day;
  }

  Future<void> _countNights(LocalDate today) async {
    final records = await _nights.loadHistory(today.addDays(-daysKept), today);
    for (final NightRecord(:night, :result) in records) {
      // The streak covers this night already, such as after the clock was
      // wrong. It paid nothing, while every night that counts pays a little.
      if (result == null || result.coins == 0) continue;
      for (final quest in await _quests.loadDay(night.plan.date)) {
        await _reach(
          quest,
          QuestRules.progressOfNight(
            quest,
            score: result.score,
            grade: result.grade,
            asleep: night.timeAsleep,
            plan: night.plan,
          ),
        );
      }
    }
  }

  Future<void> _handOut(
    QuestDay day,
    QuestBook book,
    Inn inn,
    int cheapestDecoration,
  ) async {
    final wallet = await _wallet.load();
    final owned = await _decorations.load();
    final guests = await _guests.load();
    await _quests.addAll(
      QuestRules.missing(
        ideas: book.ideas,
        night: day.night,
        seed: inn.seed,
        chances: QuestChances(
          canRepair: inn.areas.keys.any(
            (area) =>
                RepairRules.repair(inn: inn, wallet: wallet, areaId: area)
                    is Repaired,
          ),
          decorations:
              owned.length + (wallet.coins >= cheapestDecoration ? 1 : 0),
          guestsMet: guests.entries.length,
        ),
        today: await _quests.loadDay(day.date),
        yesterday: await _quests.loadDay(day.date.addDays(-1)),
        isDaytime: day.isDaytime,
        canOpenOnTime: day.canOpenOnTime,
      ),
    );
  }

  Future<void> _countDeeds(QuestDay day) async {
    final deeds = _readDiary(day.date);
    for (final quest in await _quests.loadDay(day.date)) {
      switch (quest.kind) {
        case QuestKind.repairDamage:
          final hasRepaired = (await _wallet.loadHistory()).any(
            (entry) =>
                entry.reason == CoinReason.repair &&
                !entry.at.isBefore(day.startsAt) &&
                entry.at.isBefore(day.night.bedtime),
          );
          if (hasRepaired) await _reach(quest, quest.target);
        case QuestKind.placeDecoration:
          await _reach(quest, deeds.where(_isPlaced).length);
        case QuestKind.readGuestStory:
          await _reach(quest, deeds.where(_isRead).length);
        case QuestKind.openInnOnTime ||
            QuestKind.sleepWithoutSlips ||
            QuestKind.sleepMinutes:
          break;
      }
    }
  }

  static bool _isPlaced(String deed) => deed.startsWith('placed ');
  static bool _isRead(String deed) => deed.startsWith('read ');

  /// Progress never goes back, such as when the coin history starts over.
  Future<void> _reach(DailyQuest quest, int progress) async {
    if (progress <= quest.progress) return;
    await _quests.advance(quest.id, progress - quest.progress);
  }

  /// The user looks at the page of a guest.
  Future<void> noteGuestPage(String guestId) async {
    // The page of a stranger holds no story.
    if (!(await _guests.load()).entries.containsKey(guestId)) return;
    await _note({'read $guestId'});
  }

  /// The decorations were [before] and are [now]. A piece counts once a day.
  Future<void> noteDecorations(
    List<OwnedDecoration> before,
    List<OwnedDecoration> now,
  ) async {
    final places = {for (final piece in before) piece.id: piece.placement};
    final changed = [
      for (final piece in now)
        if (!places.containsKey(piece.id) ||
            places[piece.id] != piece.placement)
          piece,
    ];
    // The user changes one piece at a time. More at once, or one that nobody
    // had before and that stands already, come from a backup.
    if (now.length < before.length || changed.length != 1) return;
    final OwnedDecoration(:id, :placement) = changed.single;
    if (placement == null || !places.containsKey(id)) return;
    await _note({'placed $id'});
  }

  Future<void> _note(Set<String> deeds) async {
    if (deeds.isEmpty) return;
    final day = await loadDay();
    if (day == null || !day.isDaytime) return;
    final known = _readDiary(day.date);
    if (known.containsAll(deeds)) return;
    await _settings.write(_diary, ['${day.date}', ...known, ...deeds]);
  }

  Set<String> _readDiary(LocalDate date) => switch (_settings.read(_diary)) {
    [final first, ...final deeds] when first == '$date' => {
      ...deeds.cast<String>(),
    },
    _ => const {},
  };

  /// Pays the reward of a finished quest, once and only in the daytime. Returns
  /// whether it was paid just now.
  Future<bool> collect(DailyQuest quest) async {
    if ((await loadDay())?.isDaytime != true) return false;
    return await _quests.claim(quest.id, _clock()) != null;
  }
}
