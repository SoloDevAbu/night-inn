# Checks that need a real phone

Nobody has run these yet unless the Result column says so. To get the app, open
the latest green CI run on `main`, download `night-inn-android`, and install
`app-release.apk`.

| Id | Steps | Expected | Result |
| --- | --- | --- | --- |
| P0-1 | Install the APK and open Night Inn | The inn appears with sharp pixels, stars twinkle and lamps flicker | Not run |
| P0-2 | Look at the app icon, then turn on themed icons in the launcher (Android 13 or later) | A small inn under a moon, and a one-color version when themed | Not run |
| 1C-1 | From the first screen that uses them, look closely at text and buttons, then set the phone to its largest text size and look again | Letters and edges stay sharp, and no text is cut off | Not run |
| 1C-2 | In the first screen with a text field, type a word, long-press it, drag a handle, then cut and paste | Handles follow the finger, the menu stays on screen, and the text pastes | Not run |
| 2A-2-1 | Once 2A-1 is merged, open Blocked apps, then Apps to block, and scroll through the whole list | Every app has its own name and a chunky pixel icon, scrolling is smooth, and phone, settings and launcher are missing | Not run |
| 2A-2-2 | Choose an app, go back, tap Usage access and allow it, return to Night Inn, then do the same for Show over other apps | Each row disappears after you return with it allowed | Not run |
| 2A-2-3 | Once 2A-1 and 2B-1 are merged, open the inn, close Night Inn from the recent apps, open the chosen app twice, tap the emergency unlock, then open Night Inn and look at Blocked apps and the Night log | The apps stay open, both attempts and the unlock are listed with the right times | Not run |
