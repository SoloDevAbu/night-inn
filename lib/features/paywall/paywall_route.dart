import 'package:go_router/go_router.dart';
import 'package:night_inn/features/paywall/paywall_screen.dart';
import 'package:night_inn/features/paywall/plus_perk.dart';

/// Shows the plans, or what the user has once they have a plan.
const paywallLocation = '/plus';

GoRoute paywallRoute(List<PlusPerk> perks) => GoRoute(
  path: 'plus',
  builder: (_, _) => PaywallScreen(perks: perks),
);
