"""Records June Bell's lines with the Chatterbox speech model, one Ogg file per line.

Bell is not an actor's recording. Her voice is synthetic: Chatterbox (Resemble AI, MIT
licence) reads each line with the timbre of a short reference clip, tools/voice_refs/bell.ogg,
which was itself read by Kokoro's "bf_emma" voice (Apache 2.0). Chatterbox carries feeling
that a plain reading lacks; lines with an exclamation or a trailing-off are given more of
it. Each take is then filtered like a voice on an intercom or a walkie-talkie. Paloma is
not voiced.

Each file is named after a hash of the words, so the game finds a line by what is said
(see scripts/audio/voices.gd), and a line whose words change is recorded again on the next
run. Lines are recorded in story order, so an interrupted run still covers the opening.
Lines that are no longer spoken are removed.

    godot --headless --script tools/list_voice_lines.gd -- lines.json
    python tools/make_voices.py lines.json
"""

import argparse
import hashlib
import json
import re
import subprocess
import tempfile
from pathlib import Path

import torch
import torchaudio
from chatterbox.tts import ChatterboxTTS

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "voice"
REFERENCE = ROOT / "tools" / "voice_refs" / "bell.ogg"
INTERCOM = "highpass=f=300,lowpass=f=3400,acompressor=threshold=-20dB:ratio=4,volume=1.6,apad=pad_dur=0.12"
# Words the model would read wrongly, spelled the way they are said.
SAY = {
    "Q-12": "Q twelve", "Obs Four": "Obs four", "ECHO": "Echo", "Dr ": "Doctor ",
    "21:30": "nine thirty", "17:40": "five forty", "18:15": "six fifteen", "18:30": "six thirty",
}


def key(words):
    return "bell_%s" % hashlib.md5(words.strip().encode()).hexdigest()[:12]


def speakable(words):
    words = re.sub(r"\[[^\]]*\]", "", words).replace("’", "'").replace("“", '"').replace("”", '"')
    for written, said in SAY.items():
        words = words.replace(written, said)
    return re.sub(r"\s+", " ", words).strip()


def feeling(words):
    """How much feeling to give a line: more when it exclaims or trails off."""
    if "!" in words:
        return .8, .35
    if "..." in words or "—" in words:
        return .7, .35
    return .55, .45


def record(model, words, target):
    exaggeration, pace = feeling(words)
    text = speakable(words)
    # A take far longer or shorter than the words need has gone wrong; try once more.
    for attempt in range(2):
        torch.manual_seed(len(text) + attempt * 7919)
        wav = model.generate(text, audio_prompt_path=str(REFERENCE), exaggeration=exaggeration, cfg_weight=pace)
        seconds = wav.shape[-1] / model.sr
        if len(text) / 30 < seconds < len(text) / 7 + 2.5:
            break
    with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
        torchaudio.save(raw.name, wav, model.sr)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", raw.name, "-af", INTERCOM, "-ac", "1",
                        "-ar", "32000", "-c:a", "libvorbis", "-q:a", "3", str(target)], check=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("lines")
    args = parser.parse_args()
    lines = json.loads(Path(args.lines).read_text())["bell"]
    wanted = {key(words) + ".ogg" for words in lines}
    for stale in OUT.glob("*.ogg"):
        if stale.name not in wanted:
            stale.unlink()
            Path(str(stale) + ".import").unlink(missing_ok=True)
            print("removed", stale.name, flush=True)
    torch.set_num_threads(max(torch.get_num_threads(), 1))
    model = ChatterboxTTS.from_pretrained(device="cpu")
    OUT.mkdir(parents=True, exist_ok=True)
    done = OUT / ".chatterbox"
    done.mkdir(exist_ok=True)
    for words in lines:
        name = key(words)
        # A marker records which lines Chatterbox has already read, so older readings are redone.
        if (done / name).exists():
            continue
        record(model, words, OUT / (name + ".ogg"))
        (done / name).touch()
        print("recorded", name, words[:60], flush=True)
    print(len(lines), "lines")


if __name__ == "__main__":
    main()
