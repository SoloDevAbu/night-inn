import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/features/decor_packs/decor_pack.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/paywall/paywall.dart';

/// Every pack that there is, in the order of the shop.
final decorPacksProvider = FutureProvider<List<DecorPack>>(
  (ref) async => DecorPack.parseAll(
    await rootBundle.loadString('assets/content/packs/packs.json'),
    await ref.watch(decorationCatalogProvider.future),
  ),
  // The files are part of the app, so another try would fail as well.
  retry: (_, _) => null,
);

/// The ids of the packs that the user has bought. Null until that is known.
final ownedPacksProvider = Provider<Set<String>?>(
  (ref) => switch (ref.watch(entitlementsProvider)) {
    AsyncData(:final value) => value?.packIds ?? const {},
    _ => null,
  },
);

/// What the store asks for the packs. It hears from the phone only while
/// somebody watches this.
final FutureProvider<StoreReply<List<PackOffer>>> packOffersProvider =
    FutureProvider.autoDispose<StoreReply<List<PackOffer>>>((ref) async {
      final keeper = ref.watch(storeKeeperProvider);
      final packs = await ref.watch(decorPacksProvider.future);
      return await keeper.loadPacks([for (final pack in packs) pack.id]);
    });
