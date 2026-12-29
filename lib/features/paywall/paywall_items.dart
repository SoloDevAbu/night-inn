import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/paywall/paywall_route.dart';
import 'package:night_inn/features/paywall/paywall_strings.dart';
import 'package:night_inn/features/paywall/plus_providers.dart';
import 'package:night_inn/features/settings/settings.dart';

final paywallItem = SettingsItem(
  section: SettingsSection.account,
  builder: (_) => const _PlusRow(),
);

class _PlusRow extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOffered = ref.watch(plusStoreProvider) != null;
    return PixelListRow(
      title: PaywallStrings.title,
      subtitle: !isOffered
          ? PaywallStrings.noStore
          : ref.watch(plusProvider)
          ? PaywallStrings.on
          : PaywallStrings.teaser,
      trailing: isOffered ? const PixelIcon(PixelGlyph.right) : null,
      onTap: isOffered ? () => context.push(paywallLocation) : null,
    );
  }
}
