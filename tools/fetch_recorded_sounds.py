"""Fetches the ward's recorded sound effects from Freesound and cuts them to fit the game.

Every source below is released under Creative Commons 0 (public domain). The script takes
each one's high-quality preview, trims it to the moment that matters, folds the ambient
beds into seamless loops, and sets each to the level the game's mix was tuned for, then
writes assets/audio/<name>.ogg and the credit list in assets/audio/RECORDED_SOUNDS.md.

Sounds made for the story itself (the four knocks in the duct, Mara's humming, Paloma's
recall, the undertone and the music) are not here: tools/make_sound.py and
tools/make_dread.py still make those.

    python tools/fetch_recorded_sounds.py [name ...]

Naming sounds fetches only those; the credit list always covers every source.
"""

import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "audio"
RATE = 44100

# name: (Freesound id, author, title, preview, start (None finds the first sound), seconds,
#        loop, loudness in dB RMS that the game's mix expects)
SOURCES = {
    "rain": (161705, "allrealsound", "Rain from inside", "161/161705_1116512", 5, 25, True, -22.5),
    "sea": (426074, "chris_dagorne", "11ft waves breaking on sandy beach in the distance", "426/426074_3380363", 10, 30, True, -21),
    "vent": (670070, "Kinoton", "Room Tone, Empty Hospital", "670/670070_2247456", 20, 20, True, -24),
    "drips": (177958, "Sclolex", "Water Dripping in Cave", "177/177958_985466", 10, 20, True, -25),
    "flies": (46938, "galeku", "flys-I", "46/46938_529006", 8, 12, True, -16),
    "engine": (189896, "qubodup", "Diesel Power Generator", "189/189896_71257", 15, 12, True, -9),
    "step": (166507, "Yoyodaman234", "concrete footstep 3", "166/166507_2792951", None, .38, False, -30),
    "relay": (384701, "bassmosphere", "Relay and loud click", "384/384701_1067129", None, .85, False, -27),
    "shutter": (406197, "kyles", "door metal big heavy close kinda slam thud echo", "406/406197_612689", None, 2.6, False, -21),
    "breath": (235586, "tcrocker68", "Girl_Gasp_Heavy_Breathing", "235/235586_3396115", None, 3.8, False, -28),
    "groan": (710043, "kletton97", "Creaking-Structure", "710/710043_13507682", None, 5, False, -18),
    "hinge": (444020, "jstan904", "Door creak", "444/444020_9191975", None, 2.4, False, -21),
    "pickup": (789038, "Mediasaur", "Fabric_Foley_1", "789/789038_10164671", None, .5, False, -19),
    "unscrew": (214892, "Fantozzi", "The Big Squeak (20) Screwing 1", "214/214892_2257299", None, 1.5, False, -21),
    "latch": (397314, "DesignDean", "double door lock", "397/397314_3366726", None, 1.2, False, -21),
    "smash": (141563, "avrahamy", "Glass Break", "141/141563_1422573", None, 1.9, False, -20),
    "pry": (543625, "belanhud", "Metal Drag Short", "543/543625_11979494", None, 1.9, False, -17),
    "buzz": (567317, "TRP", "Door buzz alarm elevator HALIFAX 93", "567/567317_97550", None, 1.25, False, -12),
    "squelch": (47646, "ReadeOnly", "End radio transmission", "47/47646_545448", None, .4, False, -17),
    "generator": (431478, "KieranKeegan", "Mower_Close_Startup_Idle_Shutoff", "431/431478_6616210", None, 4.6, False, -12),
    "spark": (94132, "BMacZero", "Spark", "94/94132_1554918", None, .3, False, -22),
    "drawer": (643502, "The_Isot_is_Back", "Steel Drawer Open & Close", "643/643502_10689518", None, 1.3, False, -17),
    "alarm": (832414, "qubodup", "Factory Warning Buzzer", "832/832414_71257", None, 2.6, False, -10),
    "knocks": (104370, "RutgerMuller", "Metal Radiator Tapped", "104/104370_179538", None, 2.4, False, -24),
    "thunder": (570334, "freemanwalking", "distant rumble of thunder", "570/570334_6339769", None, 12, False, -20),
}


def decode(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).copy()


def onset(audio):
    """Where the sound begins: the first moment it rises well above the noise floor."""
    loud = np.abs(audio) > np.abs(audio).max() * .12
    first = int(np.argmax(loud)) if loud.any() else 0
    return max(first - int(.015 * RATE), 0)


def fade(audio, start, end):
    a = audio.copy()
    n, m = int(start * RATE), int(end * RATE)
    if n:
        a[:n] *= np.linspace(0, 1, n)
    if m:
        a[-m:] *= np.linspace(1, 0, m) ** 2
    return a


def loop(audio, seconds, start):
    """A seamless loop: the stretch after the loop end is faded in over its beginning."""
    blend = int(1.5 * RATE)
    s = int(start * RATE)
    n = int(seconds * RATE)
    if s + n + blend > len(audio):
        s = max(len(audio) - n - blend, 0)
    body = audio[s:s + n].copy()
    tail = audio[s + n:s + n + blend]
    ramp = np.linspace(0, 1, len(tail))
    body[:len(tail)] = body[:len(tail)] * np.sqrt(ramp) + tail * np.sqrt(1 - ramp)
    return body


def level(audio, target):
    rms = np.sqrt(np.mean(audio ** 2)) + 1e-9
    gain = 10 ** (target / 20) / rms
    peak = np.abs(audio).max() * gain
    if peak > .94:
        gain *= .94 / peak
    return audio * gain


def main():
    lines = ["# Recorded sound effects", "",
             "Fetched and cut by tools/fetch_recorded_sounds.py. Every recording is from Freesound and released under "
             "Creative Commons 0 (public domain); no attribution is required, but the recordists are listed with thanks.", "",
             "| Sound | Recording | Recordist |", "| --- | --- | --- |"]
    with tempfile.TemporaryDirectory() as tmp:
        wanted = sys.argv[1:] or list(SOURCES)
        for name, (sid, author, title, preview, start, seconds, looped, target) in SOURCES.items():
            lines.append(f"| {name} | [{title}](https://freesound.org/s/{sid}/) | {author} |")
            if name not in wanted:
                continue
            src = Path(tmp) / f"{name}.mp3"
            urllib.request.urlretrieve(f"https://cdn.freesound.org/previews/{preview}-hq.mp3", src)
            audio = decode(src)
            if looped:
                cut = loop(audio, seconds, start)
            else:
                s = onset(audio) if start is None else int(start * RATE)
                cut = fade(audio[s:s + int(seconds * RATE)], .004, min(.12, seconds * .3))
            cut = level(cut, target)
            wav = Path(tmp) / f"{name}.wav"
            pcm = (np.clip(cut, -1, 1) * 32767).astype("<i2").tobytes()
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", str(wav)],
                           input=pcm, check=True)
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "5", str(OUT / f"{name}.ogg")],
                           check=True)
            print("cut", name, f"{len(cut) / RATE:.2f}s")
    (OUT / "RECORDED_SOUNDS.md").write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
