import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/features/challenges/challenge_sync.dart';
import 'package:night_inn/features/challenges/challenge_view.dart';
import 'package:night_inn/features/challenges/challenges_providers.dart';
import 'package:night_inn/features/challenges/challenges_routes.dart';
import 'package:night_inn/features/challenges/challenges_server.dart';
import 'package:night_inn/features/challenges/challenges_strings.dart';
import 'package:night_inn/features/friends/friends.dart';

/// The user's groups, and ways into more of them.
class ChallengesScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => PixelScreen(
    title: ChallengesStrings.title,
    child: FriendsGate(builder: (_) => const _Groups()),
  );
}

class _Groups extends ConsumerWidget {
  const new();

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    final server = ref.read(challengesServerProvider);
    final refresh = ref.read(friendsRefreshProvider.notifier);
    final name = await showPixelDialog<String>(
      context: context,
      builder: (_) => const NameDialog(
        title: ChallengesStrings.startTitle,
        detail: ChallengesStrings.startDetail,
        label: ChallengesStrings.startLabel,
        hint: ChallengesStrings.startHint,
        confirmLabel: ChallengesStrings.startConfirm,
      ),
    );
    if (name == null || server == null) return;
    final reply = await server.create(name);
    refresh.now();
    if (!context.mounted) return;
    showPixelToast(context, switch (reply) {
      Done(:final value) => ChallengesStrings.result(value),
      Failed(:final problem) => FriendsStrings.problem(problem),
    });
  }

  Future<String?> _join(WidgetRef ref, String code) async {
    final server = ref.read(challengesServerProvider);
    if (server == null) return FriendsStrings.noServer;
    // Read now, because the user may leave before the answer comes.
    final refresh = ref.read(friendsRefreshProvider.notifier);
    switch (await server.join(code)) {
      case Done(value: GroupResult.joined):
        refresh.now();
        return null;
      case Done(:final value):
        return ChallengesStrings.result(value);
      case Failed(:final problem):
        return FriendsStrings.problem(problem);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListView(
    padding: const EdgeInsets.all(PixelMetrics.gapSmall),
    children: [
      ReplyView(
        value: ref.watch(challengeGroupsProvider),
        builder: (groups) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (groups.isEmpty)
              Semantics(
                container: true,
                child: const PixelPanel(
                  child: PixelText(ChallengesStrings.none),
                ),
              )
            else
              for (final group in groups) ...[
                Semantics(container: true, child: _Group(group)),
                const SizedBox(height: PixelMetrics.gapSmall),
              ],
            const SizedBox(height: PixelMetrics.gapSmall),
            PixelButton(
              label: ChallengesStrings.start,
              onPressed: () => unawaited(_start(context, ref)),
            ),
            const SizedBox(height: PixelMetrics.gap),
            CodeEntry(
              title: ChallengesStrings.joinTitle,
              label: ChallengesStrings.joinLabel,
              confirmLabel: ChallengesStrings.join,
              done: ChallengesStrings.result(GroupResult.joined),
              onSubmit: (code) => _join(ref, code),
            ),
            const SizedBox(height: PixelMetrics.gap),
            Semantics(
              container: true,
              child: const PixelText(
                ChallengesStrings.privacy,
                color: NightPalette.textMuted,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _Group extends ConsumerWidget {
  const new(this.group);

  final ChallengeGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final week = ref.watch(challengeSyncProvider)?.week;
    final me = ref.watch(friendsUserProvider)?.id;
    final challenge = week == null ? null : group.challengeOf(week);
    bool isWaiting(Challenge challenge) =>
        me != null &&
        challenge.rewards(me) &&
        ref
                .watch(
                  rewardStateProvider((group: group.id, week: challenge.week)),
                )
                .value ==
            RewardState.waiting;
    return PixelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelListRow(
            title: group.name,
            subtitle: ChallengesStrings.members(group.members.length),
            trailing: const PixelIcon(PixelGlyph.right),
            onTap: () => context.push(groupLocation(group.id)),
          ),
          if (challenge != null) ...[
            const SizedBox(height: PixelMetrics.gapSmall),
            Semantics(container: true, child: ChallengeView(challenge)),
          ],
          for (final challenge in group.challenges)
            if (isWaiting(challenge)) ...[
              const SizedBox(height: PixelMetrics.gapSmall),
              Semantics(
                container: true,
                child: PixelText(
                  challenge.week == week
                      ? ChallengesStrings.rewardWaits
                      : ChallengesStrings.lastRewardWaits,
                  color: NightPalette.good,
                ),
              ),
            ],
        ],
      ),
    );
  }
}
