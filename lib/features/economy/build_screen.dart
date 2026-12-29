import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/balance/building_prices.dart';
import 'package:night_inn/domain/inn/building_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/repair_rules.dart';
import 'package:night_inn/features/economy/build_site.dart';
import 'package:night_inn/features/economy/coin_balance.dart';
import 'package:night_inn/features/economy/economy_loader.dart';
import 'package:night_inn/features/economy/economy_strings.dart';
import 'package:night_inn/features/economy/inn_builder.dart';
import 'package:night_inn/features/economy/room_picture.dart';
import 'package:night_inn/features/feedback/feedback.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// Every area of the inn: repair it, upgrade it, decorate it or open it.
class BuildScreen extends StatelessWidget {
  const new({required this.site, super.key});

  final BuildSite site;

  @override
  Widget build(BuildContext context) => PixelScreen(
    title: EconomyStrings.buildTitle,
    child: EconomyLoader(
      site: site,
      builder: (context, data) {
        final cards = [
          _Coins(data),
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
  const new(this.data);

  final EconomyData data;

  @override
  Widget build(BuildContext context) => PixelPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CoinBalance(data.wallet),
        const SizedBox(height: PixelMetrics.gapSmall),
        PixelText(data.site.earnHint, color: NightPalette.textMuted),
        if (data.site.historyLocation case final history?) ...[
          const SizedBox(height: PixelMetrics.gapSmall),
          PixelButton(
            label: EconomyStrings.history,
            kind: PixelButtonKind.secondary,
            onPressed: () => context.push(history),
          ),
        ],
      ],
    ),
  );
}

class _OpenArea extends ConsumerWidget {
  const new({required this.room, required this.data});

  final Area room;
  final EconomyData data;

  Future<void> _repair(BuildContext context, WidgetRef ref) async {
    final telemetry = ref.read(telemetryProvider);
    final feedback = ref.read(feedbackProvider);
    final (:result, :left) = await data.site.repair(ref, room.id);
    if (result != BuildResult.done) {
      if (context.mounted) explainBuildResult(context, result);
      return;
    }
    telemetry.track(const AnalyticsEvent.damageRepaired());
    feedback.play(GameCue.repair);
    if (!context.mounted) return;
    showPixelToast(
      context,
      left == 0
          ? EconomyStrings.repaired(room.id)
          : EconomyStrings.repairedPart,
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
    final feedback = ref.read(feedbackProvider);
    final result = await data.site.upgrade(ref, room);
    if (result == BuildResult.done) feedback.play(GameCue.upgrade);
    if (!context.mounted) return;
    if (result == BuildResult.done) {
      showPixelToast(
        context,
        EconomyStrings.upgraded(room.id, next.level),
        icon: PixelGlyph.check,
      );
    } else {
      explainBuildResult(context, result);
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
            const ExcludeSemantics(child: PixelText(EconomyStrings.condition)),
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
              place: EconomyStrings.areaName(room.id),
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
            onPressed: () => context.push(data.site.decorateLocation(room.id)),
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
    final label = cost == null || cost == full
        ? EconomyStrings.repair(full)
        : EconomyStrings.repairPart(cost);
    return [
      PixelButton(
        label: label,
        semanticLabel: DesignStrings.partOf(
          EconomyStrings.areaName(room.id),
          label,
        ),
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
    final feedback = ref.read(feedbackProvider);
    // This card is gone as soon as the area is open.
    final navigator = Navigator.of(context);
    final result = await data.site.open(ref, area);
    if (result != BuildResult.done) {
      if (context.mounted) explainBuildResult(context, result);
      return;
    }
    telemetry.track(AnalyticsEvent.areaOpened(area));
    feedback.play(GameCue.area);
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
              place: _isSecret ? null : EconomyStrings.areaName(area),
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
