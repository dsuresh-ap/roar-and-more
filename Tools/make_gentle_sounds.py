"""Makes the soft sounds for animals that are quiet in real life, and the
dinosaurs' calls, which nobody can know. None of them is the animal's voice.

Sea and pond animals are built on real water: "Waves" by Dsw4, public domain,
https://commons.wikimedia.org/wiki/File:Waves.ogg, saved as a mono 44.1 kHz WAV.
Writes one .m4a per id and made.json, which says what each sound is.
Usage: python make_gentle_sounds.py WAVES.wav OUT_DIR   (needs numpy, and afconvert from macOS)
"""
import json
import pathlib
import subprocess
import sys
import tempfile
import wave

import numpy as np

RATE = 44100
LAKE = np.zeros(1)
rng = np.random.default_rng(7)


def clock(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def bell(n, peak=0.5):
    """Rises to 1 at `peak` (a fraction of the length) and falls back to 0."""
    x = np.linspace(0, 1, n)
    return np.sin(np.pi / 2 * np.where(x < peak, x / peak, (1 - x) / (1 - peak))) ** 2


def band(noise, low, high):
    f = np.fft.rfftfreq(len(noise), 1 / RATE)
    gain = 1 / np.sqrt(1 + (low / np.maximum(f, 1)) ** 6) / np.sqrt(1 + (f / high) ** 6)
    out = np.fft.irfft(np.fft.rfft(noise) * gain, len(noise))
    return out / (np.sqrt(np.mean(out**2)) + 1e-9)


def mix(seconds, *parts):
    """Lays (start, sound, loudness) parts over silence."""
    out = np.zeros(int(seconds * RATE))
    for start, sound, loud in parts:
        i = int(start * RATE)
        sound = sound[: max(0, len(out) - i)]
        out[i : i + len(sound)] += sound * loud
    return out


# Building blocks

def bubble(pitch, seconds=0.12):
    t = clock(seconds)
    f = pitch * (1 + 0.35 * t / seconds)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * 5 / seconds) * np.minimum(1, t / 0.006)


def bubbles(seconds, each, low, high, rising=False):
    n = int(seconds * each)
    starts = np.sort(rng.uniform(0, seconds - 0.2, n))
    parts = []
    for i, start in enumerate(starts):
        pitch = low * (high / low) ** (i / n if rising else rng.random())
        parts.append((start, bubble(pitch, rng.uniform(0.07, 0.17)), rng.uniform(0.3, 1)))
    return mix(seconds, *parts)


def swish(seconds, start, end, peak=0.45):
    """Soft, wide noise whose brightness glides from one pitch to another."""
    n = int(seconds * RATE)
    glide = np.geomspace(start, end, n)
    out = np.zeros(n)
    centres = np.geomspace(min(start, end) / 3, max(start, end) * 4, 9)
    for centre in centres:
        above = np.log2(centre / glide)
        # Falls away gently above the glide and more quickly below it.
        gain = np.exp(-np.where(above > 0, above * 0.9, -above * 1.3))
        out += band(rng.standard_normal(n), centre / 1.5, centre * 1.5) * gain
    # Water and air are never perfectly even.
    drift = np.interp(np.arange(n), np.linspace(0, n, max(4, int(seconds * 14))), rng.uniform(0.6, 1, max(4, int(seconds * 14))))
    return out * drift * bell(n, peak) * 0.25


def water(start, seconds, high=4000, peak=0.45):
    """A swell cut from the real water recording. A lower `high` sounds deeper."""
    i = int(start * RATE)
    out = band(LAKE[i : i + int(seconds * RATE)], 280, high)
    # Softens single loud slaps but keeps the lapping.
    return np.tanh(out / 3) * 3 * bell(len(out), peak) ** 0.8 * 0.3


def tap(pitch, seconds=0.09, wood=0.3):
    t = clock(seconds)
    body = np.sin(2 * np.pi * pitch * t) + wood * np.sin(2 * np.pi * pitch * 2.7 * t)
    return (body + 0.4 * band(rng.standard_normal(len(t)), pitch, pitch * 4)) * np.exp(-t * 7 / seconds) * np.minimum(1, t / 0.003)


def step(low, high, seconds=0.16):
    n = int(seconds * RATE)
    return band(rng.standard_normal(n), low, high) * bell(n, 0.18) * 0.4


def rustle(seconds, each, low=1500, high=5000):
    parts = [(s, step(low, high, rng.uniform(0.03, 0.11)), rng.uniform(0.2, 1)) for s in rng.uniform(0, seconds - 0.12, int(seconds * each))]
    return mix(seconds, *parts) * bell(int(seconds * RATE), 0.4) ** 0.5


def wings(seconds, beats, low, high):
    """Air pushed by wings, `beats` times a second."""
    t = clock(seconds)
    pulse = (0.5 - 0.5 * np.cos(2 * np.pi * beats * t)) ** 2
    return band(rng.standard_normal(len(t)), low, high) * pulse * bell(len(t), 0.4) ** 0.6 * 0.4


def hum_of_wings(seconds, pitch):
    t = clock(seconds)
    f = pitch * (1 + 0.03 * np.sin(2 * np.pi * 1.7 * t) + 0.02 * np.sin(2 * np.pi * 4.3 * t))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    return sum(np.sin(k * phase) / k**1.4 for k in range(1, 7)) * bell(len(t), 0.45) * 0.4


def voice(seconds, pitches, mouth=(420, 900), rough=0.0, breath=0.08, peak=0.3, flutter=0.0):
    """A throat: a low hum with harmonics, shaped by a mouth of two resonances.

    `pitches` are spread evenly over the call and joined smoothly."""
    t = clock(seconds)
    f = np.exp(np.interp(t / seconds, np.linspace(0, 1, len(pitches)), np.log(pitches)))
    kernel = np.hanning(int(0.08 * RATE))
    f = np.convolve(np.pad(f, len(kernel) // 2, mode="edge"), kernel / kernel.sum(), "same")[len(kernel) // 2 :][: len(t)]
    f = f * (1 + 0.012 * np.sin(2 * np.pi * 5 * t))
    phase = 2 * np.pi * np.cumsum(f) / RATE

    def through(freq):
        return sum(np.exp(-(np.log2(np.maximum(freq, 1) / m) ** 2) * 2.2) for m in mouth) + 0.05

    out = np.zeros(len(t))
    for k in range(1, 24):
        out += np.sin(k * phase + k * k * 0.7) * through(k * f) * k**-0.55 * (k * f < 5000)
    if rough:
        out *= 1 - rough * (0.5 + 0.5 * np.sin(phase / 2 + 1.5 * np.sin(2 * np.pi * 11 * t)))
    if flutter:
        out *= 1 - 0.75 * (0.5 + 0.5 * np.sin(2 * np.pi * flutter * t))
    air = band(rng.standard_normal(len(t)), mouth[0] * 0.8, mouth[-1] * 1.6)
    return (out / np.sqrt(np.mean(out**2)) + breath * air) * bell(len(t), peak) ** 0.7 * 0.3


def room(sound, wet=0.25, tail=0.5):
    """A little space around the sound, so nothing starts or stops sharply."""
    n = int(tail * RATE)
    echo = rng.standard_normal(n) * np.exp(-np.arange(n) / RATE * 9 / tail)
    echo = band(echo, 200, 2500) * np.exp(-np.arange(n) / RATE * 9 / tail)
    echo /= np.sqrt(np.sum(echo**2))
    size = len(sound) + n
    wash = np.fft.irfft(np.fft.rfft(sound, size) * np.fft.rfft(echo, size), size)
    return np.pad(sound, (0, n)) + wet * wash


def every(times, make, loud=lambda i: 1):
    return [(t, make(i), loud(i)) for i, t in enumerate(times)]


# Quiet animals. Each is a soft sound from where the animal lives.

QUIET = {
    # Ocean
    "sea_turtle": ("slow paddling through water", lambda: mix(3.6, (0, water(129, 1.7, 1500), 1), (1.6, water(132, 1.9, 1700), 0.9), (1.0, bubbles(1.8, 4, 500, 1100), 0.2))),
    "shark": ("a long, slow swell of water", lambda: mix(3.6, (0, water(150.5, 3.5, 1000, 0.6), 1))),
    "manta_ray": ("a wide, gliding swell", lambda: mix(4.0, (0, water(133.5, 3.9, 1500, 0.35), 1), (2.2, bubbles(1.4, 3, 700, 1300), 0.12))),
    "octopus": ("a squirt of water and wobbly bubbles", lambda: mix(3.0, (0, water(147.2, 0.8, 4000, 0.2), 1.1), (0.4, water(135, 2.5, 1400), 0.5), (0.5, bubbles(2.2, 7, 320, 800), 0.4))),
    "squid": ("three quick squirts of water", lambda: mix(3.0, *every((0, 0.8, 1.6), lambda i: water((141, 147.2, 162)[i], 0.75, 4000, 0.2)), (1.9, bubbles(1.0, 6, 700, 1500), 0.2))),
    "clownfish": ("tiny bubbles and lapping water", lambda: mix(2.8, (0, water(138, 2.7, 2600), 0.7), (0.1, bubbles(2.4, 8, 900, 2000), 0.4))),
    "seahorse": ("small bubbles, going up", lambda: mix(2.8, (0, water(143, 2.7, 1500), 0.45), (0, bubbles(2.5, 5, 700, 1700, rising=True), 0.6))),
    "pufferfish": ("a rush of bubbles, puffing up", lambda: mix(2.8, (0, water(136.5, 2.6, 2600, 0.7), 0.7), (0, bubbles(2.4, 18, 350, 1200, rising=True), 0.4))),
    "jellyfish": ("slow, soft pulses of water", lambda: mix(4.2, *every((0, 1.3, 2.6), lambda i: water((146, 148.5, 154)[i], 1.5, 1100, 0.4), lambda i: 1 - 0.12 * i))),
    "starfish": ("little waves on the shore", lambda: mix(4.2, (0, water(158, 4.1, 8000, 0.4), 1))),
    "crab": ("tiny feet tapping by the waves", lambda: mix(3.0, (0, water(128, 2.9, 8000), 0.7), *every(np.cumsum(rng.uniform(0.07, 0.17, 18)), lambda i: tap(rng.uniform(900, 1500), 0.05), lambda i: rng.uniform(0.25, 0.6)))),
    "hermit_crab": ("a shell knocking on pebbles", lambda: mix(3.0, (0, water(155.5, 2.9, 8000), 0.7), *every((0.1, 0.45, 0.62, 1.1, 1.5, 1.66, 2.1), lambda i: tap((620, 760, 700, 640, 800, 720, 600)[i], 0.1, 0.5), lambda i: 0.6))),
    "lobster": ("slow claw clicks under the water", lambda: mix(3.0, (0, water(159, 2.9, 1300), 0.8), *every((0.1, 0.34, 1.1, 1.32, 2.1), lambda i: tap((420, 520, 440, 540, 430)[i], 0.12, 0.45), lambda i: 0.7))),
    # River and pond
    "platypus": ("a small splash and bubbles", lambda: mix(3.0, (0, water(147.2, 0.9, 8000, 0.2), 1), (0.5, water(150, 2.4, 3500), 0.7), (0.6, bubbles(2.1, 8, 450, 1200), 0.35))),
    "turtle": ("a plop into the pond", lambda: mix(3.0, (0.05, bubble(340, 0.24), 0.8), (0.06, water(147.0, 1.1, 8000, 0.15), 0.9), (0.8, water(161, 2.0, 7000, 0.3), 0.6))),
    "dragonfly": ("thin wings over a pond", lambda: mix(3.0, (0, water(143, 2.9, 7000), 0.5), (0, hum_of_wings(1.3, 105), 0.7), (1.5, hum_of_wings(1.2, 118), 0.6), (0, wings(2.8, 26, 900, 3000), 0.25))),
    "salamander": ("wet little footsteps by a stream", lambda: mix(3.2, (0, water(130, 3.1, 8000), 0.8), *every((0.2, 0.62, 1.1, 1.5, 2.0, 2.42), lambda i: step(500, 1700, 0.14), lambda i: 0.7))),
    "pelican": ("big wings, then feet on the water", lambda: mix(3.8, (0, wings(2.3, 2.6, 250, 1100), 1.2), (2.1, water(133, 1.6, 8000, 0.2), 1))),
    # City
    "butterfly": ("soft, fluttering wings", lambda: mix(2.6, (0, wings(1.2, 11, 700, 2200), 1), (1.4, wings(1.1, 12, 700, 2200), 0.8))),
    "ladybug": ("a tiny whirr of wings", lambda: mix(2.2, (0, hum_of_wings(0.8, 165), 0.8), (1.0, hum_of_wings(1.1, 180), 1))),
    "snail": ("leaves rustling, very slowly", lambda: mix(3.6, (0, rustle(3.5, 16, 1400, 4200), 1), (0.3, swish(2.8, 700, 1200), 0.2))),
    # Dry places
    "scorpion": ("tiny feet on dry sand", lambda: mix(2.4, *every(np.cumsum(rng.uniform(0.05, 0.13, 20)), lambda i: step(1800, 5000, 0.05), lambda i: rng.uniform(0.5, 1)))),
    "gila_monster": ("a slow shuffle through sand", lambda: mix(3.2, *every((0.05, 0.75, 1.5, 2.2), lambda i: swish(0.6, 1100, 1900, 0.35)))),
    "bearded_dragon": ("a quick scurry over sand", lambda: mix(2.6, *every(np.r_[np.arange(0.05, 0.8, 0.085), np.arange(1.5, 2.3, 0.085)], lambda i: step(1200, 3600, 0.08), lambda i: 0.8))),
    "tortoise": ("slow, heavy steps in dry grass", lambda: mix(3.6, *every((0.1, 0.95, 1.8, 2.65), lambda i: step(350, 1300, 0.3), lambda i: 1.2), (0, rustle(3.4, 9, 1500, 4000), 0.4))),
    "jackrabbit": ("soft, quick hops", lambda: mix(2.6, *every((0.05, 0.17, 0.75, 0.87, 1.45, 1.57, 2.1), lambda i: step(300, 1200, 0.13), lambda i: 1.1 if i % 2 else 0.8))),
    "oryx": ("hooves walking on hard ground", lambda: mix(3.0, *every((0.1, 0.55, 1.0, 1.45, 1.9, 2.35), lambda i: tap((330, 380)[i % 2], 0.12, 0.5) + 0.0, lambda i: 0.9))),
    # Trees
    "iguana": ("claws climbing on bark", lambda: mix(2.8, *every((0.1, 0.32, 0.9, 1.12, 1.75, 1.97), lambda i: step(1000, 3800, 0.13)), (0.2, rustle(2.4, 10, 1800, 5000), 0.4))),
    "chameleon": ("a branch swaying, leaf by leaf", lambda: mix(3.4, (0, rustle(1.5, 18, 1300, 4000), 0.9), (1.7, rustle(1.6, 18, 1300, 4000), 0.8), (0, swish(3.2, 600, 1000), 0.25))),
    # Farm, snow and mountains
    "rabbit": ("nibbling, then two soft hops", lambda: mix(2.8, *every(np.arange(0.05, 1.5, 0.15), lambda i: step(1500, 4200, 0.07), lambda i: 0.6), *every((1.85, 2.3), lambda i: step(300, 1200, 0.16), lambda i: 1.2))),
    "arctic_hare": ("hops in soft snow", lambda: mix(3.0, *every((0.05, 0.75, 1.45, 2.15), lambda i: step(700, 2600, 0.3), lambda i: 1))),
    "mountain_goat": ("hooves stepping on rock", lambda: mix(2.8, *every((0.1, 0.42, 0.95, 1.27, 1.9, 2.2), lambda i: tap((720, 860, 760)[i % 3], 0.08, 0.5), lambda i: 0.8), (0.5, rustle(1.8, 6, 1500, 3500), 0.3))),
    "condor": ("great wings in the wind", lambda: mix(3.8, (0, wings(2.6, 1.5, 200, 900), 1.3), (1.0, swish(2.8, 450, 1000, 0.6), 0.6))),
}

# Dinosaurs and their neighbours. Living relatives hum, coo and rumble with
# their mouths shut, so these do too. They are soft guesses, not roars.

DINOSAURS = {
    "t_rex": ("a deep, closed-mouth rumble", lambda: mix(3.4, (0, voice(3.2, (62, 74, 70, 56), (320, 700), rough=0.5, flutter=9), 1))),
    "triceratops": ("a low grunt and a huff", lambda: mix(2.8, (0, voice(0.9, (95, 120, 88), (380, 820), rough=0.35), 1), (1.05, voice(1.1, (100, 128, 84), (380, 820), rough=0.35), 1), (2.1, swish(0.6, 1100, 600, 0.25), 0.5))),
    "stegosaurus": ("a slow, humming moo", lambda: mix(3.2, (0, voice(3.0, (105, 130, 138, 110), (340, 760), breath=0.12), 1))),
    "brachiosaurus": ("a long call, like a faraway horn", lambda: mix(4.2, (0, voice(4.0, (110, 165, 172, 165, 120), (330, 660), peak=0.4), 1))),
    "ankylosaurus": ("a grumble and a thump", lambda: mix(3.0, (0, voice(1.7, (82, 92, 76), (360, 780), rough=0.45, flutter=13), 1), (1.95, tap(150, 0.35, 0.6), 1.2))),
    "pachycephalosaurus": ("three short honks", lambda: mix(2.4, *every((0, 0.65, 1.3), lambda i: voice(0.5, (170, 215, 180), (520, 1100), rough=0.2)))),
    "edmontosaurus": ("a hollow, trumpeting call", lambda: mix(3.2, (0, voice(1.2, (150, 225, 220), (480, 950)), 1), (1.3, voice(1.8, (225, 270, 262, 170), (480, 950)), 1))),
    "deinonychus": ("quiet chirps and a purr", lambda: mix(2.8, *every((0, 0.36, 0.72), lambda i: voice(0.26, (420, 640, 480), (900, 1900))), (1.2, voice(1.4, (190, 210, 170), (700, 1400), flutter=22), 0.9))),
    "therizinosaurus": ("a soft double coo", lambda: mix(3.0, (0, voice(1.1, (210, 260, 215), (420, 700)), 1), (1.3, voice(1.5, (215, 250, 185), (420, 700)), 1))),
    "allosaurus": ("a slow, growly breath", lambda: mix(3.0, (0, voice(1.9, (88, 108, 80), (420, 900), rough=0.5, breath=0.35), 1), (1.9, swish(1.0, 900, 450, 0.3), 0.6))),
    "plateosaurus": ("a sleepy hum", lambda: mix(2.8, (0, voice(2.6, (140, 158, 150, 126), (380, 720), breath=0.15), 1))),
    "archaeopteryx": ("a small, chattering song", lambda: mix(2.6, *every((0, 0.22, 0.44, 0.66, 1.2, 1.42, 1.64), lambda i: voice(0.18, (560, 820, 620) if i % 3 else (700, 900, 760), (1300, 2300))))),
    "pteranodon": ("a creaky call and a wing beat", lambda: mix(3.2, (0, voice(0.7, (260, 340, 280), (900, 1700), rough=0.3), 1), (0.85, voice(0.7, (270, 330, 250), (900, 1700), rough=0.3), 0.9), (1.7, wings(1.4, 2.4, 300, 1200), 1.2))),
    "plesiosaurus": ("a hum under the water", lambda: mix(3.6, (0, voice(3.0, (170, 235, 205, 150), (330, 620)), 1), (0.6, bubbles(2.8, 6, 500, 1200), 0.3))),
    "ichthyosaurus": ("clicks, bubbles and a gentle whistle", lambda: mix(3.0, *every(np.arange(0.05, 0.85, 0.09), lambda i: tap(1500, 0.03, 0.2), lambda i: 0.5), (1.0, voice(1.2, (520, 760, 610), (700, 1300)), 0.9), (0.9, bubbles(1.9, 7, 700, 1500), 0.3))),
}


def finish(sound, outdoors):
    """Evens out loudness and keeps peaks well below full."""
    # Water with an echo sounds like a bathroom, so it gets none.
    sound = np.pad(sound, (0, int(0.1 * RATE))) if outdoors else room(sound)
    sound = sound * np.minimum(1, np.arange(len(sound)) / (0.015 * RATE)) * np.minimum(1, np.arange(len(sound))[::-1] / (0.2 * RATE))
    size = int(0.4 * RATE)
    power = np.convolve(sound**2, np.ones(size) / size, "same")
    loud = np.sqrt(np.mean(power[power > power.max() * 0.1]))
    sound = sound / loud * 10 ** (-24 / 20)
    return np.tanh(sound / 0.6) * 0.6


if __name__ == "__main__":
    with wave.open(sys.argv[1]) as f:
        LAKE = np.frombuffer(f.readframes(f.getnframes()), "<i2") / 32768
    out = pathlib.Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    made = {}
    with tempfile.TemporaryDirectory() as scratch:
        for kind, sounds in (("quiet", QUIET), ("dinosaur", DINOSAURS)):
            for id, (words, make) in sounds.items():
                rng = np.random.default_rng(sum(map(ord, id)))
                parts = (make.__code__, *make.__code__.co_consts)
                wet = any("water" in getattr(part, "co_names", ()) for part in parts)
                file = pathlib.Path(scratch) / f"{id}.wav"
                with wave.open(str(file), "wb") as f:
                    f.setnchannels(1)
                    f.setsampwidth(2)
                    f.setframerate(RATE)
                    f.writeframes((finish(make(), wet) * 32767).astype("<i2").tobytes())
                subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b", "96000", file, out / f"{id}.m4a"], check=True)
                made[id] = {"kind": kind, "words": words, "water": wet}
    (out / "made.json").write_text(json.dumps(made, indent=1) + "\n")
    print(len(made), "sounds")
