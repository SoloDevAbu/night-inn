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
| 2B-5-1 | On Android 14 or later, open Settings, Health Connect and turn on "Save my nights" | The phone asks only to let Night Inn write sleep. After allowing it, the switch is on | Not run |
| 2B-5-2 | With it on, finish a night and open the app in the morning. Then look at Sleep in the phone's own Health Connect settings | The night is there once, with the right times. Opening the app again adds no second one | Not run |
| 2B-5-3 | Let a watch or another sleep app save sleep to Health Connect, then turn on "Show other sleep" | The sleep of the last 7 days is listed, each night once | Not run |
| 2B-5-4 | On the permission screen, tap the link to the privacy policy, once with Night Inn closed before and once with it running | Night Inn opens and explains what happens to the data | Not run |
| 2B-5-5 | Refuse the permission twice, turn the switch on again and tap "Open Health Connect" | Health Connect opens. After allowing it there and coming back, the switch can be turned on | Not run |
| 2B-5-6 | Tap "Delete saved nights" and confirm | Night Inn's nights are gone from Health Connect, and those of other apps are still there | Not run |
| 2B-5-7 | On Android 9 to 13 without Health Connect, open the screen and tap "Get Health Connect", install it, come back and turn on both switches | The store opens. Both permissions can be given and work | Not run |
