import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/features/guests/guest_catalog.dart';
import 'package:night_inn/features/guests/guest_loader.dart';
import 'package:night_inn/features/guests/guest_portrait.dart';
import 'package:night_inn/features/guests/guests_routes.dart';
import 'package:night_inn/features/guests/guests_strings.dart';

/// The collection: every guest by rarity, with those still to come as outlines.
class GuestBookScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => PixelScreen(
    title: GuestsStrings.title,
    child: GuestLoader(
      builder: (_, catalog, book, sheet) =>
          _Collection(catalog: catalog, book: book, sheet: sheet),
    ),
  );
}

class _Collection extends StatelessWidget {
  const new({required this.catalog, required this.book, required this.sheet});

  /// Narrowest that a tile gets, before the user's text size.
  static const _tileWidth = 100.0;

  final GuestCatalog catalog;
  final GuestBook book;
  final PixelSpriteSheet sheet;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final room = constraints.maxWidth - PixelMetrics.gapSmall * 2;
      final tile = MediaQuery.textScalerOf(context).scale(_tileWidth);
      final columns = math.max(
        1,
        (room + PixelMetrics.gapSmall) ~/ (tile + PixelMetrics.gapSmall),
      );
      final rows = _rows(columns);
      return ListView.builder(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        itemCount: rows.length,
        itemBuilder: (_, index) => Padding(
          padding: const EdgeInsets.only(bottom: PixelMetrics.gapSmall),
          child: rows[index],
        ),
      );
    },
  );

  bool _met(Guest guest) => book.hasMet(guest.id);

  List<Widget> _rows(int columns) {
    final guests = catalog.guests.toList();
    // Not the size of the book, which may hold guests from a newer version.
    final met = guests.where(_met).length;
    return [
      _Progress(met: met, all: guests.length),
      for (final rarity in Rarity.values)
        if ([
              for (final guest in guests)
                if (guest.rarity == rarity) guest,
            ]
            case final group when group.isNotEmpty) ...[
          _RarityHeading(
            rarity: rarity,
            met: group.where(_met).length,
            all: group.length,
          ),
          for (var start = 0; start < group.length; start += columns)
            _TileRow(
              columns: columns,
              tiles: [
                for (final guest in group.skip(start).take(columns))
                  _GuestTile(guest: guest, met: _met(guest), sheet: sheet),
              ],
            ),
        ],
    ];
  }
}

class _Progress extends StatelessWidget {
  const new({required this.met, required this.all});

  final int met;
  final int all;

  @override
  Widget build(BuildContext context) => PixelPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelText(GuestsStrings.met(met, all), style: PixelTextStyle.label),
        const SizedBox(height: PixelMetrics.gapSmall),
        PixelProgressBar(
          value: met / all,
          semanticLabel: GuestsStrings.progress,
        ),
        if (met == 0) ...[
          const SizedBox(height: PixelMetrics.gapSmall),
          const PixelText(GuestsStrings.empty, color: NightPalette.textMuted),
        ],
      ],
    ),
  );
}

class _RarityHeading extends StatelessWidget {
  const new({required this.rarity, required this.met, required this.all});

  final Rarity rarity;
  final int met;
  final int all;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: PixelMetrics.gapSmall),
    child: Semantics(
      header: true,
      child: Wrap(
        spacing: PixelMetrics.gapSmall,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          PixelText(GuestsStrings.rarity(rarity), style: PixelTextStyle.title),
          RarityStars(rarity),
          PixelText(
            GuestsStrings.count(met, all),
            color: NightPalette.textMuted,
          ),
        ],
      ),
    ),
  );
}

class _TileRow extends StatelessWidget {
  const new({required this.columns, required this.tiles});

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

class _GuestTile extends StatelessWidget {
  const new({required this.guest, required this.met, required this.sheet});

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
