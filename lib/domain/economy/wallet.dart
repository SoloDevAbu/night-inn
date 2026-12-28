import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/core/value.dart';

/// The user's coins. Never negative.
final class Wallet extends Value {
  new([this.coins = 0]) {
    RangeError.checkNotNegative(coins, 'coins');
  }

  final int coins;

  Wallet earn(int amount) =>
      Wallet(coins + RangeError.checkNotNegative(amount, 'amount'));

  /// Returns null when there are not enough coins.
  Wallet? spend(int amount) {
    RangeError.checkNotNegative(amount, 'amount');
    return amount > coins ? null : Wallet(coins - amount);
  }

  @override
  List<Object?> get props => [coins];
}

/// Stored by name, so do not rename.
enum CoinReason {
  night,
  quest,
  gift,
  repair,
  upgrade,
  area,
  decoration,

  /// Sets the balance when a saved inn is brought back to a phone.
  restored,
}

/// One line in the coin history.
final class CoinEntry extends Value {
  new({
    required this.id,
    required this.amount,
    required this.reason,
    required DateTime at,
  }) : at = requireUtc(at, 'at');

  /// Built from what caused it, such as the night's id, so that saving the same
  /// payment twice can be refused.
  final String id;

  /// Negative for spending.
  final int amount;
  final CoinReason reason;
  final DateTime at;

  @override
  List<Object?> get props => [id, amount, reason, at];
}
