import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/balance/shared_inn_balance.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/friends/friends.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/shared_inn/shared_guests.dart';
import 'package:night_inn/features/shared_inn/shared_inn_providers.dart';
import 'package:night_inn/features/shared_inn/shared_inn_routes.dart';
import 'package:night_inn/features/shared_inn/shared_inn_server.dart';
import 'package:night_inn/features/shared_inn/shared_inn_strings.dart';
import 'package:night_inn/features/shared_inn/shared_site.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_scene_state.dart';
import 'package:night_inn/game/inn/inn_view.dart';

/// The inn that the user runs with a friend, or how to get one.
class SharedInnScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final house = ref.watch(sharedHouseProvider);
    final name = switch (house.value) {
      Done(value: SharedHouse(:final inn?)) => inn.inn.name,
      _ => null,
    };
    return PixelScreen(
      title: name ?? SharedInnStrings.title,
      child: FriendsGate(
        builder: (_) => ReplyView(
          value: house,
          builder: (house) => switch (house.inn) {
            null => _NoInn(house),
            final inn => _Inn(inn: inn, invitations: house.invitations),
          },
        ),
      ),
    );
  }
}

/// Sends something to the server, then says how it went and looks again.
Future<void> _tell<T>(
  BuildContext context,
  WidgetRef ref,
  Future<Reply<T>> Function(SharedInnServer server) send,
  String? Function(T value) done,
) async {
  final server = ref.read(sharedInnServerProvider);
  if (server == null) return;
  // Read now, because the user may leave before the answer comes.
  final refresh = ref.read(friendsRefreshProvider.notifier);
  final reply = await send(server);
  refresh.now();
  final text = switch (reply) {
    Done(:final value) => done(value),
    Failed(:final problem) => FriendsStrings.problem(problem),
  };
  if (context.mounted && text != null) showPixelToast(context, text);
}

class _NoInn extends ConsumerWidget {
  const new(this.house);

  final SharedHouse house;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final name = await showPixelDialog<String>(
      context: context,
      builder: (_) => const NameDialog(
        title: SharedInnStrings.openTitle,
        detail: SharedInnStrings.openDetail,
        label: SharedInnStrings.nameLabel,
        hint: SharedInnStrings.nameHint,
        confirmLabel: SharedInnStrings.openConfirm,
      ),
    );
    if (name == null || !context.mounted) return;
    await _tell(context, ref, (server) => server.open(name), (_) => null);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListView(
    padding: const EdgeInsets.all(PixelMetrics.gapSmall),
    children: [
      if (house.invitations.isNotEmpty) ...[
        _Invitations(house.invitations, inn: null),
        const SizedBox(height: PixelMetrics.gap),
      ],
      const PixelPanel(
        title: SharedInnStrings.introTitle,
        child: PixelText(SharedInnStrings.intro),
      ),
      const SizedBox(height: PixelMetrics.gap),
      PixelButton(
        label: SharedInnStrings.open,
        onPressed: () => unawaited(_open(context, ref)),
      ),
      const SizedBox(height: PixelMetrics.gap),
      const PixelText(SharedInnStrings.privacy, color: NightPalette.textMuted),
    ],
  );
}

class _Invitations extends ConsumerWidget {
  const new(this.invitations, {required this.inn});

  final List<Partner> invitations;

  /// The one that the user has now.
  final SharedInn? inn;

  Future<void> _answer(
    BuildContext context,
    WidgetRef ref,
    Partner inviter,
  ) async {
    final partner = inn?.partner;
    final joins = await showPixelDialog<bool>(
      context: context,
      builder: (context) => PixelDialog(
        title: SharedInnStrings.joinTitle(inviter.name),
        actions: [
          if (partner == null)
            PixelButton(
              label: SharedInnStrings.join,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          PixelButton(
            label: SharedInnStrings.decline,
            kind: PixelButtonKind.secondary,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          PixelButton(
            label: SharedInnStrings.later,
            kind: PixelButtonKind.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (partner != null)
              PixelText(SharedInnStrings.leaveFirst(partner.name))
            else ...[
              if (inn != null) ...[
                const PixelText(SharedInnStrings.moveIn),
                const SizedBox(height: PixelMetrics.gap),
              ],
              const PixelText(SharedInnStrings.privacy),
            ],
          ],
        ),
      ),
    );
    if (joins == null || !context.mounted) return;
    if (joins) {
      await _tell(
        context,
        ref,
        (server) => server.join(inviter.id),
        (result) => SharedInnStrings.joinResult(result, inviter.name),
      );
    } else {
      await _tell(
        context,
        ref,
        (server) => server.decline(inviter.id),
        (_) => null,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelPanel(
    child: Column(
      children: [
        for (final (index, inviter) in invitations.indexed) ...[
          if (index > 0) const PixelDivider(),
          PixelListRow(
            title: SharedInnStrings.invitedBy(inviter.name),
            subtitle: SharedInnStrings.look,
            trailing: const PixelIcon(PixelGlyph.right),
            onTap: () => unawaited(_answer(context, ref, inviter)),
          ),
        ],
      ],
    ),
  );
}

class _Inn extends StatelessWidget {
  const new({required this.inn, required this.invitations});

  final SharedInn inn;
  final List<Partner> invitations;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: ClipRect(child: _Scene(inn))),
        ConstrainedBox(
          // With large text the buttons scroll, so the inn stays visible.
          constraints: BoxConstraints(maxHeight: constraints.maxHeight / 2),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(PixelMetrics.gap),
            child: _Actions(inn: inn, invitations: invitations),
          ),
        ),
      ],
    ),
  );
}

class _Scene extends ConsumerWidget {
  const new(this.shared);

  final SharedInn shared;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final art = ref.watch(innSpritesProvider).value;
    if (art == null) return const SizedBox.shrink();
    final now = ref.watch(clockProvider)();
    final zone = ref.watch(timeZoneProvider);
    final local = now.add(zone.offsetAt(now));
    final phase = DayPhase.at(WallTime(local.hour, local.minute));
    final book = ref.watch(innGuestBookProvider).value;
    final visit = switch (shared.partner) {
      final partner? => ref.watch(friendInnProvider(partner.id)).value,
      null => null,
    };
    final guests = sharedGuests(
      inn: shared.inn,
      own: book == null
          ? const []
          : guestsInHouse(
              book: book,
              inn: shared.inn,
              today: zone.dateAt(now),
              hasArt: art.knows,
              arrivals: ref.watch(lastArrivalsProvider).value ?? const [],
            ),
      partners: visit is Done<FriendInn?>
          ? [...?visit.value?.guestIds.where(art.knows)]
          : const [],
    );
    final festival = ref.watch(currentFestivalProvider).value;
    return InnView(
      sprites: art,
      state: InnSceneState(
        inn: shared.inn,
        decorations: shared.decorations,
        guestIds: guests,
        eventId: festival?.id,
      ),
      phase: phase,
      semanticLabel: [
        InnStrings.describe(shared.inn, phase, guests.length),
        if (festival != null) EventsStrings.dressedUp(festival),
      ].join(' '),
    );
  }
}

class _Actions extends ConsumerWidget {
  const new({required this.inn, required this.invitations});

  final SharedInn inn;
  final List<Partner> invitations;

  Future<void> _give(BuildContext context, WidgetRef ref) async {
    final me = ref.read(friendsUserProvider)?.id;
    final payments = ref.read(sharedPaymentsProvider);
    final refresh = ref.read(friendsRefreshProvider.notifier);
    if (me == null || payments == null) return;
    final amount = await showPixelDialog<int>(
      context: context,
      builder: (_) => const _GiveDialog(),
    );
    if (amount == null) return;
    final result = await payments.give(me, amount);
    refresh.now();
    if (!context.mounted) return;
    showPixelToast(
      context,
      SharedInnStrings.giveResult(result, amount),
      icon: PixelGlyph.coin,
    );
  }

  Future<void> _leave(
    BuildContext context,
    WidgetRef ref,
    Partner partner,
  ) async {
    final confirmed = await showPixelConfirm(
      context: context,
      title: SharedInnStrings.leaveTitle(partner.name),
      message: SharedInnStrings.leaveDetail,
      confirmLabel: SharedInnStrings.leave,
      isDanger: true,
    );
    if (!confirmed || !context.mounted) return;
    await _tell(
      context,
      ref,
      (server) => server.leave(),
      (_) => SharedInnStrings.left,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partner = inn.partner;
    final invited = inn.invited;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (invitations.isNotEmpty) ...[
          _Invitations(invitations, inn: inn),
          const SizedBox(height: PixelMetrics.gap),
        ],
        PixelText(
          partner != null
              ? SharedInnStrings.partner(partner.name)
              : invited != null
              ? SharedInnStrings.waiting(invited.name)
              : SharedInnStrings.alone,
          style: partner != null ? PixelTextStyle.label : PixelTextStyle.body,
        ),
        const SizedBox(height: PixelMetrics.gapSmall),
        CoinBalance(Wallet(inn.coins)),
        const SizedBox(height: PixelMetrics.gapSmall),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: PixelMetrics.gapSmall,
          runSpacing: PixelMetrics.gapSmall,
          children: [
            PixelButton(
              label: SharedInnStrings.build,
              onPressed: () => context.push(const SharedInnSite().location),
            ),
            PixelButton(
              label: SharedInnStrings.give,
              onPressed: () => unawaited(_give(context, ref)),
            ),
            if (partner != null)
              PixelButton(
                label: SharedInnStrings.leave,
                kind: PixelButtonKind.secondary,
                onPressed: () => unawaited(_leave(context, ref, partner)),
              )
            else if (invited != null)
              PixelButton(
                label: SharedInnStrings.uninvite,
                kind: PixelButtonKind.secondary,
                onPressed: () => unawaited(
                  _tell(
                    context,
                    ref,
                    (server) => server.uninvite(),
                    (_) => null,
                  ),
                ),
              )
            else
              PixelButton(
                label: SharedInnStrings.invite,
                onPressed: () => context.push(inviteLocation),
              ),
          ],
        ),
      ],
    );
  }
}

/// Closes with how many coins the user puts in.
class _GiveDialog extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider).value ?? Wallet();
    return PixelDialog(
      title: SharedInnStrings.giveTitle,
      actions: [
        for (final amount in SharedInnBalance.gifts)
          PixelButton(
            label: SharedInnStrings.coins(amount),
            icon: PixelGlyph.coin,
            onPressed: amount > wallet.coins
                ? null
                : () => Navigator.of(context).pop(amount),
          ),
        PixelButton(
          label: SharedInnStrings.later,
          kind: PixelButtonKind.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: PixelText(SharedInnStrings.giveDetail(wallet.coins)),
    );
  }
}
