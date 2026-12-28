import type Anthropic from "@anthropic-ai/sdk";
import type { SleepStats } from "./stats.ts";
import { pick } from "./stories.ts";

/// Returns a story, or throws. Must stop when [signal] fires.
export type StoryWriter = (
  stats: SleepStats,
  signal: AbortSignal,
) => Promise<string>;

/// The AI answered with something that must not be shown. [message] is a fixed
/// text, so it can be logged.
export class UnusableStory extends Error {
  override name = "UnusableStory";
}

const longestStory = 600;

/// Thinking counts towards this too. It caps what one story can cost.
const maxTokens = 2000;

const instructions =
  `You are the innkeeper of a cozy, slightly haunted inn in a sleep game. Its owner, the player, has just woken up. When they sleep on time the inn is peaceful. When they open distracting apps at night, monsters make a mess. Tell them about last night.

Write 2 to 4 short sentences, at most 60 words, in plain English, as the innkeeper speaking to the owner. Be warm, dry and funny. Mention one odd little thing that happened at the inn, using the given detail.

What the numbers mean:
- grade: how the night went, from haunted (worst) through rough and good to wonderful.
- slips: how often a distracting app was opened. If it is 0, no monster caused any trouble.
- minutesLate: how long after bedtime they settled down.
- streak: good nights in a row.

Rules:
- Match the grade. After a bad night be kind and hopeful. Never scold or shame.
- Use at most one number from the data, in everyday words, and only if it helps the joke.
- Nobody dies or is hurt, and nothing is lost for good.
- Do not say which guests arrived, how many coins were earned or what was damaged. The game shows that.
- No health or medical advice, and no claims about their health.
- Reply with the story only: no title, greeting line, quotation marks around it, lists, markdown or emoji.`;

/// Keeps stories different when two nights look the same. Chosen here, so it
/// says nothing about the user.
export const details = [
  "a kettle with opinions",
  "a lost umbrella",
  "the grandfather clock",
  "a draft that knows everyone's name",
  "a very small ghost",
  "the squeaky third stair",
  "a jar of pickled moonlight",
  "the cellar door",
  "a portrait that blinks",
  "a missing slipper",
  "the soup of the day",
  "a moth in a waistcoat",
];

export function claudeWriter(
  client: Pick<Anthropic, "messages">,
  model: string,
  random: () => number,
): StoryWriter {
  return async (stats, signal) => {
    // Named one by one, so that a new field is never sent by accident.
    const { grade, minutesAsleep, minutesPlanned, minutesLate, slips, streak } =
      stats;
    const night = {
      grade,
      minutesAsleep,
      minutesPlanned,
      minutesLate,
      slips,
      streak,
      detail: pick(details, random),
    };
    const reply = await client.messages.create({
      model,
      max_tokens: maxTokens,
      output_config: { effort: "low" },
      system: instructions,
      messages: [{ role: "user", content: JSON.stringify(night) }],
      // A retry would not fit in the time limit, and costs money again.
    }, { signal, maxRetries: 0 });
    if (reply.stop_reason !== "end_turn") {
      throw new UnusableStory("the AI did not finish");
    }
    return checkStory(
      reply.content.map((block) => block.type === "text" ? block.text : "")
        .join(""),
    );
  };
}

/// Returns [text] on one line, or throws if the app could not show it.
export function checkStory(text: string): string {
  const story = text.replace(/\s+/g, " ").trim();
  if (story === "") throw new UnusableStory("the story is empty");
  if (story.length > longestStory) {
    throw new UnusableStory("the story is too long");
  }
  // What the pixel fonts can draw. Leaves out markdown, tags and emoji.
  if (!/^[A-Za-z0-9À-ÖØ-öø-ÿ .,;:!?'"()&%‘’“”–—…-]+$/.test(story)) {
    throw new UnusableStory("the story has characters that cannot be shown");
  }
  return story;
}
