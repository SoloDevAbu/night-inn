import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/economy/coin_rules.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/guest/arrival_rules.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/repair_rules.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/streak/streak.dart';

/// Everything that a night can change.
final class GameState extends Value {
  const new({
    required this.inn,
    required this.wallet,
    required this.streak,
    required this.book,
  });

  final Inn inn;
  final Wallet wallet;
  final Streak streak;
  final GuestBook book;

  @override
  List<Object?> get props => [inn, wallet, streak, book];
}

/// What the morning brings.
final class Morning extends Value {
  new({
    required this.score,
    required List<Guest> arrivals,
    required this.coins,
    required this.state,
  }) : arrivals = List.unmodifiable(arrivals);

  final NightScore score;
  final List<Guest> arrivals;

  /// The coins that this night paid.
  final int coins;

  /// The game after the night.
  final GameState state;

  @override
  List<Object?> get props => [score, arrivals, coins, state];
}

abstract final class MorningRules {
  /// Pays out a finished night. Ask [Night.canSettle] first, and settle nights
  /// in order.
  ///
  /// [state] already includes the damage that monsters did during the night.
  /// The same input always gives the same morning. Returns null if the streak
  /// already includes the night. That catches a repeated call, but only saving
  /// the result under the night's id guarantees that it pays once.
  static Morning? settle({
    required Night night,
    required GameState state,
    required Iterable<Guest> catalog,
    required Set<String> activeEventIds,
  }) {
    if (state.streak.includes(night.plan)) return null;

    final score = NightScore.of(night);
    final streak = state.streak.record(night.plan, score.grade);
    final arrivals = ArrivalRules.arrivals(
      grade: score.grade,
      streak: streak.current,
      catalog: catalog,
      book: state.book,
      openAreas: state.inn.areas.keys.toSet(),
      activeEventIds: activeEventIds,
      random: SeededRandom.from([
        state.inn.seed,
        night.plan.bedtime.millisecondsSinceEpoch,
      ]),
    );
    final coins = CoinRules.forNight(
      score: score,
      streak: streak.current,
      arrivals: arrivals,
      inn: state.inn,
    );
    return Morning(
      score: score,
      arrivals: arrivals,
      coins: coins,
      state: GameState(
        inn: RepairRules.overnight(state.inn, score.grade),
        wallet: state.wallet.earn(coins),
        streak: streak,
        book: arrivals.fold(
          state.book,
          (book, guest) => book.welcome(guest.id, night.plan.date),
        ),
      ),
    );
  }
}
