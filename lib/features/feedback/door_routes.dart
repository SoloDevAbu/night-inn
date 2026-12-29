import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/game/effects/door_reveal.dart';

/// The same [routes], but their screens open like the doors of the inn. With
/// less motion they are there at once.
List<RouteBase> withDoors(List<RouteBase> routes) => [
  for (final route in routes)
    if (route is GoRoute) _withDoor(route) else route,
];

GoRoute _withDoor(GoRoute route) {
  final builder = route.builder;
  return GoRoute(
    path: route.path,
    name: route.name,
    // A page of its own stays as it is.
    builder: route.pageBuilder == null ? null : builder,
    pageBuilder:
        route.pageBuilder ??
        (builder == null
            ? null
            : (context, state) => _doorPage(
                context,
                state,
                Builder(builder: (context) => builder(context, state)),
              )),
    parentNavigatorKey: route.parentNavigatorKey,
    redirect: route.redirect,
    metadata: route.metadata,
    onExit: route.onExit,
    caseSensitive: route.caseSensitive,
    routes: withDoors(route.routes),
  );
}

Page<Object?> _doorPage(
  BuildContext context,
  GoRouterState state,
  Widget child,
) {
  final duration = MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : DoorReveal.duration;
  // Named as go_router names its own pages.
  return CustomTransitionPage(
    key: state.pageKey,
    name: state.name ?? state.path,
    arguments: {...state.pathParameters, ...state.uri.queryParameters},
    restorationId: state.pageKey.value,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (_, animation, _, child) =>
        DoorReveal(animation: animation, child: child),
    child: child,
  );
}
