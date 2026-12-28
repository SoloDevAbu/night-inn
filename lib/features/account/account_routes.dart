import 'package:go_router/go_router.dart';
import 'package:night_inn/features/account/account_screen.dart';

const accountLocation = '/account';

final accountRoute = GoRoute(
  path: 'account',
  builder: (_, _) => const AccountScreen(),
);
