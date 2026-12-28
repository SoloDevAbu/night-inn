import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/data/remote/remote_providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/account/account_strings.dart';
import 'package:night_inn/features/account/choose_inn_view.dart';
import 'package:night_inn/features/account/code_views.dart';

/// Signing in, and what can be done with the account afterwards.
class AccountScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(accountKeeperProvider);
    return PixelScreen(
      title: AccountStrings.title,
      child: ListView(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        children: [
          switch (state) {
            NoServer() => const PixelPanel(
              child: PixelText(AccountStrings.phoneOnly),
            ),
            Guest(:final request?) => CodeView(
              key: ValueKey(request),
              request: request,
            ),
            Guest(:final wasSignedOut) => EmailView(wasSignedOut: wasSignedOut),
            LookingForInn() => const PixelPanel(
              title: AccountStrings.looking,
              child: PixelText(AccountStrings.lookingDetail),
            ),
            ChoosingInn(:final saved) => ChooseInnView(
              saved: saved,
              screen: context,
            ),
            SignedIn(:final account) => _SignedInView(email: account.email!),
          },
          if (state is! NoServer && state is! Guest) ...[
            const SizedBox(height: PixelMetrics.gap),
            const _SignOutButton(),
          ],
          if (state is! NoServer && (state is! Guest || state.account != null))
            Padding(
              padding: const EdgeInsets.only(top: PixelMetrics.gap),
              child: _DeleteButton(isGuest: state is Guest, screen: context),
            ),
        ],
      ),
    );
  }
}

class _SignedInView extends ConsumerWidget {
  const new({required this.email});

  final String email;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSaved = ref.watch(isSavedOnlineProvider).value;
    return PixelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelRowContent(title: AccountStrings.signedInAs, subtitle: email),
          const PixelDivider(),
          PixelRowContent(
            title: AccountStrings.backup,
            subtitle: switch (isSaved) {
              null => null,
              true => AccountStrings.saved,
              false => AccountStrings.waiting,
            },
          ),
          const PixelDivider(),
          const SizedBox(height: PixelMetrics.gapSmall),
          const PixelText(
            AccountStrings.privacy,
            color: NightPalette.textMuted,
          ),
          const SizedBox(height: PixelMetrics.gapSmall),
          const PixelText(
            AccountStrings.onePhone,
            color: NightPalette.textMuted,
          ),
        ],
      ),
    );
  }
}

class _SignOutButton extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_SignOutButton> createState() => _SignOutButtonState();
}

class _SignOutButtonState extends ConsumerState<_SignOutButton> {
  bool _isBusy = false;

  Future<void> _signOut() async {
    final keeper = ref.read(accountKeeperProvider.notifier);
    final isSure = await showPixelConfirm(
      context: context,
      title: AccountStrings.signOut,
      message: AccountStrings.signOutDetail,
      confirmLabel: AccountStrings.signOut,
    );
    if (!isSure || !mounted) return;
    setState(() => _isBusy = true);
    await keeper.signOut();
    if (mounted) setState(() => _isBusy = false);
  }

  @override
  Widget build(BuildContext context) => PixelButton(
    label: AccountStrings.signOut,
    kind: PixelButtonKind.secondary,
    onPressed: _isBusy ? null : _signOut,
  );
}

class _DeleteButton extends ConsumerStatefulWidget {
  const new({required this.isGuest, required this.screen});

  final bool isGuest;

  /// Where the message appears, because this button is gone once the account
  /// is.
  final BuildContext screen;

  @override
  ConsumerState<_DeleteButton> createState() => _DeleteButtonState();
}

class _DeleteButtonState extends ConsumerState<_DeleteButton> {
  bool _isBusy = false;

  Future<void> _delete() async {
    final keeper = ref.read(accountKeeperProvider.notifier);
    final screen = widget.screen;
    final isSure = await showPixelConfirm(
      context: context,
      title: AccountStrings.deleteTitle,
      message: AccountStrings.deleteDetail,
      confirmLabel: AccountStrings.deleteConfirm,
      isDanger: true,
    );
    if (!isSure || !mounted) return;
    setState(() => _isBusy = true);
    final problem = await keeper.deleteAccount();
    if (mounted) setState(() => _isBusy = false);
    if (!screen.mounted) return;
    showPixelToast(
      screen,
      problem == null
          ? AccountStrings.deleted
          : AccountStrings.problem(problem),
    );
  }

  @override
  Widget build(BuildContext context) => PixelButton(
    label: widget.isGuest
        ? AccountStrings.deleteGuest
        : AccountStrings.deleteAccount,
    kind: PixelButtonKind.danger,
    onPressed: _isBusy ? null : _delete,
  );
}
