import 'package:night_inn/domain/balance/plus_perks.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/paywall/plus_store.dart';

abstract final class PaywallStrings {
  static const title = 'Night Inn Plus';
  static const teaser = 'A little extra for your inn';
  static const on = 'Your plan is on';
  static const noStore = 'Not for sale in this version yet';

  static const intro =
      'Your guests like it here. Plus keeps the lamps lit and brings your inn '
      'something extra.';
  static const included = 'What you get';
  static const freeTitle = 'Always free';
  static const free =
      'Sleeping, blocking, the alarm and your whole inn work without Plus. If '
      'you stop, you keep everything you have. There are never any ads.';

  static const purse = '${PlusPerks.weeklyCoins} coins every week';
  static const purseDetail = 'A purse on the front desk each Monday';

  static const plans = 'Pick a plan';
  static const loading = 'Asking the shopkeeper...';
  static const tryAgain = 'Try again';

  static String period(PlanPeriod period) => switch (period) {
    PlanPeriod.monthly => 'Monthly',
    PlanPeriod.yearly => 'Yearly',
  };

  static String price(PlanOffer plan) => switch (plan.period) {
    PlanPeriod.monthly => '${plan.price} a month',
    PlanPeriod.yearly => '${plan.price} a year',
  };

  static String planDetail(PlanOffer plan) => [
    price(plan),
    if (plan.monthlyPrice case final monthly?) 'about $monthly a month',
  ].join(', ');

  static String trialLength(FreeTrial trial) {
    final FreeTrial(:count, :unit) = trial;
    return count == 1 ? '1 ${unit.name}' : '$count ${unit.name}s';
  }

  static String buy(PlanOffer plan) => switch (plan.trial) {
    null => 'Subscribe',
    final trial => 'Try it free for ${trialLength(trial)}',
  };

  /// Everything that somebody has to know before they pay.
  static String terms(PlanOffer plan) => switch (plan.trial) {
    null =>
      '${price(plan)}, paid now. It renews by itself until you cancel. You '
          'can cancel in Google Play at any time and keep Plus until the time '
          'you paid for is over.',
    final trial =>
      'Free for ${trialLength(trial)}, then ${price(plan)}. It renews by '
          'itself until you cancel. Cancel in Google Play before the free time '
          'is over, and you pay nothing.',
  };

  static const restore = 'Restore purchases';
  static const restored = 'Welcome back! Plus is on again.';
  static const nothingToRestore =
      'This Google account has no plan that is still running.';

  static const welcome = 'Welcome to Plus! The ghosts are applauding.';
  static const pending =
      'Your payment is still on its way. Plus starts by itself once it '
      'arrives.';

  static const practice =
      'This is a test version with a pretend shop. Nobody pays anything here.';

  static String until(PlanKind kind, LocalDate date) => switch (kind) {
    PlanKind.trial => 'Your free time lasts until ${_date(date)}.',
    PlanKind.monthly => 'Your monthly plan is paid until ${_date(date)}.',
    PlanKind.yearly => 'Your yearly plan is paid until ${_date(date)}.',
  };
  static const renews =
      'After that it renews by itself, unless you cancel in Google Play.';
  static const unchecked =
      'We could not check yet whether your plan was renewed. Connect to the '
      'internet and open the app again to keep Plus on.';
  static const manage = 'Manage in Google Play';
  static const cannotOpen =
      'Google Play did not open. You find your plan there under Payments and '
      'subscriptions.';

  static String problem(StoreProblem problem) => switch (problem) {
    StoreProblem.offline =>
      'No connection to the shop. Check your internet and try again.',
    StoreProblem.notAllowed =>
      'This phone cannot buy anything right now. Check that you are signed in '
          'to Google Play.',
    StoreProblem.alreadyOwned =>
      'Your Google account already has this. Tap "$restore".',
    StoreProblem.failed =>
      'The shop has trouble. You have not lost anything. Please try again '
          'later.',
  };

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static String _date(LocalDate date) =>
      '${date.day} ${_months[date.month - 1]} ${date.year}';
}
