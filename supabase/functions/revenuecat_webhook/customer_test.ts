import { assertEquals, assertThrows } from "@std/assert";
import { readCustomer } from "./customer.ts";
import { customer } from "./test_support.ts";

Deno.test("reads a yearly plan and packs", () => {
  assertEquals(readCustomer(customer()), {
    plan: "yearly",
    expiresAt: "2028-01-01T00:00:00.000Z",
    packIds: ["spooky"],
    checkedAt: "2027-01-10T00:00:00.000Z",
  });
});

Deno.test("reads a monthly plan and a trial", () => {
  const data = customer();
  data.subscriber.entitlements.plus.product_identifier = "plus_monthly";
  data.subscriber.subscriptions = {
    plus_yearly: { period_type: "trial", store: "play_store" },
    plus_monthly: { period_type: "normal", store: "play_store" },
  };
  assertEquals(readCustomer(data).plan, "monthly");
  data.subscriber.subscriptions.plus_monthly.period_type = "trial";
  assertEquals(readCustomer(data).plan, "trial");
});

Deno.test("a plan that is over or was refunded is no plan", () => {
  const data = customer();
  data.subscriber.entitlements.plus.expires_date = "2027-01-10T00:00:00Z";
  const { plan, expiresAt, packIds } = readCustomer(data);
  assertEquals([plan, expiresAt, packIds], [null, null, ["spooky"]]);
});

Deno.test("a plan goes on while Google waits for a payment", () => {
  const data = customer();
  data.subscriber.entitlements.plus.expires_date = "2027-01-09T00:00:00Z";
  data.subscriber.entitlements.plus.grace_period_expires_date =
    "2027-01-12T00:00:00Z";
  assertEquals(readCustomer(data).expiresAt, "2027-01-12T00:00:00.000Z");
  data.subscriber.subscriptions.plus_yearly.refunded_at =
    "2027-01-09T00:00:00Z";
  assertEquals(readCustomer(data).plan, null);
});

Deno.test("a gift without an end gets one that moves on", () => {
  const data = customer();
  data.subscriber.entitlements.plus.expires_date = null;
  assertEquals(readCustomer(data).expiresAt, "2028-01-10T00:00:00.000Z");
});

Deno.test("ignores other entitlements and products", () => {
  const data = customer();
  data.subscriber.entitlements = { other: data.subscriber.entitlements.plus };
  data.subscriber.non_subscriptions = {
    pack_moon: [],
    "pack_No Good": [{}],
    tip: [{}],
  };
  const { plan, packIds } = readCustomer(data);
  assertEquals([plan, packIds], [null, []]);
});

Deno.test("refuses an answer in another form", () => {
  assertThrows(() => readCustomer({}));
  assertThrows(() => readCustomer({ ...customer(), request_date_ms: "now" }));
});
