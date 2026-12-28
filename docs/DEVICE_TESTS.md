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
| 2B-4-1 | Open Sounds, press Play, and listen on the phone and with headphones for two minutes while moving both sliders | Rain and fire sound natural and restful, with no click, gap or sudden change | Not run |
| 2B-4-2 | Set the timer to 15 min, press Play, turn the screen off and leave the phone alone | The sounds go on with the screen off, fade out during the last 30 seconds and stop on time | Not run |
| 2B-4-3 | While sounds play, swipe Night Inn away, then use the stop button in the notification shade and, on a second try, on the lock screen | The sounds go on without the app, and either button stops them | Not run |
| 2B-4-4 | While sounds play, take a phone call and hang up. Then start music in another app | The sounds pause for the call and come back after it, and stop for good when the music starts | Not run |
| 2B-4-5 | While sounds play through headphones, unplug or disconnect them | The sounds stop instead of moving to the phone's speaker | Not run |
| 2B-4-6 | Play sounds with the timer off for a whole night, unplugged | They still play in the morning. Note how much battery Night Inn used | Not run |
