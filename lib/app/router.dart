import 'package:go_router/go_router.dart';
import 'package:night_inn/app/registry.dart';
import 'package:night_inn/features/attacks/attacks.dart';
import 'package:night_inn/features/feedback/feedback.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/title/title_screen.dart';

GoRouter createAppRouter() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => HomeScreen(
        scene: MonsterWatch(
          builder: (layers) =>
              InnHome(loading: const TitleScreen(), layers: layers),
        ),
        actions: homeActions,
      ),
      // Below home, so that going back always ends there.
      routes: withDoors(featureRoutes),
    ),
  ],
  // Such as an old link to a screen that is gone.
  onException: (_, _, router) => router.go('/'),
);
