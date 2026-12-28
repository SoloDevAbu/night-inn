#!/usr/bin/env python3
"""Makes the sounds that the emulator tests play to the detector.

Both are artificial, so the repository holds nobody's voice or sleep. Needs
numpy, scipy and the program espeak-ng. Usage: tool/make_test_sounds.py
"""

import subprocess
import tempfile
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import lfilter, resample_poly

RATE = 16_000
FOLDER = Path(__file__).parent.parent / "android/src/androidTest/assets/sounds"


def snoring(seconds: int = 12, pitch: float = 60) -> np.ndarray:
    """A fluttering throat, heard through a mouth, once in each slow breath."""
    random = np.random.default_rng(0)
    sound = np.zeros(seconds * RATE)
    size = int(1.5 * RATE)
    time = np.arange(size) / RATE
    for start in np.arange(0.5, seconds - 1.5, 3.5):
        wobble = random.standard_normal(size).cumsum() / 200
        flutter = pitch * (1 + 0.15 * np.sin(2 * np.pi * 0.7 * time) + 0.05 * wobble)
        beats = np.diff(np.floor(np.cumsum(flutter) / RATE), prepend=0) > 0
        air = 3 * beats * (1 + 0.4 * random.standard_normal(size))
        air += 0.12 * random.standard_normal(size)
        snore = np.zeros(size)
        for center, width, level in (
            (250, 120, 1),
            (600, 200, 0.7),
            (1200, 300, 0.35),
            (2400, 500, 0.15),
        ):
            r = np.exp(-np.pi * width / RATE)
            poles = [1, -2 * r * np.cos(2 * np.pi * center / RATE), r * r]
            snore += level * lfilter([1 - r], poles, air)
        at = int(start * RATE)
        sound[at : at + size] += snore * np.sin(np.pi * time / 1.5) ** 0.7
    return 0.1 * sound / np.abs(sound).max() + 0.001 * random.standard_normal(len(sound))


def talking() -> np.ndarray:
    words = "No, the purple sandwich is not mine. Put the ladder back in the soup."
    with tempfile.TemporaryDirectory() as folder:
        file = Path(folder) / "talk.wav"
        command = ["espeak-ng", "-v", "en-gb+f3", "-s", "130", "-w", str(file), words]
        subprocess.run(command, check=True)
        rate, samples = wavfile.read(file)
    assert rate == 22_050
    return 0.1 * resample_poly(samples / 32_768, 320, 441)


for name, sound in {"snoring": snoring(), "talking": talking()}.items():
    FOLDER.mkdir(parents=True, exist_ok=True)
    wavfile.write(FOLDER / f"{name}.wav", RATE, (sound * 32_767).astype(np.int16))
