import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/quests/quests_screen.dart';
import 'package:night_inn/features/quests/quests_strings.dart';

/// A list with some lines ticked off.
const _list = PixelGlyph([
  '#########',
  '#.......#',
  '#.#.###.#',
  '#.......#',
  '#.#.###.#',
  '#.......#',
  '#...###.#',
  '#.......#',
  '#########',
]);

const questsLocation = '/quests';

const questsHomeAction = HomeAction(
  label: QuestsStrings.title,
  icon: _list,
  location: questsLocation,
);

final questsRoute = GoRoute(
  path: 'quests',
  builder: (_, _) => const QuestsScreen(),
);
