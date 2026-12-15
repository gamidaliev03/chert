"""Generate only the four original «Город против Зуева» scores and seven
effects. Requires numpy and ffmpeg with libvorbis. The synth functions from
make_market_music are read-only. No market or department audio is opened.
"""
from argparse import ArgumentParser
from functools import lru_cache
from pathlib import Path
import subprocess

import numpy as np

from make_market_music import (
    SR, TAU, band, clink, drum, fall, gate, hz, impact, put, register, string,
    tline, wind,
)

FOLDER = Path(__file__).resolve().parents[2] / "game/core/council/audio"
# Tempo, beats, title. The fourth theme brings back the radio melody in minor.
SCORES = {
    "ribbon": (147, 3, "С ленточкой, как вы просили"),
    "bulletin": (137, 4, "Двенадцать минут до эфира"),
    "committee": (163, 4, "Окно на лестнице"),
    "mandate": (127, 4, "Этот город помнит"),
}
BEDS = {"rain", "roll", "square", "gear"}
EFFECTS = {"shutter", "fanfare", "cheer"}


def render(folder, name, stereo, strength=1.22):
    if name not in (*SCORES, *BEDS, *EFFECTS):
        raise ValueError(name)
    path = folder / (name + ".ogg")
    samples = stereo - stereo.mean(axis=0)
    samples = np.tanh(samples * strength / (4.2 * samples.std()))
    samples *= .835 / np.abs(samples).max()
    args = ["ffmpeg", "-hide_banner", "-v", "error", "-y", "-f", "f32le",
            "-ar", str(SR), "-ac", "2", "-i", "pipe:0", "-map_metadata", "-1",
            "-fflags", "+bitexact", "-flags:a", "+bitexact",
            "-c:a", "libvorbis", "-q:a", "2.1"]
    if name in SCORES:
        args += ["-metadata", "title=" + SCORES[name][2],
                 "-metadata", "album=Город против Зуева"]
    subprocess.run(args + [str(path)], input=samples.astype("<f4").tobytes(), check=True)
    cfg = path.with_suffix(".ogg.import")
    if cfg.exists():
        loop = "loop=true" if name in (*SCORES, *BEDS) else "loop=false"
        content = cfg.read_text()
        result = content.replace("loop=false", loop).replace("loop=true", loop)
        if result != content:
            cfg.write_text(result)
    print(f"{name:10} {len(samples)/SR:6.2f} s  "
          f"rms {20*np.log10(samples.std()):6.2f} dB  "
          f"{path.stat().st_size/1024:6.1f} KiB", flush=True)


@lru_cache(maxsize=750)
def instrument(name, note, length):
    if name in ("chop", "pluck", "bass", "surf"):
        return string(note, length, name)
    if name in ("bone", "steel", "brass", "reed", "organ"):
        return wind(note, length, name)
    rng = np.random.default_rng(int(note * 91 + length))
    t = tline(length * .01 + .067)
    f = hz(note)
    p = f * t
    # The slightly detuned accordion's two sets of reeds have different
    # pressure curves. A short valve click ties the chord to the bass drum.
    if name in ("box", "tuba"):
        tuba = name == "tuba"
        p += (.035 if tuba else .012) * np.sin(TAU * t * 6.52)
        p -= f * (.003 if tuba else .0004) * (1. - np.exp(-t * 29))
        tone = np.zeros_like(t)
        for n in range(1, min(14, int(10400 / f))):
            peak = 460 if tuba else 1460
            level = .51 + .69 * np.exp(-.5 * ((n*f-peak)/590)**2)
            if not tuba and n % 2 == 0:
                level *= .58
            partial = np.sin(TAU*n*p)
            if not tuba:
                partial += .76 * np.sin(TAU*n*(p*.996 - .45*t))
                partial += .22 * np.sin(TAU*n*p*.5)
            tone += level * partial / n**(1.31 if tuba else 1.04)
        tone += .078 * band(t, 1650, 1250, rng) * np.exp(-t*84.)
        tone *= (.96 + .042*np.sin(TAU*t*4.42)) * np.exp(-t*(1.22 if tuba else .81))
        return np.tanh(.86*tone) * gate(t, .032 if tuba else .012, .081)
    if name == "wood":
        # Wrapped rubber mallet on rosewood with a quiet resonator.
        first = (np.sin(TAU*p) + .32*np.sin(TAU*2.005*p)) * np.exp(-t*4.52)
        overtone = np.sin(TAU*3.986*p) * np.exp(-t*16.2)
        edge = .23*np.sin(TAU*9.731*p) * np.exp(-t*45.)
        noise = .091 * band(t, 2070, 1270, rng) * np.exp(-t*127.)
        return (first + .51*overtone + edge + noise) * gate(t, .0017, .05)
    if name == "bows":
        # Several loose desks of strings. Two side taps in the concert hall
        # use a slow, independent drift instead of a fixed chorus copy.
        p += .085*np.sin(TAU*t*5.) * (1.-np.exp(-t*5.2))
        tone = np.zeros_like(t)
        for shift in (-.006, -.003, .002, .0049):
            angle = p * (1. + shift) + .021*np.sin(TAU*t*rng.uniform(3., 6.))
            angle += rng.uniform(0., 1.)
            for n in range(1, min(13, int(11400 / f))):
                tone += np.sin(TAU*n*angle)/n**1.26
        tone += .069*band(t, 3210, 2410, rng)
        return .41*tone * gate(t, min(t[-1]*.43, .139), .103) * np.exp(-t*.49)
    raise ValueError(name)


# Bass note and four upper voices. The three chords of the arch in G minor
# reappear twice, first in a waltz trio and then as the protest march.
G = (31, [54, 59, 62, 67])
Gm = (31, [53, 58, 62, 67])
Bb = (34, [53, 58, 62, 69])
Eb = (39, [55, 58, 62, 63])
D = (38, [54, 57, 60, 62])
Dm = (38, [53, 57, 60, 62])
F = (41, [53, 57, 60, 65])
C = (36, [52, 59, 62, 67])
Cm = (36, [55, 58, 60, 63])
Em = (40, [55, 59, 62, 64])
A = (33, [55, 57, 61, 64])
Am = (33, [55, 57, 60, 64])
B = (35, [54, 57, 63, 66])
FORM = {
    "ribbon": [G, Am, D, G, Em, A, Am, D, Gm, Cm, D, Gm, Eb, Bb, Cm, D,
               G, C, Am, D, Em, Am, D, D],
    "bulletin": [C, Am, D, G, C, Em, Am, G, F, Dm, Em, A, Dm, G, Dm, G],
    "committee": [Em, C, Am, B, Em, G, C, B, C, D, G, Em, Am, B, Em, B],
    "mandate": [Gm, Eb, Cm, D, Gm, Bb, Cm, D, Eb, F, Bb, Gm, Cm, Gm, Eb, D,
                Gm, Cm, F, Bb, Eb, Cm, D, D],
}
# Each cell lasts half a beat. Zero is a breath and -1 extends the note.
THEME = {
    "ribbon": [
        [71, 74, 79,-1, 78, 79], [81,-1, 76, 72,-1, 71],
        [69, 74, 78, 79, 81,-1], [79,-1,-1, 74, 0, 71],
        [67, 71, 76,-1, 74, 71], [73, 76, 81,-1, 79, 76],
        [72,-1, 71, 69, 67,-1], [66,-1, 69, 74,-1, 72],
        [70, 74, 79,-1, 77, 74], [75,-1, 72,-1, 67,-1],
        [66, 69, 74, 75, 74,-1], [70,-1, 67,-1, 0, 65],
        [67, 70, 75, 79, 77, 75], [74,-1, 70, 74, 77, 74],
        [75,-1,-1, 72, 67, 69], [66,-1, 69,-1, 74,-1],
        [79,-1, 78, 79, 74, 71], [72,-1, 76, 79,-1, 76],
        [81,-1, 79, 81, 76, 72], [74,-1, 78, 81,-1, 78],
        [83,-1, 79,-1, 76,-1], [81,-1, 76, 74, 72,-1],
        [69,-1, 72, 74, 78, 81], [86,-1,-1, 81, 78, 74],
    ],
    "bulletin": [
        [0, 67, 72, 76,-1, 74, 72, 67], [0, 69,-1, 72, 76,-1, 0, 79],
        [78,-1, 74, 72, 69,-1, 66, 69], [71,-1,-1, 74, 0, 71, 69, 67],
        [79,-1, 76, 74, 72,-1, 76, 79], [83,-1, 81,-1, 79, 76,-1, 71],
        [72,-1, 69, 72, 76, 79,-1, 76], [74,-1,-1, 0, 71,-1, 69, 67],
        [69, 72, 77,-1, 76,-1, 72,-1], [74, 69, 65,-1, 69,-1, 0, 72],
        [71,-1, 67, 71,-1, 74, 76, 79], [81,-1,-1, 76, 73,-1, 69, 73],
        [74,-1, 72, 69,-1, 65, 69,-1], [67,-1, 71, 74, 79,-1, 76, 74],
        [77, 74, 72, 69, 65,-1, 69, 72], [71,-1, 74,-1, 79,-1, 74, 71],
    ],
    "committee": [
        [64, 67, 71, 74,-1, 71, 67, 64], [72,-1, 67, 72, 76,-1, 72, 67],
        [69,-1, 72, 76, 79, 76, 72, 69], [71,-1, 75,-1, 78,-1, 75, 71],
        [76,-1, 71, 76, 79,-1, 78, 76], [79,-1, 74, 79, 83,-1, 81, 79],
        [84,-1, 79, 76, 72, 76, 79, 84], [83,-1,-1, 81, 78, 75, 71,-1],
        [72,-1, 76, 79,-1, 76, 74, 72], [74,-1, 78, 81,-1, 78, 76, 74],
        [71,-1, 67,-1, 74,-1, 79, 78], [76,-1,-1, 71, 76, 79, 78, 76],
        [72,-1, 69, 76,-1, 72, 71, 69], [75,-1, 71, 78,-1, 75, 71, 69],
        [67,-1, 71, 76, 79,-1, 78, 76], [75,-1, 71,-1, 63, 66, 69, 71],
    ],
    "mandate": [
        [0, 62, 67, 70,-1, 69, 67, 62], [0, 63,-1, 67, 70,-1, 0, 74],
        [75,-1, 72, 70, 67,-1, 63, 67], [66,-1,-1, 69, 0, 66, 64, 62],
        [79,-1, 77, 74, 70,-1, 74, 79], [81,-1, 77,-1, 74, 70,-1, 65],
        [67,-1, 70, 72, 75,-1, 74, 72], [69,-1,-1, 0, 66,-1, 69, 74],
        [79,-1,-1, 77, 75,-1, 74,-1], [72,-1, 69, 65, 69,-1, 72,-1],
        [74,-1,-1, 72, 70,-1, 69,-1], [67,-1, 62,-1, 67,-1, 70,-1],
        [72, 70, 67,-1, 63,-1, 67, 72], [74, 72, 70,-1, 67,-1, 70, 74],
        [75,-1,-1, 74, 70,-1, 67,-1], [66,-1, 69,-1, 74,-1,-1, 0],
        [70, 74, 79,-1, 77, 74, 70,-1], [75,-1, 72,-1, 67,-1, 63, 67],
        [69, 72, 77,-1, 75, 72, 69,-1], [74,-1, 70,-1, 65,-1, 62, 65],
        [67, 70, 75, 79, 77, 75, 74,-1], [72,-1,-1, 75, 79,-1, 75, 72],
        [69,-1, 72, 74, 78, 81, 78, 74], [69,-1, 66,-1, 62,-1, 0, 0],
    ],
}


class Orchestra:
    def __init__(self, name):
        self.name = name
        tempo, self.meter, _ = SCORES[name]
        self.beat = 60. / tempo
        size = round(self.beat * self.meter * len(FORM[name]) * SR)
        self.dry = np.zeros((size, 2))
        self.hall = np.zeros_like(self.dry)
        self.rng = np.random.default_rng(7291 + tempo)

    def play(self, voice, pitch, pos, length, level, pan=0., dry=False):
        pos = self.begin + pos * self.beat
        pos += self.rng.uniform(-.007, .008)
        sound = instrument(voice, pitch, max(5, round(length * self.beat * 100)))
        put(self.dry if dry else self.hall, pos, sound, level, pan)

    def hit(self, name, pos, gain, pan=0.):
        lag = self.rng.uniform(-.004, .005)
        pos = self.begin + pos * self.beat + lag
        put(self.dry, pos, drum(name, int(self.rng.integers(10))), gain, pan)

    def chords(self, voice, offsets, duration, gain, pan):
        for pos in offsets:
            for n, pitch in enumerate(self.notes):
                shift = .015 * (n if pos == 1. else 3-n)
                self.play(voice, pitch, pos + shift, duration, gain, pan)

    def tune(self, melody):
        group = self.bar // 8
        voices = {
            "ribbon": ("box", "reed", "box"),
            "bulletin": ("wood", "reed"),
            "committee": ("brass", "surf"),
            "mandate": ("bone", "box", "brass"),
        }
        voice = voices[self.name][group]
        for i, note in enumerate(melody):
            if note <= 0:
                continue
            n = 1
            while i+n < len(melody) and melody[i+n] == -1:
                n += 1
            note_time = .5*i
            value = .84 if n == 1 else .97
            level = (.193 if voice == "wood" else .243) * value
            self.play(voice, note, note_time, n*.44, level, .042)
            # The echo instrument can finish the phrase in another register.
            if self.name == "mandate" and group == 2:
                self.play("bows", note-12, note_time+.03, n*.48, .208, -.33)
                if n > 1:
                    self.play("bone", note-12, note_time, n*.39, .139, .32)
            elif self.name == "bulletin" and group == 0:
                self.play("pluck", note-12, note_time+.02, n*.43, .126, -.36)
            elif self.name == "committee" and (i == 0 or n > 1):
                self.play("bone", note-12, note_time+.01, n*.43, .182, -.25)
            elif self.name == "ribbon" and group == 2:
                self.play("wood", note-12, note_time+.022, n*.43, .089, .44)

    def waltz(self):
        b = self.bar
        root = self.bass
        self.play("tuba", root, 0., .91, .295, -.077, True)
        self.play("bass", root, -.02, .71, .209, .025, True)
        self.hit("kick", 0., .43)
        for pos in (1., 2.):
            self.hit("rim", pos, .089 if pos == 1. else .114, -.18)
            self.hit("hat", pos+.438, .133, .41)
        self.chords("chop", (1., 2.), .25, .087, -.47)
        self.chords("box", (1., 2.), .38, .052, .43)
        if b % 2:
            self.play("tuba", register(root+7, 34), 2., .61, .198, -.13)
        else:
            self.play("pluck", register(root+7, 44), 2.47, .39, .173, -.28)
        if b % 8 == 6:
            for n, note in enumerate(self.notes):
                self.play("wood", note+12, 1.+n*.5, .39, .093, .54)
        if b % 8 == 7:
            for i in range(5):
                self.hit("snare", 2.+i*.186, .079+i*.027, -.21)

    def news(self):
        b, root = self.bar, self.bass
        for pos, delta in [(0.,0), (1.47,7), (2.,12), (2.76,7), (3.5,12)]:
            pitch = register(root+delta, 32 if delta < 12 else 43)
            self.play("bass", pitch, pos, .73 if not pos else .379, .395, .012, True)
        self.chords("wood", (.5, 2.5), .54, .073, .35)
        self.chords("chop", (.5, 1.77, 2.5, 3.5), .22, .062, -.57)
        if b >= 8 or b % 4 == 3:
            self.chords("organ", (0., 2.72), .83, .041, -.13)
        for i in range(8):
            self.hit("hat" if i%4 != 3 else "tamb", i/2, .159 if i%2 else .105, .33)
        for pos in (0., 1.5, 2.74):
            self.hit("kick", pos, .472 if pos == 0 else .326)
        self.hit("rim", 1., .238, -.12)
        self.hit("snare", 3., .298, -.129)
        if b % 4 == 3:
            for i in range(4):
                self.hit("tom"+str((i+1)//2), 3.+.25*i, .169+i*.036, -.31+.2*i)

    def march(self):
        b, root = self.bar, self.bass
        dark = self.name == "mandate"
        bridge = dark and 8 <= b < 16
        self.chords("bows", (0.,), 3.92, .083 if dark else .049, .34)
        self.chords("chop", (.5, 1.5, 2.5, 3.5), .31, .058 if dark else .083, -.39)
        for i in range(8):
            note = self.notes[[0, 2, 1, 3, 0, 3, 2, 1][i]]
            self.play("pluck", note, .5*i, .422, .108 if bridge else .075, -.49)
            self.hit("hat" if i%4!=3 else "open", i*.5, .104 if i%2 else .06, .32)
            if not bridge and i % 2:
                self.hit("snare", i*.5, .062 if i%4 == 1 else .045, -.14)
        for i in range(4):
            low = [root, root+12, register(root+7, 33), root+12][i]
            self.play("bass", low, i, .63, .392 if i%2==0 else .252, .0, True)
            if i%2 == 0:
                self.hit("kick", i, .489)
                if not bridge:
                    self.play("tuba", low, i, .78, .186, -.03, True)
            else:
                self.hit("rim" if bridge else "snare", i, .286, -.19)
                if b%4 != 3:
                    self.hit("kick", i+.481, .218)
        if b % 4 == 3:
            for i in range(6):
                self.hit("snare", 2.5+i*.25, [.31,.089,.367,.092,.177,.209][i], -.25+i*.087)
            self.hit("tom2", 3.75, .334, .238)
        if b % 8 == 0:
            self.hit("crash", 0., .181, -.31)

    def make(self):
        for i, (root, chord) in enumerate(FORM[self.name]):
            self.begin = i*self.meter*self.beat
            self.bar = i
            self.bass = root
            self.notes = chord
            if self.name == "ribbon":
                self.waltz()
            elif self.name == "bulletin":
                self.news()
            else:
                self.march()
            self.tune(THEME[self.name][i])
        wash = np.zeros_like(self.hall)
        for span, amount in ((.031,.156),(.039,-.086),(.071,.087),(.139,.057),
                             (self.beat*.75,.13),(self.beat*1.5,.047)):
            wash += amount * np.roll(self.hall[:,::-1], round(span*SR), axis=0)
        return self.dry + self.hall + wash


def crowd(length, cheer, rng):
    """A vowel bed, individually panned calls, whistles and hand claps."""
    t = tline(length)
    out = np.zeros((len(t), 2))
    for side in range(2):
        floor = .17*band(t, 317, 311, rng) + .14*band(t, 1270, 522, rng)
        floor += .069*band(t, 2200, 920, rng)
        out[:,side] = floor*(.81+.19*np.sin(TAU*t*3./length+side))
    for _ in range(round(length*(36 if cheer else 19))):
        span = rng.uniform(.35,1.48)
        u = tline(span)
        f = rng.uniform(173,392) if cheer else rng.uniform(139,266)
        p = f*u + .068*f*span*(1.-np.cos(TAU*u/span*.59))
        mouth = sum(np.sin(TAU*p*j) * (1. if j in (2,3) else .42)/j**.55
                    for j in range(1,8))
        breath = .3*band(u, 877, 702, rng)
        call = (mouth + breath) * gate(u,span*.38,span*.48)
        put(out,rng.uniform(0.,length),call,rng.uniform(.031,.171),rng.uniform(-.84,.84))
    for _ in range(round(length*(42 if cheer else 5))):
        u = tline(.107)
        clap = .45*impact(u,928,677,81.) + .41*band(u,1730,1130,rng)*np.exp(-u*62.)
        put(out,rng.uniform(0.,length),clap,rng.uniform(.53,1.38),rng.uniform(-.93,.93))
    for i in range(3 if cheer else 2):
        u = tline(rng.uniform(.351,.813))
        tone = fall(u, rng.uniform(1570,2130), rng.uniform(2410,2770), .133)
        put(out, (.22 + i*.291) if cheer else 1.29+i*2.1, tone*gate(u,.163,.279),
            .153 if cheer else .114, -.61+i*.39)
    if cheer:
        out *= (gate(t,.084,.683) * np.exp(-t*.36))[:,None]
    return out


def foley(folder):
    rng = np.random.default_rng(2118)
    # A stalled television still camera. A spring, two curtains and the
    # mechanical wind before the next shot, no stock camera recordings.
    shot = np.zeros((round(.412*SR),2))
    for pos, f, gain in ((.003,1280,.49),(.018,670,.95),(.069,940,.66),(.108,390,.34)):
        t = tline(.172)
        ratchet = impact(t, f*1.56, f*.63, 109, .003)
        ratchet += .45*band(t, f*3.59, 1940, rng) * np.exp(-t*107.)
        ratchet += .11*clink(f,.172,33.)
        put(shot,pos,ratchet,gain,pos*2.2-.12)
    t = tline(.259)
    windup = (.086*band(t,1481,863,rng) + .073*fall(t,390.,227.,.137))
    windup *= (.69+.31*np.sin(TAU*t*(45.-48.*t))) * gate(t,.019,.104)
    put(shot,.109,windup)
    render(folder,"shutter",shot,.62)

    herald = np.zeros((round(2.326*SR),2))
    for i,(pos,note,span) in enumerate(((0.,62,13),(.143,67,13),(.285,70,14),
                                         (.438,74,31),(.754,72,14),(.908,74,69))):
        put(herald,pos,wind(note,span,"brass"),.25,.087)
        put(herald,pos+.02,wind(note-12,span,"bone"),.31,-.24)
        put(herald,pos+.077,wind(note+12,span,"steel"),.109,.49)
        put(herald,pos,drum("snare",i),.202)
    for n in (43,55,59,62,67):
        put(herald,.926,instrument("box",n,72),.129,.17)
    put(herald,.908,drum("crash"),.27,-.211,False)
    put(herald,.908,drum("kick"),.41)
    herald += .13*np.roll(herald[:,::-1],round(.147*SR),axis=0)
    render(folder,"fanfare",herald)
    render(folder,"cheer",crowd(2.11,True,rng))
    render(folder,"square",crowd(7.,False,rng))
    # Loops are synthesized as periodic noise and wrap individual transients
    # across their boundaries. The right channel keeps its own close rain.
    t = tline(4.)
    rain = np.zeros((len(t),2))
    gear = np.zeros_like(rain)
    wheels = np.zeros_like(rain)
    for channel in range(2):
        rain[:,channel] = .164*band(t,4730,2610,rng) + .107*band(t,960,880,rng)
        gear[:,channel] = (.041*band(t,1290,660,rng) + .09*np.sin(TAU*t*122.5))
        gear[:,channel] += .073*np.sin(TAU*t*243. + .39*np.sin(TAU*t*3.))
        wheels[:,channel] = .244*band(t,137,107,rng) + .122*band(t,610,390,rng)
        wheels[:,channel] += .061*band(t,2020,1270,rng)
        wheels[:,channel] *= .87 + .13*np.sin(TAU*t*8.75 + channel*.3)
    for i in range(379):
        u = tline(.12)
        f = rng.uniform(534,3870)
        drop = impact(u,f*.73,f,62.,.009) + .42*band(u,3277,2130,rng)*np.exp(-u*67.)
        put(rain,rng.uniform(.0,4.),drop,rng.uniform(.123,.579),rng.uniform(-.91,.91))
    for i in range(64):
        pos = i/16.
        tick = clink(rng.uniform(357,403),.143,43.)
        put(gear,pos,tick,.273 if i%8 else .62,.24)
        put(gear,pos+.02,clink(875,.096,89.),.19,-.28)
    for i in range(43):
        f = rng.uniform(356.,732.)
        put(wheels,i/10.75,clink(f,.131,47.),rng.uniform(.079,.329),rng.uniform(-.62,.62))
    for i in range(7):
        put(wheels, i/1.75,drum("tom2",i),.58)
        put(wheels, i/1.75+.043,drum("tom1",i),.32,.211)
    render(folder,"rain",rain)
    render(folder,"gear",gear)
    render(folder,"roll",wheels)


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--output",type=Path,default=FOLDER)
    parser.add_argument("--only",choices=(*SCORES,"foley"))
    opts = parser.parse_args()
    opts.output.mkdir(parents=True,exist_ok=True)
    for name in SCORES:
        if opts.only in (None,name):
            render(opts.output,name,Orchestra(name).make(),1.19)
    if opts.only in (None,"foley"):
        foley(opts.output)


if __name__ == "__main__":
    main()
