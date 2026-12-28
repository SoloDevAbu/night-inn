import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/guest/guest_book_repository.dart';
import 'package:night_inn/data/inn/decoration_repository.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/data/schedule/schedule_repository.dart';
import 'package:night_inn/data/streak/streak_repository.dart';
import 'package:night_inn/domain/economy/wallet.dart';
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
    await _db.delete(_db.areas).go();
    await _db.delete(_db.inns).go();
    await _inn.create(game.inn);

    await _db.delete(_db.ownedDecorations).go();
    for (final decoration in game.decorations) {
      await _decorations.save(decoration);
    }

    await _db.delete(_db.guestEntries).go();
    await _book.change((_) => game.book);

    final own = (await _streak.load()).lastNight;
    final lastNight = own == null ? null : await _lastPassed(own, at, zone);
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
    await _db.delete(_db.coinEntries).go();
    await _wallet.pay(
      CoinEntry(
        id: 'restored-$id',
        amount: game.wallet.coins,
        reason: CoinReason.restored,
        at: at,
      ),
    );
  });

  /// The night from which the streak goes on. [own], the last one that this
  /// phone counted, must not count again. The nights since then were spent on
  /// another phone, so nobody knows how they went, and they are not missed.
  /// A night on this phone that is still waiting to be settled has to count.
  Future<PlannedNight> _lastPassed(
    PlannedNight own,
    DateTime now,
    LocalTimeZone zone,
  ) async {
    final schedule = await _schedule.load();
    if (schedule == null) return own;
    var end = now;
    for (final night in await _nights.loadUnsettled()) {
      if (night.plan.bedtime.isBefore(end)) end = night.plan.bedtime;
    }
    var date = zone.dateAt(end);
    while (schedule.nightOf(date, zone).wakeTime.isAfter(end)) {
      date = date.addDays(-1);
    }
    final passed = schedule.nightOf(date, zone);
    return passed.wakeTime.isAfter(own.wakeTime) ? passed : own;
  }
}
