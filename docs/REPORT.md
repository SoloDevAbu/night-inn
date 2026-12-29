# Final report

For the owner of Night Inn. Written on 29 December 2026 for commit d8c47cf.

**In short:** every feature you asked for is built, and nothing is a placeholder.
Its tests pass, on computers and, for many parts, on an Android emulator. **Nobody
has tried any of it on a real phone**, and nothing has talked to the real services
yet, because those need accounts of yours. So the app is ready for you to test,
and not yet ready for a store.

1. [What works](#1-what-works)
2. [What needs a real phone](#2-what-needs-a-real-phone)
3. [What you need to provide](#3-what-you-need-to-provide)
4. [Known limits](#4-known-limits)
5. [Choices you may want to change](#5-choices-you-may-want-to-change)

## 1. What works

How each feature was tested:

- **Computer:** automatic tests of its rules and screens, with the phone's part
  played by a stand-in.
- **Emulator:** the real app or its Android part on an emulated phone.
- **Local server:** whole apps against a real copy of the server on GitHub's
  computers.

"Waits for" names what must exist before real users can have it. Everything else
works in the build you can install today.

### Sleep

| Feature | Tested | Waits for |
| --- | --- | --- |
| Bedtime and wake time for each weekday, "Open the Inn" night mode | Computer, emulator | |
| Time slept, streaks, weekly progress | Computer | |
| Gentle alarm with snooze, on the lock screen | Computer, emulator. It rang on the minute and ended the night | |
| Rain and fireplace sounds with a mixer and a timer | Computer, emulator. Nobody has listened to them | |
| Health Connect | Computer, emulator. A night was written and read back once | Google's approval, for the store only |

### Blocking

| Feature | Tested | Waits for |
| --- | --- | --- |
| Picking apps, which stay blocked until morning behind a pixel screen | Computer, emulator, over a real other app | |
| Emergency unlock on the block screen, in the notice and in the app | Computer, emulator | |

### The inn

| Feature | Tested | Waits for |
| --- | --- | --- |
| 64 guests from common to legendary and 18 festival guests, each with a story and a picture, and a guest book | Computer. The arrival of a guest after a good night also on the emulator | |
| Five kinds of monsters, damage and repairs | Computer, emulator | |
| Coins, upgrades, 41 decorations | Computer, emulator | |
| Kitchen, garden, tower and secret basement | Computer. Opening the kitchen also on the emulator | |
| Daily quests, 28 in turn. None rewards staying up | Computer | |
| Six festivals a year with their own guests and 18 decorations | Computer | |
| Guests never die and progress is never fully lost | Computer. 300 made-up players over 90 nights each | |

### AI

| Feature | Tested | Waits for |
| --- | --- | --- |
| Finding snoring and sleep talk on the phone | Computer, emulator, with sounds made by a program | |
| Turning sleep talk into text on the phone | Computer, emulator, with one old speech in English | |
| A guest's speech bubble with the real clip | Computer. Playing a clip also on the emulator | |
| The innkeeper's morning story, from 51 written ones | Computer | |
| The same story written by an AI from sleep numbers only | Computer, local server with a stand-in for the AI. Nobody has read a real one | Supabase, a Claude API key |

### Friends

| Feature | Tested | Waits for |
| --- | --- | --- |
| Visits, presents, guests, harmless pranks, help with repairs | Computer, local server with two apps | Supabase |
| One inn shared with a partner | Computer, local server with two apps | Supabase |
| Weekly group challenges | Computer, local server with two apps | Supabase |
| Accounts, backup and moving to a new phone | Computer, local server with two apps | Supabase, an email service |

### Sharing

| Feature | Tested | Waits for |
| --- | --- | --- |
| The morning as a vertical video or an image | Computer, emulator, up to Android's share sheet | |
| Live home screen widget | Computer, emulator | |

### Money

| Feature | Tested | Waits for |
| --- | --- | --- |
| Free trial, monthly and yearly Night Inn Plus | Computer, emulator, with a pretend shop | Google Play, RevenueCat |
| Three decoration packs of six pieces | Computer, emulator, with a pretend shop | Google Play, RevenueCat |
| No ads | There is no advertising code in the app | |

### Around it

| What | State |
| --- | --- |
| Privacy | Recording is off until the user turns it on. Audio and its text stay on the phone unless the user shares a clip, and can be deleted at any time. Tests check that usage counts, crash reports and the AI get neither. [Policy](PRIVACY.md), [review](SECURITY.md) |
| Accessibility | Names, large text, contrast, target size and less motion are checked on every screen. A screen reader has not been tried. [Details](ACCESSIBILITY.md) |
| Crashes and broken data | If the app cannot start, a screen says why and offers a repair, such as going back to the copy of the inn made after every night. Blocked apps open and the alarm stays set. If the app keeps closing, it can start with only the basics. Tested on the emulator with broken files |
| Builds | Each change to `main` makes an APK to install and an AAB. The [Release workflow](RELEASE.md) makes the signed files for Google Play. The first run on `main` passed, and its signed app opened on emulators with Android 14 and 16. [Download](https://github.com/SoloDevAbu/night-inn/actions/runs/52593629403) until 29 March 2027 as `night-inn-0.1.0-10-test-key`, with the APK and the AAB. Its key was made for that run only, so it is for trying and not for the store |
| Tests | More than 2,100 tests on the computer, 200 of the Android code, 39 of the Android parts on an emulator, 23 of the app on an emulator, and tests of the server's access rules. [The last CI run](https://github.com/SoloDevAbu/night-inn/actions/runs/52590782226) before this report was green |

What no test plays from start to end: festivals, the widget, the video, night
sounds, opening areas and decorating are each tested alone, and not as part of a
whole evening or night. Friends, shared inns and challenges are tested as
programs that talk to the server, and not by tapping through two phones.

## 2. What needs a real phone

All 151 checks in [DEVICE_TESTS.md](DEVICE_TESTS.md) are still open, and
none has been run. These matter most, because an emulator says little about them.
The first six take an evening, the next four a night. The ids lead to the exact
steps.

| | Check | Why it matters | Id |
| --- | --- | --- | --- |
| 1 | Install the app, go through the welcome, allow everything | Phone makers move these settings around | 4A-1 |
| 2 | Open a blocked app during a night | The heart of the app | 2A-1-1 |
| 3 | Use the emergency unlock on the block screen and in the notice | It must never fail | 2A-1-6 |
| 4 | Receive a phone call and an internet call while apps are blocked, and open the emergency dialer | Blocking must never be in the way of a call | 2A-1-3 |
| 5 | Set an alarm a few minutes ahead, close the app and lock the phone. Then again with a restart | Somebody relies on waking up | 2B-3-2, 2B-3-4 |
| 6 | Listen to the rain, the fire and the nine sound effects | Programs made them and nobody has heard them | 2B-4-1, 4E-1 |
| 7 | Sleep a whole night with an app blocked, the app swiped away, on a Samsung or Xiaomi if you can | Some phones end apps at night | 2A-1-5, 5E-2 |
| 8 | Record a whole night without the charger | Battery use is unknown | 2B-2-1, 2B-2-5 |
| 9 | Say a sentence at night, and look for it in the morning | Speech to text has never heard real sleep talk | 3B-2-1 |
| 10 | Look at the morning, share it as a video and add the widget | The parts that others get to see | 2C-5-1, 3D-2-1, 3D-1-1 |

To get the app, open the newest green
[CI run on `main`](https://github.com/SoloDevAbu/night-inn/actions/workflows/ci.yml?query=branch%3Amain+is%3Asuccess)
while signed in to GitHub, download `night-inn-android` and install
`app-release.apk`. Uninstall an older build first. That erases its inn.

## 3. What you need to provide

In this order. [NEEDS_FROM_OWNER.md](NEEDS_FROM_OWNER.md) has the steps for each.
Everything in "What works" without an entry under "Waits for" needs none of it.

1. **An upload key**, about 15 minutes. From then on a new version installs over
   the old one and the inn stays.
2. **A Supabase project and an email service**, for accounts, backup and friends.
   Then a **Claude API key**, if you want stories by an AI.
3. **PostHog and Sentry**, if you want usage numbers and crash reports.
4. **A Google Play developer account**, which costs a one-time fee. Upload a
   first build to a test track. A new personal account also needs at least 12
   testers for 14 days.
5. **The subscription and the three packs** in the Play Console, with prices you
   choose, and **RevenueCat**, which connects them to the app.
6. **What Google asks for before the app is public:** the privacy policy at a
   public address, a contact email, a web page for deleting an account, the store
   page with its pictures, and the forms. The answers for the forms are drafted.
7. **Somebody who reads reports** about players and stories.

Optional: protect `main` on GitHub, so that nobody can merge without green
tests. So far that was checked by hand.

## 4. Known limits

**Blocking**

- Android gives no way to cover a small floating video (picture-in-picture).
- "Force stop" in the phone's settings ends blocking until Night Inn is opened.
- An internet call that rings while the phone is on silent may have to be
  answered from its notification.

**Sleep talk**

- Text appears only while the app is open after the night, and not at all on
  32-bit phones. The recording can still be played.
- In a test with English that sounded like a mumble across the room, 4 of 10
  words were wrong. The app drops texts that it is unsure of.
- Hindi came out wrong in a test with a computer voice, and some other languages
  are weak too.

**Speed and size**

- On the emulator the inn shows 1.9 to 2.4 seconds after opening the app, mostly
  over the goal of 2. The title is there after 1.1 to 1.5 seconds.
- Making a video took 56 and 69 seconds on the emulator, and the goal is 60.
- The download is about 79 MB, and 57 MB of that is the speech model.
- Writing down 10 seconds of sleep talk took up to 167 seconds on the emulator.
- Battery use has not been measured. [PERFORMANCE.md](PERFORMANCE.md) has all
  numbers.

**Online**

- An account works on one phone at a time.
- Guests without an email who do not use the app for a year are deleted from the
  server, unless they have a shared inn. Their inn stays on the phone and is
  uploaded again, but friends have to be added again.
- Somebody who moves to a new phone loses coins that were on their way to the
  shared purse at that moment, and can collect the challenge rewards of this week
  and the last once more.
- Friends and partners can guess from an inn how a night went. They see no times.
- The server cannot check that a night was really slept, so players can cheat for
  coins.

**Release**

- The real upload key, real purchases, the real server and real AI stories have
  never been tried, because they do not exist yet.
- The repository is public. So anyone signed in to GitHub can download the
  release files for 90 days, and those of CI for 14.
- Google's help pages could not be opened from where this was built. Its rules in
  [RELEASE.md](RELEASE.md) and [SECURITY.md](SECURITY.md) come partly from search
  results. Compare them in the Play Console.
- Crashes in the Android part of the app show up only in Google Play, and not in
  Sentry.
- After going back to the copy of the inn, recordings of the nights after it can be
  missing from the list. "Delete all recordings" still removes their files.
- How generous the game is was tuned with made-up players.
- The app is in English only. An iPhone version was left for later, as you asked.

## 5. Choices you may want to change

You decided that the app is free with paid extras. These were decided along the
way:

- Night Inn Plus gives one thing: 100 coins every week. A good night pays about 60
  to 130, so think about whether that is worth a subscription.
- Usage counts, crash reports and stories by an AI stay off until the user says
  yes.
- The policy says that the app is for adults, and 18 and over is suggested for
  the store.
- When partners part, each keeps the rooms and decorations and half of the coins.
- Whoever blocks a member of a challenge group leaves that group.
- Players keep a pack after a refund.
- The inn of a new player is on the server before they add an email, so that
  friends can visit it. It holds no sleep times.
- The festivals follow Western holidays. Others, such as Diwali and Holi, can be
  added.
- The code has no open-source license, although everyone can read it.
