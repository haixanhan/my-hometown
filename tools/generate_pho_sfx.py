"""Short mono kitchen Foley and a 12 second tiled ambient bed. No recordings."""
from math import exp, pi, sin
from pathlib import Path
from random import Random
from array import array
import wave

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "assets/audio/sfx"
rng = Random(461)
TAU = 2*pi


def emit(buf, at, duration, sample):
    offset = int(at*RATE)
    for i in range(int(duration*RATE)):
        t = i/RATE
        buf[(offset+i)%len(buf)] += sample(t)*min(1,t*800,(duration-t)*160)


def write(name, buf):
    with wave.open(str(OUT / ("pho_"+name+".wav")), "wb") as f:
        f.setparams((1,2,RATE,0,"NONE",""))
        f.writeframes(array("h",(int(25000*max(-1,min(1,x))) for x in buf)).tobytes())


def tap(buf,at,freq,amp,rate=32):
    emit(buf,at,.25,lambda t: amp*exp(-rate*t)*(sin(TAU*freq*t)+.4*sin(TAU*freq*2.61*t)+.28*rng.uniform(-1,1)))


def splash(buf,at,freq,amp):
    emit(buf,at,.05,lambda t:amp*exp(-102*t)*sin(TAU*freq*t*(1+t*9)))


def generate():
    pot = [0.0]*(RATE*12)
    voices = pot.copy()
    rain = pot.copy()
    for _ in range(1680):
        splash(pot,rng.random()*12,rng.uniform(170,780),rng.uniform(.05,.3))
        tap(rain,rng.random()*12,rng.uniform(600,2100),rng.uniform(.03,.16),235)
    # Low, indistinct vowel formants in loose clusters.
    for _ in range(35):
        start = rng.uniform(0,12)
        base = rng.uniform(104,208)
        for i in range(rng.randrange(2,6)):
            f = base*rng.uniform(.87,1.13)
            v = rng.uniform(.025,.061)
            dt = rng.uniform(.1,.22)
            emit(voices,start,dt,lambda t:v*sin(pi*t/dt)**2*sum(
                sin(TAU*f*h*t*(1+.17*t))*w for h,w in ((1,.74),(2,1),(3,.72),(5,.33),(8,.16))))
            start += dt+.035
    for name, data in [("pot",pot),("room",voices),("rain",rain)]:
        write(name,data)
    for name, events in [("bowl",[(.01,1021),(.083,1430),(.2,847)]),
                         ("ice",[(.02,2356),(.062,3250),(.13,2930),(.32,2300)])]:
        buf=[0.0]*RATE
        for at,f in events:
            tap(buf,at,f,.46,24)
        write(name,buf)
    buf=[0.0]*RATE
    for _ in range(210):
        splash(buf,rng.uniform(.04,.75),rng.uniform(460,1520),.21)
    write("pour",buf)
    buf=[0.0]*RATE
    emit(buf,.02,.32,lambda t:.23*sin(pi*t/.32)**2*(sin(TAU*(223*t+112*t*t))+.55*rng.uniform(-1,1)))
    tap(buf,.36,111,.51)
    write("chair",buf)


if __name__ == "__main__":
    generate()
