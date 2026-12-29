import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/features/account/account.dart';
import 'package:night_inn/features/friends/friends_loader.dart';
import 'package:night_inn/features/friends/friends_providers.dart';
import 'package:night_inn/features/friends/friends_routes.dart';
import 'package:night_inn/features/friends/friends_server.dart';
import 'package:night_inn/features/friends/friends_strings.dart';
import 'package:night_inn/features/friends/gift_dialog.dart';

/// Everyone the user is friends with, what they sent, and how to add more.
class FriendsScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => PixelScreen(
    title: FriendsStrings.title,
    child: FriendsGate(builder: (_) => const _FriendsView()),
  );
}

class _FriendsView extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friends = ref.watch(friendListProvider);
    final gifts = switch (ref.watch(waitingGiftsProvider).value) {
      Done<List<Gift>>(:final value) => value,
      _ => const <Gift>[],
    };
    return ListView(
      padding: const EdgeInsets.all(PixelMetrics.gapSmall),
      children: [
        // One problem is enough for the whole screen.
        ReplyView(
          value: friends,
          builder: (friends) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (gifts.isNotEmpty) ...[
                _Waiting(gifts: gifts, friends: friends),
                const SizedBox(height: PixelMetrics.gap),
              ],
              _FriendList(friends),
              const SizedBox(height: PixelMetrics.gap),
              const _AddFriend(),
              const SizedBox(height: PixelMetrics.gap),
              const _OwnCode(),
              const SizedBox(height: PixelMetrics.gap),
              const _You(),
            ],
          ),
        ),
      ],
    );
  }
}

class _Waiting extends StatelessWidget {
  const new({required this.gifts, required this.friends});

  final List<Gift> gifts;
  final List<Friend> friends;

  @override
  Widget build(BuildContext context) {
    final names = {for (final friend in friends) friend.id: friend.name};
    return PixelPanel(
      title: FriendsStrings.waiting,
      child: Column(
        children: [
          for (final (index, gift) in gifts.indexed) ...[
            if (index > 0) const PixelDivider(),
            Builder(
              builder: (context) {
                final name = names[gift.senderId] ?? FriendsStrings.someone;
                return PixelListRow(
                  title: FriendsStrings.gift(gift.kind),
                  subtitle: FriendsStrings.from(name),
                  trailing: const PixelIcon(PixelGlyph.right),
                  onTap: () => unawaited(
                    showPixelDialog<void>(
                      context: context,
                      builder: (_) => GiftDialog(gift: gift, sender: name),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _FriendList extends StatelessWidget {
  const new(this.friends);

  final List<Friend> friends;

  @override
  Widget build(BuildContext context) => PixelPanel(
    title: FriendsStrings.friends,
    child: friends.isEmpty
        ? const PixelText(FriendsStrings.nobody)
        : Column(
            children: [
              for (final (index, friend) in friends.indexed) ...[
                if (index > 0) const PixelDivider(),
                PixelListRow(
                  title: friend.name,
                  subtitle: friend.innName ?? FriendsStrings.noInn,
                  trailing: const PixelIcon(PixelGlyph.right),
                  onTap: () => context.push(visitLocation(friend.id)),
                ),
              ],
            ],
          ),
  );
}

class _AddFriend extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_AddFriend> createState() => _AddFriendState();
}

class _AddFriendState extends ConsumerState<_AddFriend> {
  static const _length = 8;

  final _controller = TextEditingController();
  String? _error;
  bool _isBusy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final server = ref.read(friendsServerProvider);
    if (_isBusy || server == null) return;
    final code = _controller.text.replaceAll(RegExp('[^0-9A-Za-z]'), '');
    if (code.length != _length) {
      return setState(() => _error = FriendsStrings.codeTooShort);
    }
    // Read now, because the user may leave before the answer comes.
    final refresh = ref.read(friendsRefreshProvider.notifier);
    final telemetry = ref.read(telemetryProvider);
    setState(() {
      _isBusy = true;
      _error = null;
    });
    final reply = await server.addFriend(code);
    if (reply case Done(value: AddResult.added)) {
      telemetry.track(const AnalyticsEvent.friendAdded());
      refresh.now();
    }
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _error = switch (reply) {
        Done(value: AddResult.added) => null,
        Done(:final value) => FriendsStrings.result(value),
        Failed(:final problem) => FriendsStrings.problem(problem),
      };
    });
    if (_error != null) return;
    _controller.clear();
    showPixelToast(context, FriendsStrings.result(AddResult.added));
  }

  @override
  Widget build(BuildContext context) => PixelPanel(
    title: FriendsStrings.addTitle,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelTextField(
          controller: _controller,
          label: FriendsStrings.addField,
          error: _error,
          enabled: !_isBusy,
          autocorrect: false,
          textCapitalization: TextCapitalization.characters,
          // Room for spaces and dashes.
          inputFormatters: [LengthLimitingTextInputFormatter(16)],
          onSubmitted: (_) => _add(),
        ),
        const SizedBox(height: PixelMetrics.gap),
        PixelButton(
          label: FriendsStrings.add,
          onPressed: _isBusy ? null : _add,
        ),
      ],
    ),
  );
}

class _OwnCode extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_OwnCode> createState() => _OwnCodeState();
}

class _OwnCodeState extends ConsumerState<_OwnCode> {
  bool _isBusy = false;

  Future<void> _copy(String code) async {
    await Clipboard.setData(ClipboardData(text: FriendsStrings.code(code)));
    if (mounted) showPixelToast(context, FriendsStrings.copied);
  }

  Future<void> _renew() async {
    final server = ref.read(friendsServerProvider);
    final refresh = ref.read(friendsRefreshProvider.notifier);
    final isSure = await showPixelConfirm(
      context: context,
      title: FriendsStrings.newCodeTitle,
      message: FriendsStrings.newCodeDetail,
      confirmLabel: FriendsStrings.newCode,
    );
    if (!isSure || server == null || !mounted) return;
    setState(() => _isBusy = true);
    final reply = await server.loadCode(renew: true);
    refresh.now();
    if (!mounted) return;
    setState(() => _isBusy = false);
    if (reply.problem case final problem?) {
      showPixelToast(context, FriendsStrings.problem(problem));
    }
  }

  @override
  Widget build(BuildContext context) => PixelPanel(
    title: FriendsStrings.codeTitle,
    child: ReplyView(
      value: ref.watch(friendCodeProvider),
      builder: (code) {
        final left = code.expiresAt.difference(ref.watch(clockProvider)());
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              label: FriendsStrings.spokenCode(code.code),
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
            const PixelText(FriendsStrings.codeDetail),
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

class _You extends ConsumerWidget {
  const new();

  Future<void> _rename(BuildContext context, WidgetRef ref, String name) async {
    final server = ref.read(friendsServerProvider);
    final refresh = ref.read(friendsRefreshProvider.notifier);
    final newName = await showPixelDialog<String>(
      context: context,
      builder: (_) => _NameDialog(name: name),
    );
    if (newName == null || server == null) return;
    final reply = await server.rename(newName);
    refresh.now();
    if (reply.problem case final problem? when context.mounted) {
      showPixelToast(context, FriendsStrings.problem(problem));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelPanel(
    title: FriendsStrings.you,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ref.watch(isGuestProvider)) ...[
          const PixelText(FriendsStrings.guestHint),
          const SizedBox(height: PixelMetrics.gapSmall),
          PixelButton(
            label: FriendsStrings.account,
            kind: PixelButtonKind.secondary,
            onPressed: () => context.push(accountLocation),
          ),
          const SizedBox(height: PixelMetrics.gapSmall),
        ],
        ReplyView(
          value: ref.watch(ownNameProvider),
          builder: (name) => PixelListRow(
            title: FriendsStrings.yourName,
            subtitle: name,
            trailing: const PixelIcon(PixelGlyph.right),
            onTap: () => unawaited(_rename(context, ref, name)),
          ),
        ),
        const PixelDivider(),
        PixelListRow(
          title: FriendsStrings.blockedTitle,
          trailing: const PixelIcon(PixelGlyph.right),
          onTap: () => context.push(blockedLocation),
        ),
      ],
    ),
  );
}

class _NameDialog extends StatefulWidget {
  const new({required this.name});

  final String name;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  static const _maxLength = 24;

  late final _controller = TextEditingController(text: widget.name);
  bool _isEmpty = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final name = _controller.text.trim();
    if (name.isEmpty) return setState(() => _isEmpty = true);
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) => PixelDialog(
    title: FriendsStrings.nameTitle,
    actions: [
      PixelButton(label: FriendsStrings.save, onPressed: _save),
      PixelButton(
        label: FriendsStrings.cancel,
        kind: PixelButtonKind.secondary,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PixelText(FriendsStrings.nameDetail),
        const SizedBox(height: PixelMetrics.gap),
        PixelTextField(
          controller: _controller,
          label: FriendsStrings.yourName,
          hint: FriendsStrings.nameHint,
          error: _isEmpty ? FriendsStrings.nameEmpty : null,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          inputFormatters: [LengthLimitingTextInputFormatter(_maxLength)],
          onChanged: (_) {
            if (_isEmpty) setState(() => _isEmpty = false);
          },
          onSubmitted: (_) => _save(),
        ),
      ],
    ),
  );
}
