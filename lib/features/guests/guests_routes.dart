import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/guests/guest_book_screen.dart';
import 'package:night_inn/features/guests/guest_screen.dart';
import 'package:night_inn/features/guests/guests_strings.dart';
import 'package:night_inn/features/home/home.dart';

const _book = PixelGlyph([
  '.###.###.',
  '#...#...#',
  '#.#.#.#.#',
  '#...#...#',
  '#.#.#.#.#',
  '#...#...#',
  '#.##.##.#',
  '##..#..##',
]);

const guestsHomeAction = HomeAction(
  label: GuestsStrings.title,
  icon: _book,
  location: '/guests',
);

/// The page of one guest.
String guestLocation(String id) => '/guests/${Uri.encodeComponent(id)}';

final guestsRoute = GoRoute(
  path: 'guests',
  builder: (_, _) => const GuestBookScreen(),
  routes: [
    GoRoute(
      path: ':guest',
      builder: (_, state) => GuestScreen(id: state.pathParameters['guest']!),
    ),
  ],
);
