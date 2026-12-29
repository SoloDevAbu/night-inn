import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/economy/build_site.dart';
import 'package:night_inn/features/economy/decoration_catalog.dart';
import 'package:night_inn/features/economy/economy_providers.dart';
import 'package:night_inn/features/economy/economy_strings.dart';
import 'package:night_inn/features/economy/inn_builder.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// Everything that building and decorating works with. The coins and the
/// decorations are those of the [BuildSite].
typedef EconomyData = ({
  BuildSite site,
  Inn inn,
  Wallet wallet,
  List<OwnedDecoration> owned,
  DecorationCatalog catalog,
  InnSprites art,
});

/// Waits for the [EconomyData] and follows its changes.
class EconomyLoader extends ConsumerWidget {
  const new({required this.site, required this.builder, super.key});

  final BuildSite site;

  final Widget Function(BuildContext context, EconomyData data) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = site.watch(ref);
    final catalog = ref.watch(decorationCatalogProvider);
    final art = ref.watch(innSpritesProvider);
    if ((state.value, catalog.value, art.value) case (
      final state?,
      final catalog?,
      final art?,
    )) {
      return builder(context, (
        site: site,
        inn: state.inn,
        wallet: state.wallet,
        owned: state.owned,
        catalog: catalog,
        art: art,
      ));
    }
    // While it tries again, a provider still remembers its last error.
    final parts = <AsyncValue<Object?>>[state, catalog, art];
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
          container: true,
          liveRegion: true,
          child: const PixelText(EconomyStrings.failed),
        ),
        const SizedBox(height: PixelMetrics.gap),
        PixelButton(
          label: EconomyStrings.tryAgain,
          onPressed: () {
            if (state.hasError) site.retry(ref);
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

/// Tells the user why nothing happened, if it needs telling.
void explainBuildResult(BuildContext context, BuildResult result) {
  final text = switch (result) {
    BuildResult.done || BuildResult.alreadyDone => null,
    BuildResult.notEnoughCoins ||
    BuildResult.notPossible => EconomyStrings.changed,
    BuildResult.noAnswer => EconomyStrings.noAnswer,
  };
  if (text == null) return;
  showPixelToast(context, text, icon: PixelGlyph.warning);
}
