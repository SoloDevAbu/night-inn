import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/features/friends/friends_loader.dart';
import 'package:night_inn/features/friends/friends_providers.dart';
import 'package:night_inn/features/friends/friends_strings.dart';

/// Whoever types in [code] becomes a friend, or joins a group.
final class FriendCode extends Value {
  const new({required this.code, required this.expiresAt});

  /// Reads what the functions on the server that make codes return.
  factory parse(List<Object?> rows) {
    if (rows case [
      {'code': final String code, 'expires_at': final String expiresAt},
    ]) {
      return FriendCode(
        code: code,
        expiresAt: DateTime.parse(expiresAt).toUtc(),
      );
    }
    throw const FormatException('Not a code');
  }

  final String code;
  final DateTime expiresAt;

  @override
  List<Object?> get props => [code, expiresAt];
}

/// Lets the user type in the code of someone else.
class CodeEntry extends StatefulWidget {
  const new({
    required this.title,
    required this.label,
    required this.confirmLabel,
    required this.done,
    required this.onSubmit,
    super.key,
  });

  final String title;
  final String label;
  final String confirmLabel;

  /// What to say when it worked.
  final String done;

  /// Returns what went wrong, or null if it worked.
  final Future<String?> Function(String code) onSubmit;

  @override
  State<CodeEntry> createState() => _CodeEntryState();
}

class _CodeEntryState extends State<CodeEntry> {
  static const _length = 8;

  final _controller = TextEditingController();
  String? _error;
  bool _isBusy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isBusy) return;
    final code = _controller.text.replaceAll(RegExp('[^0-9A-Za-z]'), '');
    if (code.length != _length) {
      return setState(() => _error = FriendsStrings.codeTooShort);
    }
    setState(() {
      _isBusy = true;
      _error = null;
    });
    final error = await widget.onSubmit(code);
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _error = error;
    });
    if (error != null) return;
    _controller.clear();
    showPixelToast(context, widget.done);
  }

  @override
  Widget build(BuildContext context) => PixelPanel(
    title: widget.title,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelTextField(
          controller: _controller,
          label: widget.label,
          error: _error,
          enabled: !_isBusy,
          autocorrect: false,
          textCapitalization: TextCapitalization.characters,
          // Room for spaces and dashes.
          inputFormatters: [LengthLimitingTextInputFormatter(16)],
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: PixelMetrics.gap),
        PixelButton(
          label: widget.confirmLabel,
          onPressed: _isBusy ? null : _submit,
        ),
      ],
    ),
  );
}

/// Shows a code to hand out, and replaces it when the user wants that.
class CodePanel extends ConsumerStatefulWidget {
  const new({
    required this.title,
    required this.detail,
    required this.renewDetail,
    required this.value,
    required this.onRenew,
    super.key,
  });

  final String title;
  final String detail;

  /// What happens to those who came with the old code.
  final String renewDetail;
  final AsyncValue<Reply<FriendCode>> value;
  final Future<Reply<FriendCode>> Function() onRenew;

  @override
  ConsumerState<CodePanel> createState() => _CodePanelState();
}

class _CodePanelState extends ConsumerState<CodePanel> {
  bool _isBusy = false;

  Future<void> _copy(String code) async {
    await Clipboard.setData(ClipboardData(text: FriendsStrings.code(code)));
    if (mounted) showPixelToast(context, FriendsStrings.copied);
  }

  Future<void> _renew() async {
    final refresh = ref.read(friendsRefreshProvider.notifier);
    final onRenew = widget.onRenew;
    final isSure = await showPixelConfirm(
      context: context,
      title: FriendsStrings.newCodeTitle,
      message: widget.renewDetail,
      confirmLabel: FriendsStrings.newCode,
    );
    if (!isSure || !mounted) return;
    setState(() => _isBusy = true);
    final reply = await onRenew();
    refresh.now();
    if (!mounted) return;
    setState(() => _isBusy = false);
    if (reply.problem case final problem?) {
      showPixelToast(context, FriendsStrings.problem(problem));
    }
  }

  @override
  Widget build(BuildContext context) => PixelPanel(
    title: widget.title,
    child: ReplyView(
      value: widget.value,
      builder: (code) {
        final left = code.expiresAt.difference(ref.watch(clockProvider)());
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              label: FriendsStrings.spokenCode(widget.title, code.code),
              excludeSemantics: true,
              child: PixelText(
                FriendsStrings.code(code.code),
                style: PixelTextStyle.display,
                color: NightPalette.lamp,
                textAlign: TextAlign.center,
              ),
            ),
            PixelText(
              FriendsStrings.codeDays(left.inDays),
              color: NightPalette.textMuted,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: PixelMetrics.gapSmall),
            PixelText(widget.detail),
            const SizedBox(height: PixelMetrics.gap),
            PixelButton(
              label: FriendsStrings.copy,
              onPressed: _isBusy ? null : () => _copy(code.code),
            ),
            const SizedBox(height: PixelMetrics.gapSmall),
            PixelButton(
              label: FriendsStrings.newCode,
              kind: PixelButtonKind.secondary,
              onPressed: _isBusy ? null : _renew,
            ),
          ],
        );
      },
    ),
  );
}
