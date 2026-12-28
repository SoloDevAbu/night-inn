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
| 2B-1-1 | Set a bedtime, tap Open the Inn, swipe Night Inn away from the recent apps, and open it again | The app shows that the inn is open, with the right time to go | Not run |
| 2B-1-2 | Open the inn, restart the phone, and open Night Inn again | The inn is still open. Closing it in the morning counts the whole night | Not run |
| 2B-1-3 | Open the inn, change the phone's time zone, and go back to the app | The clock on the screen changes, and the time to go stays the same | Not run |
| 2B-1-4 | With 2B-3 merged: open the inn, let the alarm ring on the lock screen, and stop it there | Night Inn opens with the morning result, and blocked apps open again | Not run |
| 2C-2-1 | Open the app, then drag, swipe and pinch the inn, tap a room, and tap it again | The view follows the fingers without stutter, glides on after a swipe, moves close to the room and back, and pixels stay sharp at every zoom | Not run |
| 2C-2-2 | Open the app by day and again after 21:00 | By day the sky is bright. At night it is dark with stars, the lamps glow and up to three guests sleep in the beds | Not run |
| 2C-2-3 | Leave the inn open on the home screen for 10 minutes, then look at the battery use of Night Inn | The phone stays cool and the scene keeps moving | Not run |
| 2D-2-1 | Needs a build with the Supabase keys. Open Settings, Account, enter your email, switch to your mail app and back, and type in the code | The code arrives as 6 digits, the screen still waits for it when you return, and then says that everything is saved | Not run |
| 2D-2-2 | On a second phone, sign in with the same email and choose the saved inn. Open Night Inn on the first phone again an hour later | The second phone shows the same inn, guests and coins. The first phone is signed out and still has its inn | Not run |
| 2D-2-3 | Signed in, turn on airplane mode, rename the inn, look at Account, then turn airplane mode off and wait a few minutes with the app open | It says that the backup is waiting, and later that everything is saved | Not run |
