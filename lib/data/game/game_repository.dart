import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/guest/guest_book_repository.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/streak/streak_repository.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/repair_rules.dart';
import 'package:night_inn/domain/morning/morning_rules.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';

/// What came of trying to settle a night.
sealed class SettleOutcome {
  const new();
}

/// The night paid out just now.
final class NightSettled extends SettleOutcome {
  const new(this.morning);

  final Morning morning;
}

/// The night was settled before, such as just before the app was killed.
final class AlreadySettled extends SettleOutcome {
  const new(this.result);

  final NightResult result;
}

/// The streak already covers this time, such as after the phone's clock was
/// corrected. The night is kept in the history but pays nothing.
final class NightNotCounted extends SettleOutcome {
  const new(this.result);

  final NightResult result;
}

/// The inn is open, or it is too early. See [Night.canSettle].
final class TooEarlyToSettle extends SettleOutcome {
  const new();
}

/// [night] came first and must be settled first, or it would never pay.
final class EarlierNightWaiting extends SettleOutcome {
  const new(this.night);

  final Night night;
}

/// Changes that touch several parts of the game and must be saved together or
/// not at all.
final class GameRepository {
  new(this._db)
    : _nights = NightRepository(_db),
      _inn = InnRepository(_db),
      _wallet = WalletRepository(_db),
      _streak = StreakRepository(_db),
      _book = GuestBookRepository(_db);

  final AppDatabase _db;
  final NightRepository _nights;
  final InnRepository _inn;
  final WalletRepository _wallet;
  final StreakRepository _streak;
  final GuestBookRepository _book;

  /// Lets the monsters that a night has earned attack the inn. Returns the new
  /// attacks. Asking again gives none, so each does its damage once.
  Future<List<MonsterAttack>> sendMonsters(String nightId) =>
      _db.transaction(() async => await _attack((await _night(nightId)).night));

  /// Pays out a finished night: guests, coins, streak and free repairs. However
  /// often it is called, and whenever the app is killed, a night pays once.
  Future<SettleOutcome> settle(
    String nightId, {
    required DateTime now,
    required Iterable<Guest> catalog,
    required Set<String> activeEventIds,
  }) => _db.transaction(() async {
    final NightRecord(:night, :result) = await _night(nightId);
    if (result != null) return AlreadySettled(result);
    if (!night.canSettle(now)) return const TooEarlyToSettle();
    final first = (await _nights.loadUnsettled()).first;
    if (first.plan.wakeTime.isBefore(night.plan.wakeTime)) {
      return EarlierNightWaiting(first);
    }

    // The app may have been killed before the last monsters came.
    await _attack(night);
    if (await _nights.loadSettledBefore(night.plan) case final before?) {
      await _streak.change((streak) => streak.resumedFrom(before));
    }
    final morning = MorningRules.settle(
      night: night,
      state: await _state(),
      catalog: catalog,
      activeEventIds: activeEventIds,
    );
    final score = morning?.score ?? NightScore.of(night);
    final saved = NightResult(
      score: score,
      total: score.total,
      grade: score.grade,
      guestIds: [...?morning?.arrivals.map((guest) => guest.id)],
      coins: morning?.coins ?? 0,
      settledAt: now,
    );
    await _saveResult(nightId, saved);
    if (morning == null) return NightNotCounted(saved);

    await _inn.change((_) => morning.state.inn);
    await _streak.change((_) => morning.state.streak);
    await _book.change((_) => morning.state.book);
    final payment = await _wallet.pay(
      CoinEntry(
        id: 'night-$nightId',
        amount: morning.coins,
        reason: CoinReason.night,
        at: now,
      ),
    );
    if (payment != PaymentResult.saved) {
      throw StateError('Paid for a night that was not settled');
    }
    return NightSettled(morning);
  });

  /// Repairs as much of an area as the coins allow. [id] names this repair in
  /// the coin history and must be new.
  Future<RepairResult> repair(
    AreaId area, {
    required String id,
    required DateTime at,
  }) => _db.transaction(() async {
    final GameState(:inn, :wallet) = await _state();
    final result = RepairRules.repair(inn: inn, wallet: wallet, areaId: area);
    if (result is! Repaired) return result;
    final payment = await _wallet.pay(
      CoinEntry(
        id: id,
        amount: -result.cost,
        reason: CoinReason.repair,
        at: at,
      ),
      deliver: () => _inn.change((_) => result.inn),
    );
    if (payment != PaymentResult.saved) {
      throw ArgumentError.value(id, 'id', 'is already in the coin history');
    }
    return result;
  });

  Future<GameState> _state() async => GameState(
    inn: await _inn.load() ?? (throw StateError('There is no inn yet')),
    wallet: await _wallet.load(),
    streak: await _streak.load(),
    book: await _book.load(),
  );

  Future<NightRecord> _night(String id) async =>
      await _nights.load(id) ?? (throw StateError('There is no such night'));

  Future<List<MonsterAttack>> _attack(Night night) async {
    var attacks = const <MonsterAttack>[];
    final earlier = await _nights.loadAttacks(night.id);
    await _inn.change((inn) {
      attacks = AttackRules.pending(inn: inn, night: night, earlier: earlier);
      return AttackRules.apply(inn, attacks);
    });
    await _db.batch(
      (batch) => batch.insertAll(_db.monsterAttacks, [
        for (final attack in attacks)
          MonsterAttacksCompanion.insert(
            nightId: attack.nightId,
            position: attack.index,
            monster: attack.monster,
            area: attack.area,
            damage: attack.damage,
          ),
      ]),
    );
    return attacks;
  }

  Future<void> _saveResult(String nightId, NightResult result) async {
    await _db
        .into(_db.nightResults)
        .insert(
          NightResultsCompanion.insert(
            nightId: nightId,
            punctuality: result.score.punctuality,
            sleep: result.score.sleep,
            calm: result.score.calm,
            slips: result.score.slips,
            total: result.total,
            grade: result.grade,
            coins: result.coins,
            settledAt: result.settledAt,
          ),
        );
    await _db.batch(
      (batch) => batch.insertAll(_db.arrivals, [
        for (final (position, guestId) in result.guestIds.indexed)
          ArrivalsCompanion.insert(
            nightId: nightId,
            position: position,
            guestId: guestId,
          ),
      ]),
    );
  }
}
