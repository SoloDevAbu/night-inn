// Tests the function as it is deployed: in Supabase's runtime, with real
// sign-in and the real counter. Only the AI is replaced, by a server in here.
// supabase/README.md says how to run it.
import { assert, assertEquals } from "@std/assert";
import { night } from "./test_support.ts";

const api = Deno.env.get("API_URL")!;
const apikey = Deno.env.get("PUBLISHABLE_KEY")!;

async function call(token: string | null, body: unknown = night) {
  const response = await fetch(`${api}/functions/v1/morning_story`, {
    method: "POST",
    headers: {
      apikey,
      "Content-Type": "application/json",
      ...(token === null ? {} : { Authorization: `Bearer ${token}` }),
    },
    body: JSON.stringify(body),
  });
  return { status: response.status, body: await response.json() };
}

async function signIn(): Promise<{ token: string; id: string }> {
  const response = await fetch(`${api}/auth/v1/signup`, {
    method: "POST",
    headers: { apikey, "Content-Type": "application/json" },
    body: "{}",
  });
  const { access_token, user } = await response.json();
  return { token: access_token, id: user.id };
}

Deno.test("morning story on the local stack", async () => {
  const requests: string[] = [];
  const ai = Deno.serve(
    { hostname: "0.0.0.0", port: 8787, onListen: () => {} },
    async (request) => {
      requests.push(
        JSON.stringify([...request.headers]) + await request.text(),
      );
      return Response.json({
        id: "msg_1",
        type: "message",
        role: "assistant",
        model: "fake",
        content: [{ type: "text", text: "The kettle says hello." }],
        stop_reason: "end_turn",
        stop_sequence: null,
        usage: { input_tokens: 1, output_tokens: 1 },
      });
    },
  );
  try {
    const { token, id } = await signIn();

    // Without a signed-in user nothing happens.
    assertEquals((await call(null)).status, 401);
    assertEquals((await call(apikey)).status, 401);
    assertEquals((await call(`${token.slice(0, -8)}AAAAAAAA`)).status, 401);
    assertEquals(
      (await call(token, { ...night, transcript: "x" })).status,
      400,
    );
    assertEquals(requests.length, 0);

    for (let i = 0; i < 3; i++) {
      assertEquals(await call(token), {
        status: 200,
        body: { story: "The kettle says hello.", source: "ai" },
      });
    }
    // The fourth is over the user's limit.
    const last = await call(token);
    assertEquals(last.status, 200);
    assertEquals(last.body.source, "prewritten");
    assertEquals(requests.length, 3);

    // Neither the user nor their sign-in reaches the AI.
    for (const request of requests) {
      assert(!request.includes(id));
      assert(!request.includes(token));
    }

    // Everyone has their own limit.
    assertEquals((await call((await signIn()).token)).body.source, "ai");
  } finally {
    await ai.shutdown();
  }
});
