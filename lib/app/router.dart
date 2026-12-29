import 'package:go_router/go_router.dart';
import 'package:night_inn/app/registry.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/title/title_screen.dart';

GoRouter createAppRouter() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => HomeScreen(
        scene: const InnHome(loading: TitleScreen()),
        actions: homeActions,
      ),
      // Below home, so that going back always ends there.
      routes: featureRoutes,
    ),
  ],
  // Such as an old link to a screen that is gone.
  onException: (_, _, router) => router.go('/'),
);
