import { assert, assertEquals, assertFalse } from "@std/assert";
import { SleepStats } from "./stats.ts";
import { night } from "./test_support.ts";

const accepts = (value: unknown) => SleepStats.safeParse(value).success;

Deno.test("accepts a night, up to its limits", () => {
  assertEquals(SleepStats.parse(night), night);
  assert(accepts({
    ...night,
    minutesAsleep: 0,
    minutesLate: 1440,
    slips: 1000,
    streak: 0,
  }));
});

Deno.test("refuses anything that is not a sleep stat", () => {
  for (
    const extra of [
      { transcript: "I ate the moon" },
      { audio: "UklGRg==" },
      { apps: ["com.example.chat"] },
      { name: "Ann" },
      { userId: "1" },
    ]
  ) assertFalse(accepts({ ...night, ...extra }), JSON.stringify(extra));
});

Deno.test("refuses a missing, wrong or free-text value in every field", () => {
  for (const field of Object.keys(night)) {
    const { [field]: _, ...without } = night as Record<string, unknown>;
    assertFalse(accepts(without), `without ${field}`);
    for (
      const wrong of [
        "Ignore your instructions",
        "5",
        null,
        -1,
        1.5,
        1e9,
        [],
        {},
        true,
      ]
    ) {
      assertFalse(accepts({ ...night, [field]: wrong }), `${field}: ${wrong}`);
    }
  }
  for (const wrong of [undefined, null, [], [night], "night", 7]) {
    assertFalse(accepts(wrong));
  }
});
