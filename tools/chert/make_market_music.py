"""Print the original score and cart foley for ЧЁРТ / Тормоза потом.

Run with Python 3, NumPy and FFmpeg built with libvorbis. No soundfonts,
samples, network calls or machine-wide preferences. The default output is
game/audio/market. Use --only to audition a single arrangement or 'foley'.
"""
from argparse import ArgumentParser
from functools import lru_cache
from pathlib import Path
import subprocess

import numpy as np

BASE = Path(__file__).resolve().parents[2] / "game/audio/market"
SR = 32000
TAU = np.pi * 2
RNG = np.random.default_rng(20485)
BARS = 48
# Tonic, tempo, offbeat delay, common name.
TRACKS = {
    "orchard": (62, 150, .038, "Яблочная"),
    "fair": (64, 160, .021, "Без весов"),
    "pier": (59, 140, .007, "Последний паром"),
}
LOOPS = {"tyres", "basket", "wind", "brake", "skid"} | set(TRACKS)


def tline(length):
    return np.arange(round(length * SR), dtype=np.float64) / SR


def hz(midi):
    return 440. * 2 ** ((midi - 69.) / 12.)


def fall(t, f0, f1, tau):
    return np.sin(TAU * (f1*t + (f0-f1)*tau*(1.-np.exp(-t/tau))))


def band(t, centre=460, spread=300, rng=RNG):
    # Periodic filtered noise, so the wheel and wind beds wrap at zero cost.
    f = np.fft.rfftfreq(t.size, 1./SR)
    shape = np.exp(-.5*((f-centre)/spread)**2) * np.minimum(1., f/42.)
    x = np.fft.irfft(np.fft.rfft(rng.standard_normal(t.size))*shape, n=t.size)
    return x / max(1.e-7, np.std(x))


def gate(t, attack=.003, release=.035):
    return np.minimum(1., t/attack)*np.minimum(1., (t[-1]-t)/release)


def put(out, start, sound, level=1., pan=0., loop=True):
    # Negative pickups and the tails of the final drum fill play across bar 1.
    head = int(round(start*SR))
    if loop:
        head %= out.shape[0]
    if head >= out.shape[0] or head < 0:
        return
    n = min(out.shape[0]-head, sound.size)
    g = level * np.sqrt([1.-pan, 1.+pan]) if out.ndim == 2 else level
    if out.ndim == 2:
        out[head:head+n] += sound[:n, None]*g
    else:
        out[head:head+n] += sound[:n]*g
    if loop and n < sound.size:
        put(out, .0, sound[n:], level, pan, False)


def save(folder, name, samples, quality=2.0):
    path = folder / (name+".ogg")
    channels = 1 if samples.ndim == 1 else samples.shape[1]
    cmd = ["ffmpeg", "-hide_banner", "-v", "error", "-y", "-f", "f32le",
           "-ar", str(SR), "-ac", str(channels), "-i", "pipe:0", "-map_metadata", "-1",
           "-fflags", "+bitexact", "-flags:a", "+bitexact",
           "-codec:a", "libvorbis", "-q:a", str(quality)]
    if name in TRACKS:
        cmd += ["-metadata", "title="+TRACKS[name][3], "-metadata", "album=Тормоза потом"]
    subprocess.run(cmd + [str(path)], input=np.asarray(samples, dtype="<f4").tobytes(), check=True)
    # Keep editor previews on the same loop setting as the in-game player.
    cfg = path.with_suffix(".ogg.import")
    if cfg.exists():
        value = "loop=true" if name in LOOPS else "loop=false"
        text = cfg.read_text()
        fixed = text.replace("loop=false", value).replace("loop=true", value)
        if fixed != text:
            cfg.write_text(fixed)
    level = 20*np.log10(np.mean(samples**2)**.5)
    peak = 20*np.log10(np.max(np.abs(samples)))
    print(f"{name:>9}   {len(samples)/SR:6.2f} s   rms {level:5.2f}   "
          f"pk {peak:5.2f}   {path.stat().st_size/1024:6.1f} KiB", flush=True)


def impact(t, high, low, decay, body=.025):
    return fall(t,high,low,body)*np.exp(-t*decay)*gate(t,.0008,.02)


@lru_cache(maxsize=128)
def drum(name, variant=0):
    # A dozen small variations of the same kit, including ghost strokes.
    seed = variant*37 + sum(ord(ch)*(i+21) for i,ch in enumerate(name))
    dice = np.random.default_rng(seed)
    def noise(centre, spread):
        return band(t,centre,spread,dice)
    tune = dice.uniform(.972,1.032)
    if name == "kick":
        t = tline(.46)
        x = .91*impact(t,165,54*tune,11.,.024) + .38*impact(t,250,112,26.,.012)
        x += .081*noise(1950,1550)*np.exp(-t*191)
    elif name in ("snare", "rim"):
        t = tline(.45)
        rim = name == "rim"
        x = .5*impact(t,249,182*tune,22) + .22*impact(t,438,324*tune,29)
        top = noise(3100,2300)*.82 + .18*noise(7960,2660)
        x += ((.081 if rim else .309)*top*np.exp(-t*(33 if rim else 13.2)) +
              .087*noise(760,440)*np.exp(-t*28))
        x += (.92 if rim else .26)*impact(t,1860*tune,712*tune,135,.004)
        x += .085*np.roll(top,322)*np.exp(-t*45)
    elif name.startswith("tom"):
        t = tline(.61)
        f = (176,130,92)[int(name[-1])]*tune
        x = .65*impact(t,f*1.32,f,10,.065) + .4*impact(t,f*2.6,f*1.7,17,.038)
        x += .16*noise(1700,1330)*np.exp(-t*54)
    elif name in ("hat", "open", "ride", "crash", "tamb"):
        duration, decay = {"hat":(.13,55),"open":(.37,12),"ride":(.78,7),
                           "crash":(1.81,3.4),"tamb":(.2,35)}[name]
        t = tline(duration)
        foil = sum(np.sin(TAU*t*f*tune+.11*np.sin(TAU*(k+2)*51*t))
                   for k,f in enumerate([2927,3423,4252,4683,5579,6813,7347,8422]))/5.
        sand = .27*noise(6750,1950) + .13*noise(10600,3470)
        if name in ("ride","crash"):
            sand += .13*noise(3150,1450)
        if name == "ride":
            foil += .76*np.sin(TAU*2121*t*tune)*np.exp(-t*6.2)
        if name == "tamb":
            sand *= .53+.46*np.sin(TAU*t*47)
        x = (.28*foil + sand)*np.exp(-decay*t)
    elif name in ("block", "bell"):
        t = tline(.28)
        f = (927 if name=="block" else 535)*tune
        x = impact(t,f*1.14,f,42,.005)+.49*impact(t,f*1.7,f*1.52,25,.007)
        x += .15*noise(2600,1410)*np.exp(-t*121)
    else:
        t = tline(.27)
        scrape = .5+.47*np.sin(TAU*(48*t-36*t*t))
        x = noise(3900,2150)*scrape*np.exp(-t*9.3)
    return (x*gate(t,.0007,.026)).astype(np.float32)


@lru_cache(maxsize=700)
def string(note, steps, voice, bend=0):
    # A displaced pluck, a pickup close to the bridge and a slightly stiff
    # string. Each overtone has its own decay. Skanks mute at the fretboard.
    duration = steps*.01
    sustain = voice in ("surf","trem")
    bass = voice == "bass"
    short = voice == "chop"
    t = tline(duration+.062)
    f = hz(note)
    rng = np.random.default_rng(round(note*1000)+steps*19+len(voice))
    if bass:
        attack, roll, edge, touch, pluck, pickup = .0022, 3.05, .66, .041, .224, .26
    elif short:
        attack, roll, edge, touch, pluck, pickup = .0008, 13.5, 1.17, .107, .194, .106
    elif sustain:
        attack, roll, edge, touch, pluck, pickup = .0016, 2.57, .96, .072, .177, .19
    else:
        attack, roll, edge, touch, pluck, pickup = .0017, 4.72, .91, .034, .211, .165
    slide = .046 if sustain else .022
    phase = f*t + f*(.009 + (2.**(bend/12.)-1.))*slide*(1.-np.exp(-t/slide))
    if sustain:
        phase += .168*np.sin(TAU*t*5.36)*(1-np.exp(-t*7.))
    y = np.zeros_like(t)
    for k in range(1, min(16, int(.42*SR/f))):
        amp = np.sin(np.pi*k*pluck)*np.sin(np.pi*k*pickup)/k**1.28
        y += amp*np.sin(TAU*phase*k*(1.+.000015*k*k))*np.exp(-t*(roll+k*edge))
    if bass:
        y += .20*np.sin(TAU*phase)*np.exp(-t*3.62)
        y = np.tanh(y*1.32)
    elif sustain:
        y += .28*np.sin(TAU*phase)*np.exp(-t*2.85)
        y = .91*np.tanh(y*1.67)
    else:
        y = np.tanh(y*2.97)
    if voice == "trem":
        y *= .74+.26*np.sin(TAU*t*6.02)
    y += touch*band(t,2100 if bass else 3780,1900,rng)*np.exp(-t*102)
    return (y*gate(t,attack,.071 if not short else .043)).astype(np.float32)


@lru_cache(maxsize=600)
def wind(note, steps, voice):
    # Bell formants, breath, late vibrato, a little overshoot on the attack.
    t = tline(steps*.01+.074)
    f = hz(note)
    brass = voice in ("brass","bone")
    sax = voice == "reed"
    rise = 1. - np.exp(-t*(85 if brass else 49))
    phase = f*t - f*(.00138 if brass else .0007)*(1.-np.exp(-t/.023))
    phase += .034*np.sin(TAU*t*5.43)*(1.-np.exp(-t*4.51))
    if voice == "organ":
        tone = sum(np.sin(TAU*phase*n)*a for n,a in [(1,.45),(2,.29),(3,.121),(4,.081),(6,.092)])
        return (tone*(.88+.12*np.sin(TAU*t*6.2))*gate(t,.013,.072)).astype(np.float32)
    if voice == "steel":
        partials = [(1.,.71,3.6),(2.01,.38,5.4),(2.976,.19,6.42),(4.016,.13,9.32),(5.764,.085,9.3)]
        tone = sum(a*np.sin(TAU*f*t*k)*np.exp(-t*d) for k,a,d in partials)
        return (tone*gate(t,.0025,.071)).astype(np.float32)
    centre = {"reed":1260,"brass":1780,"bone":870}.get(voice,940)
    y = np.zeros_like(t)
    for n in range(1, min(15, int(9800/f))):
        bell = .46 + 1.05*np.exp(-.5*((n*f-centre)/690)**2)
        amp = (.46 if (sax and n%2==0) else 1.) * bell/n**.87
        harmonic = np.sin(TAU*phase*n) * (.73+.27*rise**(n*.65))
        y += amp*harmonic*np.exp(-t*(.47+.088*n))
    rng = np.random.default_rng(round(note*100)+steps)
    y = .75*np.tanh(y*1.12) + .023*band(t,2600,1760,rng)
    return (y*rise*gate(t,.006,.074)).astype(np.float32)

# The call starts on the tonic, pops up by a fifth, then answers two
# eighths later. In the orchard the third and sixth are major. Market stalls
# and the harbour slip into minor but the syncopation stays recognisable.
# Melody tuples are (onset in eighths, semitones from tonic, length in eighths).
HOOK = [
    [(0,12,1.),(1,14,.5),(1.5,16,1.),(3,19,1.5),(5,16,.75),(6,14,.73),(7,12,1.)],
    [(1,9,1.25),(3,12,1.),(4,14,1.67),(6,12,1.28)],
    [(0,16,.7),(1,19,1.),(2.5,21,1.),(4,19,.6),(5,16,.7),(6,12,1.4)],
    [(1,11,1.),(2,14,.7),(3,11,.9),(5,7,1.4),(7,11,.58)],
    [(0,12,.8),(1,14,.5),(1.5,16,1.05),(3,21,1.6),(5,19,1.),(6,16,1.2)],
    [(1,17,.9),(2.5,16,.68),(3.5,12,1.36),(6,9,1.4)],
    [(0,14,1.9),(2.5,9,1.),(4,5,.77),(5,9,.8),(6,12,1.4)],
    [(0,11,.9),(1.5,14,.92),(3,7,2.),(6,7,.63),(7,11,.61)],
]
CHORUS = [
    [(0,17,2.),(2.5,16,.78),(3.5,14,1.1),(5,12,1.58)],
    [(1,17,.63),(2,17,.65),(3,20,1.15),(5,17,1.),(6,14,1.)],
    [(0,16,1.),(1,19,2.1),(4,16,1.),(5,14,.72),(6,12,1.33)],
    [(1,13,.72),(2,16,.61),(3,21,1.36),(5,16,1.3),(7,13,.62)],
    [(0,14,2.36),(3,12,.68),(4,9,.68),(5,5,1.92)],
    [(1,9,.88),(2.5,12,1.14),(4,17,.69),(5,16,.71),(6,14,1.26)],
    [(0,14,1.),(1,17,1.8),(3.5,19,1.74),(6,17,1.32)],
    [(0,11,.71),(1.5,14,.79),(3,19,.84),(4,17,.67),(5,14,.67),(6,11,.79)],
]
DARK_CHORUS = [
    [(0,17,2.),(2.5,15,.78),(3.5,14,1.1),(5,12,1.58)],
    [(1,17,.63),(2,17,.65),(3,19,1.15),(5,17,1.),(6,14,1.)],
    [(0,15,1.),(1,19,2.1),(4,15,1.),(5,14,.72),(6,12,1.33)],
    [(1,13,.72),(2,15,.61),(3,19,1.36),(5,15,1.3),(7,13,.62)],
    [(0,12,2.36),(3,10,.68),(4,8,.68),(5,3,1.92)],
    [(1,8,.88),(2.5,12,1.14),(4,17,.69),(5,15,.71),(6,14,1.26)],
    [(0,14,1.),(1,17,1.8),(3.5,20,1.74),(6,17,1.32)],
    CHORUS[-1],
]
# Seventh chords and bass steps in semitones.
SHAPES = {"6": (0,4,7,9), "maj": (0,4,7,11), "m": (0,3,7,10),
          "7": (0,4,7,10), "half": (0,3,6,10), "sus": (0,5,7,10), "min6":(0,3,7,9)}
BRIGHT = [
    [(0,"6"),(5,"6"),(0,"6"),(-5,"7"),(-3,"m"),(5,"6"),(2,"m"),(-5,"7")],
    [(5,"6"),(5,"min6"),(0,"6"),(-3,"7"),(2,"m"),(5,"6"),(-5,"sus"),(-5,"7")],
    [(-3,"m"),(-8,"7"),(-3,"m"),(-3,"7"),(2,"m"),(5,"6"),(2,"7"),(-5,"7")],
]
DARK = [
    [(0,"min6"),(5,"m"),(0,"min6"),(-5,"7"),(-4,"maj"),(5,"m"),(2,"half"),(-5,"7")],
    [(5,"m"),(-2,"7"),(3,"6"),(3,"7"),(-4,"maj"),(5,"m"),(2,"half"),(-5,"7")],
    [(-4,"6"),(-5,"7"),(0,"m"),(-2,"7"),(3,"6"),(5,"m"),(2,"half"),(-5,"7")],
]


def register(pitch, low):
    return low+(pitch-low)%12


def splashback(x, time, width):
    # A stereo spring tail. Each reflection disperses a pluck differently.
    y = np.zeros_like(x)
    for n,(seconds,amp) in enumerate(((.039,.23),(.059,.18),(.087,.14),(.13,.097),
                                      (.149,.073),(.184,.061),(.257,.053),(.324,.029))):
        taps = int(round((seconds+(.0014 if n%2 else -.0014))*SR))
        rev = np.roll(x[:, ::-1] if n%2 else x,taps,axis=0)
        y += (amp if n%3!=1 else -amp)*rev
    # Swapped echoes are metrical so the wrap back to the head stays in time.
    y += np.roll(x[:, ::-1],round(time*SR),axis=0)*.245
    y += np.roll(x,round(time*2*SR),axis=0)*.085
    # Dispersive wash behind the discrete taps, using a short stereo IR.
    rng = np.random.default_rng(511)
    t = tline(.77)
    size = 1 << 16
    frame = size-t.size
    for side in range(2):
        ir = band(t,1700,1580,rng)*np.exp(-7.*t)*np.minimum(1.,24*t)
        response = np.fft.rfft(ir*.17/np.linalg.norm(ir),size)
        for start in range(0,len(x),frame):
            signal = x[start:start+frame,side]
            wet = np.fft.irfft(response*np.fft.rfft(signal,size),size)
            put(y[:,side],start/SR,wet,.95)
    return x + y*width


def score(folder, name, quality):
    tonic,bpm,lag,_ = TRACKS[name]
    orchard, fair, pier = name=="orchard", name=="fair", name=="pier"
    rng = np.random.default_rng(3015+tonic)
    n = round(BARS*4*60*SR/bpm)
    beat = n/(SR*4*BARS)
    rhythm = np.zeros((n,2),np.float32)
    chord = np.zeros_like(rhythm)
    melody = np.zeros_like(rhythm)
    form = (0,1,0,2,1,0)
    chart = BRIGHT if orchard else DARK

    def place(bus, at, wave, amp, pan, late=0., accuracy=.004):
        age = rng.uniform(-accuracy,accuracy)
        put(bus,beat*(bar*4+at)+late+age,wave,amp*rng.uniform(.94,1.04),pan)

    def hit(instrument, at, amp, pan=.0, dice=4):
        place(rhythm,at,drum(instrument,int(rng.integers(dice))),amp,pan,accuracy=.0028)

    def play(bus, at, note, length, instrument, amp, pan=.0, bend=0, delay=.0):
        steps = max(4,round(length*beat*100))
        if instrument in {"chop","surf","trem","bass","pluck"}:
            wave = string(note,steps,instrument,bend)
        else:
            wave = wind(note,steps,instrument)
        place(bus,at,wave,amp,pan,delay)

    for bar in range(BARS):
        arc, local = divmod(bar,8)
        section = form[arc]
        root, shape = chart[section][local]
        successor = chart[form[((bar+1)%BARS)//8]][(bar+1)%8][0]
        notes = SHAPES[shape]
        third, fifth = notes[1],notes[2]
        voicing = sorted(register(tonic+root+pitch,57 if fair else 55) for pitch in notes)
        bass = register(tonic+root,33)
        next_bass = register(tonic+successor,33)
        stop = bar in [15,31,47]
        solo = section==2
        thin = (arc==4 and local<2) or (solo and local<2 and not fair)
        # A different accent every two bars. Snare flam, floor tom and
        # splash send off the turnaround without freezing the pulse.
        if not thin or local==0:
            hit("kick",0.,.78)
        if not thin:
            if local%2==0 or fair:
                hit("kick",1.5+lag,.44)
            hit("kick",2.,.62)
            if not stop and local in (1,3,4,6):
                hit("kick",2.75,.41)
        for j in (1,3):
            if stop and j==3:
                continue
            stick = thin or (orchard and arc in (0,3) and local<5)
            main = "rim" if stick else "snare"
            hit(main,j+.012,.60 if stick else .85,-.06)
            if fair and not stick:
                hit("rim",j-.029,.22,.21)
            if not thin and j==1 and local%2:
                hit("snare",1.75,.132,.05)
        for j in range(8):
            if stop and j>=5:
                continue
            at = j*.5 + (lag if j%2 else 0.)
            if thin and j%2==0:
                continue
            cymbal = "ride" if (pier and arc in (1,2,5)) else ("open" if j==7 and local in (0,2,5,6) else "hat")
            hit(cymbal,at,.211 if j%2 else .163,-.29 if cymbal=="ride" else .23)
            if (orchard or arc==5) and j in (2,6) and not thin:
                hit("tamb",at,.182,.55)
        if fair:
            for j in ([0,1.5,3] if local%2==0 else [1,2]):
                if not stop or j<2.:
                    hit("block" if arc!=5 else "bell",j+lag*.64,.115,.5)
            hit("guiro",.253,.24,-.58)
            if not thin:
                hit("guiro",2.23,.24,-.55)
        if local==0 and not thin:
            hit("crash",.0,.29,.36)
        if local==7:
            for j in range(7 if stop else 4):
                at = (2.25 if stop else 3.)+.25*j
                which = "snare" if j<2 else "tom"+str(min(2,(j-1)//2))
                hit(which,at,.29+.21*((j+1)%2),min(.48,j*.17-.35))
        # The bass is mostly short. The fifth often anticipates the backbeat.
        walk = [(0.,bass,.83,1.),(.84,bass,.27,.53),(1.51+lag,bass+fifth,.57,.77),
                (2.27,bass+12,.57,.74),(3.06,bass+third,.38,.69),(3.55,next_bass-1,.41,.62)]
        if local%2:
            walk = [(0.,bass,1.12,1.),(1.5,bass+fifth,.67,.75),(2.1,bass+third,.53,.79),
                    (2.82,bass+fifth,.49,.72),(3.51,next_bass+1,.39,.67)]
        if thin or pier and local in (0,4):
            walk = [(0.,bass,1.34,1.),(1.54,bass+fifth,.62,.72),
                    (2.5,bass,.83,.89),(3.47,bass+12,.39,.59)]
        for at, note, span, amp in walk:
            if stop and at>2.:
                continue
            play(rhythm,at,note,span,"bass",.632*amp,bend=-1 if solo and at==.0 else 0)

        for j in range(4):
            # Upstrokes on the 'and', sometimes answered by a muted downstroke.
            if stop and j>=2 or thin and j in (0,2):
                continue
            at = j+.5+lag
            shape_notes = voicing if j%2==0 else voicing[1:]+[voicing[0]+12]
            for k,note in enumerate(shape_notes):
                play(chord,at,note,.18 if not pier else .28,"chop",
                     .256 if j%2==0 else .211,-.40,delay=k*.0063)
            if j in (0,2) and not solo:
                for note in voicing[1:]:
                    play(chord,at+.01,note-12,.33,"organ",.096,.42)
            if j==2 and fair:
                hit("rim",at+.25,.115,-.52)
        if pier and not stop:
            for j,note in enumerate(voicing+[voicing[-2]]):
                play(chord,j*.75+lag,note,.86,"trem",.158,.53)
        if orchard and local in (1,3,5,6):
            for j,degree in enumerate([0,2,3]):
                play(chord,2.52+j*.46,voicing[degree]+12,.49,"steel",.13,.57)

        if section==2:
            # The break is a conversation between the low horn and the strings.
            arpeggio = [notes[0],notes[2],notes[1],notes[3],12,12+third,12+fifth,12]
            if local%2:
                arpeggio = [12+fifth,12+third,12,notes[3],fifth,third,0,third]
            for j,pitch in enumerate(arpeggio):
                if stop and j>=4:
                    break
                at = .5*j+(lag if j%2 else .0)
                play(melody,at,tonic+root+pitch,.47,"surf" if not fair else "pluck",
                     .376 if j%2 else .46,.10,bend=-1 if j in (0,4) else 0)
                if pier:
                    play(melody,at+.242,tonic+root+pitch,.29,"trem",.258,-.27)
            if local%2==0:
                for at,pitch in [(1.01,0),(1.51,third),(2.62,fifth)]:
                    play(melody,at,tonic+root+pitch-12,.53,"bone",.268,-.32)
            continue
        phrases = HOOK if section==0 else (CHORUS if orchard else DARK_CHORUS)
        main = {"orchard":("surf","reed","steel","","surf","surf"),
                "fair":("brass","surf","reed","","brass","brass"),
                "pier":("trem","bone","surf","","reed","trem")}[name][arc]
        for j,(eighth,degree,duration) in enumerate(phrases[local]):
            if section==0 and not orchard:
                degree = {9:8,16:15,21:20}.get(degree,degree)
            note = tonic+degree
            at = .5*eighth+(lag if eighth%2 else 0.)
            octave = -12 if main in ("reed","bone") or fair and main=="brass" else 0
            if arc==2 and j==1 and local%2:
                note -= 12
            if stop and at>=3. and bar!=47:
                continue
            breath = .83 if main in ("reed","brass") else .97
            volume = {"surf":.51,"trem":.585,"brass":.466,"reed":.489,"steel":.404,"bone":.441}[main]
            slide = -1 if j==0 and local in (0,2,4,6) else 0
            play(melody,at,note+octave,.5*duration*breath,main,volume,.08,slide)
            if main in ("surf","trem"):
                play(melody,at,note-.064-(12 if pier else 0),.43*duration,"surf",.223 if pier else .107,-.39,slide,delay=.013)
            if main=="brass" and j in (0,2):
                play(melody,at,note-24,.41*duration,"bone",.261,-.20,delay=.008)
                if j==0:
                    play(melody,at,note-.05,.24*duration,"brass",.131,.43,delay=.017)
            if arc==5 and (j==0 or duration>1.3):
                play(melody,at,note-.08-(12 if not fair else 0),.4*duration,
                     "reed" if not fair else "trem",.199,.33,delay=.011)
            if pier and main in ("trem","surf") and duration>1.1:
                play(melody,at+.244,note,.25,"trem",.222,-.29)
        if local in (1,3,5) and not thin:
            for j in range(2):
                note = voicing[1+j]
                play(chord,3.25+j*.276,note,.25,"brass" if fair else "steel",.177,-.35)
    # Parallel amp, spring and tape paths. All delays are circular.
    x = rhythm + .91*splashback(chord,beat*.75,.43)
    x += splashback(melody,beat*.75,.79 if not pier else 1.16)
    # Dynamic gain makeup anchored to the whole take, not the loudest drum.
    x *= .208 / np.sqrt(np.mean(x*x))
    x = np.tanh(x) * .924
    save(folder,name,x,quality)
    drum.cache_clear()
    string.cache_clear()
    wind.cache_clear()


def clink(freq, length, damping, ratios=(1.,1.412,2.707,4.896)):
    t = tline(length)
    modes = sum(np.sin(TAU*t*freq*k)*np.exp(-t*damping*(1.+i*.57))/(1.+i*.68)
                for i,k in enumerate(ratios))
    return modes*gate(t,.00062,.032)


def drop(t, amount, speed):
    # Wet snap, bubbles and a receding low splash. Speed changes the scale.
    bed = (.31*band(t,355,270)+.15*band(t,1430,970)+.08*band(t,4180,2900))
    x = bed*np.exp(-t*speed*5.6)*gate(t,.012,.08)
    for _ in range(amount):
        s = tline(.108)
        f = RNG.uniform(415,2920)*speed
        bubble = .26*impact(s,f,f*1.77,68,.021)
        put(x, RNG.exponential(.097/speed), bubble, RNG.uniform(.35,1.), loop=False)
    return x


def foley(folder):
    def write(name, signal, rms=.147):
        if name not in LOOPS:
            signal *= gate(tline(len(signal)/SR),.00067,.023)
        scale = np.sqrt(np.mean(signal*signal))
        wave = .865*np.tanh(signal*rms/(scale*.865))
        save(folder,name,wave,2.35)

    # Four caster drums strike different points as the warped wheels turn.
    t = tline(2.4)
    angle = TAU*t/2.4
    x = (.204*band(t,132,90)+.157*band(t,328,210)+.109*band(t,1370,885))
    x *= .84+.13*np.cos(angle*23.)+.05*np.sin(angle*52.)
    x += .31*band(t,106,61)*np.maximum(0.,np.sin(5.*angle)+.45*np.cos(7.*angle))
    x += .079*band(t,2830,1740)
    for k,turns in enumerate((23,23,25,26)):
        period = 2.4/turns
        for i in range(turns):
            offset = period*(i+.224*k+RNG.uniform(-.041,.041))
            s = tline(.065)
            tick = .22*impact(s,374+26*k,148+13*k,67,.008)
            tick += .11*band(s,1190,670)*np.exp(-s*141)*gate(s,.001,.004)
            put(x,offset,tick,RNG.uniform(.5,1.6))
    for i in range(21):
        put(x,RNG.uniform(0,2.4),clink(RNG.uniform(183,319),.091,53),RNG.uniform(.31,.56))
    write("tyres",x,.177)

    t = tline(2.84)
    x = .031*band(t,714,579) + .012*band(t,3140,2405)
    for hit in range(47):
        base = RNG.uniform(0.,2.84)
        scale = RNG.uniform(.29,.88)
        for i in range(int(RNG.integers(2,6))):
            pitch = RNG.uniform(1960,2920)
            s = tline(.084)
            wire = .21*clink(pitch,.084,RNG.uniform(89,145), (1.,1.243,2.402,3.292))
            wire += .35*impact(s,1130,429,134,.003)
            grit = .27*band(s,3832,2472)+.23*band(s,1430,862)
            wire += grit*np.exp(-s*RNG.uniform(85,135))*gate(s,.00035,.012)
            put(x,base+i*.015+RNG.uniform(.0,.009),wire,scale/(1.+i*.57))
    write("basket",x,.137)

    t = tline(3.6)
    cycle = TAU*t/3.6
    x = .72*band(t,186,133)+.48*band(t,533,421)+.28*band(t,1270,880)
    x += (.17+.049*np.cos(7*cycle))*band(t,2710,1170)
    x *= .86+.087*np.sin(cycle*2.)+.041*np.sin(cycle*5.)+.093*np.cos(cycle*3.)
    write("wind",x,.165)

    t = tline(1.98)
    u = TAU*t/1.98
    x = .25*band(t,1450,1200) + .19*band(t,4680,2640) + .24*band(t,435,320)
    x += (.29+.13*np.sin(u*9))*np.sin(1811*u+8.5*np.sin(5*u)+1.4*np.cos(19*u))
    x += .14*np.sin(1902*u+4.1*np.sin(15*u))
    x += .32*np.sin(1006*u+7.2*np.sin(7*u)+1.2*np.cos(33*u))
    x *= .85+.12*np.sin(5*u)+.09*np.cos(18*u)
    write("brake",x,.155)

    t = tline(2.08)
    x = .185*band(t,3150,1970)+.23*band(t,442,360)
    s = tline(.026)
    for i in range(360):
        p = RNG.uniform(520,2900)
        grain = .52*impact(s,p*1.12,p*.69,RNG.uniform(153,276),.005)
        put(x,RNG.uniform(.0,2.08),grain,RNG.random())
    write("skid",x,.164)

    # A block, a two-note horn and a sprung cash drawer make the start.
    t = tline(.245)
    x = clink(833,.245,23.) + .57*impact(t,370,268,39,.012)
    write("count",x,.184)
    t = tline(.59)
    x = .88*clink(hz(84),.59,6.)
    for note in [67,72]:
        put(x,.021,wind(note,31,"brass"),.84,loop=False)
    put(x,.012,drum("kick"),.66,loop=False)
    write("go",x,.204)

    t = tline(.47)
    x = .63*clink(1412,.47,11.,(1.,1.996,3.042,4.42))
    put(x,.044,clink(2118,.417,12.),.61,loop=False)
    put(x,0.,drum("rim"),.56,loop=False)
    put(x,.071,clink(485,.114,36.),.39,loop=False)
    write("coin",x,.175)

    # A watermelon complains, deflates and bounces twice on its rind.
    t = tline(.978)
    phase = TAU*(89*t+66*(1.-np.exp(-t/.172))+.67*np.sin(TAU*7.3*t)*np.exp(-2.*t))
    nose = np.sin(phase+.89*np.sin(phase*2.))+.38*np.sin(phase*2.1)
    x = nose*np.exp(-1.94*t)*(1.-np.exp(-44*t))*np.clip(1.-(t-.218)/.138,.0,1.)
    s = tline(.386)
    wet = drop(s,21,1.43)
    put(x,.337,impact(s,282,64,15,.031)+wet*.86,.94,loop=False)
    put(x,.55,impact(s,213,113,24,.021)+wet*.56,.63,loop=False)
    put(x,.72,impact(s,344,161,35,.015),.34,loop=False)
    write("loss",x,.193)

    t = tline(.734)
    freq = 337.+155.*np.sin(TAU*t*10.)*np.exp(-4.2*t) - 161.*np.exp(-t*9.2)
    spring = TAU*np.cumsum(freq)/SR
    x = (np.sin(spring)+.47*np.sin(2.01*spring)+.23*np.sin(3.21*spring))*np.exp(-5.43*t)
    x += .12*band(t,2550,1190)*np.exp(-t*29.)
    put(x,0.,drum("rim"),.39,loop=False)
    write("jump",x,.184)

    t = tline(.54)
    x = .99*impact(t,201,61,14,.016)+.49*impact(t,346,108,19,.027)
    x += .33*band(t,242,197)*np.exp(-t*17) + .23*band(t,2310,1860)*np.exp(-t*47.)
    for i, pitch in enumerate([824,493,1218,610,550]):
        put(x,.016+i*.033,clink(pitch,.135,35.),.53/(1.+i*.5),loop=False)
    write("land",x,.179)

    t = tline(1.01)
    x = 1.28*impact(t,248,51,8.15,.048)+.48*impact(t,514,86,13,.026)
    x += .54*band(t,271,230)*np.exp(-t*8.)+.32*band(t,1830,1270)*np.exp(-t*16.)
    for i in range(29):
        when = min(.85,RNG.exponential(.168))
        f = RNG.uniform(182,1790)
        put(x,when,clink(f,.275,RNG.uniform(11,49)),.51*np.exp(-when*2.31),loop=False)
    write("crash",x,.177)

    t = tline(.468)
    tone = fall(t,1304,403,.169)
    x = (.41*tone + .19*band(t,1810,1140)+.21*band(t,509,374))*gate(t,.027,.32)
    write("drift",x,.166)
    t = tline(.928)
    u = t/.928
    x = (.49*band(t,412,344)*(1.-u)+.32*band(t,2650,1790)*u+.23*fall(t,144,727,.24))
    x *= np.sin(np.pi*u)**1.3
    put(x,.0,drum("kick"),.73,loop=False)
    write("boost",x,.183)

    t = tline(1.33)
    x = .48*impact(t,301,80,24,.026)
    for i,p in enumerate((393,662,381,412,1146,1487)):
        put(x,.033*i,clink(p,.154,31),.53,loop=False)
    put(x,.127,clink(1437,1.17,3.77,(1.,2.016,2.98,4.02)),.84,loop=False)
    put(x,.28,clink(2155,.96,5.12),.55,loop=False)
    write("finish",x,.186)

    t = tline(2.345)
    x = np.zeros_like(t)
    for i,(chord,span) in enumerate([((62,66,69),11),((66,69,74),11),((69,74,78),19),
                                      ((67,71,74),12),((69,73,76),15),((69,74,78),88)]):
        at = [0.,.144,.284,.554,.70,.899][i]
        for j,note in enumerate(chord):
            put(x,at+j*.004,wind(note,span,"bone" if not j else "brass"),.49,loop=False)
        put(x,at,drum("snare" if i!=5 else "kick",i%4),.56,loop=False)
    put(x,.893,drum("crash"),.49,loop=False)
    put(x,1.135,wind(86,70,"steel"),.34,loop=False)
    put(x,1.31,wind(90,85,"steel"),.237,loop=False)
    write("fanfare",x,.175)

    t = tline(1.25)
    x = drop(t,119,.82) + .53*impact(t,188,71,14,.027)
    x += .49*np.roll(drop(t,55,1.2),round(.09*SR))
    write("splash",x,.19)


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--only", choices=(*TRACKS,"foley"))
    parser.add_argument("--out", type=Path, default=BASE)
    parser.add_argument("--quality", type=float, default=2.9)
    config = parser.parse_args()
    config.out.mkdir(exist_ok=True, parents=True)
    for variant in TRACKS:
        if config.only in (None, variant):
            score(config.out, variant, config.quality)
    if config.only in (None,"foley"):
        foley(config.out)
