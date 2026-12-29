import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/repair_rules.dart';
import 'package:night_inn/features/economy/economy_providers.dart';
import 'package:night_inn/features/economy/economy_strings.dart';
import 'package:night_inn/features/economy/inn_builder.dart';
import 'package:night_inn/features/inn/inn.dart';

/// An inn, what stands in it and the coins to build with.
typedef BuildState = ({Inn inn, Wallet wallet, List<OwnedDecoration> owned});

/// An inn that the building screens work on. Each action makes one change and
/// pays for it, or does neither.
abstract interface class BuildSite {
  /// The path of the building screen, which starts at `/`.
  String get location;

  /// Where the coins come from.
  String get earnHint;

  /// The path of the list of payments, if there is one.
  String? get historyLocation;

  /// Follows the inn for a widget that is being built.
  AsyncValue<BuildState> watch(WidgetRef ref);

  /// Tries again after [watch] had an error.
  void retry(WidgetRef ref);

  Future<BuildResult> open(WidgetRef ref, AreaId area);

  /// Upgrades [area] from the level that the user sees.
  Future<BuildResult> upgrade(WidgetRef ref, Area area);

  /// Repairs as much of [area] as the coins allow. `left` is the damage after
  /// that.
  Future<({BuildResult result, int left})> repair(WidgetRef ref, AreaId area);

  /// Buys [decoration] and puts it in storage. The piece is there if that is
  /// done.
  Future<({BuildResult result, OwnedDecoration? piece})> buy(
    WidgetRef ref,
    Decoration decoration,
  );

  /// Puts [piece] where it says. The user saw it as [from], and [fits] tells
  /// whether it has room among these decorations. An inn that others change too
  /// checks both when it is the turn of this change.
  Future<BuildResult> place(
    WidgetRef ref,
    OwnedDecoration piece, {
    required OwnedDecoration from,
    required bool Function(List<OwnedDecoration> owned) fits,
  });
}

extension BuildSiteLocations on BuildSite {
  /// Opens the room called [area], if it is open.
  String decorateLocation(AreaId area) => '$location/decorate/${area.name}';

  /// Closes with the `OwnedDecoration` that the user bought, if any.
  String shopLocation(AreaId area) => '${decorateLocation(area)}/shop';
}

/// The user's own inn, on this phone.
final class OwnInnSite implements BuildSite {
  const new();

  @override
  String get location => '/build';
  @override
  String get earnHint => EconomyStrings.earnHint;
  @override
  String get historyLocation => '/build/coins';

  @override
  AsyncValue<BuildState> watch(WidgetRef ref) {
    final inn = ref.watch(innProvider);
    final wallet = ref.watch(walletProvider);
    final owned = ref.watch(innDecorationsProvider);
    if ((inn.value, wallet.value, owned.value) case (
      final inn?,
      final wallet?,
      final owned?,
    )) {
      return AsyncData((inn: inn, wallet: wallet, owned: owned));
    }
    for (final part in <AsyncValue<Object?>>[inn, wallet, owned]) {
      // While it tries again, a provider still remembers its last error.
      if (part case AsyncValue(
        :final error?,
        :final stackTrace?,
        isLoading: false,
      )) {
        return AsyncError(error, stackTrace);
      }
    }
    return const AsyncLoading();
  }

  @override
  void retry(WidgetRef ref) {
    if (ref.read(innProvider).hasError) ref.invalidate(innProvider);
    if (ref.read(walletProvider).hasError) ref.invalidate(walletProvider);
    if (ref.read(innDecorationsProvider).hasError) {
      ref.invalidate(innDecorationsProvider);
    }
  }

  @override
  Future<BuildResult> open(WidgetRef ref, AreaId area) =>
      ref.read(innBuilderProvider).open(area);

  @override
  Future<BuildResult> upgrade(WidgetRef ref, Area area) =>
      ref.read(innBuilderProvider).upgrade(area);

  @override
  Future<({BuildResult result, int left})> repair(
    WidgetRef ref,
    AreaId area,
  ) async => switch (await ref.read(innBuilderProvider).repair(area)) {
    Repaired(:final inn) => (
      result: BuildResult.done,
      left: inn.areas[area]!.damage,
    ),
    // A first tap repaired everything already, or used the last coins.
    RepairRefused() => (result: BuildResult.alreadyDone, left: 0),
  };

  @override
  Future<({BuildResult result, OwnedDecoration? piece})> buy(
    WidgetRef ref,
    Decoration decoration,
  ) async {
    final piece = await ref.read(innBuilderProvider).buy(decoration);
    return (
      result: piece == null ? BuildResult.notEnoughCoins : BuildResult.done,
      piece: piece,
    );
  }

  @override
  Future<BuildResult> place(
    WidgetRef ref,
    OwnedDecoration piece, {
    required OwnedDecoration from,
    required bool Function(List<OwnedDecoration> owned) fits,
  }) async {
    await ref.read(decorationRepositoryProvider).save(piece);
    return BuildResult.done;
  }
}
