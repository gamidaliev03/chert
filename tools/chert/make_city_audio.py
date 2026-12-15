"""Render the short original street Foley used by Godot (no runtime synth)."""
import math
import random
import subprocess
import array
from pathlib import Path

OUT=Path(__file__).resolve().parents[2]/"game"/"audio"/"clips"
SR=24000


def emit(name, duration, voice):
    out=array.array('f')
    rng=random.Random(853)
    for frame in range(int(duration*SR)):
        t=frame/SR
        shape=min(1,t*130,(duration-t)*33)
        out.append(float(math.tanh(voice(t,rng))*shape))
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','5',str(OUT/('brod_'+name+'.ogg'))],input=out.tobytes(),check=True)


def tone(t,f):
    return math.sin(math.tau*t*f)


def horn(t,rng):
    wobble=1+.00016*tone(t,14)
    hit=1. if (t<.118 or .177<t<.423) else .0
    tail=max(0,t-(.12 if t<.176 else .42))
    return (hit*.8+.16*math.exp(-18*tail))*sum((tone(t,f*wobble)+.43*tone(t,2*f*wobble)+.19*tone(t,3*f*wobble))*.34 for f in [376.6,463.2])+rng.uniform(-1,1)*.04*math.exp(-50*t)


def alarm(t,rng):
    u=t%1.5
    a=473+193*(1-abs(2*u/1.5-1))
    f=473*t+(int(t/1.5)*.75+(u*u/1.5 if u<.75 else .75-(1.5-u)**2/1.5))*193
    return .4*tone(f,1)+.15*tone(f,2)+.05*tone(f,3)


def breath(t,rng):
    u=math.exp(-4*t)
    return (.5*rng.uniform(-1,1)+.41*tone(t,123-49*t)+.25*tone(t,166-62*t))*u


def glass(t,rng):
    return sum(.25*tone(t,f)*math.exp(-3*t) for f in [1260,1510,2030,2290])+.42*math.exp(-48*t)*rng.uniform(-1,1)


if __name__=="__main__":
    emit("horn",.627,horn)
    emit("patrol",3.,alarm)
    emit("belt",.646,breath)
    emit("trinket",.763,glass)
