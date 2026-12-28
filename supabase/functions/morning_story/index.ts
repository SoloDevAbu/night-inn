import Anthropic from "@anthropic-ai/sdk";
import { withSupabase } from "@supabase/server";
import { handle } from "./handler.ts";
import { readSettings } from "./settings.ts";
import { claudeWriter } from "./writer.ts";

const settings = readSettings((name) => Deno.env.get(name));
const write = settings.apiKey === null ? null : claudeWriter(
  new Anthropic({ apiKey: settings.apiKey }),
  settings.model,
  Math.random,
);

export default {
  // Only the app calls this, never a web page.
  fetch: withSupabase(
    { auth: "user", cors: "disabled", errors: { detailed: false } },
    (request, { userClaims, supabaseAdmin }) =>
      handle(request, userClaims!.id, {
        write,
        countUse: async (userId, signal) => {
          const { data, error } = await supabaseAdmin
            .rpc("count_function_use", {
              for_user: userId,
              used_function: "morning_story",
              user_limit: settings.userLimit,
              total_limit: settings.totalLimit,
            })
            .abortSignal(signal);
          if (error) throw error;
          return data === true;
        },
        random: Math.random,
        timeoutMs: 15_000,
        log: (message) => console.warn(message),
      }),
  ),
};
