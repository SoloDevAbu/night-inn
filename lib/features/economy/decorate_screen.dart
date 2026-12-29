import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/placement_rules.dart';
import 'package:night_inn/features/economy/build_site.dart';
import 'package:night_inn/features/economy/decoration_catalog.dart';
import 'package:night_inn/features/economy/economy_loader.dart';
import 'package:night_inn/features/economy/economy_strings.dart';
import 'package:night_inn/features/economy/inn_builder.dart';
import 'package:night_inn/features/economy/room_picture.dart';
import 'package:night_inn/features/feedback/feedback.dart';
import 'package:night_inn/game/inn/inn_layout.dart';

/// Shows one room and lets the user move decorations around in it.
class DecorateScreen extends StatelessWidget {
  const new({required this.site, required this.area, super.key});

  final BuildSite site;

  /// The room to start in.
  final AreaId area;

  @override
  Widget build(BuildContext context) => PixelScreen(
    title: EconomyStrings.decorateTitle,
    child: EconomyLoader(
      site: site,
      builder: (_, data) => _Decorator(start: area, data: data),
    ),
  );
}

/// A decoration that the user is moving. Nothing is saved until they put it
/// down.
typedef _Move = ({
  OwnedDecoration piece,
  DecorationItem item,
  Placement placement,
});

class _Decorator extends ConsumerStatefulWidget {
  const new({required this.start, required this.data});

  final AreaId start;
  final EconomyData data;

  @override
  ConsumerState<_Decorator> createState() => _DecoratorState();
}

class _DecoratorState extends ConsumerState<_Decorator> {
  late AreaId _area = widget.data.inn.isOpen(widget.start)
      ? widget.start
      : AreaId.lobby;
  _Move? _move;

  /// What was put down, by id. Each piece stays there until the inn has it,
  /// which can take a while if the inn is on a server.
  final _onTheWay = <String, OwnedDecoration>{};

  /// Which tile of the moving piece the finger holds. Null when it holds none.
  (int, int)? _grip;

  EconomyData get _data => widget.data;

  @override
  void didUpdateWidget(_Decorator oldWidget) {
    super.didUpdateWidget(oldWidget);
    // They are saved. From now on, someone else may move them.
    _data.owned.forEach(_arrived);
  }

  /// [piece] is no longer on its way. The user may have moved it again since.
  void _arrived(OwnedDecoration piece) {
    if (_onTheWay[piece.id] == piece) _onTheWay.remove(piece.id);
  }

  List<OwnedDecoration> get _owned {
    final known = {for (final piece in _data.owned) piece.id};
    return [
      for (final piece in _data.owned) _onTheWay[piece.id] ?? piece,
      for (final piece in _onTheWay.values)
        if (!known.contains(piece.id)) piece,
    ];
  }

  List<Placed> _others(String id) => _data.catalog.placed(_owned, except: id);

  bool _fits(_Move move) => PlacementRules.fits(
    move.item.footprint,
    move.placement,
    _others(move.piece.id),
  );

  /// The open rooms, or while something moves, those where it may stand.
  List<AreaId> get _rooms => [
    for (final area in _data.inn.areas.keys)
      if (_move?.item.decoration.areas.contains(area) ?? true) area,
  ];

  void _pick(OwnedDecoration piece) {
    final item = _data.catalog[piece.decorationId];
    if (item == null) return;
    final rooms = [
      for (final area in _data.inn.areas.keys)
        if (item.decoration.areas.contains(area)) area,
    ];
    if (rooms.isEmpty) return;
    setState(() {
      final placement = piece.placement;
      if (placement != null) {
        _area = placement.area;
      } else if (!rooms.contains(_area)) {
        _area = rooms.first;
      }
      _move = (
        piece: piece,
        item: item,
        placement: placement ?? _spotFor(item, piece, _area),
      );
    });
  }

  Placement _spotFor(DecorationItem item, OwnedDecoration piece, AreaId area) =>
      PlacementRules.firstFree(item.footprint, area, _others(piece.id)) ??
      PlacementRules.nearest(item.footprint, Placement(area: area, x: 0, y: 0));

  void _moveTo(int x, int y) {
    final move = _move;
    if (move == null) return;
    final placement = PlacementRules.nearest(
      move.item.footprint,
      Placement(area: _area, x: x, y: y),
    );
    if (placement == move.placement) return;
    setState(
      () => _move = (piece: move.piece, item: move.item, placement: placement),
    );
  }

  void _nudge(int dx, int dy) {
    final placement = _move!.placement;
    _moveTo(placement.x + dx, placement.y + dy);
  }

  void _turnTo(AreaId area) => setState(() {
    _area = area;
    final move = _move;
    if (move == null) return;
    _move = (
      piece: move.piece,
      item: move.item,
      placement: _spotFor(move.item, move.piece, area),
    );
  });

  Future<void> _save(_Move move, OwnedDecoration piece) async {
    setState(() {
      // Put down where it stands already, nothing will change.
      if (_onTheWay.containsKey(piece.id) || !_data.owned.contains(piece)) {
        _onTheWay[piece.id] = piece;
      }
      _move = null;
    });
    final catalog = _data.catalog;
    final telemetry = ref.read(telemetryProvider);
    final feedback = ref.read(feedbackProvider);
    try {
      final result = await _data.site.place(
        ref,
        piece,
        from: move.piece,
        fits: (owned) => switch (piece.placement) {
          null => true,
          final placement => PlacementRules.fits(
            move.item.footprint,
            placement,
            catalog.placed(owned, except: piece.id),
          ),
        },
      );
      if (result != BuildResult.done) {
        if (!mounted) return;
        setState(() => _arrived(piece));
        explainBuildResult(context, result);
      } else if (piece.placement != null) {
        telemetry.track(const AnalyticsEvent.decorationPlaced());
        feedback.play(GameCue.place);
      }
    } on Object {
      // Shows where it really is. The app reports the error.
      if (mounted) setState(() => _arrived(piece));
      rethrow;
    }
  }

  Future<void> _shop() async {
    final bought = await context.push<OwnedDecoration>(
      _data.site.shopLocation(_area),
    );
    if (bought != null && mounted) _pick(bought);
  }

  static (int, int) _tileAt(Offset art) =>
      ((art.dx / InnLayout.tile).floor(), (art.dy / InnLayout.tile).floor());

  static bool _covers(Footprint footprint, Placement at, (int, int) tile) =>
      tile.$1 >= at.x &&
      tile.$1 < at.x + footprint.columns &&
      tile.$2 >= at.y &&
      tile.$2 < at.y + footprint.rows;

  OwnedDecoration? _pieceAt((int, int) tile) {
    for (final piece in _owned) {
      final placement = piece.placement;
      final item = _data.catalog[piece.decorationId];
      if (placement != null &&
          placement.area == _area &&
          item != null &&
          _covers(item.footprint, placement, tile)) {
        return piece;
      }
    }
    return null;
  }

  void _tap(Offset art) {
    final tile = _tileAt(art);
    final move = _move;
    if (move == null) {
      final piece = _pieceAt(tile);
      if (piece != null) _pick(piece);
      return;
    }
    final Footprint(:columns, :rows) = move.item.footprint;
    _moveTo(tile.$1 - columns ~/ 2, tile.$2 - rows ~/ 2);
  }

  /// Anywhere else a finger scrolls the screen.
  bool _canGrab(Offset art) {
    final tile = _tileAt(art);
    final move = _move;
    return move == null
        ? _pieceAt(tile) != null
        : _covers(move.item.footprint, move.placement, tile);
  }

  void _grab(Offset art) {
    final tile = _tileAt(art);
    if (_move == null) {
      final piece = _pieceAt(tile);
      if (piece != null) _pick(piece);
    }
    final move = _move;
    _grip = move != null && _covers(move.item.footprint, move.placement, tile)
        ? (tile.$1 - move.placement.x, tile.$2 - move.placement.y)
        : null;
  }

  void _drag(Offset art) {
    final grip = _grip;
    if (grip == null) return;
    final (x, y) = _tileAt(art);
    _moveTo(x - grip.$1, y - grip.$2);
  }

  @override
  Widget build(BuildContext context) {
    final move = _move;
    final room = _data.inn.areas[_area]!;
    final rooms = _rooms;
    final index = rooms.indexOf(_area);
    final shown = [
      for (final piece in _owned)
        if (piece.id != move?.piece.id) piece,
      if (move != null) move.piece.placeAt(move.placement),
    ];
    return PopScope(
      // Going back first puts the piece back where it was.
      canPop: move == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _move = null);
      },
      child: ListView(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        children: [
          Row(
            children: [
              PixelButton.icon(
                icon: PixelGlyph.left,
                semanticLabel: EconomyStrings.previousRoom,
                onPressed: index > 0 ? () => _turnTo(rooms[index - 1]) : null,
              ),
              Expanded(
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  child: PixelText(
                    EconomyStrings.areaName(_area),
                    style: PixelTextStyle.label,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              PixelButton.icon(
                icon: PixelGlyph.right,
                semanticLabel: EconomyStrings.nextRoom,
                onPressed: index < rooms.length - 1
                    ? () => _turnTo(rooms[index + 1])
                    : null,
              ),
            ],
          ),
          const SizedBox(height: PixelMetrics.gapSmall),
          RoomPicture(
            art: _data.art,
            area: _area,
            room: room,
            decorations: shown,
            marker: move == null
                ? null
                : (
                    footprint: move.item.footprint,
                    placement: move.placement,
                    fits: _fits(move),
                  ),
            semanticLabel: EconomyStrings.roomLook(room, [
              for (final piece in shown)
                if (piece.placement?.area == _area)
                  ?_data.catalog[piece.decorationId]?.name,
            ]),
            onTap: _tap,
            canDrag: _canGrab,
            onDragStart: _grab,
            onDrag: _drag,
          ),
          const SizedBox(height: PixelMetrics.gapSmall),
          if (move == null)
            _Tray(
              area: _area,
              owned: _owned,
              data: _data,
              onPick: _pick,
              onShop: () => unawaited(_shop()),
            )
          else
            _MovePanel(
              move: move,
              fits: _fits(move),
              onNudge: _nudge,
              onPut: () =>
                  unawaited(_save(move, move.piece.placeAt(move.placement))),
              onStore: () => unawaited(_save(move, move.piece.store())),
              onCancel: () => setState(() => _move = null),
            ),
        ],
      ),
    );
  }
}

/// Where the moving piece goes, for fingers, keyboards and screen readers.
class _MovePanel extends StatelessWidget {
  const new({
    required this.move,
    required this.fits,
    required this.onNudge,
    required this.onPut,
    required this.onStore,
    required this.onCancel,
  });

  final _Move move;
  final bool fits;
  final void Function(int dx, int dy) onNudge;
  final VoidCallback onPut;
  final VoidCallback onStore;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final placement = move.placement;
    final hint = fits ? EconomyStrings.placeHint : EconomyStrings.inTheWay;
    return PixelPanel(
      title: move.item.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            // Apart from the title, which would be read out again each time.
            container: true,
            liveRegion: true,
            // Says where it is now, because the picture cannot be heard. It is
            // in the label, as Android only announces a change of that.
            label:
                '${EconomyStrings.spot(placement.x + 1, placement.y + 1)} '
                '$hint',
            excludeSemantics: true,
            child: PixelText(
              hint,
              color: fits ? NightPalette.textMuted : NightPalette.lamp,
            ),
          ),
          const SizedBox(height: PixelMetrics.gapSmall),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: PixelMetrics.gapSmall,
            runSpacing: PixelMetrics.gapSmall,
            children: [
              for (final (icon, label, dx, dy) in [
                (PixelGlyph.left, EconomyStrings.left, -1, 0),
                if (move.item.footprint.mount == Mount.wall) ...[
                  (PixelGlyph.up, EconomyStrings.up, 0, -1),
                  (PixelGlyph.down, EconomyStrings.down, 0, 1),
                ],
                (PixelGlyph.right, EconomyStrings.right, 1, 0),
              ])
                PixelButton.icon(
                  icon: icon,
                  semanticLabel: label,
                  repeatWhileHeld: true,
                  onPressed: () => onNudge(dx, dy),
                ),
            ],
          ),
          const SizedBox(height: PixelMetrics.gap),
          PixelButton(
            label: EconomyStrings.putHere,
            icon: PixelGlyph.check,
            onPressed: fits ? onPut : null,
          ),
          if (move.piece.placement != null) ...[
            const SizedBox(height: PixelMetrics.gapSmall),
            PixelButton(
              label: EconomyStrings.store,
              kind: PixelButtonKind.secondary,
              onPressed: onStore,
            ),
          ],
          const SizedBox(height: PixelMetrics.gapSmall),
          PixelButton(
            label: DesignStrings.cancel,
            kind: PixelButtonKind.secondary,
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}

/// What the user owns: in this room first, then in storage.
class _Tray extends StatelessWidget {
  const new({
    required this.area,
    required this.owned,
    required this.data,
    required this.onPick,
    required this.onShop,
  });

  final AreaId area;
  final List<OwnedDecoration> owned;
  final EconomyData data;
  final ValueChanged<OwnedDecoration> onPick;
  final VoidCallback onShop;

  @override
  Widget build(BuildContext context) {
    final here = _known((piece) => piece.placement?.area == area);
    final stored = _known((piece) => piece.placement == null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelButton(label: EconomyStrings.shop, onPressed: onShop),
        const SizedBox(height: PixelMetrics.gapSmall),
        if (owned.isEmpty)
          const PixelPanel(child: PixelText(EconomyStrings.nothingOwned)),
        if (stored.isNotEmpty)
          _Pieces(
            title: EconomyStrings.inStorage,
            pieces: stored,
            data: data,
            onPick: onPick,
          ),
        if (stored.isNotEmpty && here.isNotEmpty)
          const SizedBox(height: PixelMetrics.gapSmall),
        if (here.isNotEmpty)
          _Pieces(
            title: EconomyStrings.inRoom,
            pieces: here,
            data: data,
            onPick: onPick,
          ),
      ],
    );
  }

  /// By name. A piece from a newer version of the app is left out.
  List<(OwnedDecoration, DecorationItem)> _known(
    bool Function(OwnedDecoration piece) test,
  ) => [
    for (final piece in owned.where(test))
      if (data.catalog[piece.decorationId] case final item?) (piece, item),
  ]..sort((a, b) => a.$2.name.compareTo(b.$2.name));
}

class _Pieces extends StatelessWidget {
  const new({
    required this.title,
    required this.pieces,
    required this.data,
    required this.onPick,
  });

  final String title;
  final List<(OwnedDecoration, DecorationItem)> pieces;
  final EconomyData data;
  final ValueChanged<OwnedDecoration> onPick;

  @override
  Widget build(BuildContext context) => PixelPanel(
    title: title,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, (piece, item)) in pieces.indexed) ...[
          if (index > 0) const PixelDivider(),
          PixelListRow(
            title: item.name,
            subtitle: piece.placement == null
                ? EconomyStrings.place
                : EconomyStrings.move,
            leading: ItemPicture(art: data.art, id: item.id),
            onTap: () => onPick(piece),
          ),
        ],
      ],
    ),
  );
}
