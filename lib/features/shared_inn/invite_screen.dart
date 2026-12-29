import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/friends/friends.dart';
import 'package:night_inn/features/shared_inn/shared_inn_providers.dart';
import 'package:night_inn/features/shared_inn/shared_inn_strings.dart';

/// Lets the user pick the friend to run the inn with.
class InviteScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => PixelScreen(
    title: SharedInnStrings.inviteTitle,
    child: FriendsGate(
      builder: (_) => Consumer(
        builder: (_, ref, _) => ListView(
          padding: const EdgeInsets.all(PixelMetrics.gapSmall),
          children: [
            ReplyView(
              value: ref.watch(friendListProvider),
              builder: _Friends.new,
            ),
          ],
        ),
      ),
    ),
  );
}

class _Friends extends ConsumerWidget {
  const new(this.friends);

  final List<Friend> friends;

  Future<void> _invite(
    BuildContext context,
    WidgetRef ref,
    Friend friend,
  ) async {
    final server = ref.read(sharedInnServerProvider);
    final refresh = ref.read(friendsRefreshProvider.notifier);
    final confirmed = await showPixelConfirm(
      context: context,
      title: SharedInnStrings.inviteConfirmTitle(friend.name),
      message: SharedInnStrings.privacy,
      confirmLabel: SharedInnStrings.inviteConfirm,
    );
    if (!confirmed || server == null) return;
    final reply = await server.invite(friend.id);
    refresh.now();
    if (!context.mounted) return;
    showPixelToast(context, switch (reply) {
      Done(:final value) => SharedInnStrings.inviteResult(value, friend.name),
      Failed(:final problem) => FriendsStrings.problem(problem),
    });
    if (reply is Done) context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelPanel(
    child: friends.isEmpty
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PixelText(SharedInnStrings.nobody),
              const SizedBox(height: PixelMetrics.gapSmall),
              PixelButton(
                label: SharedInnStrings.friends,
                onPressed: () => context.go(friendsLocation),
              ),
            ],
          )
        : Column(
            children: [
              for (final (index, friend) in friends.indexed) ...[
                if (index > 0) const PixelDivider(),
                PixelListRow(
                  title: friend.name,
                  subtitle: friend.innName,
                  trailing: const PixelIcon(PixelGlyph.right),
                  onTap: () => unawaited(_invite(context, ref, friend)),
                ),
              ],
            ],
          ),
  );
}
