import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/features/account/account.dart';
import 'package:night_inn/features/friends/codes.dart';
import 'package:night_inn/features/friends/friends_loader.dart';
import 'package:night_inn/features/friends/friends_providers.dart';
import 'package:night_inn/features/friends/friends_routes.dart';
import 'package:night_inn/features/friends/friends_server.dart';
import 'package:night_inn/features/friends/friends_strings.dart';
import 'package:night_inn/features/friends/gift_dialog.dart';
import 'package:night_inn/features/friends/names.dart';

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

class _AddFriend extends ConsumerWidget {
  const new();

  Future<String?> _add(WidgetRef ref, String code) async {
    final server = ref.read(friendsServerProvider);
    if (server == null) return FriendsStrings.noServer;
    // Read now, because the user may leave before the answer comes.
    final refresh = ref.read(friendsRefreshProvider.notifier);
    final telemetry = ref.read(telemetryProvider);
    switch (await server.addFriend(code)) {
      case Done(value: AddResult.added):
        telemetry.track(const AnalyticsEvent.friendAdded());
        refresh.now();
        return null;
      case Done(:final value):
        return FriendsStrings.result(value);
      case Failed(:final problem):
        return FriendsStrings.problem(problem);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => CodeEntry(
    title: FriendsStrings.addTitle,
    label: FriendsStrings.addField,
    confirmLabel: FriendsStrings.add,
    done: FriendsStrings.result(AddResult.added),
    onSubmit: (code) => _add(ref, code),
  );
}

class _OwnCode extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) => CodePanel(
    title: FriendsStrings.codeTitle,
    detail: FriendsStrings.codeDetail,
    renewDetail: FriendsStrings.newCodeDetail,
    value: ref.watch(friendCodeProvider),
    onRenew: () async =>
        await ref.read(friendsServerProvider)?.loadCode(renew: true) ??
        const Failed(BackendProblem.signedOut),
  );
}

class _You extends ConsumerWidget {
  const new();

  Future<void> _rename(BuildContext context, WidgetRef ref, String name) async {
    final server = ref.read(friendsServerProvider);
    final refresh = ref.read(friendsRefreshProvider.notifier);
    final newName = await showPixelDialog<String>(
      context: context,
      builder: (_) => NameDialog(
        title: FriendsStrings.nameTitle,
        detail: FriendsStrings.nameDetail,
        label: FriendsStrings.yourName,
        hint: FriendsStrings.nameHint,
        name: name,
      ),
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
        const PixelDivider(),
        PixelListRow(
          title: FriendsStrings.pastTitle,
          subtitle: FriendsStrings.pastHint,
          trailing: const PixelIcon(PixelGlyph.right),
          onTap: () => context.push(pastPeopleLocation),
        ),
        const PixelDivider(),
        PixelListRow(
          title: FriendsStrings.rulesTitle,
          trailing: const PixelIcon(PixelGlyph.right),
          onTap: () => context.push(houseRulesLocation),
        ),
      ],
    ),
  );
}
