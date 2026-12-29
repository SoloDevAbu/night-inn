import { withSupabase } from "@supabase/server";
import { revenueCat } from "./customer.ts";
import { handle } from "./handler.ts";

const setting = (name: string) => Deno.env.get(name)?.trim() || null;
const secretKey = setting("REVENUECAT_SECRET_KEY");
const signingSecret = setting("REVENUECAT_WEBHOOK_SECRET");
const lookUp = secretKey === null ? null : revenueCat(
  secretKey,
  // Tests put a stand-in here.
  setting("REVENUECAT_API_URL") ?? "https://api.revenuecat.com",
);

export default {
  // RevenueCat has no account here. The handler checks its signature instead.
  fetch: withSupabase(
    { auth: "none", cors: "disabled", errors: { detailed: false } },
    (request, { supabaseAdmin }) =>
      handle(request, {
        signingSecret,
        lookUp,
        save: async (userId, purchases, signal) => {
          const { error } = await supabaseAdmin
            .rpc("record_purchases", {
              for_user: userId,
              new_plan: purchases.plan,
              new_expires_at: purchases.expiresAt,
              new_pack_ids: purchases.packIds,
              new_checked_at: purchases.checkedAt,
            })
            .abortSignal(signal);
          if (error) throw error;
        },
        now: Date.now,
        timeoutMs: 45_000,
        log: (message) => console.warn(message),
      }),
  ),
};
