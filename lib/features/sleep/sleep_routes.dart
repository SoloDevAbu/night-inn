import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/features/sleep/bedtimes_screen.dart';
import 'package:night_inn/features/sleep/morning_screen.dart';
import 'package:night_inn/features/sleep/night_screen.dart';

/// Tonight, or the night that is under way.
const nightLocation = '/night';

const bedtimesLocation = '/bedtimes';

/// The result of one night, also an old one.
String morningLocation(String nightId) =>
    '/morning/${Uri.encodeComponent(nightId)}';

final nightRoute = GoRoute(
  path: 'night',
  builder: (_, _) => const NightScreen(),
);

final bedtimesRoute = GoRoute(
  path: 'bedtimes',
  builder: (_, _) => const BedtimesScreen(),
  routes: [
    GoRoute(
      path: ':weekday',
      redirect: (_, state) => _weekday(state) == null ? bedtimesLocation : null,
      builder: (_, state) => BedtimeScreen(weekday: _weekday(state)!),
    ),
  ],
);

/// Something that another feature tells about a night that is over. It may not
/// be settled yet.
typedef MorningPart = Widget Function(NightRecord record);

GoRoute morningRoute(List<MorningPart> parts) => GoRoute(
  path: 'morning/:night',
  builder: (_, state) =>
      MorningScreen(nightId: state.pathParameters['night']!, parts: parts),
);

int? _weekday(GoRouterState state) =>
    switch (int.tryParse(state.pathParameters['weekday']!)) {
      final day? when day >= DateTime.monday && day <= DateTime.sunday => day,
      _ => null,
    };
