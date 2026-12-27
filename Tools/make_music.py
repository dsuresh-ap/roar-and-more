"""Composes "Quiet meadow", the app's background music.

Slow pads and a few soft plucked notes from one five-note scale, with long
rests. It fades to silence at both ends, so looping it has no audible seam.
Usage: python make_music.py out.wav   (needs numpy)
"""
import sys
import wave

import numpy as np

RATE = 44100
BEAT = 60 / 50
CHORDS = [  # MIDI notes, eight beats each
    (41, 53, 57, 60, 67), (38, 53, 57, 60, 65), (46, 53, 58, 62, 65), (48, 52, 55, 60, 67),
    (41, 53, 57, 60, 69), (45, 52, 57, 60, 64), (46, 53, 58, 62, 69), (41, 53, 57, 60, 65),
]
SCALE = [60, 62, 65, 67, 69, 72, 74, 77]


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def pad(note, seconds):
    t = np.arange(int(seconds * RATE)) / RATE
    tone = sum(np.sin(2 * np.pi * hz(note) * d * t + p) for d, p in ((0.9985, 0), (1.0, 1.3), (1.0015, 2.1)))
    tone += 0.18 * np.sin(2 * np.pi * hz(note) * 2 * t)
    swell = np.minimum(1, t / 3.2) * np.minimum(1, (seconds - t) / 3.6)
    return tone * np.sin(swell * np.pi / 2) ** 2


def pluck(note, seconds=4.5):
    t = np.arange(int(seconds * RATE)) / RATE
    f = hz(note)
    tone = np.sin(2 * np.pi * f * t) + 0.22 * np.sin(4 * np.pi * f * t) * np.exp(-3 * t) + 0.05 * np.sin(8 * np.pi * f * t) * np.exp(-7 * t)
    return tone * np.exp(-1.25 * t) * np.minimum(1, t / 0.018) * np.minimum(1, (seconds - t) / 0.4)


def add(track, start, sound, left, right):
    i = int(start * RATE)
    sound = sound[: track.shape[1] - i]
    track[0, i : i + len(sound)] += sound * left
    track[1, i : i + len(sound)] += sound * right


def compose():
    rng = np.random.default_rng(12)
    rounds = 2
    length = (len(CHORDS) * rounds * 8 + 6) * BEAT
    dry = np.zeros((2, int(length * RATE)))
    step = 3
    for bar in range(len(CHORDS) * rounds):
        chord = CHORDS[bar % len(CHORDS)]
        start = bar * 8 * BEAT
        for i, note in enumerate(chord):
            pan = 0.5 + 0.12 * (i - 2)
            add(dry, start, pad(note, 8 * BEAT + 3.4), 0.034 * (1 - pan) * 2, 0.034 * pan * 2)
        # Small steps up and down the scale, resting about half the time.
        for beat in (0, 1.5, 3, 4, 5.5, 7):
            if rng.random() < 0.46:
                step += int(rng.choice([-2, -1, -1, 1, 1, 2]))
                step = -step if step < 0 else 2 * (len(SCALE) - 1) - step if step >= len(SCALE) else step
                pan = rng.uniform(0.35, 0.65)
                loud = rng.uniform(0.08, 0.13)
                add(dry, start + beat * BEAT + rng.uniform(0, 0.03), pluck(SCALE[step]), loud * (1 - pan) * 2, loud * pan * 2)
    # A soft room: noise that dies away over three seconds, darkened.
    n = int(3 * RATE)
    size = 1 << int(np.ceil(np.log2(dry.shape[1] + n)))
    freqs = np.fft.rfftfreq(size, 1 / RATE)
    out = np.zeros_like(dry)
    for c in range(2):
        room = rng.standard_normal(n) * np.exp(-np.arange(n) / RATE * 2.1)
        room /= np.sqrt(np.sum(room**2))
        spectrum = np.fft.rfft(dry[c], size)
        wet = np.fft.irfft(spectrum * np.fft.rfft(room, size) / (1 + (freqs / 1800) ** 2), size)[: dry.shape[1]]
        out[c] = np.fft.irfft(np.fft.rfft(dry[c] + 0.5 * wet, size) / (1 + (freqs / 3200) ** 4) ** 0.5, size)[: dry.shape[1]]
    t = np.arange(out.shape[1]) / RATE
    out *= np.minimum(1, t / 3) * np.clip((t[-1] - t) / 6, 0, 1)
    return out / np.abs(out).max() * 0.6


if __name__ == "__main__":
    music = compose()
    with wave.open(sys.argv[1], "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((music.T * 32767).astype("<i2").tobytes())
