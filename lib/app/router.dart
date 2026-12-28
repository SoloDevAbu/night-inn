import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/app/registry.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/title/title_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) =>
            HomeScreen(scene: const TitleScreen(), actions: homeActions),
        // Below home, so that going back always ends there.
        routes: featureRoutes,
      ),
    ],
    // Such as an old link to a screen that is gone.
    onException: (_, _, router) => router.go('/'),
  );
  ref.onDispose(router.dispose);
  return router;
});
