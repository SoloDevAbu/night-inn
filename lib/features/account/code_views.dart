import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/account/account_strings.dart';

/// Asks for the email address.
class EmailView extends ConsumerStatefulWidget {
  const new({required this.wasSignedOut, super.key});

  final bool wasSignedOut;

  @override
  ConsumerState<EmailView> createState() => _EmailViewState();
}

class _EmailViewState extends ConsumerState<EmailView> {
  /// Only catches slips. Whether the address exists shows when the code is
  /// typed in.
  static final _looksRight = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final _controller = TextEditingController();
  BackendProblem? _problem;
  bool _isBusy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_isBusy) return;
    final email = _controller.text.trim().toLowerCase();
    if (!_looksRight.hasMatch(email)) {
      return setState(() => _problem = BackendProblem.badEmail);
    }
    setState(() {
      _isBusy = true;
      _problem = null;
    });
    final problem = await ref
        .read(accountKeeperProvider.notifier)
        .requestCode(email);
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PixelPanel(
      title: AccountStrings.guestTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.wasSignedOut) ...[
            const PixelText(
              AccountStrings.wasSignedOut,
              color: NightPalette.lamp,
            ),
            const SizedBox(height: PixelMetrics.gapSmall),
          ],
          const PixelText(AccountStrings.guestDetail),
          const SizedBox(height: PixelMetrics.gap),
          PixelTextField(
            controller: _controller,
            label: AccountStrings.email,
            hint: AccountStrings.emailHint,
            error: switch (_problem) {
              null => null,
              final problem => AccountStrings.problem(problem),
            },
            enabled: !_isBusy,
            autocorrect: false,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            onSubmitted: (_) => _send(),
          ),
          const SizedBox(height: PixelMetrics.gap),
          PixelButton(
            label: AccountStrings.sendCode,
            onPressed: _isBusy ? null : _send,
          ),
          const SizedBox(height: PixelMetrics.gap),
          const PixelText(
            AccountStrings.privacy,
            color: NightPalette.textMuted,
          ),
        ],
      ),
    );
  }
}

/// Asks for the code that was sent for [request].
class CodeView extends ConsumerStatefulWidget {
  const new({required this.request, super.key});

  final CodeRequest request;

  @override
  ConsumerState<CodeView> createState() => _CodeViewState();
}

class _CodeViewState extends ConsumerState<CodeView> {
  static const _length = 6;

  final _controller = TextEditingController();
  BackendProblem? _problem;
  bool _isBusy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<bool> _run(Future<BackendProblem?> Function() work) async {
    if (_isBusy) return false;
    setState(() {
      _isBusy = true;
      _problem = null;
    });
    final problem = await work();
    if (!mounted) return false;
    setState(() {
      _isBusy = false;
      _problem = problem;
    });
    return problem == null;
  }

  Future<void> _confirm() async {
    final code = _controller.text;
    if (code.length < _length) {
      return setState(() => _problem = BackendProblem.wrongCode);
    }
    await _run(() => _keeper.confirmCode(code));
  }

  Future<void> _sendAgain() async {
    final isSent = await _run(() => _keeper.requestCode(widget.request.email));
    if (!isSent || !mounted) return;
    _controller.clear();
    showPixelToast(context, AccountStrings.newCodeSent);
  }

  AccountKeeper get _keeper => ref.read(accountKeeperProvider.notifier);

  @override
  Widget build(BuildContext context) {
    return PixelPanel(
      title: AccountStrings.codeTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelText(AccountStrings.codeSent(widget.request.email)),
          const SizedBox(height: PixelMetrics.gap),
          PixelTextField(
            controller: _controller,
            label: AccountStrings.code,
            error: switch (_problem) {
              null => null,
              final problem => AccountStrings.problem(problem),
            },
            enabled: !_isBusy,
            autocorrect: false,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(_length),
            ],
            onSubmitted: (_) => _confirm(),
          ),
          const SizedBox(height: PixelMetrics.gap),
          PixelButton(
            label: AccountStrings.confirm,
            onPressed: _isBusy ? null : _confirm,
          ),
          const SizedBox(height: PixelMetrics.gapSmall),
          PixelButton(
            label: AccountStrings.newCode,
            kind: PixelButtonKind.secondary,
            onPressed: _isBusy ? null : _sendAgain,
          ),
          const SizedBox(height: PixelMetrics.gapSmall),
          PixelButton(
            label: AccountStrings.otherEmail,
            kind: PixelButtonKind.secondary,
            onPressed: _isBusy ? null : _keeper.cancelRequest,
          ),
        ],
      ),
    );
  }
}
