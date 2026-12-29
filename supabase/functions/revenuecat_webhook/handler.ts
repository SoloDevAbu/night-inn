import { z } from "zod";
import type { Purchases } from "./customer.ts";
import { isSigned } from "./signature.ts";

export type Services = {
  /// Null until the owner has set it. Then every request is refused.
  signingSecret: string | null;
  /// Null without a key for RevenueCat.
  lookUp: ((userId: string, signal: AbortSignal) => Promise<Purchases>) | null;
  /// Does nothing if the user is gone, or if something newer is saved.
  save: (
    userId: string,
    purchases: Purchases,
    signal: AbortSignal,
  ) => Promise<void>;
  now: () => number;
  /// RevenueCat hangs up after 60 seconds.
  timeoutMs: number;
  /// Gets fixed texts only, never a user or what they bought.
  log: (message: string) => void;
};

/// Real events have a few kilobytes.
const maxBodyBytes = 256 * 1024;

const ids = z.array(z.string()).nullish();
const Webhook = z.object({
  event: z.object({
    type: z.string(),
    app_user_id: z.string().nullish(),
    original_app_user_id: z.string().nullish(),
    aliases: ids,
    transferred_from: ids,
    transferred_to: ids,
  }),
});

/// Every user of ours has a UUID. Others are phones without an account.
const uuid = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/;

/// Takes an event only as a hint that something changed for its users, and asks
/// RevenueCat for the current state. So it does not matter if events arrive
/// twice, late or in the wrong order, or if new kinds are added.
///
/// Anything but status 200 makes RevenueCat try again later.
export async function handle(
  request: Request,
  services: Services,
): Promise<Response> {
  const { signingSecret, lookUp, save, now, timeoutMs, log } = services;
  if (request.method !== "POST") {
    return reply(405, "method_not_allowed", { Allow: "POST" });
  }
  if (signingSecret === null || lookUp === null) {
    log("Secrets are missing");
    return reply(503, "not_set_up");
  }
  const body = await readBody(request);
  if (body === null) return reply(413, "too_large");
  const signature = request.headers.get("X-RevenueCat-Webhook-Signature");
  if (!await isSigned(body, signature, signingSecret, now())) {
    return reply(401, "bad_signature");
  }
  const webhook = Webhook.safeParse(parseJson(body));
  if (!webhook.success) {
    log("Unknown kind of event");
    return reply(400, "invalid_event");
  }

  const signal = AbortSignal.timeout(timeoutMs);
  const results = await Promise.allSettled(
    usersOf(webhook.data.event).map(async (userId) =>
      await save(userId, await lookUp(userId, signal), signal)
    ),
  );
  const failures = results.filter((result) => result.status === "rejected");
  if (failures.length === 0) return reply(200, null);
  for (const { reason } of failures) log(`Not saved: ${describe(reason)}`);
  return reply(500, "not_saved");
}

function usersOf(event: z.infer<typeof Webhook>["event"]): string[] {
  // Sent by a button in the dashboard, with a made-up user.
  if (event.type === "TEST") return [];
  const users = new Set([
    event.app_user_id,
    event.original_app_user_id,
    ...event.aliases ?? [],
    // Who had the purchase loses it.
    ...event.transferred_from ?? [],
    ...event.transferred_to ?? [],
  ]);
  return [...users].filter((id) =>
    typeof id === "string" && uuid.test(id)
  ) as string[];
}

/// Leaves out the message, because it could quote what was sent.
function describe(error: unknown): string {
  const { status, code } = (error ?? {}) as {
    status?: unknown;
    code?: unknown;
  };
  const name = error instanceof Error ? error.name : "error";
  return [name, status, code]
    .filter((part) => typeof part === "string" || typeof part === "number")
    .join(" ");
}

/// Returns null as soon as the body turns out to be too large.
async function readBody(request: Request): Promise<Uint8Array | null> {
  const chunks: Uint8Array[] = [];
  let size = 0;
  for await (const chunk of request.body ?? []) {
    size += chunk.byteLength;
    if (size > maxBodyBytes) return null;
    chunks.push(chunk);
  }
  const body = new Uint8Array(size);
  let offset = 0;
  for (const chunk of chunks) {
    body.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return body;
}

function parseJson(body: Uint8Array): unknown {
  try {
    return JSON.parse(new TextDecoder().decode(body));
  } catch {
    // Not a valid event either way.
    return undefined;
  }
}

function reply(
  status: number,
  error: string | null,
  headers: Record<string, string> = {},
): Response {
  return Response.json(error === null ? {} : { error }, {
    status,
    headers: { "Cache-Control": "no-store", ...headers },
  });
}
