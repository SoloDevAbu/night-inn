import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/sounds/sounds_screen.dart';
import 'package:night_inn/features/sounds/sounds_strings.dart';

export 'package:night_inn/features/sounds/sounds_controller.dart'
    show ambientStatusProvider, soundsControllerProvider;

const soundsHomeAction = HomeAction(
  label: SoundsStrings.action,
  icon: PixelGlyph([
    '....#....',
    '....#....',
    '...###...',
    '..#####..',
    '.#######.',
    '.#.#####.',
    '.#.#####.',
    '..#.###..',
    '...###...',
  ]),
  location: '/sounds',
);

final soundsRoute = GoRoute(
  path: 'sounds',
  builder: (_, _) => const SoundsScreen(),
);
