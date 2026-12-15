"""Original, deterministic CHERT score and foley. Python 3, numpy, ffmpeg/libvorbis."""
from pathlib import Path
import subprocess
import numpy as np

OUT = Path(__file__).resolve().parents[2] / 'game/audio/clips'
RATE = 32000
RNG = np.random.default_rng(2407)
PI = np.pi

def wave(seconds):
    return np.arange(round(seconds * RATE)) / RATE

def save(label, sound, gain=.85):
    v = np.tanh(sound / max(1e-8, np.percentile(np.abs(sound), 99.92))) * gain
    v[-180:] *= np.linspace(1,0,180)
    subprocess.run(['ffmpeg', '-v','error','-y','-f','f32le','-ar',str(RATE),'-ac','1','-i','pipe:0',
                    '-c:a','libvorbis','-q:a','4',str(OUT/('brod_'+label+'.ogg'))],
                   input=v.astype('<f4').tobytes(),check=True)

def noise(t,center=700,width=700):
    freqs=np.fft.rfftfreq(len(t),1/RATE)
    x=np.fft.irfft(np.exp(-.5*((freqs-center)/width)**2)*np.fft.rfft(RNG.standard_normal(t.size)),n=t.size)
    return x/np.std(x)

def bend(t,hz,hz2,decay=.04):
    return np.sin(2*PI*(hz2*t+(hz-hz2)*decay*(1-np.exp(-t/decay))))

def put(x,a,y):
    off=round(a*RATE)
    n=min(len(y),len(x)-off)
    if n>0:
        x[off:off+n]+=y[:n]

def pluck(note,duration=.7,kind=0):
    t=wave(duration)
    hz=440*2**((note-69)/12)
    angle=2*PI*(hz*t+0.04*np.sin(2*PI*4.2*t))
    env=(1-np.exp(-t*620))*np.exp(-(4 if kind==2 else 8)*t)
    if kind==1:
        wavelet=np.sin(angle)+.53*np.sin(2.006*angle)+.27*np.sin(3.98*angle)
    elif kind==2:
        wavelet=np.sin(angle+.32*np.sin(2*angle))+.29*np.sin(2*angle)
    else:
        wavelet=np.sin(angle+.9*np.exp(-t*19)*np.sin(angle*2.0))+.32*np.sin(3*angle)
    return wavelet*env*np.minimum(1,(duration-t)*18)

def foley():
    for m in ['sand','wet','stone','wood','snow']:
        for i in range(3):
            t=wave(.36)
            a=bend(t,160+i*12,68,.022)*np.exp(-35*t)*.7
            a+=.24*noise(t,220,170)*np.exp(-28*t)
            if m=='sand' or m=='snow':
                a+=.32*noise(t,3200 if m=='sand' else 1700,1560)*np.exp(-16*t)*(1-np.exp(-t*95))
                for _ in range(30):
                    s=wave(.025)
                    put(a,RNG.exponential(.044),noise(s,RNG.uniform(2000,6800),720)*np.exp(-s*170)*.16)
            if m=='wet':
                a+=.53*noise(t,1100,1090)*np.exp(-15*t)
                for _ in range(15):
                    b=wave(.063)
                    h=RNG.uniform(250,1700)
                    put(a,RNG.exponential(.054),bend(b,h,h*1.65)*np.exp(-53*b)*.29)
            if m=='wood':
                a+=bend(t,370,330,.015)*np.exp(-83*t)*.42+.18*noise(t,520,440)*np.exp(-16*t)
            if m=='stone':
                a+=.44*noise(t,1100,980)*np.exp(-54*t)+.16*noise(t,3000,1700)*np.exp(-25*t)
            save(m+str(i),a*(1-np.exp(-5000*t)))
    for name,seconds,f0,f1 in [('swoop',.4,380,1860),('flip',.18,1670,520),('rush',.61,270,930)]:
        t=wave(seconds)
        u=t/seconds
        save(name,((1-u)*noise(t,f0,f0*.45)+u*noise(t,f1,f1*.44))*np.sin(PI*u)**2)
    for name,seconds,weight in [('bonk',.68,1),('land',.38,.55),('crunch',.9,1.4)]:
        t=wave(seconds)
        x=(bend(t,236,46,.022)+.62*noise(t,115,85))*np.exp(-t*13/weight)
        x+=noise(t,1820,1400)*np.exp(-t*64)*.67
        if name=='crunch':
            for j in range(18):
                s=wave(.18)
                hz=RNG.uniform(1100,4800)
                put(x,RNG.exponential(.133),bend(s,hz,hz*.87,.002)*np.exp(-38*s)*.39)
        save(name,x)
    for name,seq in [('choose',[79,84]),('tick',[72]),('earn',[76,83,88]),('pay',[69,62]),('task',[64,67,71,74,79]),('loss',[57,54,50,49]),('win',[60,64,67,71,74,79,83,84])]:
        delay=.048 if len(seq)<4 else .106
        y=wave(len(seq)*delay+.67)*0
        for i,n in enumerate(seq):
            put(y,i*delay,pluck(n,.64,1 if name!='loss' else 2))
        save(name,y)

def theme():
    # A dry, syncopated courtyard waltz on plucked strings, upright bass and brushed percussion.
    beat=60/121
    bars=[(40,[55,59,64]),(47,[54,57,63]),(40,[55,59,64]),(43,[55,59,62]),
          (45,[57,60,64]),(50,[57,60,66]),(43,[55,59,62]),(47,[54,57,63]),
          (40,[55,59,64]),(40,[56,59,62]),(45,[57,60,64]),(45,[57,60,63]),
          (40,[55,59,64]),(42,[54,57,60]),(47,[54,57,63]),(47,[57,63,66])]
    mel=[[76,79,78,76],[75,71,69],[67,71,76,79],[78,74],
         [72,76,81],[78,76,74,72],[71,74,79],[78,75,71],
         [76,79,83,82],[80,76,74],[72,76,81],[84,83,81,78],
         [79,76,71,67],[69,72,78],[75,78,83],[71,None,75,78]]
    x=wave(len(bars)*beat*3)*0
    t=wave(.24)
    bass_drum=bend(t,163,54,.018)*np.exp(-20*t)
    for bar,(bass,chord) in enumerate(bars):
        start=bar*3*beat
        put(x,start,pluck(bass,1.14,2)*.68)
        put(x,start,bass_drum*.73)
        for offset in [1,2]:
            for j,n in enumerate(chord):
                put(x,start+beat*offset+.012*j,pluck(n,.27,0)*(.22 if offset==1 else .16))
        for off in range(6):
            put(x,start+beat*.5*off,noise(t,7400,1450)*np.exp(-t*49)*(.041 if off%2 else .018))
        put(x,start+beat*2,noise(t,1750,910)*np.exp(-29*t)*.09)
        for i,n in enumerate(mel[bar]):
            if n is not None:
                put(x,start+[0,1.0,2,2.56][i]*beat,pluck(n,.5,1)*(.47 if i==0 else .36))
    x+=np.roll(x,int(beat*.76*RATE))*.113+np.roll(x,int(.074*RATE))*.09
    x[:340]*=np.linspace(0,1,340)
    save('river',x)
def scooter():
    global RNG
    RNG = np.random.default_rng(2026)
    t=wave(2.4)
    roll=noise(t,360,261)*.12+noise(t,2430,1380)*.049
    roll*=1+.38*np.sin(2*PI*27*t)+.21*np.sin(2*PI*21*t)
    for i in range(10):
        for dt,gain in [(0,.64),(.059,.40)]:
            s=wave(.081)
            put(roll,i*.24+dt,(bend(s,320,130)+noise(s,1754,717)*.57)*gain*np.exp(-s*76))
    roll[:90]*=np.linspace(0,1,90)
    save("wheel",roll)
    t=wave(.61)
    clinks=np.zeros_like(t)
    for i,h in enumerate([137.,728.,1893.,4117.,291.]):
        clinks+=bend(t,h*1.08,h,.003)*np.exp(-t*(31+6*i))*.3
    clinks+=noise(t,2500,1681)*np.exp(-t*79)*.38
    save("latch",clinks+.68*np.roll(clinks,int(RATE*.077)))
    save("clatter",clinks+np.roll(clinks,int(RATE*.058))*.9+np.roll(clinks,int(RATE*.17))*.58+
           np.roll(clinks,int(RATE*.242))*.46+bend(t,117,57,.086)*np.exp(-t*11)+noise(t,1768,895)*.18*np.exp(-t*8))
    t=wave(.42)
    u=t/.42
    f=2*PI*(u+.24)
    save("whip",(noise(t,2800,1867)*.18+bend(t,1253,399,.096)*.11)*np.sin(PI*u)**.8*(1.+.74*np.cos(f))+
         np.sin(2*PI*(623*t+.8*np.sin(2*PI*u)))*.026)
    save("push",noise(t,1150,980)*.36*np.exp(-t*17)+bend(t,129,73)*np.exp(-t*33)+
         noise(t,2870,1230)*.28*np.sin(PI*u)**1.57)
    x=np.zeros_like(wave(.93))
    for i,n in enumerate([78,81,86,90]):
        put(x,.043*i,pluck(n,.61,1)*.42)
    put(x,0,clinks*.89)
    save("skatewin",x)

def verge():
    """A soft low heel and two rustles as the sole brushes past grass."""
    global RNG
    other = RNG
    RNG = np.random.default_rng(857)
    for variation in range(3):
        t = wave(.305)
        bend_s = bend(t, 129 + variation * 8, 64, .026)
        heel = (.45 * bend_s + .16 * noise(t, 178, 104)) * np.exp(-31 * t)
        leaves = noise(t, 1870 + 95 * variation, 985) * .41
        leaves *= np.exp(-18*t) * (1 - np.exp(-102*t))
        for j in range(7):
            dip = RNG.uniform(.035, .155)
            leaves += noise(t, 900 + j * 250, 630) * .066 * np.exp(-((t-dip)/.014)**2)
        save("grass"+str(variation),(heel+leaves)*(1-np.exp(-560*t)),.64)
    t = wave(.335)
    # A short, rounded glissando at the apex of a cartoon ricochet.
    x = .48*bend(t, 456, 765, .026) + .25*bend(t, 688, 1146, .024)
    y = .16*bend(t, 1500, 1134, .025)
    put(x,.046,y * np.exp(-t*15))
    save("glint", x * (1 - np.exp(-98*t)) * np.exp(-t*15), .55)
    RNG = other


if __name__=='__main__':
    foley()
    theme()
    scooter()
    verge()
