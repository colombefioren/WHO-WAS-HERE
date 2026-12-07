"""Synthesize the ward's dread layer: an undertone, water, and the building settling.

Run from the repository root with Python and ffmpeg:
    python3 tools/make_dread.py

Everything is generated from oscillators and filtered noise; nothing is sampled.
The sounds are kept distant and ambiguous on purpose: the ward is never loud.
"""

import math
import random
import subprocess
import tempfile
import wave
from array import array
from pathlib import Path

RATE = 22050
DEST = Path("assets/audio")
TAU = math.tau


class Noise:
    """White noise with two one-pole low-pass taps (bright and dark)."""

    def __init__(self, seed: int) -> None:
        self.rng = random.Random(seed)
        self.bright = 0.0
        self.dark = 0.0

    def step(self, bright_k: float = 0.06, dark_k: float = 0.004) -> tuple[float, float, float]:
        white = self.rng.uniform(-1, 1)
        self.bright += bright_k * (white - self.bright)
        self.dark += dark_k * (white - self.dark)
        return white, self.bright, self.dark


def write(name: str, samples: list[float], loop_fade: float = 0.03) -> None:
    peak = max(1e-6, max(abs(s) for s in samples))
    n = len(samples)
    edge = int(RATE * loop_fade)
    pcm = array("h")
    for i, s in enumerate(samples):
        fade = min(1.0, i / edge if edge else 1.0, (n - 1 - i) / edge if edge else 1.0)
        pcm.append(round(30000 * s / peak * fade))
    with tempfile.TemporaryDirectory() as tmp:
        source = Path(tmp) / "source.wav"
        with wave.open(str(source), "wb") as f:
            f.setparams((1, 2, RATE, 0, "NONE", ""))
            f.writeframes(pcm.tobytes())
        subprocess.run(
            ["ffmpeg", "-loglevel", "error", "-y", "-i", str(source), "-q:a", "4", str(DEST / f"{name}.ogg")],
            check=True,
        )


def undertone() -> None:
    """A slow, beating low drone that loops seamlessly every 32 seconds."""
    length = 32.0
    noise = Noise(11)
    out = []
    for i in range(int(RATE * length)):
        t = i / RATE
        # Whole cycles per loop keep the seam silent.
        swell = 0.55 + 0.45 * math.sin(TAU * t / length * 2) ** 2
        tone = (
            0.40 * math.sin(TAU * 41.0 * t)
            + 0.34 * math.sin(TAU * 43.0 * t + 0.6 * math.sin(TAU * t / length))
            + 0.12 * math.sin(TAU * 61.5 * t)
            + 0.07 * math.sin(TAU * 87.0 * t) * math.sin(TAU * t / length * 3) ** 2
        )
        _, _, dark = noise.step(0.05, 0.003)
        out.append(tone * swell * 0.6 + dark * 6.0 * (0.6 + 0.4 * swell))
    write("undertone", out, 0.0)


def drips() -> None:
    """Irregular drops into standing water, looping every 11 seconds."""
    length = 11.0
    rng = random.Random(7)
    times = sorted(rng.uniform(0.3, length - 0.6) for _ in range(9))
    noise = Noise(5)
    out = []
    for i in range(int(RATE * length)):
        t = i / RATE
        v = noise.step()[2] * 0.6
        for k, start in enumerate(times):
            d = t - start
            if 0 <= d < 0.25:
                pitch = 1250 + 420 * ((k * 37) % 5) / 5
                v += math.sin(TAU * pitch * d * (1 + 1.6 * d)) * math.exp(-d * 38) * (0.5 + 0.5 * ((k * 13) % 3) / 2)
        out.append(v)
    write("drips", out)


def groan() -> None:
    """Steel and concrete taking load: a slow bending tone with grit."""
    length = 4.6
    noise = Noise(23)
    phase = 0.0
    out = []
    for i in range(int(RATE * length)):
        t = i / RATE
        freq = 58 + 26 * math.sin(math.pi * t / length) + 4 * math.sin(TAU * 0.9 * t)
        phase += TAU * freq / RATE
        env = math.sin(math.pi * t / length) ** 1.5
        white, bright, dark = noise.step(0.03, 0.002)
        grit = bright * (0.5 + 0.5 * math.sin(TAU * 7.3 * t + 3 * math.sin(TAU * 0.7 * t)))
        body = math.sin(phase) * 0.5 + math.sin(phase * 2.01) * 0.22 + math.sin(phase * 3.03) * 0.1
        out.append((body * (0.7 + 0.3 * grit * 4) + grit * 1.4 + dark * 4) * env)
    write("groan", out, 0.08)


def knocks() -> None:
    """Three muffled knocks somewhere in the pipework, the last one late."""
    length = 2.4
    hits = [0.15, 0.62, 1.55]
    noise = Noise(31)
    out = []
    for i in range(int(RATE * length)):
        t = i / RATE
        _, bright, dark = noise.step(0.12, 0.01)
        v = 0.0
        for k, h in enumerate(hits):
            d = t - h
            if d >= 0:
                env = math.exp(-d * (26 if k < 2 else 18))
                v += (math.sin(TAU * (92 - 30 * d) * d) * 0.8 + dark * 9 + bright * 0.6) * env * (1 - 0.15 * k)
        out.append(v)
    write("knocks", out, 0.01)


def hinge() -> None:
    """A heavy door easing on a dry hinge, far off."""
    length = 3.2
    noise = Noise(47)
    phase = 0.0
    out = []
    for i in range(int(RATE * length)):
        t = i / RATE
        # Stick-slip: the hinge catches and releases in uneven pulses.
        stick = max(0.0, math.sin(TAU * (9 + 5 * t) * t + 2 * math.sin(TAU * 1.3 * t))) ** 6
        freq = 300 + 140 * math.sin(math.pi * t / length) + 30 * math.sin(TAU * 2.1 * t)
        phase += TAU * freq / RATE
        env = math.sin(math.pi * t / length) ** 2
        _, bright, dark = noise.step(0.2, 0.01)
        out.append((math.sin(phase) * 0.5 + math.sin(phase * 2.7) * 0.2 + bright) * stick * env + dark * 2 * env)
    write("hinge", out, 0.05)


def flies() -> None:
    """A few flies working over something on the floor, coming and going; loops every 9 s."""
    length = 9.0
    rng = random.Random(13)
    voices = [
        {"f": rng.uniform(160, 240), "vib": rng.uniform(4, 9), "cycles": c, "shift": s}
        for c, s in [(1, 0.0), (1, math.pi), (2, 0.0), (3, math.pi)]
    ]
    phases = [0.0] * len(voices)
    noise = Noise(61)
    out = []
    for i in range(int(RATE * length)):
        t = i / RATE
        v = 0.0
        for k, voice in enumerate(voices):
            # Each fly is only present for part of the loop, silent at the seam.
            env = max(0.0, math.sin(TAU * voice["cycles"] * t / length + voice["shift"])) ** 1.4
            drift = 0.05 * math.sin(TAU * voice["cycles"] * 2 * t / length + k)
            freq = voice["f"] * (1 + 0.025 * math.sin(TAU * voice["vib"] * t) + drift)
            phases[k] += TAU * freq / RATE
            ph = phases[k]
            wing = math.sin(ph) + 0.62 * math.sin(2 * ph + 0.3) + 0.44 * math.sin(3 * ph) + 0.3 * math.sin(4 * ph + 1) + 0.18 * math.sin(5 * ph)
            v += wing * env * (0.8 + 0.2 * math.sin(TAU * 3.1 * t + k))
        out.append(v * 0.3 + noise.step(0.3, 0.01)[1] * 0.05)
    write("flies", out, 0.02)


def main() -> None:
    DEST.mkdir(parents=True, exist_ok=True)
    undertone()
    drips()
    groan()
    knocks()
    hinge()
    flies()


if __name__ == "__main__":
    main()
