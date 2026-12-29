import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/features/friends/friends_providers.dart';
import 'package:night_inn/features/friends/friends_routes.dart';
import 'package:night_inn/features/friends/friends_strings.dart';

/// The part of the morning that says that friends sent something.
Widget friendsMorningPart(NightRecord _) => const FriendsMorning();

/// Shows nothing unless there is something to open. The morning does not need
/// a connection.
class FriendsMorning extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(waitingGiftsProvider).value) {
        Done<List<Gift>>(value: [_, ...] && final gifts) => PixelPanel(
          title: FriendsStrings.waiting,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PixelText(FriendsStrings.morning(gifts.length)),
              const SizedBox(height: PixelMetrics.gap),
              PixelButton(
                label: FriendsStrings.morningOpen,
                kind: PixelButtonKind.secondary,
                onPressed: () => context.push(friendsLocation),
              ),
            ],
          ),
        ),
        _ => const SizedBox.shrink(),
      };
}
