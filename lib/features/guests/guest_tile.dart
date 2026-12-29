import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/features/guests/guest_portrait.dart';
import 'package:night_inn/features/guests/guests_routes.dart';
import 'package:night_inn/features/guests/guests_strings.dart';

/// How many tiles fit side by side into [width].
int guestColumns(BuildContext context, double width) {
  // Narrowest that a tile gets, before the user's text size.
  final tile = MediaQuery.textScalerOf(context).scale(100);
  return math.max(
    1,
    (width + PixelMetrics.gapSmall) ~/ (tile + PixelMetrics.gapSmall),
  );
}

class GuestTileRow extends StatelessWidget {
  const new({required this.columns, required this.tiles, super.key});

  final int columns;
  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var column = 0; column < columns; column++) ...[
          if (column > 0) const SizedBox(width: PixelMetrics.gapSmall),
          Expanded(child: tiles.elementAtOrNull(column) ?? const SizedBox()),
        ],
      ],
    ),
  );
}

/// A guest who opens their page in the guest book.
class GuestTile extends StatelessWidget {
  const new({
    required this.guest,
    required this.met,
    required this.sheet,
    super.key,
  });

  static const _pressed = PixelFrameColors(
    fill: NightPalette.panelShade,
    light: NightPalette.outline,
    shade: NightPalette.panelShade,
    outline: NightPalette.outline,
  );
  static const _focused = PixelFrameColors(
    fill: NightPalette.panel,
    light: NightPalette.panelLight,
    shade: NightPalette.panelShade,
    outline: NightPalette.star,
  );

  final Guest guest;
  final bool met;
  final PixelSpriteSheet sheet;

  @override
  Widget build(BuildContext context) => PixelTappable(
    onPressed: () => context.push(guestLocation(guest.id)),
    semanticLabel: met ? guest.name : GuestsStrings.unknownTile(guest.rarity),
    builder: (context, state) => CustomPaint(
      painter: PixelFramePainter(
        unit: PixelMetrics.unitOf(context),
        colors: state.pressed
            ? _pressed
            : state.focused
            ? _focused
            : PixelPanel.colors,
      ),
      child: Padding(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        child: Column(
          children: [
            PixelSnap(
              child: GuestPortrait(sheet: sheet, guest: guest, met: met),
            ),
            const SizedBox(height: PixelMetrics.gapSmall),
            PixelText(
              met ? guest.name : GuestsStrings.unknownName,
              color: met ? NightPalette.text : NightPalette.textMuted,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}
