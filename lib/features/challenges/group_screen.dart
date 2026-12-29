import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/balance/challenge_balance.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/features/challenges/challenge_sync.dart';
import 'package:night_inn/features/challenges/challenge_view.dart';
import 'package:night_inn/features/challenges/challenges_providers.dart';
import 'package:night_inn/features/challenges/challenges_routes.dart';
import 'package:night_inn/features/challenges/challenges_server.dart';
import 'package:night_inn/features/challenges/challenges_strings.dart';
import 'package:night_inn/features/friends/friends.dart';

/// One group: its challenge, who is in it, and its code.
class GroupScreen extends ConsumerWidget {
  const new({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(challengeGroupsProvider);
    final group = switch (groups.value) {
      Done(:final value) => value.where((group) => group.id == id).firstOrNull,
      _ => null,
    };
    return PixelScreen(
      title: group?.name ?? ChallengesStrings.title,
      child: FriendsGate(
        builder: (_) => ReplyView(
          value: groups,
          builder: (_) => group == null
              ? const Padding(
                  padding: EdgeInsets.all(PixelMetrics.gap),
                  child: PixelText(ChallengesStrings.gone),
                )
              : _GroupView(group),
        ),
      ),
    );
  }
}

class _GroupView extends ConsumerWidget {
  const new(this.group);

  final ChallengeGroup group;

  Future<void> _leave(BuildContext context, WidgetRef ref) async {
    final server = ref.read(challengesServerProvider);
    final refresh = ref.read(friendsRefreshProvider.notifier);
    final isSure = await showPixelConfirm(
      context: context,
      title: ChallengesStrings.leaveTitle(group.name),
      message: ChallengesStrings.leaveDetail,
      confirmLabel: ChallengesStrings.leave,
      isDanger: true,
    );
    if (!isSure || server == null) return;
    final reply = await server.leave(group.id);
    if (reply is Done) {
      refresh.afterGoodbye();
    } else {
      refresh.now();
    }
    if (!context.mounted) return;
    showPixelToast(context, switch (reply.problem) {
      null => ChallengesStrings.left,
      final problem => FriendsStrings.problem(problem),
    });
    if (reply is Done) context.go(challengesLocation);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(challengeSyncProvider);
    final me = ref.watch(friendsUserProvider)?.id;
    if (sync == null || me == null) return const SizedBox.shrink();
    final now = group.challengeOf(sync.week);
    final before = group.challengeOf(sync.week.addDays(-7));
    return ListView(
      padding: const EdgeInsets.all(PixelMetrics.gapSmall),
      children: [
        // First, because the reward for it is waiting.
        if (before != null && before.rewards(me)) ...[
          _Week(
            title: ChallengesStrings.lastWeek,
            group: group,
            challenge: before,
            isOver: true,
          ),
          const SizedBox(height: PixelMetrics.gap),
        ],
        if (now != null)
          _Week(
            title: ChallengesStrings.thisWeek,
            group: group,
            challenge: now,
            isOver: false,
          )
        else
          PixelPanel(
            title: ChallengesStrings.thisWeek,
            child: PixelText(
              group.hasCompany
                  ? ChallengesStrings.waiting
                  : ChallengesStrings.alone,
            ),
          ),
        const SizedBox(height: PixelMetrics.gap),
        _Members(group: group, me: me, challenge: now),
        if (before != null && !before.rewards(me)) ...[
          const SizedBox(height: PixelMetrics.gap),
          _Week(
            title: ChallengesStrings.lastWeek,
            group: group,
            challenge: before,
            isOver: true,
          ),
        ],
        const SizedBox(height: PixelMetrics.gap),
        CodePanel(
          title: ChallengesStrings.codeTitle,
          detail: ChallengesStrings.codeDetail,
          renewDetail: ChallengesStrings.newCodeDetail,
          value: ref.watch(groupCodeProvider(group.id)),
          onRenew: () async =>
              await ref
                  .read(challengesServerProvider)
                  ?.loadCode(group.id, renew: true) ??
              const Failed(BackendProblem.signedOut),
        ),
        const SizedBox(height: PixelMetrics.gap),
        PixelButton(
          label: ChallengesStrings.leave,
          kind: PixelButtonKind.secondary,
          onPressed: () => unawaited(_leave(context, ref)),
        ),
      ],
    );
  }
}

class _Week extends ConsumerWidget {
  const new({
    required this.title,
    required this.group,
    required this.challenge,
    required this.isOver,
  });

  final String title;
  final ChallengeGroup group;
  final Challenge challenge;
  final bool isOver;

  Future<void> _collect(BuildContext context, WidgetRef ref, String me) async {
    final telemetry = ref.read(telemetryProvider);
    final isPaid = await ref
        .read(challengeSyncProvider)!
        .collect(group, challenge, me);
    // The second half of a double tap.
    if (!isPaid) return;
    telemetry.track(const AnalyticsEvent.questFinished());
    if (!context.mounted) return;
    showPixelToast(
      context,
      ChallengesStrings.collected(ChallengeBalance.reward),
      icon: PixelGlyph.coin,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(friendsUserProvider)?.id;
    final reward = ref
        .watch(rewardStateProvider((group: group.id, week: challenge.week)))
        .value;
    return PixelPanel(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChallengeView(challenge),
          if (me != null)
            ...switch (challenge) {
              _ when challenge.rewards(me) => [
                const SizedBox(height: PixelMetrics.gapSmall),
                const PixelText(
                  ChallengesStrings.won,
                  style: PixelTextStyle.label,
                  color: NightPalette.good,
                ),
                const SizedBox(height: PixelMetrics.gapSmall),
                switch (reward) {
                  RewardState.collected => const PixelText(
                    ChallengesStrings.isCollected,
                  ),
                  RewardState.tooMany => const PixelText(
                    ChallengesStrings.enoughCollected,
                  ),
                  RewardState.waiting || null => PixelButton(
                    label: ChallengesStrings.collect(ChallengeBalance.reward),
                    icon: PixelGlyph.coin,
                    // Null while it is not known.
                    onPressed: reward == null
                        ? null
                        : () => unawaited(_collect(context, ref, me)),
                  ),
                },
              ],
              _ when challenge.isWon => [
                const SizedBox(height: PixelMetrics.gapSmall),
                PixelText(
                  isOver ? ChallengesStrings.missed : ChallengesStrings.noPart,
                ),
              ],
              _ when isOver => [
                const SizedBox(height: PixelMetrics.gapSmall),
                PixelText(
                  challenge.isOpenAt(ref.watch(clockProvider)())
                      ? ChallengesStrings.stillOpen
                      : ChallengesStrings.lost,
                ),
              ],
              _ => const <Widget>[],
            },
        ],
      ),
    );
  }
}

class _Members extends StatelessWidget {
  const new({required this.group, required this.me, required this.challenge});

  final ChallengeGroup group;
  final String me;

  /// The one of this week.
  final Challenge? challenge;

  @override
  Widget build(BuildContext context) => PixelPanel(
    title: ChallengesStrings.membersTitle,
    child: Column(
      children: [
        for (final (index, member) in group.members.indexed) ...[
          if (index > 0) const PixelDivider(),
          PixelListRow(
            title: member.id == me ? ChallengesStrings.you : member.name,
            subtitle: switch (challenge) {
              final challenge? => ChallengesStrings.nights(
                challenge.nights[member.id] ?? 0,
              ),
              null => null,
            },
            trailing: member.id == me
                ? null
                : const PixelIcon(PixelGlyph.right),
            onTap: member.id == me
                ? null
                : () => unawaited(
                    showPixelDialog<void>(
                      context: context,
                      builder: (_) => PersonDialog(
                        id: member.id,
                        name: member.name,
                        detail: group.name,
                        isFriend: false,
                        screen: context,
                        goTo: challengesLocation,
                      ),
                    ),
                  ),
          ),
        ],
      ],
    ),
  );
}
