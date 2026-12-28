export type Settings = {
  apiKey: string | null;
  model: string;
  /// Stories by the AI per day (UTC). Null if the setting is not a whole
  /// number, which `count_function_use` treats as none at all.
  userLimit: number | null;
  totalLimit: number | null;
};

export function readSettings(
  get: (name: string) => string | undefined,
): Settings {
  return {
    apiKey: get("ANTHROPIC_API_KEY")?.trim() || null,
    model: get("MORNING_STORY_MODEL")?.trim() || "claude-opus-5-6",
    // One for the night, and two for a lost connection or a second sleep.
    userLimit: 3,
    totalLimit: wholeNumber(get("MORNING_STORY_DAILY_LIMIT")?.trim() || "200"),
  };
}

function wholeNumber(text: string): number | null {
  return /^\d{1,9}$/.test(text) ? Number(text) : null;
}
