import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/friends/friends_loader.dart';
import 'package:night_inn/features/friends/friends_providers.dart';
import 'package:night_inn/features/friends/friends_server.dart';
import 'package:night_inn/features/friends/friends_strings.dart';

/// Whom the user has blocked, and a way to take it back.
class BlockedScreen extends ConsumerWidget {
  const new({super.key});

  Future<void> _unblock(
    BuildContext context,
    WidgetRef ref,
    BlockedPerson person,
  ) async {
    final server = ref.read(friendsServerProvider);
    final refresh = ref.read(friendsRefreshProvider.notifier);
    final isSure = await showPixelConfirm(
      context: context,
      title: FriendsStrings.unblockTitle(person.name),
      message: FriendsStrings.unblockDetail,
      confirmLabel: FriendsStrings.unblockConfirm,
    );
    if (!isSure || server == null) return;
    final reply = await server.unblock(person.id);
    refresh.now();
    if (reply.problem case final problem? when context.mounted) {
      showPixelToast(context, FriendsStrings.problem(problem));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelScreen(
    title: FriendsStrings.blockedTitle,
    child: FriendsGate(
      builder: (_) => ReplyView(
        value: ref.watch(blockedPeopleProvider),
        builder: (people) => people.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(PixelMetrics.gap),
                child: PixelText(FriendsStrings.nobodyBlocked),
              )
            : PixelListView(
                padding: const EdgeInsets.all(PixelMetrics.gapSmall),
                itemCount: people.length,
                itemBuilder: (_, index) => PixelListRow(
                  title: people[index].name,
                  subtitle: FriendsStrings.unblock,
                  onTap: () => unawaited(_unblock(context, ref, people[index])),
                ),
              ),
      ),
    ),
  );
}
