import { assertEquals } from "@std/assert";
import { isSigned, toleranceMs } from "./signature.ts";
import { secret, sign } from "./test_support.ts";

const now = 1_800_000_000_000;
const bytes = (text: string) => new TextEncoder().encode(text);

Deno.test("accepts what RevenueCat signed", async () => {
  assertEquals(
    await isSigned(bytes("{}"), await sign("{}", now), secret, now),
    true,
  );
});

Deno.test("matches a signature made by another tool", async () => {
  // printf '1800000000.{}' | openssl dgst -sha256 -hmac whsec_test
  const header =
    "t=1800000000,v1=482e6337ac5272392d375c6fdc4d52a7e615dc2facedab0ffe155ddfd6a56e66";
  assertEquals(await isSigned(bytes("{}"), header, secret, now), true);
});

Deno.test("refuses another body, key or time", async () => {
  const header = await sign("{}", now);
  assertEquals(await isSigned(bytes("{ }"), header, secret, now), false);
  assertEquals(await isSigned(bytes("{}"), header, "other", now), false);
  const later = header.replace("t=1800000000", "t=1800000001");
  assertEquals(await isSigned(bytes("{}"), later, secret, now), false);
});

Deno.test("refuses a request that is too old or from the future", async () => {
  const header = await sign("{}", now);
  for (const sign of [1, -1]) {
    const edge = now + sign * toleranceMs;
    assertEquals(await isSigned(bytes("{}"), header, secret, edge), true);
    assertEquals(
      await isSigned(bytes("{}"), header, secret, edge + sign),
      false,
    );
  }
});

Deno.test("refuses a missing or strange header", async () => {
  const good = await sign("{}", now);
  for (
    const header of [null, "", "t=,v1=", good.slice(0, -1), `${good},v1=00`]
  ) {
    assertEquals(await isSigned(bytes("{}"), header, secret, now), false);
  }
});
