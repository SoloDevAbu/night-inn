import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/challenges/challenges_screen.dart';
import 'package:night_inn/features/challenges/challenges_strings.dart';
import 'package:night_inn/features/challenges/group_screen.dart';
import 'package:night_inn/features/home/home.dart';

const _flag = PixelGlyph([
  '##.......',
  '########.',
  '#########',
  '########.',
  '#########',
  '##.......',
  '##.......',
  '##.......',
  '##.......',
]);

const challengesLocation = '/challenges';
String groupLocation(String id) =>
    '$challengesLocation/${Uri.encodeComponent(id)}';

const challengesHomeAction = HomeAction(
  label: ChallengesStrings.title,
  icon: _flag,
  location: challengesLocation,
);

final challengesRoute = GoRoute(
  path: 'challenges',
  builder: (_, _) => const ChallengesScreen(),
  routes: [
    GoRoute(
      path: ':group',
      builder: (_, state) => GroupScreen(id: state.pathParameters['group']!),
    ),
  ],
);
