"""Synthesize the story's own recordings: the tape tones, Mara's humming, the recall and the coda.

Run from the project root with Python and ffmpeg. The weather, the building and the
footsteps are real recordings now, fetched by tools/fetch_recorded_sounds.py.
"""
import math
import random
import subprocess
import wave
import tempfile
from pathlib import Path
from array import array

RATE = 22050
DEST = Path("assets/audio")
DEST.mkdir(parents=True, exist_ok=True)

def render(name, duration, fn):
    rng = random.Random(1974)
    samples = array("h")
    state = [0.0, 0.0]
    for i in range(round(RATE * duration)):
        t = i / RATE
        a = rng.uniform(-1, 1)
        state[0] += 0.034 * (a - state[0])
        state[1] += 0.002 * (a - state[1])
        fade = min(1, t * 8, (duration-t) * 8)
        samples.append(round(31000 * max(-1, min(1, fn(t, a, *state))) * fade))
    with tempfile.TemporaryDirectory() as tmp:
        source = Path(tmp) / "source.wav"
        with wave.open(str(source), "wb") as f:
            f.setparams((1, 2, RATE, 0, "NONE", ""))
            f.writeframes(samples.tobytes())
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(source), "-q:a", "4", str(DEST / (name+".ogg"))], check=True)

sin = math.sin
tau = math.tau

# The knocks the sea makes in the duct, as offsets from the first, and how long each rings.
# Mara hums them back to the same uneven rhythm.
KNOCKS = [0.0, 0.8, 1.85, 3.6]
HELD = [0.62, 0.9, 1.5, 1.35]
# Her tune, as MIDI notes: G4, B-flat 4, A4, then down to D4, a small lullaby in a minor key.
TUNE = [67, 70, 69, 62]
# Her first try: the third note sags flat and the last one lands too high, before she finds it.
FIRST_TRY = [67, 70, 68.35, 63.4]


def hum(starts, notes, duration, child=True, seed=6):
    """A closed-mouth hum, sample by sample: a voice's harmonics shaped by the nasal resonance
    of a hum, gliding from note to note, with a vibrato that grows on held notes, a slight
    scoop up into each note, a wandering pitch and a little breath."""
    rng = random.Random(seed)
    out = []
    pitch = notes[0][0] - 1.5
    phase = 0.0
    drift = 0.0
    breath = 0.0
    nasal = 290.0 if child else 240.0
    shake = .32 if child else .2
    harmonics = 14
    for i in range(round(RATE * duration)):
        t = i / RATE
        level = 0.0
        target = None
        since = 0.0
        for begin, phrase in zip(starts, notes):
            for at, length, midi in zip(KNOCKS, HELD, phrase):
                k = t - (begin + at)
                if k < 0:
                    continue
                if k < length + .14:
                    rise = min(1.0, k / .06)
                    fall = 1.0 if k < length else max(0.0, 1 - (k - length) / .14)
                    level = max(level, rise * fall * (1 - .18 * k / (length + .14)))
                    target, since = midi, k
        if target is not None:
            # Glides between notes, and leans in from a little below each new one.
            pitch += (target - pitch) * (1 - math.exp(-1 / (RATE * .045)))
            scoop = -.55 * math.exp(-since / .07)
            vibrato = shake * min(1.0, max(0.0, since - .25) / .4) * sin(tau * 5.3 * t)
        else:
            scoop = vibrato = 0.0
        drift += (rng.uniform(-1, 1) - drift) * .0006
        wow = 1 + .0035 * sin(tau * .7 * t)
        f0 = 440 * 2 ** ((pitch + scoop + vibrato + drift * 1.4 - 69) / 12) * wow
        phase += tau * f0 / RATE
        voice = 0.0
        for k in range(1, harmonics + 1):
            f = f0 * k
            if f > 5200:
                break
            gain = (math.exp(-((f - nasal) / 240) ** 2) + .14 * math.exp(-((f - 2250) / 420) ** 2)
                    + .3 * math.exp(-f / 850)) / k ** .7
            voice += gain * sin(k * phase + k * .7)
        breath += (rng.uniform(-1, 1) - breath) * .25
        out.append(level * (voice * .34 + breath * .03))
    return out


def tape(t,a,p,q):
    return a*.018 + p*(.25+.25*sin(t*1.8))


# Mara's tape: the sea knocks four times in the duct, she hums them back a little off, then right.
TAPE_LENGTH = 12.6
MARA = hum([4.0, 8.0], [FIRST_TRY, TUNE], TAPE_LENGTH)
def mara_tape(t,a,p,q):
    peaks = sum(math.exp(-((t-.35-s)/.2)**2) for s in KNOCKS)
    return tape(t,a,p,q) + (p*2.2+q*2.8)*.6*peaks + MARA[min(len(MARA)-1, int(t*RATE))]
render("room_tone", TAPE_LENGTH, mara_tape)
# What Paloma hears as she wakes: the same child, a little off, then right, far away.
FAR = hum([.4, 4.3], [FIRST_TRY, TUNE], 8.6, seed=8)
render("lullaby", 8.6, lambda t,a,p,q: a*.006 + FAR[min(len(FAR)-1, int(t*RATE))]*.7)
render("coda", 12, lambda t,a,p,q: sum(.065*sin(t*tau*f+.07*sin(t*.8)) for f in [146.83,220.0,261.63])*math.exp(-t*.2))


# The recall: a young woman hums the same four notes perfectly, the first time, in a dry room.
WOMAN = hum([1.0], [TUNE], 6.5, child=False, seed=11)
render("recall", 6.5, lambda t,a,p,q: a*.01 + WOMAN[min(len(WOMAN)-1, int(t*RATE))])
def shore_reference(t,a,p,q):
    peaks = sum(math.exp(-((t-s)/.22)**2) for s in [1.0,1.8,2.85,4.6])
    return (p*2.2+q*2.8)*(.16+.75*peaks) + .035*sin(t*tau*54)
render("duct", 7.5, shore_reference)

