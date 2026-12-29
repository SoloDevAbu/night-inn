import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/friends/friends_loader.dart';
import 'package:night_inn/features/friends/friends_providers.dart';
import 'package:night_inn/features/friends/friends_routes.dart';
import 'package:night_inn/features/friends/friends_server.dart';
import 'package:night_inn/features/friends/friends_strings.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_scene_state.dart';
import 'package:night_inn/game/inn/inn_view.dart';

/// A visit to the inn of a friend.
class FriendScreen extends ConsumerWidget {
  const new({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friends = ref.watch(friendListProvider);
    final friend = _find(friends.value);
    return PixelScreen(
      title: friend?.name ?? FriendsStrings.title,
      child: FriendsGate(
        builder: (_) => ReplyView(
          value: friends,
          builder: (_) => friend == null
              ? const Padding(
                  padding: EdgeInsets.all(PixelMetrics.gap),
                  child: PixelText(FriendsStrings.notAFriend),
                )
              : _Visit(friend),
        ),
      ),
    );
  }

  Friend? _find(Reply<List<Friend>>? reply) => reply is Done<List<Friend>>
      ? reply.value.where((friend) => friend.id == id).firstOrNull
      : null;
}

class _Visit extends ConsumerWidget {
  const new(this.friend);

  final Friend friend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final own = ref.watch(innProvider).value;
    final reply = ref.watch(friendInnProvider(friend.id));
    final loaded = reply.value;
    final visit = loaded is Done<FriendInn?>
        ? loaded.value?.seenBy(own?.areas.keys.toSet() ?? const {})
        : null;
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: visit != null
                ? ClipRect(child: _Scene(visit))
                : ReplyView(
                    value: reply,
                    builder: (_) => const Padding(
                      padding: EdgeInsets.all(PixelMetrics.gap),
                      child: PixelText(FriendsStrings.innMissing),
                    ),
                  ),
          ),
          ConstrainedBox(
            // With large text the buttons scroll, so the inn stays visible.
            constraints: BoxConstraints(maxHeight: constraints.maxHeight / 2),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(PixelMetrics.gap),
              child: _Actions(friend: friend, visit: visit),
            ),
          ),
        ],
      ),
    );
  }
}

class _Scene extends ConsumerWidget {
  const new(this.visit);

  final FriendInn visit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final art = ref.watch(innSpritesProvider).value;
    if (art == null) return const SizedBox.shrink();
    final now = ref.watch(clockProvider)();
    final local = now.add(ref.watch(timeZoneProvider).offsetAt(now));
    return InnView(
      sprites: art,
      state: InnSceneState(
        inn: visit.inn,
        decorations: visit.decorations,
        // A newer version of the app may have guests that this one lacks.
        guestIds: visit.guestIds.where(art.knows),
      ),
      // The user's own time of day, because the friend's could tell where they
      // live.
      phase: DayPhase.at(WallTime(local.hour, local.minute)),
      semanticLabel: FriendsStrings.look(visit),
    );
  }
}

class _Actions extends StatelessWidget {
  const new({required this.friend, required this.visit});

  final Friend friend;

  /// Null while there is no inn to see.
  final FriendInn? visit;

  @override
  Widget build(BuildContext context) {
    final isDamaged =
        visit?.inn.areas.values.any((area) => area.damage > 0) ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: PixelMetrics.gapSmall,
          runSpacing: PixelMetrics.gapSmall,
          children: [
            if (visit != null)
              for (final kind in GiftKind.values)
                if (kind != GiftKind.repair ||
                    isDamaged ||
                    friend.sent.contains(kind))
                  PixelButton(
                    label: FriendsStrings.send(kind),
                    onPressed: friend.sent.contains(kind)
                        ? null
                        : () => context.push(sendLocation(friend.id, kind)),
                  ),
            PixelButton(
              label: FriendsStrings.more,
              kind: PixelButtonKind.secondary,
              onPressed: () => unawaited(
                showPixelDialog<void>(
                  context: context,
                  builder: (_) => _MoreDialog(friend: friend, screen: context),
                ),
              ),
            ),
          ],
        ),
        if (friend.sent.isNotEmpty) ...[
          const SizedBox(height: PixelMetrics.gapSmall),
          const PixelText(
            FriendsStrings.sentHint,
            color: NightPalette.textMuted,
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}

/// Ways to end a friendship.
class _MoreDialog extends ConsumerWidget {
  const new({required this.friend, required this.screen});

  final Friend friend;

  /// Stays when this dialog closes.
  final BuildContext screen;

  Future<void> _end(
    BuildContext context,
    WidgetRef ref, {
    required Future<bool> Function() confirm,
    required Future<Reply<void>> Function(FriendsServer server) work,
    required String done,
  }) async {
    final server = ref.read(friendsServerProvider);
    final refresh = ref.read(friendsRefreshProvider.notifier);
    Navigator.of(context).pop();
    if (!await confirm() || server == null) return;
    final reply = await work(server);
    if (reply is Done) {
      refresh.afterGoodbye();
    } else {
      refresh.now();
    }
    if (!screen.mounted) return;
    showPixelToast(screen, switch (reply.problem) {
      null => done,
      final problem => FriendsStrings.problem(problem),
    });
    if (reply is Done) screen.go(friendsLocation);
  }

  Future<ReportReason?> _askReason() => showPixelDialog<ReportReason>(
    context: screen,
    builder: (context) => PixelDialog(
      title: FriendsStrings.reportTitle,
      actions: [
        for (final reason in ReportReason.values)
          PixelButton(
            label: FriendsStrings.reason(reason),
            kind: PixelButtonKind.danger,
            onPressed: () => Navigator.of(context).pop(reason),
          ),
        PixelButton(
          label: FriendsStrings.cancel,
          kind: PixelButtonKind.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: const PixelText(FriendsStrings.reportDetail),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<bool> confirm(String title, String detail, String label) =>
        showPixelConfirm(
          context: screen,
          title: title,
          message: detail,
          confirmLabel: label,
          isDanger: true,
        );
    ReportReason? reason;
    return PixelDialog(
      title: friend.name,
      actions: [
        PixelButton(
          label: FriendsStrings.remove,
          kind: PixelButtonKind.secondary,
          onPressed: () => _end(
            context,
            ref,
            confirm: () => confirm(
              FriendsStrings.removeTitle(friend.name),
              FriendsStrings.removeDetail,
              FriendsStrings.remove,
            ),
            work: (server) => server.removeFriend(friend.id),
            done: FriendsStrings.removed,
          ),
        ),
        PixelButton(
          label: FriendsStrings.block,
          kind: PixelButtonKind.secondary,
          onPressed: () => _end(
            context,
            ref,
            confirm: () => confirm(
              FriendsStrings.blockTitle(friend.name),
              FriendsStrings.blockDetail,
              FriendsStrings.block,
            ),
            work: (server) => server.block(friend.id),
            done: FriendsStrings.blocked,
          ),
        ),
        PixelButton(
          label: FriendsStrings.report,
          kind: PixelButtonKind.secondary,
          onPressed: () => _end(
            context,
            ref,
            confirm: () async => (reason = await _askReason()) != null,
            work: (server) => server.block(friend.id, reason: reason),
            done: FriendsStrings.reported,
          ),
        ),
        PixelButton(
          label: FriendsStrings.cancel,
          kind: PixelButtonKind.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: PixelText(friend.innName ?? FriendsStrings.noInn),
    );
  }
}
