"""Synthesize the ward's dread layer: the undertone beneath everything.

Run from the repository root with Python and ffmpeg:
    python3 tools/make_dread.py

Everything is generated from oscillators and filtered noise; nothing is sampled.
The dripping water, flies and the building's groans, knocks and hinge are real recordings,
fetched by tools/fetch_recorded_sounds.py.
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


def main() -> None:
    DEST.mkdir(parents=True, exist_ok=True)
    undertone()


if __name__ == "__main__":
    main()
