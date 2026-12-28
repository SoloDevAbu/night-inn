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
| 2B-3-1 | On Android 14 or later, open Settings, Gentle alarm, and tap each row under "Needs your OK" | Each opens the right question or setting of the phone, and the row is gone after you allow it and come back | Not run |
| 2B-3-2 | Set a wake time a few minutes ahead, open the inn, close the app from the recent apps, and lock the phone | At the exact minute the inn at dawn appears over the lock screen. Music starts silent, rises for a minute, then the phone also vibrates | Not run |
| 2B-3-3 | While it rings on the lock screen, tap Snooze and wait, then tap "I'm up" | It rings again after the snooze. "I'm up" stops it, asks to unlock, and opens the app on the morning | Not run |
| 2B-3-4 | Set an alarm, restart the phone, and leave it locked without entering the PIN | It still rings at the right minute and can be stopped | Not run |
| 2B-3-5 | Set an alarm, then change the time zone in the phone's settings | The phone's alarm icon shows the same wall-clock time as before, and it rings then | Not run |
| 2B-3-6 | Let it ring while using the phone unlocked, once in the app and once in another app | A screen in the app, or a notification in the other app, offers to snooze and stop | Not run |
| 2B-3-7 | Let it ring for 10 minutes without touching it, and once more during a phone call | It ends by itself after 10 minutes, and stays soft during the call | Not run |
| 2B-3-8 | Let it ring three times: with the phone on silent, with Do Not Disturb on, and with Do Not Disturb on total silence | You hear it the first two times. For total silence, the app warned you on the alarm screen beforehand | Not run |
| 2B-3-9 | Set an alarm for an hour ahead, set the phone's clock five hours ahead, then back to the right time | The alarm icon comes back, and it rings at the right time | Not run |
| 2B-3-10 | Set an alarm a few minutes ahead, turn off "Alarms & reminders" for Night Inn in the phone's settings, and open the app a minute after the wake time | The app does not crash. It rings, and its screen can stop the music | Not run |
| 2B-3-11 | While it rings, end the app with `adb shell am crash com.solodevabu.nightinn` | It rings again within about a minute, and stops for good after "I'm up" | Not run |
| 2B-3-12 | Open the inn, look at its alarm row, and turn the alarm off and on again in the alarm settings behind it | The row shows the time of the alarm, says that it is off, and shows the time again | Not run |
| 2B-1-1 | Set a bedtime, tap Open the Inn, swipe Night Inn away from the recent apps, and open it again | The app shows that the inn is open, with the right time to go | Not run |
| 2B-1-2 | Open the inn, restart the phone, and open Night Inn again | The inn is still open. Closing it in the morning counts the whole night | Not run |
| 2B-1-3 | Open the inn, change the phone's time zone, and go back to the app | The clock on the screen changes, and the time to go stays the same | Not run |
| 2B-1-4 | With 2B-3 merged: open the inn, let the alarm ring on the lock screen, and stop it there | Night Inn opens with the morning result, and blocked apps open again | Not run |
| 2C-2-1 | Open the app, then drag, swipe and pinch the inn, tap a room, and tap it again | The view follows the fingers without stutter, glides on after a swipe, moves close to the room and back, and pixels stay sharp at every zoom | Not run |
| 2C-2-2 | Open the app by day and again after 21:00 | By day the sky is bright. At night it is dark with stars, the lamps glow and up to three guests sleep in the beds | Not run |
| 2C-2-3 | Leave the inn open on the home screen for 10 minutes, then look at the battery use of Night Inn | The phone stays cool and the scene keeps moving | Not run |
