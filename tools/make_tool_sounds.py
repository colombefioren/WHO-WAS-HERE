"""Synthesize the ward's hand-tool, radio and machinery effects as mono Ogg files.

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


def ring(t, freq, decay, start=0.0):
    # A struck metal partial that starts at `start` seconds.
    local = np.clip(t - start, 0, None)
    return np.where(t >= start, np.sin(2 * np.pi * freq * local) * np.exp(-decay * local), 0)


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


def pickup():
    t = time(0.42)
    cloth = lowpass(rng.normal(0, 1, t.size), 1400) * np.exp(-((t - 0.12) / 0.09) ** 2)
    tap = ring(t, 1870, 60, 0.21) * 0.35 + ring(t, 2730, 80, 0.215) * 0.2
    return cloth * 1.6 + tap


def unscrew():
    t = time(1.45)
    out = np.zeros_like(t)
    for i, at in enumerate([0.08, 0.36, 0.63, 0.9, 1.14]):
        grind = highpass(rng.normal(0, 1, t.size), 900) * np.exp(-((t - at - 0.06) / 0.05) ** 2) * 0.5
        out += grind + ring(t, 2300 + 140 * i, 45, at) * 0.5 + ring(t, 3410 + 90 * i, 70, at) * 0.25
    # The last screw drops onto the floor.
    out += ring(t, 4100, 25, 1.31) * 0.4 + ring(t, 2950, 30, 1.36) * 0.25
    return out


def latch():
    t = time(0.95)
    thump = lowpass(rng.normal(0, 1, t.size), 220) * np.exp(-t * 14) * 3
    body = ring(t, 96, 9) * 0.9 + ring(t, 141, 12) * 0.5
    clank = ring(t, 1210, 22, 0.012) * 0.45 + ring(t, 1980, 30, 0.012) * 0.25
    return thump + body + clank


def smash():
    t = time(1.7)
    burst = highpass(rng.normal(0, 1, t.size), 2500) * np.exp(-t * 9) * 1.4
    impact = lowpass(rng.normal(0, 1, t.size), 300) * np.exp(-t * 25) * 2.5
    shards = np.zeros_like(t)
    for _ in range(46):
        at = 0.03 + rng.exponential(0.28)
        shards += ring(t, rng.uniform(2600, 7200), rng.uniform(40, 90), at) * rng.uniform(0.08, 0.3)
    return burst + impact + shards


def pry():
    t = time(1.9)
    sweep = 70 + 55 * t + 18 * np.sin(2 * np.pi * 3.1 * t)
    phase = np.cumsum(sweep) / RATE * 2 * np.pi
    groan = (np.sin(phase) + 0.45 * np.sign(np.sin(2 * phase))) * 0.35
    scrape = lowpass(highpass(rng.normal(0, 1, t.size), 700), 3200) * (0.5 + 0.5 * np.sin(2 * np.pi * 7 * t) ** 2)
    envelope = np.clip(t / 0.15, 0, 1) * np.exp(-np.clip(t - 1.45, 0, None) * 9)
    give = ring(t, 180, 10, 1.5) * 1.2 + lowpass(rng.normal(0, 1, t.size), 400) * np.exp(-np.clip(t - 1.5, 0, None) * 20) * (t > 1.5)
    return (groan + scrape * 0.6) * envelope + give


def buzz():
    t = time(1.25)
    tone = np.sign(np.sin(2 * np.pi * 176 * t)) * 0.4 + np.sin(2 * np.pi * 352 * t) * 0.3
    gate = ((t > 0.05) & (t < 0.42)) | ((t > 0.62) & (t < 1.05))
    return lowpass(tone * gate, 2600) + highpass(rng.normal(0, 0.05, t.size), 3000) * gate


def squelch():
    t = time(0.4)
    hiss = highpass(rng.normal(0, 1, t.size), 1800) * np.exp(-((t - 0.13) / 0.11) ** 2) * 0.55
    key = click(t, 0.01, 0.002) * 1.2 + click(t, 0.3, 0.003) * 0.8
    return hiss + key


def generator():
    t = time(4.6)
    speed = np.clip(t / 2.6, 0, 1) ** 1.6
    phase = np.cumsum(9 + 21 * speed) / RATE * 2 * np.pi
    chug = (np.sin(phase) * 0.6 + np.sign(np.sin(phase)) * 0.25) * (0.4 + 0.6 * speed)
    whine_phase = np.cumsum(140 + 260 * speed) / RATE * 2 * np.pi
    whine = np.sin(whine_phase) * 0.12 * speed
    rumble = lowpass(rng.normal(0, 1, t.size), 160) * (0.8 + speed)
    crank = sum(ring(t, 300, 35, at) * 0.4 for at in (0.05, 0.32, 0.55))
    tail = np.clip((4.6 - t) / 0.6, 0, 1)
    return (lowpass(chug, 900) + whine + rumble * 0.6 + crank) * tail


def engine():
    # The generator running steadily. Every partial completes whole cycles in three seconds,
    # and the noise's tail is crossfaded into its head, so the clip loops without a seam.
    length, overlap = 3.0, 0.3
    t = time(length + overlap)
    chug_phase = 2 * np.pi * 30 * t
    chug = np.sin(chug_phase) * 0.6 + np.sign(np.sin(chug_phase)) * 0.25
    knock = np.sin(2 * np.pi * 15 * t) ** 8 * 0.35
    whine = np.sin(2 * np.pi * 400 * t) * 0.1
    rumble = lowpass(rng.normal(0, 1, t.size), 160)
    sound = lowpass(chug, 900) + knock + whine + rumble * 0.9
    cut, blend = int(RATE * length), int(RATE * overlap)
    head = sound[:cut].copy()
    head[:blend] = sound[:blend] * np.linspace(0, 1, blend) + sound[cut:cut + blend] * np.linspace(1, 0, blend)
    return head


def spark():
    t = time(1.1)
    crack = highpass(rng.normal(0, 1, t.size), 1500) * np.exp(-t * 30) * 2
    hum = np.sign(np.sin(2 * np.pi * 50 * t)) * np.exp(-t * 4) * 0.35 * (t > 0.03)
    sizzle = highpass(rng.normal(0, 1, t.size), 3500) * (rng.random(t.size) < 0.04) * np.exp(-t * 3) * 1.5
    thump = lowpass(rng.normal(0, 1, t.size), 180) * np.exp(-t * 18) * 2
    return crack + hum + sizzle + thump


def beep():
    t = time(0.5)
    first = np.sin(2 * np.pi * 1320 * t) * ((t > 0.02) & (t < 0.16))
    second = np.sin(2 * np.pi * 1760 * t) * ((t > 0.22) & (t < 0.42))
    return lowpass(first + second, 5000) * 0.6 + click(t, 0.43, 0.003) * 0.5


def drawer():
    t = time(1.05)
    roll = lowpass(highpass(rng.normal(0, 1, t.size), 400), 2200) * np.clip(t / 0.05, 0, 1) * (t < 0.72)
    rattle = np.sin(2 * np.pi * 37 * t) ** 8 * 0.5
    stop = ring(t, 860, 28, 0.74) * 0.8 + ring(t, 1430, 40, 0.74) * 0.4 + lowpass(rng.normal(0, 1, t.size), 300) * np.exp(-np.clip(t - 0.74, 0, None) * 30) * (t > 0.74) * 1.5
    return roll * (0.6 + rattle) + stop


def memory():
    t = time(3.6)
    swell = np.sin(np.pi * np.clip(t / 3.6, 0, 1)) ** 1.5
    chord = sum(np.sin(2 * np.pi * f * t + 0.3 * np.sin(2 * np.pi * 0.4 * t)) for f in (220, 261.6, 329.6, 440))
    shimmer = highpass(rng.normal(0, 1, t.size), 5000) * 0.25
    knock = sum(lowpass(rng.normal(0, 1, t.size), 250) * np.exp(-((t - at) / 0.05) ** 2) * 3 for at in (0.7, 1.15, 1.95, 2.35))
    return (chord * 0.18 + shimmer) * swell + knock * 0.5


def alarm():
    t = time(2.6)
    pitch = np.where((t * 2.5) % 1 < 0.5, 660, 520)
    phase = np.cumsum(pitch) / RATE * 2 * np.pi
    siren = (np.sign(np.sin(phase)) * 0.3 + np.sin(phase) * 0.4) * np.clip((2.6 - t) / 0.4, 0, 1)
    return lowpass(siren, 3000)


EFFECTS = {
    "pickup": pickup,
    "unscrew": unscrew,
    "latch": latch,
    "smash": smash,
    "pry": pry,
    "buzz": buzz,
    "squelch": squelch,
    "generator": generator,
    "spark": spark,
    "beep": beep,
    "drawer": drawer,
    "memory": memory,
    "alarm": alarm,
    "engine": engine,
}

LOOPS = {"engine"}

if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    for name, make in EFFECTS.items():
        write(name, make(), loop=name in LOOPS)
        print("wrote", DEST / f"{name}.ogg")
