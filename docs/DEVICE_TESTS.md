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
| 2B-2-6 | Turn on "Listen at night", then switch off Night Inn's notices in the phone's settings and open the inn. Allow them again from the button in the app | Nothing is recorded, and the screen says that it needs to show a notice. Once they are allowed, it listens again | Not run |
| 2B-1-1 | Set a bedtime, tap Open the Inn, swipe Night Inn away from the recent apps, and open it again | The app shows that the inn is open, with the right time to go | Not run |
| 2B-1-2 | Open the inn, restart the phone, and open Night Inn again | The inn is still open. Closing it in the morning counts the whole night | Not run |
| 2B-1-3 | Open the inn, change the phone's time zone, and go back to the app | The clock on the screen changes, and the time to go stays the same | Not run |
| 2B-1-4 | With 2B-3 merged: open the inn, let the alarm ring on the lock screen, and stop it there | Night Inn opens with the morning result, and blocked apps open again | Not run |
| 2C-2-1 | Open the app, then drag, swipe and pinch the inn, tap a room, and tap it again | The view follows the fingers without stutter, glides on after a swipe, moves close to the room and back, and pixels stay sharp at every zoom | Not run |
| 2C-2-2 | Open the app by day and again after 21:00 | By day the sky is bright. At night it is dark with stars, the lamps glow and up to three guests sleep in the beds | Not run |
| 2C-2-3 | Leave the inn open on the home screen for 10 minutes, then look at the battery use of Night Inn | The phone stays cool and the scene keeps moving | Not run |
