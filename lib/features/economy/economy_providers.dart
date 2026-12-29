import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/features/economy/decoration_catalog.dart';
import 'package:night_inn/features/economy/inn_builder.dart';

final innBuilderProvider = Provider<InnBuilder>(
  (ref) => InnBuilder(
    wallet: ref.watch(walletRepositoryProvider),
    inns: ref.watch(innRepositoryProvider),
    decorations: ref.watch(decorationRepositoryProvider),
    game: ref.watch(gameRepositoryProvider),
    clock: ref.watch(clockProvider),
    newId: ref.watch(newIdProvider),
  ),
);

/// The user's coins.
final StreamProvider<Wallet> walletProvider =
    StreamProvider.autoDispose<Wallet>(
      (ref) => ref.watch(walletRepositoryProvider).watch(),
    );

/// The latest payments, newest first.
final FutureProvider<List<CoinEntry>> coinHistoryProvider =
    FutureProvider.autoDispose<List<CoinEntry>>((ref) {
      // Every payment changes the wallet.
      ref.watch(walletProvider);
      return ref.watch(walletRepositoryProvider).loadHistory();
    });

/// Every decoration, also those in packs that the user does not have and those
/// that are out of season.
final decorationCatalogProvider = FutureProvider<DecorationCatalog>(
  (_) async => DecorationCatalog([
    for (final folder in ['items', 'packs', 'events'])
      ...DecorationCatalog.parse(
        await rootBundle.loadString('assets/content/$folder/decorations.json'),
      ).items,
  ]),
  // The files are part of the app, so another try would fail as well.
  retry: (_, _) => null,
);
