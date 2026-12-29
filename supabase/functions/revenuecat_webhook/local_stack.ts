// Tests the function as it is deployed: in Supabase's runtime, with the real
// database. Only RevenueCat is replaced, by a server in here.
// supabase/README.md says how to run it.
import { assertEquals } from "@std/assert";
import { customer, secret, sign } from "./test_support.ts";

const api = Deno.env.get("API_URL")!;
const apikey = Deno.env.get("PUBLISHABLE_KEY")!;

async function signIn(): Promise<{ token: string; id: string }> {
  const response = await fetch(`${api}/auth/v1/signup`, {
    method: "POST",
    headers: { apikey, "Content-Type": "application/json" },
    body: "{}",
  });
  const { access_token, user } = await response.json();
  return { token: access_token, id: user.id };
}

async function read(table: string, token: string) {
  const response = await fetch(`${api}/rest/v1/${table}`, {
    headers: { apikey, Authorization: `Bearer ${token}` },
  });
  return await response.json();
}

async function send(event: unknown, key = secret) {
  const body = JSON.stringify({ api_version: "1.0", event });
  // Without an API key, like RevenueCat.
  const response = await fetch(`${api}/functions/v1/revenuecat_webhook`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "X-RevenueCat-Webhook-Signature": await sign(body, Date.now(), key),
    },
    body,
  });
  await response.body?.cancel();
  return response.status;
}

Deno.test("RevenueCat webhook on the local stack", async () => {
  const answer = customer();
  const requests: string[] = [];
  const revenueCat = Deno.serve(
    { hostname: "0.0.0.0", port: 8788, onListen: () => {} },
    (request) => {
      const { pathname } = new URL(request.url);
      requests.push(`${request.headers.get("Authorization")} ${pathname}`);
      return Response.json(answer);
    },
  );
  try {
    const { token, id } = await signIn();
    const event = { type: "INITIAL_PURCHASE", app_user_id: id };

    assertEquals(await send(event, "guess"), 401);
    assertEquals(requests, []);
    assertEquals(await read("entitlements", token), []);

    assertEquals(await send(event), 200);
    assertEquals(requests, [`Bearer fake /v1/subscribers/${id}`]);
    const [saved] = await read("entitlements?select=plan,expires_at", token);
    assertEquals(saved.plan, "yearly");
    assertEquals(
      Date.parse(saved.expires_at),
      Date.parse("2028-01-01T00:00:00Z"),
    );
    assertEquals(await read("owned_packs?select=pack_id", token), [
      { pack_id: "spooky" },
    ]);

    // Refunded a minute later.
    answer.request_date_ms += 60_000;
    answer.subscriber.entitlements = {};
    answer.subscriber.non_subscriptions = {};
    assertEquals(await send({ ...event, type: "CANCELLATION" }), 200);
    assertEquals(await read("entitlements?select=plan", token), [
      { plan: null },
    ]);
    assertEquals(await read("owned_packs", token), []);

    // The user has deleted their account. Trying again would not help.
    assertEquals(
      await send({ ...event, app_user_id: crypto.randomUUID() }),
      200,
    );
  } finally {
    await revenueCat.shutdown();
  }
});
