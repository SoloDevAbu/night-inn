import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/economy/coin_balance.dart';
import 'package:night_inn/features/economy/decoration_catalog.dart';
import 'package:night_inn/features/economy/economy_loader.dart';
import 'package:night_inn/features/economy/economy_providers.dart';
import 'package:night_inn/features/economy/economy_strings.dart';
import 'package:night_inn/features/economy/room_picture.dart';

/// Sells decorations, with those for the room called [area] first. Closes with
/// the `OwnedDecoration` that was bought.
class ShopScreen extends StatelessWidget {
  const new({required this.area, required this.parts, super.key});

  final AreaId area;

  /// What other features add below the coins.
  final List<WidgetBuilder> parts;

  @override
  Widget build(BuildContext context) => PixelScreen(
    title: EconomyStrings.shop,
    child: EconomyLoader(
      builder: (context, data) {
        final items = [
          for (final item in data.catalog.forCoins)
            if (_known(data.inn, item).isNotEmpty) item,
        ];
        bool isForRoom(DecorationItem item) =>
            item.decoration.areas.contains(area);
        final others = items.where((item) => !isForRoom(item)).toList();
        final rows = [
          Padding(
            padding: const EdgeInsets.all(PixelMetrics.gapSmall),
            child: CoinBalance(data.wallet),
          ),
          for (final part in parts) part(context),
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
    final piece = await ref.read(innBuilderProvider).buy(item.decoration);
    if (!context.mounted) return;
    if (piece == null) {
      return showPixelToast(
        context,
        EconomyStrings.changed,
        icon: PixelGlyph.warning,
      );
    }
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
      trailing: PixelText(
        EconomyStrings.coins(item.price),
        color: item.price > data.wallet.coins
            ? NightPalette.textMuted
            : NightPalette.lamp,
      ),
      onTap: () => unawaited(_show(context, ref)),
    );
  }
}
