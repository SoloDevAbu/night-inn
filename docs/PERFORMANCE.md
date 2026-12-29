# Performance and battery

How fast, small and frugal Night Inn must be, and what has been measured so
far. [tool/perf/README.md](../tool/perf/README.md) says how to measure again.

**No number here comes from a real phone.** Rows 5B-1 to 5B-4 in
[DEVICE_TESTS.md](DEVICE_TESTS.md) are the checks that need one. Each number
names its source:

- **Emulator**: Android 14 on one of GitHub's shared computers, without a
  graphics chip. Good for comparing versions, for memory, and for finding work
  that grows. Its frame rate and drawing times say nothing about a phone.
- **Computer**: worked out or timed on a computer, without Android.

## Budgets

| What | Budget on a phone | Measured so far | Still needs a phone |
| --- | --- | --- | --- |
| Start until the inn is visible | 2 s | Emulator: 1.2 to 1.8 s | Yes, 5B-1 and 5B-2 |
| Frame of the home scene (drawn about 15 times a second) | Build and raster together under 33 ms for 9 of 10 frames | Emulator: build 4 ms for 9 of 10. Raster not known | Yes, 5B-1 |
| Frames on a screen where nothing moves | 0 | Emulator: 0 in 5 seconds | No |
| Memory with the inn open | 300 MB | Emulator: 148 MB, and 155 MB after opening every screen that home leads to three times | Yes, 5B-1 |
| Memory while writing down sleep talk | 600 MB | Emulator: 306 MB at most | Yes, 5B-1 |
| Memory while making a video | 600 MB | Emulator: 162 MB at most | Yes, 5B-1 |
| Making a video | 60 s on a slow phone | Emulator: 56 s, without the video chip that phones have | Yes, 5B-4 |
| Processor at night, display off, recording | 5% of a core | Emulator: 0.2%, a floor (see below) | Yes, 5B-1 |
| Snoring detector | 10% of a core, checked by a test in CI | Emulator: 1.2 and 1.7% in two runs | Yes, with the night |
| Battery for a night with recording | 10% | Not measured | Yes, 2B-2-5 |
| Battery for a night without recording | 1% | Not measured | Yes, 5B-3 |
| Download on a 64-bit phone | 90 MB | Computer: 78.7 MB | No |

Memory is anonymous memory plus swap, which is what Google Play counts.

## What was slow, and what changed

| What | Before | After | Source |
| --- | --- | --- | --- |
| From the first line of Dart until the inn is visible, 5 starts | 1032 to 1704 ms | 650 to 854 ms | Emulator, profile build |
| Whole start until the title, new inn, 10 starts | 1.36 to 2.34 s | 1.21 to 1.85 s | Emulator, release build |
| Whole start until the title, full inn, 10 starts | 1.38 to 1.80 s | 1.20 to 1.49 s | Emulator, release build |
| Drawing one frame of a festival evening, middle value | 172 ms | 134 ms | Emulator, no graphics chip |

Before is [this run](https://github.com/SoloDevAbu/night-inn/actions/runs/52549176072)
of commit 6c6e9ee, and after is [this one](https://github.com/SoloDevAbu/night-inn/actions/runs/52552327407)
of 7911f1e. Each is one run on a shared computer, so small differences are chance.
The work on recovery (5E) opens the database before the first frame. These numbers
do not include that, so measure the start again once both are merged.

- **The home screen widget's pictures** were drawn while the inn was opening.
  They now wait two seconds and are drawn one at a time, unless the app is hidden.
- **The six sheets of art** loaded one after another. They now load together.
- **The sky** was painted several times over itself, and the ground over the
  sky. Together that was 5.6 times the screen. Now each part is painted once.
- **The snow** needed a second picture the size of the screen for its color. Now
  each flake carries its own color. `test/game/inn/drawing_cost_test.dart` keeps
  both from coming back.

## Memory

Opening every screen that home leads to, three times over, took total memory from 139 to 151 MB in the
first round, and it then stayed at 150 MB. So nothing seems to pile up, but this
was a short test.

### Google Play's limits from 15 February 2027

Google Play will count apps that use too much memory as badly behaved, which can
make them harder to find in the store. The limits apply to the highest 10% of
sessions (the 90th percentile):

| Phone's memory | App on the screen | Service that the user notices | In the background |
| --- | --- | --- | --- |
| 4 GB | 2.00 GB | 1.00 GB | 1.00 GB |
| 6 GB | 2.25 GB | 1.25 GB | 1.25 GB |
| 8 GB | 2.25 GB | 1.50 GB | 1.50 GB |
| 12 GB | 3.25 GB | 1.75 GB | 1.75 GB |
| 16 GB | 4.25 GB | 2.00 GB | 2.00 GB |

Bitmaps have limits of their own: 200 MB for services and in the background, and
400 MB for an app that is only kept in memory. There is none on the screen.

The highest number measured, 306 MB, is far below the lowest limit. Bitmaps were
not measured separately.

**How sure this is:** fairly sure of the date and the numbers, but they come from
a search engine's summary of Google's pages. The pages themselves could not be
opened from here. The summaries disagree on whether Google looks at the last 7 or
28 days, and games have higher limits. Compare with the pages before publishing:
[Android vitals](https://developer.android.com/google/play/vitals),
[bitmap memory](https://developer.android.com/google/play/vitals/bitmap-memory-usage),
[Play Console help 1](https://support.google.com/googleplay/android-developer/answer/17492799),
[Play Console help 2](https://support.google.com/googleplay/android-developer/answer/19029379).

## Processor while the inn is open

On the emulator the home screen used HOMECPU% of a core, before the changes 80%.
Most of that is drawing, which a phone's graphics chip does instead, so it says
little about a phone. Row 5B-1 measures it there.

## Night and battery

A percentage of battery can only come from a phone. What is known:

- The emulator used 0.2% of a core with the display off and 2% with it on, while
  recording and blocking. Its microphone is probably silent, and the detector
  skips silence, so a real night costs more.
- The detector needed 6 and 8 ms for each window, about twice a second.
- From reading the code: blocking looks at the open app only while the display is
  on. Recording keeps the processor awake all night, so it will cost the most.

Writing down sleep talk took 145 seconds for 10 seconds of noise on the emulator.
That is slow, and noise may be a hard case. It runs in the morning while the app
is open. Row 5B-1 shows what a phone needs.

## Download size

Worked out by bundletool from a release bundle of commit 1a09ce5, built on a
computer with the command in the README of `tool/perf/`:

| Phone | Download |
| --- | --- |
| 64-bit ARM (nearly all phones) | 78.7 MB |
| 32-bit ARM | 76.3 MB |
| x86-64 | 79.2 MB |

The largest parts are the speech model (56.7 MB), Flutter (5.4 MB), the snoring
model (3.2 MB), the app's own Dart code (2.9 MB) and the rain and
fireplace sounds (1.1 MB).

Ways to make it smaller, none of them done:

- Let Google Play deliver the speech model only to those who turn sleep talk on.
  This saves the most, but can only be tried with a store account.
- 32-bit phones download the speech model but cannot use it. The same delivery
  would fix that.
