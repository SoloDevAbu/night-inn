import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/game/game_repository.dart';
import 'package:night_inn/data/guest/guest_book_repository.dart';
import 'package:night_inn/data/inn/decoration_repository.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/data/schedule/schedule_repository.dart';
import 'package:night_inn/data/streak/streak_repository.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/streak/streak.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';

/// The whole game on this phone at one moment.
final class SavedGameRepository {
  new(this._db)
    : _inn = InnRepository(_db),
      _decorations = DecorationRepository(_db),
      _book = GuestBookRepository(_db),
      _wallet = WalletRepository(_db),
      _streak = StreakRepository(_db),
      _nights = NightRepository(_db),
      _schedule = ScheduleRepository(_db);

  final AppDatabase _db;
  final InnRepository _inn;
  final DecorationRepository _decorations;
  final GuestBookRepository _book;
  final WalletRepository _wallet;
  final StreakRepository _streak;
  final NightRepository _nights;
  final ScheduleRepository _schedule;

  /// Null until there is an inn.
  Future<SavedGame?> load() => _db.transaction(() async {
    final inn = await _inn.load();
    if (inn == null) return null;
    return SavedGame(
      inn: inn,
      decorations: await _decorations.load(),
      book: await _book.load(),
      wallet: await _wallet.load(),
      streak: await _streak.load(),
    );
  });

  Stream<SavedGame?> watch() => _db.watchTables([
    _db.inns,
    _db.areas,
    _db.ownedDecorations,
    _db.guestEntries,
    _db.coinEntries,
    _db.streaks,
  ], load);

  /// Puts [game] in place of the one on this phone, after the user asked for
  /// it. The night log, recordings and bedtimes stay. The coin history starts
  /// over with what the backup holds.
  Future<void> replaceWith(
    SavedGame game, {
    required String id,
    required DateTime at,
    required LocalTimeZone zone,
  }) => _db.transaction(() async {
    final lastNight = await _lastPassed(at, zone);
    if (lastNight != null) await _settleUntil(lastNight, at);

    await _db.delete(_db.areas).go();
    await _db.delete(_db.inns).go();
    await _inn.create(game.inn);

    await _db.delete(_db.ownedDecorations).go();
    for (final decoration in game.decorations) {
      await _decorations.save(decoration);
    }

    await _db.delete(_db.guestEntries).go();
    await _book.change((_) => game.book);

    await _streak.change(
      (_) => Streak(
        current: game.streak.current,
        best: game.streak.best,
        candles: game.streak.candles,
        lastNight: lastNight,
      ),
    );

    // The ids of old entries say what was paid for, such as an area. Kept, they
    // would refuse to sell it again in an inn that does not have it.
    // Except for the rewards of group challenges, which the user has had in
    // whichever inn. Otherwise every backup would pay them again.
    final rewards = await _wallet.loadKnownWith(Challenge.rewardIds);
    await _db.delete(_db.coinEntries).go();
    for (final reward in rewards) {
      await _wallet.pay(
        CoinEntry(id: reward, amount: 0, reason: CoinReason.quest, at: at),
      );
    }
    await _wallet.pay(
      CoinEntry(
        id: 'restored-$id',
        amount: game.wallet.coins,
        reason: CoinReason.restored,
        at: at,
      ),
    );
  });

  /// The night from which the streak goes on. Nobody knows how the nights on
  /// another phone went, so none of them is missed. What this phone counted
  /// already must not count again. The latest night still has to count if it
  /// waits to be settled here.
  Future<PlannedNight?> _lastPassed(DateTime now, LocalTimeZone zone) async {
    final own = (await _streak.load()).lastNight;
    final schedule = await _schedule.load();
    if (schedule == null) return own;

    PlannedNight passedAt(DateTime time) {
      var date = zone.dateAt(time);
      while (schedule.nightOf(date, zone).wakeTime.isAfter(time)) {
        date = date.addDays(-1);
      }
      return schedule.nightOf(date, zone);
    }

    var passed = passedAt(now);
    final latest = passed;
    for (final Night(:plan) in await _nights.loadUnsettled()) {
      // Overlapping, because the bedtimes may have changed since it began.
      if (plan.wakeTime.isAfter(latest.bedtime) &&
          plan.bedtime.isBefore(latest.wakeTime)) {
        passed = passedAt(plan.bedtime);
      }
    }
    return own != null &&
            own.wakeTime.isAfter(passed.wakeTime) &&
            !own.isFromWrongClock(now)
        ? own
        : passed;
  }

  /// Settles the nights up to [last] that still wait, in the inn that is about
  /// to go. Later they would pull the restored streak back to their own date.
  /// They stay in the night log. Whatever they earn goes with that inn, so no
  /// guests have to come.
  Future<void> _settleUntil(PlannedNight last, DateTime now) async {
    if (await _inn.load() == null) return;
    for (final Night(:id, :plan) in await _nights.loadUnsettled()) {
      if (plan.wakeTime.isAfter(last.wakeTime)) return;
      await _nights.change(id, (night) => night.closeIfOverdue(now));
      await GameRepository(_db)
          .settle(id, now: now, catalog: const [], activeEventIds: const {});
    }
  }
}
