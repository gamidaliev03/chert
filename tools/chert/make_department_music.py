"""Generate the original score «У нас по записи» and cartoon Foley.

Run beside make_market_music.py with Python 3, NumPy and FFmpeg / libvorbis.
Everything is synthesized, including paper, desk bells, typewriter and bands.
The only shared sounds are instruments from our own cart score. No samples.
"""
from argparse import ArgumentParser
from functools import lru_cache
from pathlib import Path

import numpy as np
import make_market_music as tools
from make_market_music import SR, TAU, band, drum, fall, gate, hz, put, string, tline, wind

OUTPUT = Path(__file__).resolve().parents[2] / "game/core/collectors/audio"
TEMPO = 138.
BEAT = 60./TEMPO
SIXTEENTH = BEAT/4.
RAND = np.random.default_rng(184033)


def rack(folder, name, signal, peak=.84, level=1.22):
    # A gentle soft ceiling leaves some headroom for the game's speech.
    signal = signal - np.mean(signal)
    signal = np.tanh(signal * level / max(.0001, np.std(signal)*4.1))
    signal = signal * peak / max(.001, np.max(np.abs(signal)))
    tools.save(folder, name, signal, quality=2.1)


def foley(folder):
    t = tline(.34)
    thud = fall(t, 310, 76, .027)*np.exp(-t*16.5)
    thud += .33*fall(t, 740, 192, .016)*np.exp(-t*27.)
    crack = (.32*band(t, 1600, 1180)+.13*band(t, 5610, 1730))*np.exp(-t*37.)
    rack(folder, "pop", (thud+crack)*gate(t,.00074,.019))

    t = tline(.52)
    bulk = .8*fall(t, 170, 54, .034)*np.exp(-t*9.6)
    bulk += .28*fall(t, 431, 102, .045)*np.exp(-t*14.6)
    bulk += (.33*band(t,230,145)+.24*band(t,1350,710))*np.exp(-t*25.)
    bulk += .043*band(t,5200,2750)*np.sin(87*t)**4*np.exp(-t*10.)
    rack(folder,"bump",bulk*gate(t,.001,.021))

    t = tline(.34)
    air = band(t,800,520) + .29*band(t,2450,1800)
    air *= np.exp(-((t-.11)/.066)**2)
    air += .84*band(t,380,165)*np.exp(-((t-.16)/.089)**2)
    air += .27*fall(t,1580,185,.084)*np.exp(-((t-.107)/.056)**2)
    rack(folder,"flip",air*gate(t),.74)

    t = tline(.659)
    twang = 214.+765.*np.exp(-t/.036)+193.*np.sin(t*TAU*7.2)*np.exp(-t/.22)
    angle = TAU*np.cumsum(twang)/SR
    stretch = (np.sin(angle)+.35*np.sin(2.03*angle)+.24*np.sin(angle*3.001))*np.exp(-t*6.72)
    stretch += .096*band(t,2400,1203)*np.exp(-t*49.)
    rack(folder,"spring",stretch*gate(t,.002,.018),.74)

    t = tline(.443)
    rub = (band(t,3580,1920)+.38*band(t,6050,2280))*np.exp(-((t-.14)/.14)**2)
    rub *= .44+.56*np.sin(t*TAU*(21.-t*20.))**2
    rub += np.exp(-((t-.26)/.06)**2)*band(t,980,630)*.85
    rack(folder,"rub",rub*gate(t,.011,.057),.78)

    t = tline(.47)
    click = np.zeros_like(t)
    for i in range(6):
        d = tline(.139)
        rattle = (np.sin(d*TAU*(517.+50.*i))+.44*band(d,1080,632)+.42*band(d,3180,1190))*np.exp(-d*44.)
        put(click, .001+.046*i+.005*i*i, rattle*gate(d,.001,.021), .76/(1.+i*.38), loop=False)
    rack(folder,"shuffle",click)

    t = tline(.57)
    signal = (.7*np.sin(TAU*788*t)+.83*np.sin(TAU*927*t)+.27*np.sin(TAU*2413.*t))
    signal *= (.64+.36*np.sin(TAU*22.*t))*(np.exp(-((t-.062)/.043)**2)+.84*np.exp(-((t-.195)/.057)**2))
    rack(folder,"phone",signal*gate(t),.69)

    t = tline(.511)
    stamp = (.64*fall(t,1600,330,.004)+.43*band(t,1500,720))*np.exp(-t*42.)
    thud = (.91*fall(t,249,95,.023)+.52*band(t,744,390)+.16*band(t,3430,1840))*np.exp(-t*19.)
    put(stamp,.071,thud*gate(t,.001,.024),loop=False)
    put(stamp,.228,drum("rim",4),.38,loop=False)
    rack(folder,"seal",stamp*gate(t,.001,.025))

    t = tline(.672)
    bell = np.zeros_like(t)
    for i, n in enumerate([82,89]):
        r = tline(.478)
        chime = sum(v*np.sin(TAU*r*hz(n)*f)*np.exp(-r*k) for f,v,k in [(1,1.,8.),(2.17,.35,16.),(3.012,.22,11.)])
        put(bell,.002+.079*i,chime*gate(r,.00091,.023),.66+.14*i,loop=False)
    put(bell,.002,drum("rim",0),.38,loop=False)
    rack(folder,"pay",bell,.74)

    x = np.zeros_like(tline(1.067))
    for i, chord in enumerate([[64,67,74],[71,76,79]]):
        for j,n in enumerate(chord):
            put(x,.161*i+.031*j,wind(n,29+i*17,"steel"),.6,loop=False)
    put(x,.04,drum("tamb",5),.21,loop=False)
    rack(folder,"chime",x,.77)

    x = np.zeros_like(tline(.69))
    for delay, notes in [(0.,[52,59,68]),(.144,[55,62,67])]:
        for i,key in enumerate(notes):
            put(x,delay+.004*i,wind(key,11 if delay==0. else 21,"bone" if i==0 else "brass"),.48,loop=False)
    rack(folder,"horn",x,.77)


@lru_cache(maxsize=364)
def keys(note, length, instrument):
    t = tline(length*.01+.071)
    f = hz(note)
    phase = t*f
    rng = np.random.default_rng(note*1773+length)
    if instrument == "clav":
        # A short, slightly inharmonic reed with the attack of a calculator.
        tone = np.sin(TAU*phase + 2.26*np.exp(-t*19.)*np.sin(TAU*phase*2.002))
        tone += .61*np.sin(TAU*phase*2.003)*np.exp(-t*11.1)
        tone += .27*np.sin(TAU*phase*3.001)*np.exp(-t*8.6)
        tone = np.tanh(tone*1.6)*np.exp(-t*8.8)
        tone += .12*band(t, 2440, 1130, rng)*np.exp(-t*82.)
        return tone*gate(t,.0013,.053)
    if instrument == "felt":
        phase += .012*np.sin(TAU*t*4.62)
        tone = np.sin(TAU*phase + .76*np.exp(-t*6.8)*np.sin(TAU*phase*3.012))
        tone += .32*np.sin(TAU*phase*2.003)*np.exp(-t*1.71)
        tone += .218*np.sin(TAU*phase*4.021)*np.exp(-t*6.16)
        return tone*np.exp(-t*2.09)*gate(t,.004,.083)
    if instrument == "wah":
        phase -= f*.00237*(1.-np.exp(-t/.017))
        phase += .051*np.sin(TAU*t*5.21)*(1.-np.exp(-t*6.7))
        formant = 730. + 1260.*(1.-np.exp(-t*24.))*np.exp(-t*5.6)
        partial = sum(np.sin(TAU*phase*k)*(.31+1.91*np.exp(-.5*((f*k-formant)/430.)**2))/k**.85 for k in range(1,10))
        tone = np.tanh(1.18*partial)+.013*band(t,3310,1109,rng)
        return tone*np.exp(-t*.77)*gate(t,.009,.064)
    if instrument == "bass":
        thumb = string(note,length,"bass")
        edge = np.sin(TAU*phase*2+1.3*np.sin(TAU*phase))*np.exp(-t*22.)
        body = np.sin(TAU*phase)*np.exp(-t*2.74)+.37*np.sin(TAU*phase*3.002)*np.exp(-t*6.33)
        return .73*thumb+(.27*edge+.32*body)[:len(thumb)]*gate(t,.002,.06)[:len(thumb)]
    raise ValueError(instrument)


# Bass, chord (third to ninth) and a four-beat brass/wah melody.
E = (40,[55,59,62,66])
A = (33,[55,60,64,67])
G = (31,[54,59,62,67])
C = (36,[52,59,62,67])
F = (42,[57,60,64,69])
B = (35,[54,57,63,66])
D = (38,[54,60,64,69])
FORM = [
    E,E,A,B, E,E,A,B,
    E,G,A,C, F,B,E,B,
    C,D,G,E, C,A,F,B,
    E,E,A,B, E,G,F,B,
    C,D,E,E, A,B,E,B
]
CALLS = [
    [(0,64,2),(3,67,1),(6,69,2),(9,70,1),(11,71,3),(15,74,1)],
    [(2,71,2),(6,67,2),(10,64,3),(14,62,1)],
    [(0,60,3),(3,64,2),(7,67,1),(10,69,4),(15,67,1)],
    [(2,66,2),(5,63,1),(7,59,4),(13,59,1),(15,62,1)],
    [(0,64,3),(5,71,1),(7,74,3),(11,76,2),(14,74,1)],
    [(2,71,2),(5,69,1),(7,67,3),(11,64,2)],
    [(0,60,1),(2,64,1),(5,67,1),(7,69,2),(10,72,2),(14,69,2)],
    [(0,71,3),(5,66,2),(10,63,4)]
]
WAITING = [
    [(1,67,5),(7,64,3),(11,62,4)],
    [(0,60,4),(6,62,1),(8,66,3),(12,69,3)],
    [(2,71,5),(8,69,1),(10,67,4)],
    [(3,64,4),(10,62,2),(14,59,1)],
    [(0,60,1),(3,62,1),(5,64,4),(10,67,2),(14,71,1)],
    [(1,72,3),(6,69,4),(12,64,2)],
    [(0,66,4),(6,69,2),(9,72,3),(14,69,1)],
    [(2,71,3),(7,66,2),(11,63,2),(14,59,2)]
]


def low_walk(b, root, next_root):
    # Chromatic approaches always resolve across the bar line.
    bend = -1 if next_root >= root else 1
    if b in (7,15,23,31,39):
        return [(0,0,3),(3,7,2),(6,12,1),(9,12,1),(12,7,2),(15,next_root-root+bend,1)]
    if 16 <= b < 23:
        return [(0,0,4),(5,7,2),(8,12,4),(13,7,2),(15,next_root-root+bend,1)]
    if b % 2:
        return [(0,0,2),(3,12,2),(7,7,2),(10,0,1),(12,7,2),(15,next_root-root+bend,1)]
    return [(0,0,3),(5,0,1),(6,7,2),(9,12,2),(13,7,1),(15,next_root-root+bend,1)]


def compose(folder):
    total = int(round(len(FORM)*16*SIXTEENTH*SR))
    out = np.zeros((total,2),dtype=np.float32)
    room = np.zeros_like(out)

    def swing(b, slot):
        return (b*16+slot+.116*(slot % 2))*SIXTEENTH

    for b, (root,chord) in enumerate(FORM):
        next_root = FORM[(b+1)%len(FORM)][0]
        last = b%8==7
        trio = 16<=b<24
        haunted = b in (0,1,13,23,38)
        call = b<8 or 24<=b<32
        fill = last or b in (3,11,27,35)
        def beat(slot, instrument, amount, pan=.0):
            put(out,swing(b,slot)+RAND.uniform(-.004,.004),drum(instrument,(b*2+slot)%10),amount,pan)

        # The typewriter's little answer lands just after a backbeat.
        for p in ([0,6,11] if trio else [0,6,8,14] if b%2 else [0,3,8,10]):
            beat(p,"kick",.59 if p not in (3,14) else .41)
        for p in [4,12]:
            beat(p,"rim" if trio or haunted else "snare",.42 if not trio else .34,-.086)
            if not trio:
                beat(p+1,"block",.058,.38)
        if b%2:
            beat(7,"rim",.12,.24)
        for p in range(0,16,2):
            beat(p,"open" if p==14 and not fill else "hat",.115 if p%4==0 else .184,.34)
        if (8<=b<16 or b>=24) and not fill:
            for p in [1,5,7,11,13]:
                beat(p,"hat",.066,.44)
        if b%8==0:
            beat(0,"crash",.182 if b else .109,-.15)
        if fill:
            for p, name in [(10,"snare"),(12,"tom0"),(13,"tom1"),(15,"tom2")]:
                beat(p,name,.25 if last else .18,-.32+(p-10)*.15)
        for p,step,dur in low_walk(b,root,next_root):
            put(out,swing(b,p)-.002,keys(root+step,int(dur*10*.956),"bass"),.579 if step==0 else .45)
        for p in ([1,7,11] if trio else [2,6,9,14] if b%2 else [2,7,10,13]):
            for j,n in enumerate(chord):
                pitch = n if j<3 or trio else n-12
                put(room,swing(b,p)+.0042*j,keys(pitch,25 if trio else 10,"felt" if trio else "clav"),.092 if trio else (.076 if j<3 else .045),-.416)
        if b>=4 and not trio:
            for p in ([3,11] if b%2 else [5,12]):
                riff = chord[(b+p)%4]
                put(room,swing(b,p)+.009,keys(riff+12,9,"clav"),.113,.46)
                put(room,swing(b,p)+.007,keys(chord[0],11,"felt"),.092,.36)

        # Conversation between an officious tenor and the pocket calculator.
        if call:
            phrase = CALLS[b%8]
        elif trio:
            phrase = WAITING[b%8]
        elif b>=32:
            phrase = [WAITING[0],WAITING[1],CALLS[0],CALLS[1],
                      CALLS[6],CALLS[7],CALLS[4],[(0,71,5),(6,69,2),(10,66,1),(12,63,1),(15,59,1)]][b%8]
        else:
            phrase = [(0,chord[2],2),(3,chord[3],2),(7,chord[1],3),(12,chord[0],2)]
            if b%2:
                phrase = [(2,chord[3]+5,3),(7,chord[3],2),(10,chord[2],2),(14,chord[1],1)]
        for p,n,d in phrase:
            pos = swing(b,p)+RAND.uniform(-.006,.009)
            length = int(d*10.08)
            if b>=24 and not b%2:
                put(room,pos,wind(n,length,"brass"),.19,-.13)
                put(room,pos+.016,wind(n-12,length,"bone"),.134,.23)
            elif trio or b%4==1:
                put(room,pos,wind(n,length,"reed"),.186,.1)
                put(room,pos+.009,keys(n,length+2,"felt"),.097,.34)
            else:
                put(room,pos,keys(n,length,"wah"),.257,-.116)
            if d>=3 and b%2==1:
                put(room,pos+.21,keys(n,11,"felt"),.067,.56)
        if b in (7,15,23,31,39):
            for p in [11,14]:
                for j,n in enumerate(chord[:3]):
                    put(room,swing(b,p)+.004*j,wind(n,10,"bone" if j==0 else "brass"),.112,(-.28+.29*j))

    # Short stereo reflections and a single musical repeat on the right.
    for seconds, gain in [(.031,.104),(.084,.059),(BEAT*.749,.091)]:
        out += np.roll(room[:,::-1],round(SR*seconds),axis=0)*gain
    out += room
    out -= out.mean(axis=0)
    out = np.tanh(out*.947)
    out *= .851/np.max(np.abs(out))
    tools.LOOPS.add("counter")
    tools.save(folder,"counter",out,quality=2.25)


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--output",type=Path,default=OUTPUT)
    parser.add_argument("--only", choices=("score","foley"))
    options = parser.parse_args()
    folder = options.output
    folder.mkdir(parents=True,exist_ok=True)
    if options.only != "foley":
        compose(folder)
    if options.only != "score":
        foley(folder)


if __name__ == "__main__":
    main()
