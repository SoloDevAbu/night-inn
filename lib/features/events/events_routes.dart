import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/events/event_calendar.dart';
import 'package:night_inn/features/events/events_screen.dart';
import 'package:night_inn/features/events/events_strings.dart';
import 'package:night_inn/features/home/home.dart';

const _bunting = PixelGlyph([
  '#.......#',
  '.#######.',
  '.##.#.##.',
  '.##.#.##.',
  '..#...#..',
  '.........',
  '...#.#...',
  '..#.#.#..',
  '...#.#...',
]);

/// What another feature shows about a festival that is on, such as its guests.
typedef FestivalPart = Widget Function(Festival festival);

const eventsHomeAction = HomeAction(
  label: EventsStrings.title,
  icon: _bunting,
  location: '/festivals',
);

GoRoute eventsRoute(List<FestivalPart> parts) => GoRoute(
  path: 'festivals',
  builder: (_, _) => EventsScreen(parts: parts),
);
