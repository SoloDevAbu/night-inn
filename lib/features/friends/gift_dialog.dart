import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/balance/friend_balance.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/friends/friends_providers.dart';
import 'package:night_inn/features/friends/friends_strings.dart';
import 'package:night_inn/features/friends/gift_exchange.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/inn/inn.dart';

/// Opens [gift] and shows what is in it.
class GiftDialog extends ConsumerStatefulWidget {
  const new({required this.gift, required this.sender, super.key});

  final Gift gift;
  final String sender;

  @override
  ConsumerState<GiftDialog> createState() => _GiftDialogState();
}

class _GiftDialogState extends ConsumerState<GiftDialog> {
  late Future<GiftContent> _content = _open();

  Future<GiftContent> _open() async {
    final exchange = ref.read(giftExchangeProvider)!;
    final refresh = ref.read(friendsRefreshProvider.notifier);
    final (decorations, guests) = await (
      ref.read(decorationCatalogProvider.future),
      ref.read(guestCatalogProvider.future),
    ).wait;
    final content = await exchange.open(
      widget.gift,
      decorations: decorations,
      guests: guests,
    );
    refresh.now();
    return content;
  }

  void _tryAgain() {
    // A provider remembers its last error.
    for (final catalog in [decorationCatalogProvider, guestCatalogProvider]) {
      if (ref.read(catalog).hasError) ref.invalidate(catalog);
    }
    setState(() {
      _content = _open();
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _content,
    builder: (context, opened) {
      final content = opened.data;
      final hasFailed = opened.hasError;
      return PixelDialog(
        // Its size and actions change, so a screen reader starts over.
        key: ValueKey((content, hasFailed)),
        title: content == null
            ? FriendsStrings.gift(widget.gift.kind)
            : FriendsStrings.opened(content),
        actions: [
          if (hasFailed)
            PixelButton(label: FriendsStrings.tryAgain, onPressed: _tryAgain)
          else
            PixelButton(
              label: FriendsStrings.lovely,
              onPressed: content == null
                  ? null
                  : () => Navigator.of(context).pop(),
            ),
        ],
        child: content == null
            ? PixelText(
                hasFailed ? FriendsStrings.stuck : FriendsStrings.loading,
              )
            : _Content(
                content: content,
                sender: widget.sender,
                coins: FriendBalance.coins(widget.gift.kind),
              ),
      );
    },
  );
}

class _Content extends StatelessWidget {
  const new({required this.content, required this.sender, required this.coins});

  final GiftContent content;
  final String sender;
  final int coins;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (content case PresentInside(:final item)) ...[
        Center(child: ContentPicture.decoration(item.id, scale: 2)),
        const SizedBox(height: PixelMetrics.gap),
      ] else if (content case GuestInside(:final profile)) ...[
        Center(child: ContentPicture.guest(profile, scale: 2)),
        const SizedBox(height: PixelMetrics.gap),
      ] else if (content case PrankInside(:final monster)) ...[
        Center(child: ContentPicture.monster(monster, scale: 2)),
        const SizedBox(height: PixelMetrics.gap),
      ],
      PixelText(
        FriendsStrings.openedDetail(content, sender),
        textAlign: TextAlign.center,
      ),
      if (content case GuestInside(:final profile)) ...[
        const SizedBox(height: PixelMetrics.gapSmall),
        PixelText(
          profile.guest.story,
          color: NightPalette.textMuted,
          textAlign: TextAlign.center,
        ),
      ],
      const SizedBox(height: PixelMetrics.gap),
      MergeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const PixelIcon(PixelGlyph.coin, color: NightPalette.lamp),
            const SizedBox(width: PixelMetrics.gapSmall),
            Flexible(
              child: PixelText(
                FriendsStrings.coinsInside(content, coins),
                style: PixelTextStyle.label,
                color: NightPalette.lamp,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// The picture of something that can be sent. Takes no space until it has
/// loaded. The name always stands next to it.
class ContentPicture extends ConsumerWidget {
  new decoration(String id, {super.key, this.scale = 1})
    : _sprite = id,
      _sheet = innSpritesProvider.select((art) => art.value?.furniture);

  new guest(GuestProfile profile, {super.key, this.scale = 1})
    : _sprite = '${profile.guest.id}_idle',
      _sheet = guestSheetProvider.select((sheet) => sheet.value);

  new monster(MonsterKind monster, {super.key, this.scale = 1})
    : _sprite = '${monster.name}_idle',
      _sheet = monsterSheetProvider.select((sheet) => sheet.value);

  final String _sprite;
  final ProviderListenable<PixelSpriteSheet?> _sheet;
  final int scale;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(_sheet)) {
        final sheet? when sheet.sprites.containsKey(_sprite) => PixelSnap(
          child: PixelSprite(sheet: sheet, name: _sprite, scale: scale),
        ),
        _ => const SizedBox.shrink(),
      };
}
