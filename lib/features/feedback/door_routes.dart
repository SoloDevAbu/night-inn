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
            : (_, state) => _doorPage(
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

// Named as go_router names its own pages.
Page<Object?> _doorPage(GoRouterState state, Widget child) => _DoorPage(
  key: state.pageKey,
  name: state.name ?? state.path,
  arguments: {...state.pathParameters, ...state.uri.queryParameters},
  restorationId: state.pageKey.value,
  child: child,
);

class _DoorPage extends Page<Object?> {
  const new({
    required this.child,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  final Widget child;

  @override
  Route<Object?> createRoute(BuildContext context) => _DoorRoute(this);
}

class _DoorRoute extends PageRoute<Object?> {
  new(_DoorPage page) : super(settings: page);

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  /// As the settings are now, which may have changed since the screen opened.
  @override
  Duration get transitionDuration {
    final context = navigator?.context;
    return context != null && MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : DoorReveal.duration;
  }

  @override
  bool didPop(Object? result) {
    // It keeps the duration that it was opened with.
    controller?.reverseDuration = reverseTransitionDuration;
    return super.didPop(result);
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: (settings as _DoorPage).child,
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => DoorReveal(animation: animation, child: child);
}
