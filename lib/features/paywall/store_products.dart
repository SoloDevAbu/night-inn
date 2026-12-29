/// The names that the owner gives things in RevenueCat and Google Play, see
/// docs/NEEDS_FROM_OWNER.md. The server has the same ones in
/// supabase/functions/revenuecat_webhook/customer.ts.
abstract final class StoreProducts {
  /// What every plan unlocks.
  static const entitlement = 'plus';
  static const monthly = 'plus_monthly';
  static const yearly = 'plus_yearly';

  /// Comes before the id of a decoration pack.
  static const packPrefix = 'pack_';

  /// Google Play adds the base plan to some ids, such as
  /// `plus_yearly:yearly`.
  static String withoutBasePlan(String id) => id.split(':').first;
}
