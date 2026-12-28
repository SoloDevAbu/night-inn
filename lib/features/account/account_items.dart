import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/account/account_routes.dart';
import 'package:night_inn/features/account/account_strings.dart';
import 'package:night_inn/features/settings/settings.dart';

final accountItem = SettingsItem(
  section: SettingsSection.account,
  builder: (_) => const _AccountRow(),
);

class _AccountRow extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(accountKeeperProvider);
    // Without a server there is nothing to open.
    final isOffered = state is! NoServer;
    return PixelListRow(
      title: AccountStrings.title,
      subtitle: switch (state) {
        NoServer() => AccountStrings.phoneOnly,
        Guest(wasSignedOut: true) => AccountStrings.signInAgain,
        Guest() => AccountStrings.addEmail,
        LookingForInn() || ChoosingInn() => AccountStrings.almostDone,
        SignedIn(:final account) => account.email,
      },
      trailing: isOffered ? const PixelIcon(PixelGlyph.right) : null,
      onTap: isOffered ? () => context.push(accountLocation) : null,
    );
  }
}
