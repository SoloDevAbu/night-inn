import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/economy/build_site.dart';
import 'package:night_inn/features/economy/economy_providers.dart';
import 'package:night_inn/features/economy/economy_strings.dart';
import 'package:night_inn/features/economy/room_picture.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/inn/inn.dart';

/// Shows the festival screen what the shop sells during [festival].
Widget decorationsFestivalPart(Festival festival) => _FestivalItems(festival);

class _FestivalItems extends ConsumerWidget {
  const new(this.festival);

  final Festival festival;

  static const _site = OwnInnSite();

  /// Opens the shop, and then the room, so that a new piece can be put down.
  Future<void> _shop(BuildContext context) async {
    final piece = await context.push<OwnedDecoration>(
      _site.shopLocation(AreaId.lobby),
    );
    if (piece == null || !context.mounted) return;
    unawaited(context.push(_site.decorateLocation(AreaId.lobby)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(decorationCatalogProvider).value;
    final art = ref.watch(innSpritesProvider).value;
    // The app reports every provider that fails, and the shop offers to try
    // again.
    if (catalog == null || art == null) return const SizedBox();
    return PixelPanel(
      title: EconomyStrings.festivalItems,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in catalog.inEvent(festival.id))
            MergeSemantics(
              child: PixelListRow(
                title: item.name,
                leading: ItemPicture(
                  art: art,
                  id: item.id,
                  semanticLabel: item.look,
                ),
                trailing: PixelText(EconomyStrings.coins(item.price)),
              ),
            ),
          const SizedBox(height: PixelMetrics.gapSmall),
          PixelButton(
            label: EconomyStrings.shop,
            onPressed: () => unawaited(_shop(context)),
          ),
        ],
      ),
    );
  }
}
