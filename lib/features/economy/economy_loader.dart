import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/economy/decoration_catalog.dart';
import 'package:night_inn/features/economy/economy_providers.dart';
import 'package:night_inn/features/economy/economy_strings.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// Everything that building and decorating works with.
typedef EconomyData = ({
  Inn inn,
  Wallet wallet,
  List<OwnedDecoration> owned,
  DecorationCatalog catalog,
  InnSprites art,
});

/// Waits for the [EconomyData] and follows its changes.
class EconomyLoader extends ConsumerWidget {
  const new({required this.builder, super.key});

  final Widget Function(BuildContext context, EconomyData data) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inn = ref.watch(innProvider);
    final wallet = ref.watch(walletProvider);
    final owned = ref.watch(innDecorationsProvider);
    final catalog = ref.watch(decorationCatalogProvider);
    final art = ref.watch(innSpritesProvider);
    if ((inn.value, wallet.value, owned.value, catalog.value, art.value) case (
      final inn?,
      final wallet?,
      final owned?,
      final catalog?,
      final art?,
    )) {
      return builder(context, (
        inn: inn,
        wallet: wallet,
        owned: owned,
        catalog: catalog,
        art: art,
      ));
    }
    // While it tries again, a provider still remembers its last error.
    final parts = <AsyncValue<Object?>>[inn, wallet, owned, catalog, art];
    if (!parts.any((part) => part.hasError && !part.isLoading)) {
      return const Padding(
        padding: EdgeInsets.all(PixelMetrics.gap),
        child: PixelText(EconomyStrings.loading),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(PixelMetrics.gap),
      children: [
        Semantics(
          liveRegion: true,
          child: const PixelText(EconomyStrings.failed),
        ),
        const SizedBox(height: PixelMetrics.gap),
        PixelButton(
          label: EconomyStrings.tryAgain,
          onPressed: () {
            if (inn.hasError) ref.invalidate(innProvider);
            if (wallet.hasError) ref.invalidate(walletProvider);
            if (owned.hasError) ref.invalidate(innDecorationsProvider);
            if (catalog.hasError) ref.invalidate(decorationCatalogProvider);
            if (art.hasError) ref.invalidate(innSpritesProvider);
          },
        ),
      ],
    );
  }
}

extension EconomyLookups on EconomyData {
  /// The names of the decorations in [area].
  List<String> namesIn(AreaId area) => [
    for (final piece in owned)
      if (piece.placement?.area == area) ?catalog[piece.decorationId]?.name,
  ];
}
