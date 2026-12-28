import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/balance/building_prices.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/inn/building_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/repair_rules.dart';
import 'package:night_inn/features/economy/coin_balance.dart';
import 'package:night_inn/features/economy/economy_loader.dart';
import 'package:night_inn/features/economy/economy_providers.dart';
import 'package:night_inn/features/economy/economy_routes.dart';
import 'package:night_inn/features/economy/economy_strings.dart';
import 'package:night_inn/features/economy/inn_builder.dart';
import 'package:night_inn/features/economy/room_picture.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// Every area of the inn: repair it, upgrade it, decorate it or open it.
class BuildScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => PixelScreen(
    title: EconomyStrings.buildTitle,
    child: EconomyLoader(
      builder: (context, data) {
        final cards = [
          _Coins(data.wallet),
          for (final area in AreaId.values)
            if (data.inn.areas[area] case final room?)
              _OpenArea(room: room, data: data)
            else if (BuildingRules.isKnown(data.inn, area))
              _ClosedArea(area: area, data: data),
        ];
        return ListView.separated(
          padding: const EdgeInsets.all(PixelMetrics.gapSmall),
          itemCount: cards.length,
          separatorBuilder: (_, _) =>
              const SizedBox(height: PixelMetrics.gapSmall),
          itemBuilder: (_, index) => cards[index],
        );
      },
    ),
  );
}

class _Coins extends StatelessWidget {
  const new(this.wallet);

  final Wallet wallet;

  @override
  Widget build(BuildContext context) => PixelPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CoinBalance(wallet),
        const SizedBox(height: PixelMetrics.gapSmall),
        const PixelText(EconomyStrings.earnHint, color: NightPalette.textMuted),
        const SizedBox(height: PixelMetrics.gapSmall),
        PixelButton(
          label: EconomyStrings.history,
          kind: PixelButtonKind.secondary,
          onPressed: () => context.push(coinHistoryLocation),
        ),
      ],
    ),
  );
}

/// Tells the user why nothing happened, if it needs telling.
void _explain(BuildContext context, BuildResult result) {
  if (result == BuildResult.notPossible ||
      result == BuildResult.notEnoughCoins) {
    showPixelToast(context, EconomyStrings.changed, icon: PixelGlyph.warning);
  }
}

class _OpenArea extends ConsumerWidget {
  const new({required this.room, required this.data});

  final Area room;
  final EconomyData data;

  Future<void> _repair(BuildContext context, WidgetRef ref) async {
    final telemetry = ref.read(telemetryProvider);
    final result = await ref.read(innBuilderProvider).repair(room.id);
    // Refused means that a first tap repaired everything already.
    if (result is! Repaired) return;
    telemetry.track(const AnalyticsEvent.damageRepaired());
    if (!context.mounted) return;
    final isWhole = result.inn.areas[room.id]!.damage == 0;
    showPixelToast(
      context,
      isWhole ? EconomyStrings.repaired(room.id) : EconomyStrings.repairedPart,
      icon: PixelGlyph.check,
    );
  }

  Future<void> _upgrade(BuildContext context, WidgetRef ref, int price) async {
    final next = Area(room.id, level: room.level + 1);
    final confirmed = await showPixelDialog<bool>(
      context: context,
      builder: (context) => _Question(
        title: EconomyStrings.upgradeTitle(room.id),
        picture: _AreaPicture(area: room.id, room: next, data: data),
        text: EconomyStrings.upgradeDetail(next.level),
        confirmLabel: EconomyStrings.upgrade(price),
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final result = await ref.read(innBuilderProvider).upgrade(room);
    if (!context.mounted) return;
    if (result == BuildResult.done) {
      showPixelToast(
        context,
        EconomyStrings.upgraded(room.id, next.level),
        icon: PixelGlyph.check,
      );
    } else {
      _explain(context, result);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final upgradePrice = BuildingRules.upgradePrice(room);
    return PixelPanel(
      title: EconomyStrings.areaName(room.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AreaPicture(area: room.id, room: room, data: data),
          const SizedBox(height: PixelMetrics.gapSmall),
          PixelText(
            EconomyStrings.level(room.level),
            style: PixelTextStyle.label,
          ),
          const SizedBox(height: PixelMetrics.gapSmall),
          if (room.damage > 0) ...[
            const PixelText(EconomyStrings.condition),
            const SizedBox(height: PixelMetrics.gapSmall),
            PixelProgressBar(
              value: 1 - room.damage / Area.maxDamage,
              semanticLabel: EconomyStrings.condition,
              color: room.look == DamageLook.wrecked
                  ? NightPalette.dangerLight
                  : NightPalette.lamp,
            ),
            const SizedBox(height: PixelMetrics.gapSmall),
            ..._repairs(context, ref),
          ] else if (upgradePrice != null)
            PriceButton(
              label: EconomyStrings.upgrade(upgradePrice),
              price: upgradePrice,
              wallet: data.wallet,
              onPressed: () => unawaited(_upgrade(context, ref, upgradePrice)),
            )
          else
            const PixelText(
              EconomyStrings.finest,
              color: NightPalette.textMuted,
            ),
          const SizedBox(height: PixelMetrics.gapSmall),
          PixelButton(
            label: EconomyStrings.decorateArea(room.id),
            kind: PixelButtonKind.secondary,
            onPressed: () => context.push(decorateLocation(room.id)),
          ),
        ],
      ),
    );
  }

  List<Widget> _repairs(BuildContext context, WidgetRef ref) {
    final full = RepairRules.fullCost(room);
    final offer = RepairRules.repair(
      inn: data.inn,
      wallet: data.wallet,
      areaId: room.id,
    );
    final cost = offer is Repaired ? offer.cost : null;
    return [
      PixelButton(
        label: cost == null || cost == full
            ? EconomyStrings.repair(full)
            : EconomyStrings.repairPart(cost),
        icon: PixelGlyph.coin,
        onPressed: cost == null ? null : () => unawaited(_repair(context, ref)),
      ),
      if (cost != full) ...[
        const SizedBox(height: PixelMetrics.gapSmall),
        const PixelText(
          EconomyStrings.repairFree,
          color: NightPalette.textMuted,
        ),
      ],
    ];
  }
}

class _ClosedArea extends ConsumerWidget {
  const new({required this.area, required this.data});

  final AreaId area;
  final EconomyData data;

  /// Nothing about it may say what it is.
  bool get _isSecret => area == AreaId.basement;

  Future<void> _open(BuildContext context, WidgetRef ref, int price) async {
    final confirmed = await showPixelDialog<bool>(
      context: context,
      builder: (context) => _Question(
        title: EconomyStrings.openTitle(area),
        text: EconomyStrings.openDetail(area),
        confirmLabel: _priceLabel(price),
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final telemetry = ref.read(telemetryProvider);
    // This card is gone as soon as the area is open.
    final navigator = Navigator.of(context);
    final result = await ref.read(innBuilderProvider).open(area);
    if (result != BuildResult.done) {
      if (context.mounted) _explain(context, result);
      return;
    }
    telemetry.track(AnalyticsEvent.areaOpened(area));
    if (!navigator.mounted) return;
    await showPixelDialog<void>(
      context: navigator.context,
      builder: (context) => PixelDialog(
        title: EconomyStrings.openedTitle(area),
        actions: [
          PixelButton(
            label: EconomyStrings.lovely,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AreaPicture(area: area, room: Area(area), data: data),
            const SizedBox(height: PixelMetrics.gap),
            PixelText(EconomyStrings.opened(area)),
          ],
        ),
      ),
    );
  }

  String _priceLabel(int price) =>
      _isSecret ? EconomyStrings.look(price) : EconomyStrings.open(price);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final price = BuildingPrices.opening(area)!;
    final first = BuildingRules.opensAfter(data.inn, area);
    return PixelPanel(
      title: _isSecret
          ? EconomyStrings.secretTitle
          : EconomyStrings.areaName(area),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!_isSecret) ...[
            _AreaPicture(area: area, room: null, data: data),
            const SizedBox(height: PixelMetrics.gapSmall),
          ],
          PixelText(EconomyStrings.areaTeaser(area)),
          const SizedBox(height: PixelMetrics.gapSmall),
          if (first == null)
            PriceButton(
              label: _priceLabel(price),
              price: price,
              wallet: data.wallet,
              onPressed: () => unawaited(_open(context, ref, price)),
            )
          else
            PixelText(
              EconomyStrings.openAfter(first),
              color: NightPalette.textMuted,
            ),
        ],
      ),
    );
  }
}

class _AreaPicture extends StatelessWidget {
  const new({required this.area, required this.room, required this.data});

  final AreaId area;
  final Area? room;
  final EconomyData data;

  InnSprites get _art => data.art;

  @override
  Widget build(BuildContext context) {
    final room = this.room;
    return RoomPicture(
      art: _art,
      area: area,
      room: room,
      decorations: data.owned,
      semanticLabel: room == null
          ? EconomyStrings.closedLook(area)
          : EconomyStrings.roomLook(room, data.namesIn(area)),
    );
  }
}

/// Asks before coins are spent. Closes with true for yes.
class _Question extends StatelessWidget {
  const new({
    required this.title,
    required this.text,
    required this.confirmLabel,
    this.picture,
  });

  final String title;
  final String text;
  final String confirmLabel;
  final Widget? picture;

  @override
  Widget build(BuildContext context) => PixelDialog(
    title: title,
    actions: [
      PixelButton(
        label: confirmLabel,
        icon: PixelGlyph.coin,
        onPressed: () => Navigator.of(context).pop(true),
      ),
      PixelButton(
        label: EconomyStrings.cancel,
        kind: PixelButtonKind.secondary,
        onPressed: () => Navigator.of(context).pop(false),
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (picture case final picture?) ...[
          picture,
          const SizedBox(height: PixelMetrics.gap),
        ],
        PixelText(text),
      ],
    ),
  );
}
