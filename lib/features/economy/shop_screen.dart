import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/economy/build_site.dart';
import 'package:night_inn/features/economy/coin_balance.dart';
import 'package:night_inn/features/economy/decoration_catalog.dart';
import 'package:night_inn/features/economy/economy_loader.dart';
import 'package:night_inn/features/economy/economy_strings.dart';
import 'package:night_inn/features/economy/room_picture.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/feedback/feedback.dart';

/// Sells decorations, with those of the festival that is on and those for the
/// room called [area] first. Closes with
/// the `OwnedDecoration` that was bought.
class ShopScreen extends ConsumerWidget {
  const new({
    required this.site,
    required this.area,
    required this.parts,
    super.key,
  });

  final BuildSite site;
  final AreaId area;

  /// What other features add below the coins.
  final List<WidgetBuilder> parts;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelScreen(
    title: EconomyStrings.shop,
    child: EconomyLoader(
      site: site,
      builder: (context, data) {
        List<DecorationItem> known(Iterable<DecorationItem> items) => [
          for (final item in items)
            if (_known(data.inn, item).isNotEmpty) item,
        ];
        final items = known(data.catalog.forCoins);
        // Without the calendar the rest of the shop still works.
        final festival = ref.watch(currentFestivalProvider).value;
        bool isForRoom(DecorationItem item) =>
            item.decoration.areas.contains(area);
        final others = items.where((item) => !isForRoom(item)).toList();
        final rows = [
          Padding(
            padding: const EdgeInsets.all(PixelMetrics.gapSmall),
            child: CoinBalance(data.wallet),
          ),
          for (final part in parts) part(context),
          if (festival != null) ...[
            _Heading(EconomyStrings.festival(festival.event)),
            for (final item in known(data.catalog.inEvent(festival.id)))
              _Item(item, data),
          ],
          _Heading(EconomyStrings.fitsIn(area)),
          for (final item in items.where(isForRoom)) _Item(item, data),
          if (others.isNotEmpty) const _Heading(EconomyStrings.otherRooms),
          for (final item in others) _Item(item, data),
        ];
        return PixelListView(
          padding: const EdgeInsets.all(PixelMetrics.gapSmall),
          itemCount: rows.length,
          itemBuilder: (_, index) => rows[index],
        );
      },
    ),
  );
}

/// Where [item] may stand, without giving away that there is a basement.
Iterable<AreaId> _known(Inn inn, DecorationItem item) => item.decoration.areas
    .where((area) => area != AreaId.basement || inn.isOpen(area));

class _Heading extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      PixelMetrics.gapSmall,
      PixelMetrics.gap,
      PixelMetrics.gapSmall,
      PixelMetrics.gapSmall,
    ),
    child: Semantics(
      container: true,
      header: true,
      child: PixelText(text, style: PixelTextStyle.label),
    ),
  );
}

class _Item extends ConsumerWidget {
  const new(this.item, this.data);

  final DecorationItem item;
  final EconomyData data;

  Future<void> _show(BuildContext context, WidgetRef ref) async {
    final areas = _known(data.inn, item);
    final confirmed = await showPixelDialog<bool>(
      context: context,
      builder: (context) => PixelDialog(
        title: item.name,
        actions: [
          if (areas.any(data.inn.isOpen))
            PriceButton(
              label: EconomyStrings.buy(item.price),
              price: item.price,
              wallet: data.wallet,
              onPressed: () => Navigator.of(context).pop(true),
            )
          else
            PixelText(
              EconomyStrings.openFirst(areas),
              color: NightPalette.textMuted,
            ),
          PixelButton(
            label: EconomyStrings.cancel,
            kind: PixelButtonKind.secondary,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
        child: Column(
          children: [
            ItemPicture(
              art: data.art,
              id: item.id,
              size: 128,
              semanticLabel: item.look,
            ),
            const SizedBox(height: PixelMetrics.gap),
            PixelText(
              EconomyStrings.elsewhere(EconomyStrings.areas(areas)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final feedback = ref.read(feedbackProvider);
    final (:result, :piece) = await data.site.buy(ref, item.decoration);
    if (piece != null) feedback.play(GameCue.place);
    if (!context.mounted) return;
    if (piece == null) return explainBuildResult(context, result);
    context.pop(piece);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = data.owned
        .where((piece) => piece.decorationId == item.id)
        .length;
    return PixelListRow(
      title: item.name,
      subtitle: count == 0 ? null : EconomyStrings.owned(count),
      leading: ItemPicture(art: data.art, id: item.id),
      value: PixelText(
        EconomyStrings.coins(item.price),
        color: item.price > data.wallet.coins
            ? NightPalette.textMuted
            : NightPalette.lamp,
      ),
      onTap: () => unawaited(_show(context, ref)),
    );
  }
}
