import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/friends/friends.dart';
import 'package:night_inn/features/shared_inn/shared_inn_providers.dart';
import 'package:night_inn/features/shared_inn/shared_inn_server.dart';
import 'package:night_inn/features/shared_inn/shared_inn_strings.dart';

/// Lets the building screens work on the shared inn.
final class SharedInnSite implements BuildSite {
  const new();

  @override
  String get location => '/shared/build';
  @override
  String get earnHint => SharedInnStrings.earnHint;
  @override
  String? get historyLocation => null;

  @override
  AsyncValue<BuildState> watch(WidgetRef ref) {
    final house = ref.watch(sharedHouseProvider);
    return switch (house.value) {
      Done(value: SharedHouse(:final inn?)) => AsyncData((
        inn: inn.inn,
        wallet: Wallet(inn.coins),
        owned: inn.decorations,
      )),
      _ when house.isLoading => const AsyncLoading(),
      // Offline, or not in the inn any more.
      _ => AsyncError(StateError('No shared inn'), StackTrace.empty),
    };
  }

  @override
  void retry(WidgetRef ref) => ref.read(friendsRefreshProvider.notifier).now();

  @override
  Future<BuildResult> open(WidgetRef ref, AreaId area) async =>
      await ref.read(sharedBuilderProvider)?.open(area) ?? BuildResult.noAnswer;

  @override
  Future<BuildResult> upgrade(WidgetRef ref, Area area) async =>
      await ref.read(sharedBuilderProvider)?.upgrade(area) ??
      BuildResult.noAnswer;

  @override
  Future<({BuildResult result, int left})> repair(
    WidgetRef ref,
    AreaId area,
  ) async =>
      await ref.read(sharedBuilderProvider)?.repair(area) ??
      (result: BuildResult.noAnswer, left: 0);

  @override
  Future<({BuildResult result, OwnedDecoration? piece})> buy(
    WidgetRef ref,
    Decoration decoration,
  ) async =>
      await ref.read(sharedBuilderProvider)?.buy(decoration) ??
      (result: BuildResult.noAnswer, piece: null);

  @override
  Future<BuildResult> place(
    WidgetRef ref,
    OwnedDecoration piece, {
    required OwnedDecoration from,
    required bool Function(List<OwnedDecoration> owned) fits,
  }) async =>
      await ref
          .read(sharedBuilderProvider)
          ?.place(piece, from: from, fits: fits) ??
      BuildResult.noAnswer;
}
