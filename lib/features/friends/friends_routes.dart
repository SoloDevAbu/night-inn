import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/features/friends/blocked_screen.dart';
import 'package:night_inn/features/friends/friend_screen.dart';
import 'package:night_inn/features/friends/friends_screen.dart';
import 'package:night_inn/features/friends/friends_strings.dart';
import 'package:night_inn/features/friends/house_rules.dart';
import 'package:night_inn/features/friends/past_people_screen.dart';
import 'package:night_inn/features/friends/send_screen.dart';
import 'package:night_inn/features/home/home.dart';

const _pair = PixelGlyph([
  '..#...#..',
  '.###.###.',
  '.###.###.',
  '..#...#..',
  '.###.###.',
  '####.####',
  '####.####',
  '####.####',
]);

const friendsLocation = '/friends';
const blockedLocation = '/friends/blocked';
const pastPeopleLocation = '/friends/past';
const houseRulesLocation = '/friends/rules';

/// The inn of a friend.
String visitLocation(String friendId) =>
    '/friends/visit/${Uri.encodeComponent(friendId)}';

/// Where the user picks what to send.
String sendLocation(String friendId, GiftKind kind) =>
    '${visitLocation(friendId)}/${kind.name}';

const friendsHomeAction = HomeAction(
  label: FriendsStrings.title,
  icon: _pair,
  location: friendsLocation,
);

final friendsRoute = GoRoute(
  path: 'friends',
  builder: (_, _) => const FriendsScreen(),
  routes: [
    GoRoute(path: 'blocked', builder: (_, _) => const BlockedScreen()),
    GoRoute(path: 'past', builder: (_, _) => const PastPeopleScreen()),
    GoRoute(path: 'rules', builder: (_, _) => const HouseRulesScreen()),
    GoRoute(
      path: 'visit/:friend',
      builder: (_, state) => FriendScreen(id: state.pathParameters['friend']!),
      routes: [
        for (final kind in GiftKind.values)
          GoRoute(
            path: kind.name,
            builder: (_, state) => SendScreen(
              friendId: state.pathParameters['friend']!,
              kind: kind,
            ),
          ),
      ],
    ),
  ],
);
