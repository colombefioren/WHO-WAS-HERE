"""Synthesize the scanner's beep and the memory sting as mono Ogg files.

The hand tools, radio and machinery are real recordings, fetched by
tools/fetch_recorded_sounds.py.

Run from the project root with Python, NumPy and ffmpeg:
    python tools/make_tool_sounds.py
Every effect is generated from noise and oscillators with a fixed seed, so the
output is reproducible and original.
"""
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

RATE = 22050
DEST = Path("assets/audio")
rng = np.random.default_rng(2604)


def time(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def lowpass(signal, cutoff):
    # One-pole smoothing: cheap, stable and dark enough for room sounds.
    k = 1 - np.exp(-2 * np.pi * cutoff / RATE)
    out = np.empty_like(signal)
    acc = 0.0
    for i, s in enumerate(signal):
        acc += k * (s - acc)
        out[i] = acc
    return out


def highpass(signal, cutoff):
    return signal - lowpass(signal, cutoff)


def click(t, at, width=0.004):
    return np.exp(-((t - at) / width) ** 2)


def write(name, samples, peak=0.86, loop=False):
    samples = samples - samples.mean()
    if not loop:
        # One-shots fade in and out over a few milliseconds; a loop must join itself cleanly.
        edge = int(RATE * 0.004)
        samples[:edge] *= np.linspace(0, 1, edge)
        samples[-edge:] *= np.linspace(1, 0, edge)
    samples = samples / max(1e-6, np.abs(samples).max()) * peak
    pcm = np.int16(samples * 32767)
    with tempfile.TemporaryDirectory() as tmp:
        source = Path(tmp) / "source.wav"
        with wave.open(str(source), "wb") as f:
            f.setparams((1, 2, RATE, 0, "NONE", ""))
            f.writeframes(pcm.tobytes())
        subprocess.run(
            ["ffmpeg", "-loglevel", "error", "-y", "-i", str(source), "-q:a", "5", str(DEST / f"{name}.ogg")],
            check=True,
        )


def beep():
    t = time(0.5)
    first = np.sin(2 * np.pi * 1320 * t) * ((t > 0.02) & (t < 0.16))
    second = np.sin(2 * np.pi * 1760 * t) * ((t > 0.22) & (t < 0.42))
    return lowpass(first + second, 5000) * 0.6 + click(t, 0.43, 0.003) * 0.5


def memory():
    t = time(3.6)
    swell = np.sin(np.pi * np.clip(t / 3.6, 0, 1)) ** 1.5
    chord = sum(np.sin(2 * np.pi * f * t + 0.3 * np.sin(2 * np.pi * 0.4 * t)) for f in (220, 261.6, 329.6, 440))
    shimmer = highpass(rng.normal(0, 1, t.size), 5000) * 0.25
    knock = sum(lowpass(rng.normal(0, 1, t.size), 250) * np.exp(-((t - at) / 0.05) ** 2) * 3 for at in (0.7, 1.15, 1.95, 2.35))
    return (chord * 0.18 + shimmer) * swell + knock * 0.5


EFFECTS = {
    "beep": beep,
    "memory": memory,
}

LOOPS = set()

if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    for name, make in EFFECTS.items():
        write(name, make(), loop=name in LOOPS)
        print("wrote", DEST / f"{name}.ogg")
