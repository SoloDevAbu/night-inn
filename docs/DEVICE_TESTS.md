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
| 2A-1-1 | Start a night with one chosen app that plays video, then open that app | Within about a second the block screen covers it and the sound stops. "Close" leads to the home screen | Not run |
| 2A-1-2 | During a night, turn on picture-in-picture for a chosen video app, open it, then close the block screen | Note whether a small video keeps playing. Android gives no way to close it from another app | Not run |
| 2A-1-3 | During a night, have someone call you by phone, then through a chosen internet call app, with the phone locked, unlocked, on silent, and while the block screen is up. Also open the emergency dialer from the lock screen | Every call can be answered and made. On silent, an internet call may have to be answered from its notification, because Android does not report that it rings. After an internet call, the app is covered again | Not run |
| 2A-1-4 | During a night, restart the phone, unlock it, wait a minute, then open a chosen app | The notice is back and the app is covered | Not run |
| 2A-1-5 | During a night, swipe Night Inn away from the recent apps, leave the phone locked for an hour, then open a chosen app. Repeat on a Samsung and a Xiaomi phone if you can, with and without unrestricted battery | The app is still covered, at the latest 10 minutes after the display is on | Not run |
| 2A-1-6 | During a night, use the unlock button on the block screen. On another night, use the one on the notice | All apps open again at once, and stay open until the next night | Not run |
| 2A-1-7 | With TalkBack on, open a chosen app during a night | The title is read out, and both buttons can be found and used | Not run |
| 2A-1-8 | From Night Inn, ask for each blocking permission, also after refusing notifications twice | The right settings page opens, or Android's own question | Not run |
| 2A-1-9 | On Android 16 or later, open a chosen app during a night and go back, by gesture and with the back button | The block screen closes and the home screen is there | Not run |
