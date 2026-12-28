import Anthropic from "@anthropic-ai/sdk";
import { assertEquals, assertRejects, assertThrows } from "@std/assert";
import type { SleepStats } from "./stats.ts";
import { night } from "./test_support.ts";
import { checkStory, claudeWriter, details, UnusableStory } from "./writer.ts";

/// The real client, with the network replaced.
function writerWith(
  answer: (body: unknown, init: RequestInit) => Response | Promise<Response>,
) {
  let calls = 0;
  const client = new Anthropic({
    apiKey: "test",
    fetch: async (_url, init) => {
      calls++;
      return await answer(JSON.parse(init!.body as string), init!);
    },
  });
  return {
    write: claudeWriter(client, "some-model", () => 0),
    calls: () => calls,
  };
}

const message = (text: string, stop_reason = "end_turn") =>
  Response.json({
    id: "msg_1",
    type: "message",
    role: "assistant",
    model: "some-model",
    content: [
      { type: "thinking", thinking: "", signature: "x" },
      { type: "text", text },
    ],
    stop_reason,
    stop_sequence: null,
    usage: { input_tokens: 1, output_tokens: 1 },
  });

const never = new AbortController().signal;

Deno.test("sends the stats, a detail and nothing else about the user", async () => {
  // deno-lint-ignore no-explicit-any
  let sent: any;
  const { write } = writerWith((body) => {
    sent = body;
    return message(" The kettle\nsays hello. ");
  });
  // Cannot get past the schema, but must not be sent even if it did.
  const leaky = { ...night, transcript: "secret" } as SleepStats;
  assertEquals(await write(leaky, never), "The kettle says hello.");

  assertEquals(Object.keys(sent).sort(), [
    "max_tokens",
    "messages",
    "model",
    "output_config",
    "system",
  ]);
  assertEquals(sent.model, "some-model");
  assertEquals(sent.messages.length, 1);
  assertEquals(JSON.parse(sent.messages[0].content), {
    ...night,
    detail: details[0],
  });
});

Deno.test("refuses an answer that was cut off or declined", async () => {
  for (const reason of ["max_tokens", "refusal"]) {
    const { write } = writerWith(() => message("Half a st", reason));
    await assertRejects(() => write(night, never), UnusableStory);
  }
});

Deno.test("does not pay for a second try", async () => {
  const { write, calls } = writerWith(() =>
    Response.json({ type: "error" }, { status: 529 })
  );
  await assertRejects(() => write(night, never), Anthropic.APIError);
  assertEquals(calls(), 1);
});

Deno.test("cancels the request when the time is up", async () => {
  const time = new AbortController();
  let cancelled = false;
  const { write, calls } = writerWith((_, { signal }) =>
    new Promise((resolve, reject) => {
      const late = setTimeout(() => resolve(message("Too late.")), 1000);
      signal!.addEventListener("abort", () => {
        clearTimeout(late);
        cancelled = true;
        reject(signal!.reason);
      });
      time.abort();
    })
  );
  await assertRejects(
    () => write(night, time.signal),
    Anthropic.APIUserAbortError,
  );
  assertEquals(cancelled, true);
  assertEquals(calls(), 1);
});

Deno.test("refuses stories that the app cannot show", () => {
  for (
    const text of [
      "",
      " \n ",
      "a".repeat(601),
      "**Bold** night",
      "# Morning",
      "<b>Hi</b>",
      "Good morning 👻",
      "おはよう",
      "a\u202Eb",
      "a\u0000b",
    ]
  ) assertThrows(() => checkStory(text), UnusableStory);
  const fine = "“Café’s open” – said the ghost… (twice), at 7:30!";
  assertEquals(checkStory(fine), fine);
});
