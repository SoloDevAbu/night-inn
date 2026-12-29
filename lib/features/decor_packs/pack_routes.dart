import 'package:go_router/go_router.dart';
import 'package:night_inn/features/decor_packs/packs_screen.dart';

const packsLocation = '/packs';

final packsRoute = GoRoute(
  path: 'packs',
  builder: (_, _) => const PacksScreen(),
);
