import type { SleepStats } from "./stats.ts";

/// Told when the AI cannot be used. They only know the grade, so they must not
/// claim anything else, such as how long the user slept or that an app was
/// opened: a short, late night is haunted too.
export const prewrittenStories: Record<SleepStats["grade"], string[]> = {
  wonderful: [
    "Not a creak all night. I checked the stairs twice, out of loneliness. The ghost in the attic says it was the best rest she has had since 1804, and she would like the same again tonight.",
    "I found the monsters asleep in a heap by the cellar door, snoring like kettles. You bored them completely. I have never been so proud of anyone.",
    "The candles burned straight, the floorboards kept quiet, and the porridge did not talk back. In forty years of innkeeping I have seen perhaps nine nights like it. I wrote this one in the good book.",
    "This morning the front door opened by itself, looked outside, and closed again, satisfied. The inn is in a wonderful mood. Whatever you did, it was mostly lying down, and it worked.",
  ],
  good: [
    "A fine, quiet night. Something scratched at the shutters around three, read the sign that says we are sleeping, and apologized. Manners are coming back.",
    "The inn slept well. I only had to shush the grandfather clock once, and he took it better than usual. There is warm bread, and most of it is still where I left it.",
    "Good morning. The hallway portrait has stopped frowning, which she only does for a decent night's rest. She will not say thank you, so I am saying it for her.",
    "All calm on the upper floors. A small ghost got lost looking for the kitchen, found it, and has been humming ever since. Nights like this keep the roof on.",
  ],
  rough: [
    "Well, we got through it. The stairs grumbled, the lamps sulked, and I put the kettle on four times. Nothing an early night will not mend.",
    "A restless one. The curtains whispered until dawn and would not tell me what about. I have aired the rooms and forgiven everybody, the curtains last.",
    "The inn tossed and turned, and so did its pillows. Still, the doors are on their hinges and the soup is on the stove. We have opened after worse.",
    "Not our smoothest night. The suit of armor sat down at two and refused to discuss it. I gave him a blanket. Tonight we both try again.",
  ],
  haunted: [
    "Oh, what a night. The monsters held a meeting on the landing, with minutes and biscuits. I have swept up the crumbs. Everyone is safe, and tonight we go to bed before they can agree on anything.",
    "It was loud, I will not pretend otherwise. Something howled in the pantry until I howled back. The guests are all fine and rather impressed. Rest a little today, and we will start fresh this evening.",
    "The inn had one of its nights. Even the ghosts slept with the light on. But morning came, as it always does, and I found my other slipper. We are still open.",
    "Between us, the monsters won that one. They were insufferable about it. Never mind: they are terrible at winning twice, and I have hidden their little trophy in the flour.",
  ],
};

/// [random] returns a number from 0 up to 1, like `Math.random`.
export function pick<T>(items: readonly T[], random: () => number): T {
  return items[Math.floor(random() * items.length)];
}
