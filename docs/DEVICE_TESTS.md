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
| 2B-2-1 | Settings, Night recording, turn on "Listen at night", agree and allow both questions. Open the inn, lock the phone and leave it next to the bed for a whole night, on the charger | A silent notice stays all night. In the morning the screen lists clips only from times when someone snored or talked, and does not say that part of the night is missing | Not run |
| 2B-2-2 | With the inn open, talk and snore for ten seconds each from 1 m and from 3 m away, then close the inn and play the clips | Each is listed with the right kind and is easy to hear | Not run |
| 2B-2-3 | With the inn open and the phone locked, get a phone call, talk for a minute and hang up. Do it on Android 8 or 9 too if you can | The call works as usual, and afterwards the screen says "Listening now" again. Nothing from the call is among the clips | Not run |
| 2B-2-4 | With the inn open, tap "Stop listening" on the notice, then open the app | The notice and the green microphone dot disappear, and the screen says "Stopped for tonight" | Not run |
| 2B-2-5 | Repeat 2B-2-1 without the charger and note the battery level in the evening and in the morning | The app uses less than 10% of the battery | Not run |
| 2B-2-6 | Turn on "Listen at night", then switch off Night Inn's notices in the phone's settings and open the inn. Allow them again from the button in the app | Nothing is recorded, and the screen says that it needs to show a notice. Once they are allowed, it can listen again | Not run |
