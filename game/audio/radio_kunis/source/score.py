"""Original station score. Run python score.py existing-output-directory (NumPy and ffmpeg)."""
import math
import subprocess
import sys
from pathlib import Path

import numpy as np


RATE = 24000
RNG = np.random.default_rng(24711)
OUT = Path(sys.argv[1])


class Session:
    def __init__(self, bpm, beats):
        self.beat = 60 / bpm
        self.size = round(RATE * self.beat * beats)
        self.mix = np.zeros(self.size, dtype=np.float64)

    def put(self, beat, sig):
        offset = round(beat * self.beat * RATE)
        # Track tails wrap into the first bar to keep both instrumentals loopable.
        i = np.arange(offset, offset + len(sig)) % self.size
        self.mix[i] += sig

    def note(self, at, midi, beats, level, kind):
        dur = self.beat * beats
        t = np.arange(round(dur * RATE)) / RATE
        p = 2 * np.pi * 440 * 2 ** ((midi - 69) / 12) * t
        attack = .008
        if kind == 'keys':
            s = np.sin(p + 1.4 * np.exp(-t * 12) * np.sin(3 * p)) + .23 * np.sin(2 * p + .09 * np.sin(23*t))
            s *= np.exp(-t * 2.8)
        elif kind == 'pluck':
            s = (np.sin(p) + .49*np.sin(2*p) + .26*np.sin(3*p) + .14*np.sin(4*p)) * np.exp(-t * 5)
        elif kind == 'bass':
            s = (np.sin(p + .28 * np.sin(p)) + .24*np.sin(2*p)) * np.exp(-t * 2.1)
        else:
            attack = .055
            s = (.65*np.sin(p+.085*np.sin(27*t)) + .3*np.sin(2*p+.1*np.sin(25*t)) + .1*np.sin(3*p)) * np.exp(-t*.85)
        env = np.minimum(1, t / attack) * np.minimum(1, (dur - t) / min(.09, dur/3))
        self.put(at, level * env * s)

    def drum(self, at, kind, level):
        t = np.arange(round(RATE * (.27 if kind == 'kick' else .13))) / RATE
        noise = RNG.uniform(-1,1,len(t))
        if kind == 'kick':
            s = np.sin(2*np.pi*(49*t + 2.6*(1-np.exp(-34*t)))) * np.exp(-18*t)
        elif kind == 'brush':
            s = (.7*np.diff(noise, prepend=0) + .27*np.sin(2*np.pi*195*t)) * np.exp(-33*t)
        else:
            s = np.diff(noise, prepend=0) * np.exp(-70*t)
        self.put(at, s * level * np.minimum(t/.003,1) * np.minimum((t[-1]-t)/.007,1))

    def export(self, name, title, target):
        if name == 'jingle':
            self.mix[:180] *= np.linspace(0,1,180)
            self.mix[-1200:] *= np.linspace(1,0,1200)
        pcm = np.clip(self.mix * .8 / np.max(np.abs(self.mix)), -1, 1).astype('<f4')
        subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(RATE),'-ac','1','-i','pipe:0','-af',f'loudnorm=I={target}:TP=-2:LRA=8','-ar',str(RATE),'-c:a','libvorbis','-q:a','3','-metadata','title='+title,str(OUT/(name+'.ogg'))],input=pcm.tobytes(),check=True)


def market():
    a = Session(106,32)
    chords = [(50,57,65,69),(43,55,59,65),(48,55,64,67),(45,57,61,67),
              (50,57,65,69),(46,53,62,65),(45,55,61,64),(45,52,61,67)]
    phrases = [[(0,69),(.75,72),(1.5,74),(3,69)],[(1,67),(1.75,65),(2.5,62)],
               [(.5,67),(1.25,71),(2,72),(3.5,67)],[(.5,69),(2,64),(3.25,61)],
               [(0,65),(.75,69),(1.5,74),(2.75,72)],[(1,70),(1.75,69),(2.5,65)],
               [(.5,67),(1.25,64),(2,61),(3.5,62)],[(1,64),(2,61),(3.25,57)]]
    for bar,(root,*notes) in enumerate(chords):
        at=bar*4
        for b in [0,2.5]:
            a.drum(at+b,'kick',.3)
        for b in [1,3]:
            a.drum(at+b,'brush',.17)
        for b in range(8):
            a.drum(at+b*.5+(.04 if b%2 else 0),'hat',.052 if b%2 else .077)
        for b,step in [(0,0),(1.5,7),(2.5,0),(3.5,12)]:
            a.note(at+b,root-12+step,.48,.27,'bass')
        for b in [.5,1.76,3]:
            for note in notes:
                a.note(at+b,note,.55,.105,'keys')
        for b,note in phrases[bar]:
            a.note(at+b,note,.66,.24,'pluck')
            a.note(at+b+.37,note,.5,.056,'pluck')
    a.export('market','Мимо рынка',-19)


def ferry():
    a = Session(84,36)
    chords=[(40,55,59,64),(36,55,60,64),(43,55,59,62),(38,54,57,62),(36,55,59,64),(35,54,59,63)]
    tunes=[[(0,71,2.4),(3,67,1.7)],[(.65,64,1),(2,67,2)],[(0,69,1.8),(2.5,67,1),(4,62,1.4)],
           [(.45,66,1.8),(3,69,2)],[(0,72,2.4),(3,71,1.8)],[(1,66,1.3),(3,63,1.7)]]
    for bar,(root,*notes) in enumerate(chords):
        at=bar*6
        a.note(at,root,2.7,.24,'bass')
        a.note(at+3,root+7,2.7,.185,'bass')
        for b,i in enumerate([0,1,2,0,2,1]):
            a.note(at+b,notes[i],1.28,.20,'keys')
            a.note(at+b+.56,notes[i],.88,.054,'keys')
        for b,n,length in tunes[bar]:
            a.note(at+b,n,length,.19,'reed')
            a.note(at+b+.68,n,length,.042,'reed')
        for b in [0,3]:
            a.drum(at+b,'kick',.14)
        a.drum(at+3.02,'brush',.07)
        for b in [1,2,4,5]:
            a.drum(at+b+.06,'hat',.04)
    a.export('ferry','Крайний паром',-20)


def jingle():
    a=Session(114,6)
    for b,n in [(0,62),(.62,65),(1.23,69),(2,67),(2.5,74)]:
        a.note(b,n,1.14,.34,'pluck')
        a.note(b+.25,n,1.1,.095,'keys')
    for b,n in [(0,38),(1.25,45),(2.5,43)]:
        a.note(b,n,1,.32,'bass')
        a.drum(b,'kick',.27)
    for n in [55,62,66,69]:
        a.note(2.5,n,2.6,.135,'keys')
    a.drum(2.45,'brush',.20)
    a.export('jingle','Позывные КУНИС',-17)


jingle()
market()
ferry()
