import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/progress/progress_screen.dart';
import 'package:night_inn/features/progress/progress_strings.dart';

const progressLocation = '/progress';

final progressRoute = GoRoute(
  path: 'progress',
  builder: (_, _) => const ProgressScreen(),
);

const progressHomeAction = HomeAction(
  label: ProgressStrings.title,
  icon: _bars,
  location: progressLocation,
);

const _bars = PixelGlyph([
  '......###',
  '......###',
  '......###',
  '...##.###',
  '...##.###',
  '##.##.###',
  '##.##.###',
  '##.##.###',
  '##.##.###',
]);
