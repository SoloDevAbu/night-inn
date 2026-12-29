import { assert, assertEquals } from "@std/assert";
import { LookupFailed, type Purchases, readCustomer } from "./customer.ts";
import { handle, type Services } from "./handler.ts";
import { ann, ben, customer, secret, sign } from "./test_support.ts";

const now = 1_800_000_000_000;

function setUp(changes: Partial<Services> = {}) {
  const logs: string[] = [];
  const saved: Record<string, Purchases> = {};
  const services: Services = {
    signingSecret: secret,
    lookUp: () => Promise.resolve(readCustomer(customer())),
    save: (userId, purchases) => {
      saved[userId] = purchases;
      return Promise.resolve();
    },
    now: () => now,
    timeoutMs: 1000,
    log: (message) => logs.push(message),
    ...changes,
  };
  const send = async (body: string, signature?: string) => {
    const response = await handle(
      new Request("http://localhost/revenuecat_webhook", {
        method: "POST",
        body,
        headers: {
          "X-RevenueCat-Webhook-Signature": signature ?? await sign(body, now),
        },
      }),
      services,
    );
    return { status: response.status, body: await response.json() };
  };
  const tell = (event: Record<string, unknown>) =>
    send(JSON.stringify({ api_version: "1.0", event }));
  return { send, tell, logs, saved, services };
}

Deno.test("saves what RevenueCat says now", async () => {
  const { tell, saved, logs } = setUp();
  const answer = await tell({ type: "RENEWAL", app_user_id: ann, price: 5 });
  assertEquals(answer, { status: 200, body: {} });
  assertEquals(saved, { [ann]: readCustomer(customer()) });
  assertEquals(logs, []);
});

Deno.test("refuses a bad signature before anything else", async () => {
  const { send, saved } = setUp({
    lookUp: () => Promise.reject(new Error("Must not be called")),
  });
  const body = JSON.stringify({ event: { type: "RENEWAL", app_user_id: ann } });
  for (const signature of ["", await sign(body, now, "guess")]) {
    assertEquals(await send(body, signature), {
      status: 401,
      body: { error: "bad_signature" },
    });
  }
  assertEquals(saved, {});
});

Deno.test("looks up everyone in a transfer, each once", async () => {
  const { tell, saved } = setUp();
  await tell({
    type: "TRANSFER",
    transferred_from: [ann, "$RCAnonymousID:1"],
    transferred_to: [ben, ann],
  });
  assertEquals(Object.keys(saved).sort(), [ann, ben]);
});

Deno.test("finds the user among the aliases", async () => {
  const { tell, saved } = setUp();
  await tell({
    type: "INITIAL_PURCHASE",
    app_user_id: "$RCAnonymousID:1",
    original_app_user_id: "$RCAnonymousID:1",
    aliases: ["$RCAnonymousID:1", ben],
  });
  assertEquals(Object.keys(saved), [ben]);
});

Deno.test("accepts events without a user of ours, and the test event", async () => {
  const { tell, saved } = setUp();
  for (
    const event of [
      { type: "INITIAL_PURCHASE", app_user_id: "$RCAnonymousID:1" },
      { type: "SOMETHING_NEW", aliases: null },
      { type: "TEST", app_user_id: ann },
    ]
  ) {
    assertEquals((await tell(event)).status, 200);
  }
  assertEquals(saved, {});
});

Deno.test("asks for a retry if RevenueCat or the database fails", async () => {
  const lookUp = () => Promise.reject(new LookupFailed(503));
  // Shaped like the errors of the database client.
  const save = () => Promise.reject({ code: "57014", message: ann });
  for (
    const [changes, log] of [
      [{ lookUp }, "Not saved: Error 503"],
      [{ save }, "Not saved: error 57014"],
    ] as const
  ) {
    const { tell, logs } = setUp(changes);
    const { status } = await tell({ type: "RENEWAL", app_user_id: ann });
    assertEquals(status, 500);
    assertEquals(logs, [log]);
  }
});

Deno.test("one user that fails does not stop the others", async () => {
  const { tell, saved } = setUp({
    lookUp: (id) =>
      id === ann
        ? Promise.reject(new LookupFailed(500))
        : Promise.resolve(readCustomer(customer())),
  });
  const { status } = await tell({
    type: "TRANSFER",
    transferred_to: [ann, ben],
  });
  assertEquals(status, 500);
  assertEquals(Object.keys(saved), [ben]);
});

Deno.test("refuses everything until the secrets are set", async () => {
  for (const missing of ["signingSecret", "lookUp"] as const) {
    const { tell, saved } = setUp({ [missing]: null });
    const { status } = await tell({ type: "RENEWAL", app_user_id: ann });
    assertEquals(status, 503);
    assertEquals(saved, {});
  }
});

Deno.test("refuses other methods and forms", async () => {
  const { send, services } = setUp();
  const get = await handle(new Request("http://localhost/"), services);
  assertEquals(get.status, 405);
  await get.body?.cancel();
  for (const body of ["", "{", "[]", '{"event":{}}']) {
    assertEquals((await send(body)).status, 400);
  }
});

Deno.test("stops reading a body that is too large", async () => {
  let chunks = 0;
  const endless = new ReadableStream<Uint8Array>({
    pull: (controller) => {
      chunks++;
      controller.enqueue(new Uint8Array(64 * 1024));
    },
  });
  const response = await handle(
    new Request("http://localhost/", { method: "POST", body: endless }),
    setUp().services,
  );
  assertEquals(response.status, 413);
  await response.body?.cancel();
  assert(chunks < 10);
});
