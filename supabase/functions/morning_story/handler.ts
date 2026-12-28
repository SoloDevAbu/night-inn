import { SleepStats } from "./stats.ts";
import { pick, prewrittenStories } from "./stories.ts";
import { type StoryWriter, UnusableStory } from "./writer.ts";

export type Services = {
  /// Null without an AI key.
  write: StoryWriter | null;
  /// Counts one use. False once a limit is reached.
  countUse: (userId: string, signal: AbortSignal) => Promise<boolean>;
  /// Like `Math.random`.
  random: () => number;
  /// For counting and writing together. The user is waiting for their morning.
  timeoutMs: number;
  /// Gets fixed texts only, never stats or a user.
  log: (message: string) => void;
};

export type MorningStory = { story: string; source: "ai" | "prewritten" };

/// The largest valid request is about 130 bytes.
const maxBodyBytes = 1024;

export async function handle(
  request: Request,
  userId: string,
  services: Services,
): Promise<Response> {
  if (request.method !== "POST") {
    return reply(405, { error: "method_not_allowed" }, { Allow: "POST" });
  }
  const body = await readBody(request);
  if (body === null) return reply(413, { error: "too_large" });
  const stats = SleepStats.safeParse(parseJson(body));
  // Does not say what was wrong, because that could repeat what was sent.
  if (!stats.success) return reply(400, { error: "invalid_stats" });
  return reply(200, await tell(stats.data, userId, services));
}

async function tell(
  stats: SleepStats,
  userId: string,
  services: Services,
): Promise<MorningStory> {
  const { write, countUse, random, timeoutMs, log } = services;
  if (write !== null) {
    const signal = AbortSignal.timeout(timeoutMs);
    try {
      if (await orAbort(countUse(userId, signal), signal)) {
        return {
          story: await orAbort(write(stats, signal), signal),
          source: "ai",
        };
      }
      log("Limit reached");
    } catch (error) {
      log(`No AI story: ${describe(error, signal)}`);
    }
  }
  return {
    story: pick(prewrittenStories[stats.grade], random),
    source: "prewritten",
  };
}

/// Stops waiting when [signal] fires, even if [work] ignores it.
function orAbort<T>(work: Promise<T>, signal: AbortSignal): Promise<T> {
  return new Promise((resolve, reject) => {
    const abort = () => reject(signal.reason);
    if (signal.aborted) abort();
    signal.addEventListener("abort", abort, { once: true });
    work.then(resolve, reject).finally(() =>
      signal.removeEventListener("abort", abort)
    );
  });
}

/// Leaves out the messages of other errors, because they could hold anything.
function describe(error: unknown, signal: AbortSignal): string {
  if (signal.aborted) return "timeout";
  if (error instanceof UnusableStory) return error.message;
  const { status, code } = (error ?? {}) as {
    status?: unknown;
    code?: unknown;
  };
  const name = error instanceof Error ? error.constructor.name : "error";
  return [name, status, code]
    .filter((part) => typeof part === "string" || typeof part === "number")
    .join(" ");
}

/// Returns null as soon as the body turns out to be too large.
async function readBody(request: Request): Promise<string | null> {
  const decoder = new TextDecoder();
  let size = 0;
  let text = "";
  for await (const chunk of request.body ?? []) {
    size += chunk.byteLength;
    if (size > maxBodyBytes) return null;
    text += decoder.decode(chunk, { stream: true });
  }
  return text + decoder.decode();
}

function parseJson(text: string): unknown {
  try {
    return JSON.parse(text);
  } catch {
    // Not a valid request either way.
    return undefined;
  }
}

function reply(
  status: number,
  body: MorningStory | { error: string },
  headers: Record<string, string> = {},
): Response {
  return Response.json(body, {
    status,
    headers: { "Cache-Control": "no-store", ...headers },
  });
}
