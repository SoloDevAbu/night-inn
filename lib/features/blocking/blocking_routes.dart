import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/blocking/app_picker_screen.dart';
import 'package:night_inn/features/blocking/attempts_screen.dart';
import 'package:night_inn/features/blocking/blocking_screen.dart';
import 'package:night_inn/features/blocking/blocking_strings.dart';
import 'package:night_inn/features/home/home.dart';

const blockingHomeAction = HomeAction(
  label: BlockingStrings.title,
  icon: PixelGlyph.lock,
  location: '/blocking',
);

final blockingRoute = GoRoute(
  path: 'blocking',
  builder: (_, _) => const BlockingScreen(),
  routes: [
    GoRoute(path: 'apps', builder: (_, _) => const AppPickerScreen()),
    GoRoute(path: 'attempts', builder: (_, _) => const AttemptsScreen()),
  ],
);
