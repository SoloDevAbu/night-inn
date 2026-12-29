import { z } from "zod";

/// The names that the owner gives things in RevenueCat and Google Play. The app
/// has the same ones in lib/features/paywall/store_products.dart.
const entitlementId = "plus";
const yearlyProduct = "plus_yearly";
const packPrefix = "pack_";

/// The same rule as `private.content_id` in the database.
const contentId = /^[a-z0-9][a-z0-9_-]{0,63}$/;

const time = z.iso.datetime({ offset: true });

/// The part of RevenueCat's answer about one customer that matters here. New
/// fields may appear at any time and are ignored.
const Customer = z.object({
  request_date_ms: z.int().positive(),
  subscriber: z.object({
    entitlements: z.record(
      z.string(),
      z.object({
        expires_date: time.nullable(),
        grace_period_expires_date: time.nullish(),
        product_identifier: z.string(),
      }),
    ),
    subscriptions: z.record(
      z.string(),
      z.object({
        period_type: z.string().nullish(),
        refunded_at: z.string().nullish(),
      }),
    ),
    non_subscriptions: z.record(z.string(), z.array(z.unknown())),
  }),
});

export type Purchases = {
  /// Null without a subscription, or once it is over.
  plan: "trial" | "monthly" | "yearly" | null;
  expiresAt: string | null;
  packIds: string[];
  /// When RevenueCat looked this up, by its own clock.
  checkedAt: string;
};

/// Throws if RevenueCat's answer does not have the expected form.
export function readCustomer(json: unknown): Purchases {
  const { request_date_ms: checkedMs, subscriber } = Customer.parse(json);
  const packIds = Object.entries(subscriber.non_subscriptions)
    .filter(([product, bought]) =>
      product.startsWith(packPrefix) && bought.length > 0
    )
    .map(([product]) => product.slice(packPrefix.length))
    .filter((id) => contentId.test(id));
  const nothing: Purchases = {
    plan: null,
    expiresAt: null,
    packIds,
    checkedAt: new Date(checkedMs).toISOString(),
  };

  const entitlement = Object.hasOwn(subscriber.entitlements, entitlementId)
    ? subscriber.entitlements[entitlementId]
    : undefined;
  if (entitlement === undefined) return nothing;
  const product = entitlement.product_identifier;
  const subscription = Object.hasOwn(subscriber.subscriptions, product)
    ? subscriber.subscriptions[product]
    : undefined;
  // While Google waits for a payment that failed, the plan goes on.
  const graceEnd = subscription?.refunded_at
    ? null
    : entitlement.grace_period_expires_date;
  const endMs = entitlement.expires_date === null
    // A gift without an end. Each later check moves this on.
    ? checkedMs + 365 * 24 * 60 * 60 * 1000
    : Math.max(
      Date.parse(entitlement.expires_date),
      Date.parse(graceEnd ?? entitlement.expires_date),
    );
  if (endMs <= checkedMs) return nothing;

  return {
    ...nothing,
    plan: subscription?.period_type === "trial"
      ? "trial"
      : product === yearlyProduct
      ? "yearly"
      : "monthly",
    expiresAt: new Date(endMs).toISOString(),
  };
}

/// Asks RevenueCat what [userId] has bought.
export function revenueCat(
  secretKey: string,
  url: string,
): (userId: string, signal: AbortSignal) => Promise<Purchases> {
  return async (userId, signal) => {
    const response = await fetch(
      `${url}/v1/subscribers/${encodeURIComponent(userId)}`,
      { headers: { Authorization: `Bearer ${secretKey}` }, signal },
    );
    if (!response.ok) {
      await response.body?.cancel();
      throw new LookupFailed(response.status);
    }
    return readCustomer(await response.json());
  };
}

export class LookupFailed extends Error {
  constructor(readonly status: number) {
    super(`RevenueCat answered ${status}`);
  }
}
