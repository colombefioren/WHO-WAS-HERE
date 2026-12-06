"""Synthesize original mono textures. Run from the project root with Python and ffmpeg."""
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
render("sea", 22, lambda t,a,p,q: (p*1.5+q*3.8) * (.53+.37*sin(t*tau/11+.7*sin(t*tau/22))) + .025*sin(t*tau*44))
render("rain", 18, lambda t,a,p,q: (a*.105+p*.75)*(.8+.15*sin(t*tau/6)) + .012*sin(t*tau*83))
render("vent", 12, lambda t,a,p,q: .11*sin(t*tau*49+.07*sin(t*2)) + .05*sin(t*tau*98) + q*2.2)
render("step", .38, lambda t,a,p,q: (.9*p+.28*sin(t*(480-410*t)))*math.exp(-15*t))
render("relay", .85, lambda t,a,p,q: (.9*p+.2*sin(t*347))*math.exp(-8*t) + .18*a*math.exp(-40*abs(t-.30)))
render("shutter", 1.6, lambda t,a,p,q: (p+.12*sin(t*tau*(45+4*t)))*sin(math.pi*t/1.6)**2 + .28*p*math.exp(-35*abs(t-1.32)))
render("breath", 3.8, lambda t,a,p,q: p*.47*(max(0,sin(t*1.65))**2)+q*.5)
def tape(t,a,p,q):
    phrase = 0.0
    for start,freq,length in [(1.5,220,.52),(2.3,261.6,.48),(3.35,246.9,.67),(5.1,196,1.5)]:
        k = (t-start)/length
        if 0<k<1:
            v=t*tau*freq+.16*sin(t*26)
            phrase+=sin(math.pi*k)**.8*(sin(v)*.24+sin(2*v)*.085+sin(3*v)*.028)
    return phrase + a*.018 + p*(.25+.25*sin(t*1.8))
render("room_tone", 8.0, tape)
render("coda", 12, lambda t,a,p,q: sum(.065*sin(t*tau*f+.07*sin(t*.8)) for f in [146.83,220.0,261.63])*math.exp(-t*.2))


render("recall", 8.0, lambda t,a,p,q: tape(t,0,0,0)*.9)
def shore_reference(t,a,p,q):
    peaks = sum(math.exp(-((t-s)/.22)**2) for s in [1.0,1.8,2.85,4.6])
    return (p*2.2+q*2.8)*(.16+.75*peaks) + .035*sin(t*tau*54)
render("duct", 7.5, shore_reference)

for name, marks in [("survey_a",[.3,1.1,1.9,2.7]), ("survey_b",[.8,1.25,2.3,3.95]), ("survey_c",[.4,1.8,2.2,3.6])]:
    def survey(t,a,p,q):
        env = sum(math.exp(-10*(t-start)) for start in marks if t>=start)
        return .012*a + env*(p*1.2+.24*sin(t*tau*104))
    render(name, 4.6, survey)
