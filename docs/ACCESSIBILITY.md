# Accessibility

Night Inn should work for people who use a screen reader, large text, a
keyboard or switch, or less motion. This page says what that means here, how it
is checked, and what is still open.

## Rules for every screen

| Topic | Rule |
| --- | --- |
| Names | Every control and every picture with a meaning has a name. If two controls on a screen say the same, `DesignStrings.partOf` puts the place first: "Lobby. Upgrade for 60 coins". The words on the button stay at the end, so voice control finds it |
| Headings | `PixelScreen` and `PixelPanel` make their title a heading. Any other heading needs `container: true` next to `header: true`, or it takes in the text below it. Text next to it needs `Semantics(container: true)` too, or it is read before the heading |
| Screens | Every screen and dialog says its name when it opens, through `namesRoute` |
| Messages | What appears by itself is a live region, with `container: true` so that nothing else is announced with it. `MergeSemantics` around it joins texts on purpose. A toast stays longer the longer it is, from 4 seconds up |
| Color | Never the only sign. A word, an icon or a shape says the same |
| Contrast | 4.5:1 for text, 3:1 for the edges of controls, with colors from `NightPalette` |
| Targets | At least 48 by 48 dp |
| Large text | Everything fits at twice the size on a phone of 320 by 480 dp, by wrapping and scrolling. A short text at the end of a row is its `value`, which then moves below the title. No word breaks in the middle |
| Motion | With "Remove animations" on the phone or "Less motion" in the settings, nothing moves by itself and screens open at once. Read it from `MediaQuery.disableAnimationsOf` |
| Gestures | Nothing needs a drag, a pinch or a long press. There is always a button too, such as the arrows in Decorate |
| Keyboard | Controls from `lib/design/` take focus and show it with a bright edge |

## How it is checked

- `test/support/accessibility.dart` watches every widget test that uses
  `pumpApp`. It looks at each frame, so every state that a test shows is checked
  for names, two controls with one name, headings, messages, small targets and
  broken words. The test fails if it finds something.
- `test/app/accessibility_test.dart` opens every address of the app, also those
  added later. It checks the contrast of the text, and that the screen fits with
  text at twice the size on a small phone and on a phone on its side. Screens
  that need a server or a finished night are nearly empty there. The tests of
  their features show them full.
- `test/design/` checks the colors and the controls themselves.
- A real screen reader has not been tried. The steps are 5D-1 to 5D-7 in
  `DEVICE_TESTS.md`.

The block screen, the ringing alarm and the home screen widget are native. They
were checked by reading their code: their buttons are Android's own, with text,
a size of at least 48 dp and text that grows with the phone's setting. The
widget has a description of its picture.

## Found and fixed in this review

| Problem | Where |
| --- | --- |
| A heading took in all the text below it, so jumping between headings read whole panels | Every panel with a title, guest pages, the shop, quests, festivals, progress |
| Text was read before the heading above it | Every panel with a title, guest pages, quests |
| A story that arrived was announced with everything below it | Morning |
| Two controls could not be told apart | Both time pickers, Build and repair, decoration packs |
| Coming back to the home screen said nothing | Home |
| Long messages went away before they could be read | Every toast |
| "3/12" was read as a fraction | Guest book |
| Names broke into pieces with large text | Sending a present or a prank, decoration packs, festivals, the shop |

## Known limits

- Guests that have not been met all have the name "Guest not met yet" and their
  rarity. Who they are is a secret for everyone.
- Zooming into the inn on the home screen only works by touch. It shows nothing
  that Build and repair and the guest book do not also say.
- The words in a shared video cannot be read by a screen reader. The share
  screen describes them before sharing.
- The app is in English only.
