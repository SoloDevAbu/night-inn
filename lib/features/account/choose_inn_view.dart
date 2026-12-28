import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/remote_providers.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/account/account_strings.dart';

final StreamProvider<SavedGame?> _phoneGameProvider =
    StreamProvider.autoDispose(
      (ref) => ref.watch(savedGameRepositoryProvider).watch(),
    );

/// Lets the user pick between the inn in the account and the one on the phone.
/// [saved] is null if this version of the app cannot read it.
class ChooseInnView extends ConsumerStatefulWidget {
  const new({required this.saved, required this.screen, super.key});

  final SavedGame? saved;

  /// Where messages appear, because this view is gone once the choice is made.
  final BuildContext screen;

  @override
  ConsumerState<ChooseInnView> createState() => _ChooseInnViewState();
}

class _ChooseInnViewState extends ConsumerState<ChooseInnView> {
  bool _isBusy = false;

  Future<void> _choose({
    required String question,
    required String loses,
    required Future<BackendProblem?> Function(AccountKeeper keeper) work,
    String? thanks,
  }) async {
    final keeper = ref.read(accountKeeperProvider.notifier);
    final screen = widget.screen;
    final isSure = await showPixelConfirm(
      context: context,
      title: question,
      message: AccountStrings.goneForGood(loses),
      confirmLabel: AccountStrings.replace,
      isDanger: true,
    );
    if (!isSure || !mounted) return;
    setState(() => _isBusy = true);
    final problem = await work(keeper);
    if (mounted) setState(() => _isBusy = false);
    final message = problem == null ? thanks : AccountStrings.problem(problem);
    if (message != null && screen.mounted) {
      showPixelToast(screen, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = widget.saved;
    final phone = ref.watch(_phoneGameProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PixelPanel(
          title: AccountStrings.chooseTitle,
          child: PixelText(AccountStrings.chooseDetail),
        ),
        const SizedBox(height: PixelMetrics.gap),
        PixelPanel(
          title: AccountStrings.savedInn,
          child: saved == null
              ? const PixelText(AccountStrings.savedUnreadable)
              : _Summary(
                  game: saved,
                  button: PixelButton(
                    label: AccountStrings.useSaved,
                    onPressed: _isBusy || phone == null
                        ? null
                        : () => _choose(
                            question: AccountStrings.useSavedConfirm,
                            loses: phone.inn.name,
                            work: (keeper) => keeper.bringBackInn(),
                            thanks: AccountStrings.broughtBack,
                          ),
                  ),
                ),
        ),
        const SizedBox(height: PixelMetrics.gap),
        if (phone != null)
          PixelPanel(
            title: AccountStrings.phoneInn,
            child: _Summary(
              game: phone,
              button: PixelButton(
                label: AccountStrings.usePhone,
                kind: PixelButtonKind.secondary,
                onPressed: _isBusy
                    ? null
                    : () => _choose(
                        question: AccountStrings.usePhoneConfirm,
                        loses: saved?.inn.name ?? AccountStrings.savedInn,
                        work: (keeper) => keeper.keepThisInn(),
                      ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const new({required this.game, required this.button});

  final SavedGame game;
  final Widget button;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PixelText(game.inn.name, style: PixelTextStyle.label),
      PixelText(
        AccountStrings.innSummary(
          guests: game.book.entries.length,
          coins: game.wallet.coins,
          bestStreak: game.streak.best,
        ),
        color: NightPalette.textMuted,
      ),
      const SizedBox(height: PixelMetrics.gap),
      button,
    ],
  );
}
