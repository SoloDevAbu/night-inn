import { importKey } from "./signature.ts";

export const ann = "11111111-1111-4111-8111-111111111111";
export const ben = "22222222-2222-4222-8222-222222222222";
export const secret = "whsec_test";

/// Signs [body] the way RevenueCat does it.
export async function sign(
  body: string,
  atMs: number,
  key = secret,
): Promise<string> {
  const time = Math.floor(atMs / 1000);
  const mac = await crypto.subtle.sign(
    "HMAC",
    await importKey(key, "sign"),
    new TextEncoder().encode(`${time}.${body}`),
  );
  const hex = [...new Uint8Array(mac)]
    .map((byte) => byte.toString(16).padStart(2, "0")).join("");
  return `t=${time},v1=${hex}`;
}

export const checkedAt = Date.parse("2027-01-10T00:00:00Z");

/// RevenueCat's answer about a customer with a yearly plan and one pack.
export function customer() {
  return {
    request_date: "2027-01-10T00:00:00Z",
    request_date_ms: checkedAt,
    subscriber: {
      entitlements: {
        plus: {
          expires_date: "2028-01-01T00:00:00Z" as string | null,
          grace_period_expires_date: null as string | null,
          product_identifier: "plus_yearly",
          purchase_date: "2027-01-01T00:00:00Z",
        },
      } as Record<string, {
        expires_date: string | null;
        grace_period_expires_date: string | null;
        product_identifier: string;
        purchase_date: string;
      }>,
      first_seen: "2027-01-01T00:00:00Z",
      non_subscriptions: {
        pack_spooky: [{ id: "a", store: "play_store" }],
      } as Record<string, unknown[]>,
      subscriptions: {
        plus_yearly: { period_type: "normal", store: "play_store" },
      } as Record<
        string,
        { period_type: string; store: string; refunded_at?: string }
      >,
    },
  };
}
