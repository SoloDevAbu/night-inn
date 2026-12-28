import { assert, assertEquals, assertFalse } from "@std/assert";
import { pick, prewrittenStories } from "./stories.ts";
import { checkStory } from "./writer.ts";

Deno.test("prewritten stories follow the same rules as the AI's", () => {
  const all = Object.values(prewrittenStories).flat();
  assertEquals(new Set(all).size, all.length);
  for (const stories of Object.values(prewrittenStories)) {
    assert(stories.length >= 4);
  }
  for (const story of all) {
    assertEquals(checkStory(story), story);
    assertFalse(/\b(die[sd]?|dead|death|kill\w*|hurt)\b/i.test(story), story);
  }
});

Deno.test("pick reaches the first and the last item", () => {
  assertEquals(pick(["a", "b", "c"], () => 0), "a");
  assertEquals(pick(["a", "b", "c"], () => 0.999999), "c");
});
