"""Records the spoken lines with the Kokoro neural voice model, one Ogg file per line.

June Bell is read by Kokoro's "bf_emma" voice, a little slowed and filtered like a voice on
an intercom or a walkie-talkie. Paloma, her thoughts included, is read by "af_heart". These
are synthetic voices, not actors. Kokoro is released under the Apache 2.0 licence.

Each file is named after the speaker and a hash of the words, so the game finds a line by
what is said (see scripts/audio/voices.gd), and a line whose words change is recorded
again on the next run. Lines that are no longer spoken are removed.

    godot --headless --script tools/list_voice_lines.gd -- lines.json
    python tools/make_voices.py lines.json --model DIR   # DIR holds kokoro-v1.0.onnx and voices-v1.0.bin
"""

import argparse
import hashlib
import json
import re
import subprocess
import tempfile
from pathlib import Path

import soundfile
from kokoro_onnx import Kokoro

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "voice"
VOICES = {
    "bell": {"voice": "bf_emma", "lang": "en-gb", "speed": .92,
             "filter": "highpass=f=300,lowpass=f=3400,acompressor=threshold=-20dB:ratio=4,volume=1.6"},
    "paloma": {"voice": "af_heart", "lang": "en-us", "speed": .95,
               "filter": "highpass=f=70,acompressor=threshold=-22dB:ratio=2.5"},
}
# Words the model would read wrongly, spelled the way they are said.
SAY = {
    "Q-12": "Q twelve", "Obs Four": "Obs four", "ECHO": "Echo", "OBSERVATION 04": "Observation oh four",
    "Dr ": "Doctor ", "3 A": "three amp", "21:30": "nine thirty", "17:40": "five forty",
    "18:15": "six fifteen", "06": "oh six", "04": "oh four", "→": "to",
}
CALL = re.compile(r"\b(?:say|later)\(")
LITERAL = re.compile(r'"((?:[^"\\\n]|\\.)*)"')


def key(voice, words):
    return "%s_%s" % (voice, hashlib.md5(words.strip().encode()).hexdigest()[:12])


def spoken_captions():
    """Every string written straight into a call to say() or later(), and the room thoughts."""
    found = []
    for path in sorted((ROOT / "scripts").rglob("*.gd")):
        text = path.read_text()
        for call in CALL.finditer(text):
            depth, i = 1, call.end()
            while depth and i < len(text):
                depth += {"(": 1, ")": -1}.get(text[i], 0)
                i += 1
            found += [m.group(1) for m in LITERAL.finditer(text[call.end():i])]
        found += re.findall(r'\bwords = "((?:[^"\\\n]|\\.)*)"', text)
    return [w for w in found if " " in w and "%" not in w and "{" not in w]


def speakable(words):
    words = re.sub(r"\[[^\]]*\]", "", words).replace("’", "'").replace("“", '"').replace("”", '"')
    for written, said in SAY.items():
        words = words.replace(written, said)
    return re.sub(r"\s+", " ", words).strip()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("lines")
    parser.add_argument("--model", required=True)
    args = parser.parse_args()
    lines = json.loads(Path(args.lines).read_text())
    lines["paloma"] = list(dict.fromkeys(lines["paloma"] + [w.strip() for w in spoken_captions()]))
    model = Path(args.model)
    tts = Kokoro(str(model / "kokoro-v1.0.onnx"), str(model / "voices-v1.0.bin"))
    OUT.mkdir(parents=True, exist_ok=True)
    wanted = set()
    for name, words_list in lines.items():
        spec = VOICES[name]
        for words in words_list:
            target = OUT / (key(name, words) + ".ogg")
            wanted.add(target.name)
            if target.exists():
                continue
            audio, rate = tts.create(speakable(words), voice=spec["voice"], speed=spec["speed"], lang=spec["lang"])
            with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
                soundfile.write(raw.name, audio, rate)
                subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", raw.name, "-af",
                                spec["filter"] + ",apad=pad_dur=0.12", "-ac", "1", "-ar", "32000",
                                "-c:a", "libvorbis", "-q:a", "3", str(target)], check=True)
            print("recorded", target.name, words[:60])
    for stale in OUT.glob("*.ogg"):
        if stale.name not in wanted:
            stale.unlink()
            Path(str(stale) + ".import").unlink(missing_ok=True)
            print("removed", stale.name)
    print(len(wanted), "lines")


if __name__ == "__main__":
    main()
