"""Writes the alarm melody, a slow music box lullaby made for this project.

    python3 tool/melody.py melody.wav
    ffmpeg -i melody.wav -c:a libvorbis -q:a 4 -map_metadata -1 -bitexact \
        android/src/main/res/raw/ni_alarm_melody.ogg
"""

import array
import math
import sys
import wave

RATE = 44100
BEAT = 0.5  # Seconds.
BEATS = 32
RING = 3.0  # How long a note is heard.

# Beat, note (MIDI number) and strength. In C, on a scale without half steps, so
# that nothing in it sounds like an alert.
MELODY = [
    (0, 76, 0.8), (1, 79, 0.7), (2, 84, 0.9), (4, 81, 0.7), (5, 79, 0.7),
    (6, 76, 0.8), (8, 74, 0.8), (9, 76, 0.7), (10, 79, 0.9), (12, 76, 0.7),
    (13, 74, 0.6), (14, 72, 0.8), (16, 76, 0.8), (17, 79, 0.7), (18, 84, 0.9),
    (20, 86, 0.7), (21, 84, 0.7), (22, 81, 0.8), (24, 79, 0.8), (25, 76, 0.7),
    (26, 74, 0.8), (28, 72, 0.9),
]  # fmt: skip
BASS = [
    (0, 48, 0.5), (2, 55, 0.4), (4, 53, 0.5), (6, 60, 0.4),
    (8, 55, 0.5), (10, 59, 0.4), (12, 48, 0.5), (14, 55, 0.4),
    (16, 48, 0.5), (18, 55, 0.4), (20, 53, 0.5), (22, 57, 0.4),
    (24, 55, 0.5), (26, 59, 0.4), (28, 48, 0.5),
]  # fmt: skip

# The overtones of a small metal tongue: ratio, strength, seconds to fade.
TONES = [(1.0, 1.0, 0.9), (2.0, 0.35, 0.5), (3.01, 0.12, 0.25), (5.4, 0.06, 0.1)]


def main() -> None:
    length = int(BEATS * BEAT * RATE)
    mix = [0.0] * length
    for beat, note, strength in MELODY + BASS:
        start = int(beat * BEAT * RATE)
        pitch = 440 * 2 ** ((note - 69) / 12)
        for i in range(int(RING * RATE)):
            t = i / RATE
            attack = min(1.0, t / 0.004)
            end = min(1.0, (RING - t) / 0.05)
            sound = sum(
                level * math.exp(-t / fade) * math.sin(2 * math.pi * pitch * ratio * t)
                for ratio, level, fade in TONES
            )
            # Notes that ring past the end go on at the start, so the loop has
            # no seam.
            mix[(start + i) % length] += strength * attack * end * sound
    peak = max(abs(value) for value in mix)
    samples = array.array("h", (round(value / peak * 0.9 * 32767) for value in mix))
    if sys.byteorder == "big":
        samples.byteswap()
    with wave.open(sys.argv[1], "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(samples.tobytes())


main()
