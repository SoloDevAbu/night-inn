import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/friends/friend_rules.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/friends/friends_loader.dart';
import 'package:night_inn/features/friends/friends_providers.dart';
import 'package:night_inn/features/friends/friends_server.dart';
import 'package:night_inn/features/friends/friends_strings.dart';
import 'package:night_inn/features/friends/gift_dialog.dart';
import 'package:night_inn/features/friends/gift_exchange.dart';
import 'package:night_inn/features/guests/guests.dart';

/// One thing that the user can send.
typedef _Choice = ({
  String id,
  String name,
  String? detail,
  int price,
  Widget Function(int scale)? picture,
});

/// Lets the user pick what to send to a friend.
class SendScreen extends ConsumerWidget {
  const new({required this.friendId, required this.kind, super.key});

  final String friendId;
  final GiftKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friends = ref.watch(friendListProvider).value;
    final friend = friends is Done<List<Friend>>
        ? friends.value.where((friend) => friend.id == friendId).firstOrNull
        : null;
    return PixelScreen(
      title: FriendsStrings.sendTitle(kind),
      child: FriendsGate(
        builder: (_) => ReplyView(
          value: ref.watch(friendInnProvider(friendId)),
          builder: (visit) => visit == null
              ? const Padding(
                  padding: EdgeInsets.all(PixelMetrics.gap),
                  child: PixelText(FriendsStrings.innMissing),
                )
              : _Choices(
                  friendId: friendId,
                  name: friend?.name ?? FriendsStrings.someone,
                  kind: kind,
                  visit: visit,
                ),
        ),
      ),
    );
  }
}

class _Choices extends ConsumerStatefulWidget {
  const new({
    required this.friendId,
    required this.name,
    required this.kind,
    required this.visit,
  });

  final String friendId;
  final String name;
  final GiftKind kind;
  final FriendInn visit;

  @override
  ConsumerState<_Choices> createState() => _ChoicesState();
}

class _ChoicesState extends ConsumerState<_Choices> {
  bool _isBusy = false;

  /// Null while something is still loading.
  List<_Choice>? _choices() {
    final own = ref.watch(innProvider).value;
    if (own == null) return null;
    final inn = widget.visit.seenBy(own.areas.keys.toSet()).inn;
    final openAreas = inn.areas.keys.toSet();
    switch (widget.kind) {
      case GiftKind.present:
        final catalog = ref.watch(decorationCatalogProvider).value;
        if (catalog == null) return null;
        return [
          for (final item in catalog.items)
            if (FriendRules.canGive(item.decoration, openAreas: openAreas))
              (
                id: item.id,
                name: item.name,
                detail: null,
                price: item.price,
                picture: (scale) =>
                    ContentPicture.decoration(item.id, scale: scale),
              ),
        ];
      case GiftKind.guest:
        final catalog = ref.watch(guestCatalogProvider).value;
        final book = ref.watch(guestBookProvider).value;
        if (catalog == null || book == null) return null;
        return [
          for (final profile in catalog.profiles)
            if (book.hasMet(profile.guest.id) &&
                FriendRules.canVisit(profile.guest, openAreas: openAreas))
              (
                id: profile.guest.id,
                name: profile.guest.name,
                detail: GuestsStrings.rarity(profile.guest.rarity),
                price: 0,
                picture: (scale) => ContentPicture.guest(profile, scale: scale),
              ),
        ];
      case GiftKind.prank:
        return [
          for (final monster in MonsterKind.values)
            (
              id: FriendRules.prankId(monster),
              name: FriendsStrings.monster(monster),
              detail: FriendsStrings.trick(monster),
              price: 0,
              picture: (scale) => ContentPicture.monster(monster, scale: scale),
            ),
        ];
      case GiftKind.repair:
        return [
          for (final area in inn.areas.values)
            if (area.damage > 0)
              (
                id: area.id.name,
                name: FriendsStrings.areaName(area.id),
                detail: FriendsStrings.damage(area.look),
                price: 0,
                picture: null,
              ),
        ];
    }
  }

  Future<void> _send(_Choice choice) async {
    final exchange = ref.read(giftExchangeProvider);
    final refresh = ref.read(friendsRefreshProvider.notifier);
    final telemetry = ref.read(telemetryProvider);
    final isSure = await showPixelDialog<bool>(
      context: context,
      builder: (context) => PixelDialog(
        title: choice.name,
        actions: [
          PixelButton(
            label: widget.kind == GiftKind.repair
                ? FriendsStrings.help
                : FriendsStrings.sendNow,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          PixelButton(
            label: FriendsStrings.cancel,
            kind: PixelButtonKind.secondary,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
        child: Column(
          children: [
            if (choice.picture case final picture?) ...[
              picture(2),
              const SizedBox(height: PixelMetrics.gap),
            ],
            PixelText(
              FriendsStrings.confirm(widget.kind, widget.name, choice.price),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
    if (isSure != true || exchange == null || !mounted) return;
    setState(() => _isBusy = true);
    final result = await exchange.send(
      widget.friendId,
      widget.kind,
      choice.id,
      price: choice.price,
    );
    if (result == SendResult.sent) {
      telemetry.track(const AnalyticsEvent.giftSent());
    }
    refresh.now();
    if (!mounted) return;
    setState(() => _isBusy = false);
    showPixelToast(context, FriendsStrings.sent(result));
    if (result case SendResult.sent || SendResult.alreadySent) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final choices = _choices();
    if (choices == null) {
      return const Padding(
        padding: EdgeInsets.all(PixelMetrics.gap),
        child: PixelText(FriendsStrings.loading),
      );
    }
    final coins = ref.watch(walletProvider).value?.coins ?? 0;
    return PixelListView(
      padding: const EdgeInsets.all(PixelMetrics.gapSmall),
      itemCount: choices.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.all(PixelMetrics.gapSmall),
            child: PixelText(
              choices.isEmpty
                  ? FriendsStrings.nothing(widget.kind)
                  : FriendsStrings.sendDetail(widget.kind),
            ),
          );
        }
        final choice = choices[index - 1];
        final missing = choice.price - coins;
        return PixelListRow(
          title: choice.name,
          subtitle: missing > 0
              ? FriendsStrings.missing(missing)
              : choice.detail,
          leading: switch (choice.picture) {
            final picture? => SizedBox(
              // So that the names line up, if there is room for that.
              width: PixelMetrics.hasLargeText(context) ? null : 96,
              child: Center(widthFactor: 1, child: picture(1)),
            ),
            null => null,
          },
          trailing:
              choice.price == 0
                  // The names need its room more.
                  &&
                  !PixelMetrics.hasLargeText(context)
              ? const PixelIcon(PixelGlyph.right)
              : null,
          value: choice.price == 0
              ? null
              : PixelText(
                  FriendsStrings.coins(choice.price),
                  color: missing > 0
                      ? NightPalette.textMuted
                      : NightPalette.lamp,
                ),
          onTap: _isBusy || missing > 0 ? null : () => unawaited(_send(choice)),
        );
      },
    );
  }
}
