import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/account/account.dart';
import 'package:night_inn/features/friends/friends_providers.dart';
import 'package:night_inn/features/friends/friends_strings.dart';
import 'package:night_inn/features/friends/house_rules.dart';

/// Shows [builder] once the user can have friends and has agreed to the house
/// rules, and otherwise what is missing.
class FriendsGate extends ConsumerWidget {
  const new({required this.builder, super.key});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(friendsAccessProvider);
    if (access == FriendsAccess.ready) {
      return ref.watch(acceptedRulesProvider) >= HouseRules.version
          ? builder(context)
          : const HouseRulesQuestion();
    }
    return ListView(
      padding: const EdgeInsets.all(PixelMetrics.gap),
      children: [
        PixelPanel(
          child: PixelText(switch (access) {
            FriendsAccess.noServer => FriendsStrings.noServer,
            FriendsAccess.unfinished => FriendsStrings.unfinished,
            _ => FriendsStrings.noAccount,
          }),
        ),
        if (access != FriendsAccess.noServer) ...[
          const SizedBox(height: PixelMetrics.gap),
          PixelButton(
            label: FriendsStrings.account,
            onPressed: () => context.push(accountLocation),
          ),
        ],
      ],
    );
  }
}

/// Shows [builder] once [value] is there, or what went wrong. Either is a list
/// or fits into one.
class ReplyView<T> extends ConsumerWidget {
  const new({required this.value, required this.builder, super.key});

  final AsyncValue<Reply<T>> value;
  final Widget Function(T value) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reply = value.value;
    if (reply is Done<T>) return builder(reply.value);
    if (value.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(PixelMetrics.gap),
        child: PixelText(FriendsStrings.loading),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(PixelMetrics.gap),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            container: true,
            child: PixelText(
              FriendsStrings.problem(
                reply?.problem ?? BackendProblem.unreachable,
              ),
            ),
          ),
          const SizedBox(height: PixelMetrics.gap),
          PixelButton(
            label: FriendsStrings.tryAgain,
            onPressed: ref.read(friendsRefreshProvider.notifier).now,
          ),
        ],
      ),
    );
  }
}
