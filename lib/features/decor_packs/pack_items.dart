import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/decor_packs/pack_providers.dart';
import 'package:night_inn/features/decor_packs/pack_routes.dart';
import 'package:night_inn/features/decor_packs/pack_strings.dart';
import 'package:night_inn/features/paywall/paywall.dart';
import 'package:night_inn/features/settings/settings.dart';

final packsItem = SettingsItem(
  section: SettingsSection.account,
  builder: (_) => const _PacksRow(),
);

/// Leads from the decoration shop to the packs.
Widget packsShopPart(BuildContext context) => const _PacksRow(isInShop: true);

class _PacksRow extends ConsumerWidget {
  const new({this.isInShop = false});

  final bool isInShop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOffered = ref.watch(plusStoreProvider) != null;
    // The settings say why there is nothing. The shop just does without.
    if (isInShop && !isOffered) return const SizedBox.shrink();
    final owned = ref.watch(ownedPacksProvider).value;
    return PixelListRow(
      title: PackStrings.title,
      subtitle: isOffered ? PackStrings.teaser : PaywallStrings.noStore,
      trailing: isOffered || (owned?.isNotEmpty ?? false)
          ? const PixelIcon(PixelGlyph.right)
          : null,
      onTap: isOffered || (owned?.isNotEmpty ?? false)
          ? () => context.push(packsLocation)
          : null,
    );
  }
}
