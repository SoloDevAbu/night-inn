import { assertEquals } from "@std/assert";
import { readSettings } from "./settings.ts";

const read = (values: Record<string, string>) =>
  readSettings((name) => values[name]);

Deno.test("has a limit for everyone together even if nothing is set", () => {
  assertEquals(read({}), {
    apiKey: null,
    model: "claude-opus-5-6",
    userLimit: 3,
    totalLimit: 200,
  });
});

Deno.test("reads the settings", () => {
  const settings = read({
    ANTHROPIC_API_KEY: " key\n",
    MORNING_STORY_MODEL: "claude-haiku-5-5",
    MORNING_STORY_DAILY_LIMIT: "5000",
  });
  assertEquals(settings.apiKey, "key");
  assertEquals(settings.model, "claude-haiku-5-5");
  assertEquals(settings.totalLimit, 5000);
});

Deno.test("an empty key is no key", () => {
  assertEquals(read({ ANTHROPIC_API_KEY: " " }).apiKey, null);
});

Deno.test("a limit that makes no sense never means unlimited", () => {
  for (const limit of ["unlimited", "-1", "1e9", "2.5", "99999999999"]) {
    assertEquals(read({ MORNING_STORY_DAILY_LIMIT: limit }).totalLimit, null);
  }
  assertEquals(read({ MORNING_STORY_DAILY_LIMIT: "0" }).totalLimit, 0);
});
