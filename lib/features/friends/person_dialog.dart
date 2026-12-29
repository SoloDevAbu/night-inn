import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/friends/friends_providers.dart';
import 'package:night_inn/features/friends/friends_server.dart';
import 'package:night_inn/features/friends/friends_strings.dart';

/// Ways to get rid of someone: a friend, or someone in the same group.
class PersonDialog extends ConsumerWidget {
  const new({
    required this.id,
    required this.name,
    required this.detail,
    required this.isFriend,
    required this.screen,
    required this.goTo,
    super.key,
  });

  final String id;
  final String name;
  final String detail;
  final bool isFriend;

  /// The screen to show once the person is gone.
  final String goTo;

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
    if (reply is Done) screen.go(goTo);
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
      title: name,
      actions: [
        if (isFriend)
          PixelButton(
            label: FriendsStrings.remove,
            kind: PixelButtonKind.secondary,
            onPressed: () => _end(
              context,
              ref,
              confirm: () => confirm(
                FriendsStrings.removeTitle(name),
                FriendsStrings.removeDetail,
                FriendsStrings.remove,
              ),
              work: (server) => server.removeFriend(id),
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
              FriendsStrings.blockTitle(name),
              FriendsStrings.blockDetail,
              FriendsStrings.block,
            ),
            work: (server) => server.block(id),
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
            work: (server) => server.block(id, reason: reason),
            done: FriendsStrings.reported,
          ),
        ),
        PixelButton(
          label: FriendsStrings.cancel,
          kind: PixelButtonKind.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: PixelText(detail),
    );
  }
}
