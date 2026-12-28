import { z } from "zod";

/// The whole request. Only numbers and a fixed grade fit in it, so no name, app,
/// recording or transcript can reach the AI, whatever the app sends.
export const SleepStats = z.strictObject({
  /// `NightGrade` in the app.
  grade: z.enum(["haunted", "rough", "good", "wonderful"]),
  minutesAsleep: z.int().min(0).max(24 * 60),
  minutesPlanned: z.int().min(1).max(24 * 60),
  /// How long after bedtime the user settled down.
  minutesLate: z.int().min(0).max(24 * 60),
  /// How often a blocked app was opened.
  slips: z.int().min(0).max(1000),
  /// Good nights in a row, after this one.
  streak: z.int().min(0).max(100_000),
});

export type SleepStats = z.infer<typeof SleepStats>;
