import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/game/game_repository.dart';
import 'package:night_inn/data/inn/decoration_repository.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/domain/balance/building_prices.dart';
import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/inn/building_rules.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/repair_rules.dart';

enum BuildResult {
  done,

  /// Done before, such as by the first half of a double tap.
  alreadyDone,
  notEnoughCoins,

  /// The inn changed since the user looked, such as through a monster. Nothing
  /// was paid.
  notPossible,

  /// The server did not answer, so it is not clear whether it happened.
  noAnswer,
}

/// Spends the user's coins on the inn. Whatever is paid for is saved together
/// with the payment or not at all.
final class InnBuilder {
  const new({
    required this._wallet,
    required this._inns,
    required this._decorations,
    required this._game,
    required this._clock,
    required this._newId,
  });

  final WalletRepository _wallet;
  final InnRepository _inns;
  final DecorationRepository _decorations;
  final GameRepository _game;
  final UtcClock _clock;
  final String Function() _newId;

  Future<BuildResult> open(AreaId area) async {
    final price = BuildingPrices.opening(area);
    if (price == null) return BuildResult.alreadyDone;
    return await _change(
      // An area opens once, so the same id again is the same purchase.
      id: 'area-${area.name}',
      price: price,
      reason: CoinReason.area,
      isPossible: (inn) => BuildingRules.canOpen(inn, area),
      change: (inn) => inn.unlock(area),
    );
  }

  /// Upgrades [area] from the level that the user sees. If it has another level
  /// by now, nothing happens.
  Future<BuildResult> upgrade(Area area) async {
    final price = BuildingRules.upgradePrice(area);
    if (price == null) return BuildResult.notPossible;
    return await _change(
      id: 'upgrade-${area.id.name}-${area.level + 1}',
      price: price,
      reason: CoinReason.upgrade,
      isPossible: (inn) => switch (inn.areas[area.id]) {
        final now? => now.level == area.level && BuildingRules.canUpgrade(now),
        null => false,
      },
      change: (inn) => inn.levelUp(area.id),
    );
  }

  /// Repairs as much of [area] as the coins allow.
  Future<RepairResult> repair(AreaId area) =>
      _game.repair(area, id: 'repair-${_newId()}', at: _clock());

  /// Buys [decoration] and puts it in storage. Returns null if there are not
  /// enough coins.
  Future<OwnedDecoration?> buy(Decoration decoration) async {
    if (decoration.packId != null) {
      throw ArgumentError.value(decoration, 'decoration', 'comes in a pack');
    }
    final id = _newId();
    final piece = OwnedDecoration(id: id, decorationId: decoration.id);
    final result = await _wallet.pay(
      _entry('decoration-$id', decoration.price, CoinReason.decoration),
      deliver: () => _decorations.save(piece),
    );
    return switch (result) {
      PaymentResult.saved => piece,
      PaymentResult.notEnoughCoins => null,
      PaymentResult.alreadySaved => throw StateError('The id $id is not new'),
    };
  }

  Future<BuildResult> _change({
    required String id,
    required int price,
    required CoinReason reason,
    required bool Function(Inn inn) isPossible,
    required Inn Function(Inn inn) change,
  }) async {
    try {
      final result = await _wallet.pay(
        _entry(id, price, reason),
        // Checked here, in the transaction, so that nothing can come between.
        deliver: () => _inns.change(
          (inn) => isPossible(inn) ? change(inn) : throw const _NotPossible(),
        ),
      );
      return switch (result) {
        PaymentResult.saved => BuildResult.done,
        PaymentResult.alreadySaved => BuildResult.alreadyDone,
        PaymentResult.notEnoughCoins => BuildResult.notEnoughCoins,
      };
    } on _NotPossible {
      return BuildResult.notPossible;
    }
  }

  CoinEntry _entry(String id, int price, CoinReason reason) =>
      CoinEntry(id: id, amount: -price, reason: reason, at: _clock());
}

/// Rolls the payment back.
final class _NotPossible implements Exception {
  const new();
}
