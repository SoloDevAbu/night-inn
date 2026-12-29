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
| 2B-5-2 | With it on, finish a night in which you closed the inn for a few minutes and opened it again, and open the app in the morning. Then look at Sleep in the phone's own Health Connect settings | The night is there once, with the right times and the break as time awake. Opening the app again adds no second one | Not run |
| 2B-5-3 | Let a watch or another sleep app save sleep to Health Connect, then turn on "Show other sleep" | The sleep of the last 7 days is listed, each night once | Not run |
| 2B-5-4 | On the permission screen that a switch opens, tap the link to the privacy policy, then go back. Do the same from Night Inn's page in the phone's Health Connect settings with Night Inn closed | A page explains what happens to the data. Going back leads to the screen before, where the permission can still be given | Not run |
| 2B-5-5 | Refuse the permission twice, turn the switch on again and tap "Open Health Connect" | Health Connect opens. After allowing it there and coming back, the switch can be turned on | Not run |
| 2B-5-6 | Tap "Delete saved nights" and confirm | Night Inn's nights are gone from Health Connect, and those of other apps are still there | Not run |
| 2B-5-7 | On Android 9 to 13 without Health Connect, open the screen and tap "Get Health Connect", install it, come back and turn on both switches | The store opens. Both permissions can be given and work | Not run |
| 2B-5-8 | Turn on both switches, take both permissions back in Health Connect and return. Finish a night. Then allow both again in Health Connect and return | Both switches go off and stay off, the other sleep is gone, and the night is not written. Turning a switch on again works | Not run |
| 2B-5-9 | Delete one of Night Inn's nights in Health Connect itself, then close and reopen Night Inn | The night does not come back | Not run |
| 2B-2-1 | Settings, Night recording, turn on "Listen at night", agree and allow both questions. Open the inn, lock the phone and leave it next to the bed for a whole night, on the charger | A silent notice stays all night. In the morning the screen lists clips only from times when someone snored or talked, and does not say that part of the night is missing | Not run |
| 2B-2-2 | With the inn open, talk and snore for ten seconds each from 1 m and from 3 m away, then close the inn and play the clips | Each is listed with the right kind and is easy to hear | Not run |
| 2B-2-3 | With the inn open and the phone locked, get a phone call, talk for a minute and hang up. Do it on Android 8 or 9 too if you can | The call works as usual, and afterwards the screen says "Listening now" again. Nothing from the call is among the clips | Not run |
| 2B-2-4 | With the inn open, tap "Stop listening" on the notice, then open the app | The notice and the green microphone dot disappear, and the screen says "Stopped for tonight" | Not run |
| 2B-2-5 | Repeat 2B-2-1 without the charger and note the battery level in the evening and in the morning | The app uses less than 10% of the battery | Not run |
| 2B-2-6 | Turn on "Listen at night", then switch off Night Inn's notices in the phone's settings and open the inn. Allow them again from the button in the app | Nothing is recorded, and the screen says that it needs to show a notice. Once they are allowed, it listens again | Not run |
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
| 2B-3-13 | Play the rain, open the inn, let the alarm ring, snooze once, and then stop it | The rain makes way for the alarm, comes back during the snooze, and stays off once you are up | Not run |
| 2A-1-1 | Start a night with one chosen app that plays video, then open that app | Within about a second the block screen covers it and the sound stops. "Close" leads to the home screen | Not run |
| 2A-1-2 | During a night, turn on picture-in-picture for a chosen video app, open it, then close the block screen | Note whether a small video keeps playing. Android gives no way to close it from another app | Not run |
| 2A-1-3 | During a night, have someone call you by phone, then through a chosen internet call app, with the phone locked, unlocked, on silent, and while the block screen is up. Also open the emergency dialer from the lock screen | Every call can be answered and made. On silent, an internet call may have to be answered from its notification, because Android does not report that it rings. After an internet call, the app is covered again | Not run |
| 2A-1-4 | During a night, restart the phone, unlock it, wait a minute, then open a chosen app | The notice is back and the app is covered | Not run |
| 2A-1-5 | During a night, swipe Night Inn away from the recent apps, leave the phone locked for an hour, then open a chosen app. Repeat on a Samsung and a Xiaomi phone if you can, with and without unrestricted battery | The app is still covered, at the latest 10 minutes after the display is on | Not run |
| 2A-1-6 | During a night, use the unlock button on the block screen. On another night, use the one on the notice | All apps open again at once, and stay open until the next night | Not run |
| 2A-1-7 | With TalkBack on, open a chosen app during a night | The title is read out, and both buttons can be found and used | Not run |
| 2A-1-8 | From Night Inn, ask for each blocking permission, also after refusing notifications twice | The right settings page opens, or Android's own question | Not run |
| 2A-1-9 | On Android 16 or later, open a chosen app during a night and go back, by gesture and with the back button | The block screen closes and the home screen is there | Not run |
| 2A-2-1 | Once 2A-1 is merged, open Blocked apps, then Apps to block, and scroll through the whole list | Every app has its own name and a chunky pixel icon, scrolling is smooth, and phone, settings and launcher are missing | Not run |
| 2A-2-2 | Choose an app, go back, tap Usage access and allow it, return to Night Inn, then do the same for Show over other apps | Each row disappears after you return with it allowed | Not run |
| 2A-2-3 | Once 2A-1 and 2B-1 are merged, open the inn, close Night Inn from the recent apps, open the chosen app twice, tap the emergency unlock, then open Night Inn and look at Blocked apps and the Night log | The apps stay open, both attempts and the unlock are listed with the right times | Not run |
| 2B-4-1 | Open Sounds, press Play, and listen on the phone and with headphones for two minutes while moving both sliders | Rain and fire sound natural and restful, with no click, gap or sudden change | Not run |
| 2B-4-2 | Set the timer to 15 min, press Play, turn the screen off and leave the phone alone | The sounds go on with the screen off, fade out during the last 30 seconds and stop on time | Not run |
| 2B-4-3 | While sounds play, swipe Night Inn away, then use the stop button in the notification shade and, on a second try, on the lock screen | The sounds go on without the app, and either button stops them | Not run |
| 2B-4-4 | While sounds play, take a phone call and hang up. Then start music in another app | The sounds pause for the call and come back after it, and stop for good when the music starts | Not run |
| 2B-4-5 | While sounds play through headphones, unplug or disconnect them | The sounds stop instead of moving to the phone's speaker | Not run |
| 2B-4-6 | Play sounds with the timer off for a whole night, unplugged | They still play in the morning. Note how much battery Night Inn used | Not run |
| 2D-4-1 | Needs the PostHog and Sentry keys. Under Settings, Privacy, switch on both kinds of sharing, then close and reopen the app | PostHog shows an `app_opened` event with no phone model, language, place or IP address | Not run |
| 2D-4-2 | Switch both off again, then close and reopen the app | No new event arrives in PostHog | Not run |
| 2B-1-1 | Set a bedtime, tap Open the Inn, swipe Night Inn away from the recent apps, and open it again | The app shows that the inn is open, with the right time to go | Not run |
| 2B-1-2 | Open the inn, restart the phone, and open Night Inn again | The inn is still open. Closing it in the morning counts the whole night | Not run |
| 2B-1-3 | Open the inn, change the phone's time zone, and go back to the app | The clock on the screen changes, and the time to go stays the same | Not run |
| 2B-1-4 | With 2B-3 merged: open the inn, let the alarm ring on the lock screen, and stop it there | Night Inn opens with the morning result, and blocked apps open again | Not run |
| 2C-2-1 | Open the app, then drag, swipe and pinch the inn, tap a room, and tap it again | The view follows the fingers without stutter, glides on after a swipe, moves close to the room and back, and pixels stay sharp at every zoom | Not run |
| 2C-2-2 | Open the app by day and again after 21:00 | By day the sky is bright. At night it is dark with stars, the lamps glow and up to three guests sleep in the beds | Not run |
| 2C-2-3 | Leave the inn open on the home screen for 10 minutes, then look at the battery use of Night Inn | The phone stays cool and the scene keeps moving | Not run |
| 2D-2-1 | Needs a build with the Supabase keys. Open Settings, Account, enter your email, switch to your mail app and back, and type in the code | The code arrives as 6 digits, the screen still waits for it when you return, and then says that everything is saved | Not run |
| 2D-2-2 | On a second phone, sign in with the same email and choose the saved inn. Open Night Inn on the first phone again | The second phone shows the same inn, guests and coins. The first phone says that it was signed out, and still has its inn | Not run |
| 2D-2-3 | Signed in, turn on airplane mode, rename the inn, look at Account, then turn airplane mode off and wait a few minutes with the app open | It says that the backup is waiting, and later that everything is saved | Not run |
| 2C-4-1 | Open Build, tap Decorate the lobby, buy something in the shop, then drag it around the room, also up and down if it hangs on the wall | It follows the finger without the screen scrolling, the frame turns red where it cannot go, and after Put it here it is in the same place on the home screen | Not run |
| 2C-4-2 | In Decorate, swipe up and down with a finger on an empty part of the room, then on the list below | The screen scrolls | Not run |
| 2C-4-3 | Turn on TalkBack, open Decorate and place a decoration with the arrow buttons only | Each button is read out, and so is the place where the decoration is or that something is in the way | Not run |
| 2C-5-1 | Open the inn at bedtime, sleep, and tap I'm awake in the morning. Then tap To the inn | The morning lists who came and the coins, and the new guest walks around the inn | Not run |
| 3B-1-1 | Once 3B-2 is merged. With recording on, open the inn, say two clear sentences from 1 m away and mumble one from 3 m away, a minute apart. Close the inn, turn on airplane mode and keep the app open for a minute | The clear sentences appear as text. The mumble has text that is roughly right, or none. The app stays smooth meanwhile | Not run |
| 3B-1-2 | As 3B-1-1, but in another language that you speak | Note whether the text is right, wrong or missing | Not run |
| 3B-1-3 | After a night with many sleep talk clips, open the app in the morning and swipe it away within seconds. Open it again | The app opens as usual, and the missing texts appear one after another | Not run |
| 3B-1-4 | Do 3B-1-1 on the oldest 64-bit phone you have | The texts appear within a few minutes, and the app does not close by itself | Not run |
| 3C-1-1 | Needs two phones and a build with the Supabase keys. On the first, open Friends and send the code to the second with Copy. Type it in there | Both phones list the other one, on the first after opening Friends again | Not run |
| 3C-1-2 | Tap the friend on each phone, and drag and pinch their inn | The friend's own rooms, decorations and guests are there, and the view moves without stutter | Not run |
| 3C-1-3 | Send a present, a guest, a prank and help with a damaged room. Open all four on the other phone, once from the morning screen after a night | Each opens once. The present is in storage, the guest in the guest book, the room is a bit better, and the prank broke nothing | Not run |
| 3C-1-4 | On one phone, report and block the other. On the other phone, open Friends and try the old code again | The friend is gone on both phones, the code does not work, and nothing says who blocked whom | Not run |
| 3C-1-5 | Turn on airplane mode, open Friends, turn it off and tap Try again | It says that there is no connection, and then lists the friends | Not run |
| 3C-1-6 | Turn on TalkBack, open Friends, and visit a friend | The code is read letter by letter, and the visit says how many guests stay and what is damaged | Not run |
| 3C-2-1 | Needs two phones and a build with the Supabase keys. On the first, open Challenges, start a group and send its code to the second with Copy. Type it in there | Both phones show the group with both names and a challenge for this week, on the first after opening Challenges again | Not run |
| 3C-2-2 | Sleep a good night with one of the phones, open the app in the morning, and look at the group on the other phone | The night counts, without a time or a date | Not run |
| 3C-2-3 | On one phone, tap the other person in the group and block them | That phone has left the group. The other one is still in it, and nothing says who blocked whom | Not run |
| 3E-1-1 | Needs the products and keys. Install the app from a Play test track with a [license tester](https://developer.android.com/google/play/billing/test) account. Open Settings, Night Inn Plus, compare the prices with the Play Console, and start the free trial | Google's own window shows the same trial and price. Afterwards the screen shows the end of the trial, and 100 coins are in the coin history | Not run |
| 3E-1-2 | With Plus on, turn on airplane mode, then close and reopen the app | Plus is still on | Not run |
| 3E-1-3 | Tap "Manage in Google Play", cancel the plan, and wait until it runs out. For license testers that takes minutes. Then open the app again | Google Play opens on the subscriptions. Plus stays on until the end and is off after it. Coins, rooms and guests are all still there | Not run |
| 3E-1-4 | With a running plan, uninstall the app, install it again, open Night Inn Plus and tap "Restore purchases" | Plus is on again | Not run |
| 3E-1-5 | Buy with the test card that is approved after a few minutes, then close the window and wait | The app says that the payment is on its way, and Plus turns on by itself or when the app is opened again | Not run |
| 3E-1-6 | Buy with the test card that always declines, and once more close Google's window without buying | The first shows a message, the second nothing. Nothing was bought | Not run |
| 3E-1-7 | Needs the server too. With a running plan as a guest, sign in to an account that already exists | Plus is still on after signing in | Not run |
| 3D-1-1 | Open Settings, tap Home screen widget and let the phone add it. Then hold it and drag its edges to several sizes | It shows your own inn with sharp pixels at every size, with the inn's name and a message below, and no text or corner looks cut off | Not run |
| 3D-1-2 | Rename the inn, or place a decoration in the lobby, and go to the home screen | The widget shows the change within a few seconds | Not run |
| 3D-1-3 | Look at the widget by day and after 21:00 without opening the app in between | By day the sky is bright. At night it is dark, the lamps glow and guests sleep in the beds. The change can take 10 minutes | Not run |
| 3D-1-4 | Close the app, start it by tapping the widget, and open the inn at bedtime. With the night screen open, go to the home screen and tap the widget. Look at the widget again after the wake time | It says that the inn is open, and in the morning that you can see who came. The tap returns to the night screen | Not run |
| 3D-1-5 | Restart the phone, unlock it and wait a minute | The widget shows the inn again without opening the app | Not run |
| 3D-1-6 | Leave the widget on the home screen for a day, then look at the battery use of Night Inn in the phone's settings | The widget adds nothing that you can notice | Not run |
| 3D-1-7 | Turn on TalkBack and touch the widget | It reads the message and what the picture shows, and a double tap opens the app | Not run |
| 3A-1 | Choose an app to block, open the inn, open that app, tap "Back to bed", wait a minute and open Night Inn | A notice names the monster and the room it is in. Going back to the home screen shows the monster there, and the room is scuffed | Not run |
| 3A-2 | Open the inn, open the blocked app and tap "Emergency unlock" on the block screen right away. Wait a minute and open Night Inn | No monster came and nothing is damaged | Not run |
| 3A-3 | Do 3A-1, but open the blocked app four times, five minutes apart. In the morning tap "I'm awake", then "Go and repair" | The morning names the monsters and what they wrecked, and the button opens Build and repair. After only one or two openings the staff may have repaired it all for free, and the morning says so | Not run |
