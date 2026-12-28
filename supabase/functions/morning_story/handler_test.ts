import {
  assert,
  assertEquals,
  assertFalse,
  assertStringIncludes,
} from "@std/assert";
import { handle, type Services } from "./handler.ts";
import { prewrittenStories } from "./stories.ts";
import { night } from "./test_support.ts";
import { UnusableStory } from "./writer.ts";

function setUp(changes: Partial<Services> = {}) {
  const logs: string[] = [];
  const counted: string[] = [];
  let written = 0;
  const services: Services = {
    write: () => {
      written++;
      return Promise.resolve("From the AI.");
    },
    countUse: (userId) => {
      counted.push(userId);
      return Promise.resolve(true);
    },
    random: () => 0,
    timeoutMs: 1000,
    log: (message) => logs.push(message),
    ...changes,
  };
  const send = async (body: BodyInit | null, method = "POST") => {
    const response = await handle(
      new Request("http://localhost/morning_story", { method, body }),
      "ann",
      services,
    );
    return { status: response.status, body: await response.json(), response };
  };
  return {
    send,
    tell: () => send(JSON.stringify(night)),
    logs,
    counted,
    written: () => written,
  };
}

const prewritten = { story: prewrittenStories.good[0], source: "prewritten" };

Deno.test("tells the AI's story and counts it for this user", async () => {
  const { tell, counted, logs } = setUp();
  const { status, body, response } = await tell();
  assertEquals(status, 200);
  assertEquals(body, { story: "From the AI.", source: "ai" });
  assertEquals(response.headers.get("Cache-Control"), "no-store");
  assertEquals(counted, ["ann"]);
  assertEquals(logs, []);
});

Deno.test("refuses a bad request before it costs anything", async () => {
  const { send, counted, written } = setUp();
  const secret = JSON.stringify({ ...night, transcript: "I ate the moon" });
  for (const body of [null, "", "{", "[]", secret, new Uint8Array([255])]) {
    const answer = await send(body);
    assertEquals(answer.status, 400);
    assertEquals(answer.body, { error: "invalid_stats" });
  }
  assertEquals((await send(null, "GET")).status, 405);
  assertEquals(counted, []);
  assertEquals(written(), 0);
});

Deno.test("stops reading a body that is too large", async () => {
  let chunks = 0;
  const endless = new ReadableStream<Uint8Array>({
    pull: (controller) => {
      chunks++;
      controller.enqueue(new Uint8Array(500));
    },
  });
  assertEquals((await setUp().send(endless)).status, 413);
  assert(chunks < 10);
});

Deno.test("without an AI key it tells a prewritten story and counts nothing", async () => {
  const { tell, counted } = setUp({ write: null });
  const { status, body } = await tell();
  assertEquals(status, 200);
  assertEquals(body, prewritten);
  assertEquals(counted, []);
});

Deno.test("over the limit it does not call the AI", async () => {
  const { tell, written, logs } = setUp({
    countUse: () => Promise.resolve(false),
  });
  assertEquals((await tell()).body, prewritten);
  assertEquals(written(), 0);
  assertEquals(logs, ["Limit reached"]);
});

Deno.test("if counting fails it does not call the AI", async () => {
  const { tell, written, logs } = setUp({
    // Shaped like the errors of the database client.
    countUse: () => Promise.reject({ code: "23503", message: "ann" }),
  });
  assertEquals((await tell()).body, prewritten);
  assertEquals(written(), 0);
  assertEquals(logs, ["No AI story: error 23503"]);
});

Deno.test("if the AI fails it tells a prewritten story and logs no details", async () => {
  class RateLimitError extends Error {
    status = 429;
  }
  const { tell, logs } = setUp({
    write: () => Promise.reject(new RateLimitError("slept 431 minutes")),
  });
  assertEquals((await tell()).body, prewritten);
  assertEquals(logs, ["No AI story: RateLimitError 429"]);
});

Deno.test("logs why a story could not be used", async () => {
  const { tell, logs } = setUp({
    write: () => Promise.reject(new UnusableStory("the story is empty")),
  });
  assertEquals((await tell()).body, prewritten);
  assertEquals(logs, ["No AI story: the story is empty"]);
});

Deno.test("does not wait longer than the time limit", async () => {
  const stuck = () => new Promise<never>(() => {});
  for (const changes of [{ write: stuck }, { countUse: stuck }]) {
    let signal: AbortSignal | undefined;
    const { tell, logs } = setUp({
      write: (_, given) => {
        signal = given;
        return stuck();
      },
      ...changes,
      timeoutMs: 20,
    });
    // Keeps Deno running: the timer behind AbortSignal.timeout does not.
    const alive = setTimeout(() => {}, 5000);
    const { body } = await tell();
    clearTimeout(alive);
    assertEquals(body, prewritten);
    assertEquals(logs, ["No AI story: timeout"]);
    assertFalse(signal?.aborted === false);
  }
});

Deno.test("every grade gets its own stories", async () => {
  for (const [grade, stories] of Object.entries(prewrittenStories)) {
    const { send } = setUp({ write: null, random: () => 0.99 });
    const { body } = await send(JSON.stringify({ ...night, grade }));
    assertStringIncludes(body.story, stories.at(-1)!);
  }
});
