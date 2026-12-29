import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/balance/building_prices.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/inn/building_rules.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/repair_rules.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/shared_inn/shared_inn_server.dart';

/// Spends the coins of the shared purse on the shared inn. The rules and the
/// prices are those of the user's own inn. The server only accepts a change to
/// the inn as the user saw it, so partners cannot undo each other's work.
final class SharedBuilder {
  new({
    required this._server,
    required this._newId,
    required this._read,
    required this._show,
    required this._reload,
  });

  final SharedInnServer _server;
  final String Function() _newId;

  /// What the user sees.
  final Reply<SharedHouse>? Function() _read;
  final void Function(SharedHouse house) _show;
  final void Function() _reload;

  /// One change at a time, so that each starts from the one before.
  Future<void> _last = Future.value();

  Future<BuildResult> open(AreaId area) => _change((inn) {
    if (inn.inn.isOpen(area)) return const _Skip(BuildResult.alreadyDone);
    if (!BuildingRules.canOpen(inn.inn, area)) {
      return const _Skip(BuildResult.notPossible);
    }
    return _Step(BuildingPrices.opening(area)!, area: Area(area));
  });

  Future<BuildResult> upgrade(Area seen) => _change((inn) {
    final now = inn.inn.areas[seen.id];
    // The first half of a double tap.
    if (now?.level == seen.level + 1) {
      return const _Skip(BuildResult.alreadyDone);
    }
    if (now == null ||
        now.level != seen.level ||
        !BuildingRules.canUpgrade(now)) {
      return const _Skip(BuildResult.notPossible);
    }
    return _Step(
      BuildingRules.upgradePrice(now)!,
      area: Area(now.id, level: now.level + 1),
    );
  });

  Future<({BuildResult result, int left})> repair(AreaId area) async {
    var left = 0;
    final result = await _change((inn) {
      final repaired = RepairRules.repair(
        inn: inn.inn,
        wallet: Wallet(inn.coins),
        areaId: area,
      );
      switch (repaired) {
        case Repaired(inn: Inn(:final areas), :final cost):
          left = areas[area]!.damage;
          return _Step(cost, area: areas[area]);
        case RepairRefused():
          return const _Skip(BuildResult.alreadyDone);
      }
    });
    return (result: result, left: left);
  }

  Future<({BuildResult result, OwnedDecoration? piece})> buy(
    Decoration decoration,
  ) async {
    if (decoration.packId != null) {
      throw ArgumentError.value(decoration, 'decoration', 'comes in a pack');
    }
    final piece = OwnedDecoration(id: _newId(), decorationId: decoration.id);
    final result = await _change((_) => _Step(decoration.price, piece: piece));
    return (result: result, piece: result == BuildResult.done ? piece : null);
  }

  /// Moves [piece], which the user saw as [from]. Changes that wait before it
  /// can take its place, and so can the partner, so [fits] is asked last.
  Future<BuildResult> place(
    OwnedDecoration piece, {
    required OwnedDecoration from,
    required bool Function(List<OwnedDecoration> owned) fits,
  }) => _change((inn) {
    if (inn.decorations.contains(piece)) return const _Skip(BuildResult.done);
    final area = piece.placement?.area;
    if (!inn.decorations.contains(from) ||
        (area != null && !inn.inn.isOpen(area)) ||
        !fits(inn.decorations)) {
      return const _Skip(BuildResult.notPossible);
    }
    return _Step(0, piece: piece);
  });

  Future<BuildResult> _change(_Plan Function(SharedInn inn) plan) {
    final result = _last.then((_) async {
      final reply = _read();
      if (reply is! Done<SharedHouse>) return BuildResult.noAnswer;
      final inn = reply.value.inn;
      if (inn == null) return BuildResult.notPossible;
      switch (plan(inn)) {
        case _Skip(:final result):
          return result;
        case _Step(:final price, :final area, :final piece):
          if (price > inn.coins) return BuildResult.notEnoughCoins;
          final next = inn.change(price: price, area: area, piece: piece);
          final answer = area != null
              ? await _server.saveArea(inn.version, price, area)
              : await _server.savePiece(inn.version, price, piece!);
          if (answer case Done(value: SaveResult.saved)) {
            _show(SharedHouse(inn: next, invitations: reply.value.invitations));
            return BuildResult.done;
          }
          _reload();
          return switch (answer) {
            Done(value: SaveResult.notEnoughCoins) =>
              BuildResult.notEnoughCoins,
            // The server never takes coins for what it refuses.
            Done() ||
            Failed(problem: BackendProblem.refused) => BuildResult.notPossible,
            Failed() => BuildResult.noAnswer,
          };
      }
    });
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }
}

sealed class _Plan {
  const new();
}

/// A change to one room or one decoration.
final class _Step extends _Plan {
  const new(this.price, {this.area, this.piece});

  final int price;
  final Area? area;
  final OwnedDecoration? piece;
}

/// Nothing to change, and why.
final class _Skip extends _Plan {
  const new(this.result);

  final BuildResult result;
}
