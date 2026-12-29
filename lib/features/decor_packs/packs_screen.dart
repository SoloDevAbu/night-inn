import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/decor_packs/decor_pack.dart';
import 'package:night_inn/features/decor_packs/pack_providers.dart';
import 'package:night_inn/features/decor_packs/pack_strings.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/paywall/paywall.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// Shows what is in each decoration pack, and sells it.
class PacksScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packs = ref.watch(decorPacksProvider);
    final art = ref.watch(innSpritesProvider);
    final owned = ref.watch(ownedPacksProvider);
    return PixelScreen(
      title: PackStrings.title,
      child: switch ((packs, art, owned)) {
        (
          AsyncData(value: final packs),
          AsyncData(value: final art),
          AsyncValue(value: final owned?),
        ) =>
          _Shelf(packs: packs, art: art, owned: owned),
        (AsyncError(), _, _) ||
        (_, AsyncError(), _) ||
        (_, _, AsyncError()) => ListView(
          padding: const EdgeInsets.all(PixelMetrics.gap),
          children: [
            const PixelText(PackStrings.failed),
            const SizedBox(height: PixelMetrics.gap),
            PixelButton(
              label: PaywallStrings.tryAgain,
              onPressed: () {
                if (packs.hasError) {
                  ref
                    ..invalidate(decorationCatalogProvider)
                    ..invalidate(decorPacksProvider);
                }
                if (art.hasError) ref.invalidate(innSpritesProvider);
                if (owned.hasError) ref.invalidate(entitlementsProvider);
              },
            ),
          ],
        ),
        _ => const Padding(
          padding: EdgeInsets.all(PixelMetrics.gap),
          child: PixelText(PackStrings.loading),
        ),
      },
    );
  }
}

class _Shelf extends ConsumerStatefulWidget {
  const new({required this.packs, required this.art, required this.owned});

  final List<DecorPack> packs;
  final InnSprites art;
  final Set<String> owned;

  @override
  ConsumerState<_Shelf> createState() => _ShelfState();
}

class _ShelfState extends ConsumerState<_Shelf> {
  /// Google Play shows one window at a time.
  bool _isBusy = false;

  Future<void> _run(
    Future<StoreReply<Entitlements>> Function() request, {
    required String Function(Entitlements owned) done,
    required String pending,
  }) async {
    setState(() => _isBusy = true);
    final StoreReply<Entitlements> reply;
    try {
      reply = await request();
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
    final message = switch (reply) {
      Answer(:final value) => done(value),
      Cancelled() => null,
      Pending() => pending,
      Refused(:final problem) => PaywallStrings.problem(problem),
    };
    if (message != null && mounted) showPixelToast(context, message);
  }

  Future<void> _buy(DecorPack pack, PackOffer offer) => _run(
    () => ref.read(storeKeeperProvider).buyPack(offer),
    done: (owned) => owned.ownsPack(pack.id)
        ? PackStrings.bought(pack.name)
        // The store took the purchase but unlocked nothing.
        : PaywallStrings.problem(StoreProblem.failed),
    pending: PackStrings.pending(pack.name),
  );

  Future<void> _restore() => _run(
    ref.read(storeKeeperProvider).restore,
    done: (owned) => owned.packIds.isEmpty
        ? PackStrings.nothingToRestore
        : PackStrings.restored,
    pending: PaywallStrings.pending,
  );

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(plusStoreProvider);
    final hasAll = widget.packs.every((pack) => widget.owned.contains(pack.id));
    // Somebody who has everything needs no prices.
    final offers = store == null || hasAll
        ? null
        : ref.watch(packOffersProvider);
    final problem = switch (offers) {
      AsyncData(value: Refused(:final problem)) => problem,
      AsyncData(value: Answer()) || AsyncLoading() || null => null,
      _ => StoreProblem.failed,
    };
    return ListView(
      padding: const EdgeInsets.all(PixelMetrics.gapSmall),
      children: [
        if (store == null) ...[
          const PixelText(PaywallStrings.noStore),
          const SizedBox(height: PixelMetrics.gap),
        ] else if (store.isPractice) ...[
          const PixelText(
            PaywallStrings.practice,
            color: NightPalette.textMuted,
          ),
          const SizedBox(height: PixelMetrics.gap),
        ],
        const PixelText(PackStrings.intro),
        const SizedBox(height: PixelMetrics.gap),
        if (problem != null) ...[
          PixelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PixelText(PaywallStrings.problem(problem)),
                const SizedBox(height: PixelMetrics.gap),
                PixelButton(
                  label: PaywallStrings.tryAgain,
                  onPressed: () => ref.invalidate(packOffersProvider),
                ),
              ],
            ),
          ),
          const SizedBox(height: PixelMetrics.gap),
        ],
        for (final pack in widget.packs) ...[
          _PackPanel(
            pack: pack,
            art: widget.art,
            footer: _footer(pack, offers),
          ),
          const SizedBox(height: PixelMetrics.gap),
        ],
        if (store != null)
          PixelButton(
            label: PaywallStrings.restore,
            kind: PixelButtonKind.secondary,
            onPressed: _isBusy ? null : () => unawaited(_restore()),
          ),
      ],
    );
  }

  /// What the user can do with [pack].
  List<Widget> _footer(
    DecorPack pack,
    AsyncValue<StoreReply<List<PackOffer>>>? offers,
  ) {
    if (widget.owned.contains(pack.id)) {
      return [
        const PixelText(PackStrings.yours, color: NightPalette.good),
        const SizedBox(height: PixelMetrics.gapSmall),
        PixelButton(
          label: PackStrings.decorate,
          semanticLabel: DesignStrings.partOf(pack.name, PackStrings.decorate),
          kind: PixelButtonKind.secondary,
          // Every piece may stand in the lobby, which is always open.
          onPressed: () => context.go(decorateLocation(AreaId.lobby)),
        ),
      ];
    }
    return switch (offers) {
      AsyncData(value: Answer(value: final offers)) => [
        if (offers.where((offer) => offer.packId == pack.id).firstOrNull
            case final offer?)
          PixelButton(
            label: PackStrings.buy(offer.price),
            semanticLabel: DesignStrings.partOf(
              pack.name,
              PackStrings.buy(offer.price),
            ),
            onPressed: _isBusy ? null : () => unawaited(_buy(pack, offer)),
          )
        else
          const PixelText(
            PackStrings.notForSale,
            color: NightPalette.textMuted,
          ),
      ],
      AsyncLoading() => const [
        PixelText(PackStrings.asking, color: NightPalette.textMuted),
      ],
      _ => const [],
    };
  }
}

class _PackPanel extends StatelessWidget {
  const new({required this.pack, required this.art, required this.footer});

  final DecorPack pack;
  final InnSprites art;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) => PixelPanel(
    title: pack.name,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelText(pack.story),
        const SizedBox(height: PixelMetrics.gap),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            runSpacing: PixelMetrics.gap,
            children: [
              for (final item in pack.items)
                SizedBox(
                  // With large text there is no room for three names.
                  width:
                      (constraints.maxWidth /
                              (PixelMetrics.hasLargeText(context) ? 1 : 3))
                          .floorToDouble(),
                  child: MergeSemantics(
                    child: Column(
                      children: [
                        ItemPicture(
                          art: art,
                          id: item.id,
                          size: 72,
                          semanticLabel: item.look,
                        ),
                        const SizedBox(height: PixelMetrics.gapSmall),
                        PixelText(
                          item.name,
                          textAlign: TextAlign.center,
                          color: NightPalette.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: PixelMetrics.gap),
        ...footer,
      ],
    ),
  );
}
