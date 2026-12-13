"""記憶小宮殿: every sound in the app, made here from sine waves and noise: nothing recorded, nothing
downloaded, every tune written for this app (docs/design.md 「聲音」).

- Music (WAV, 16,000 Hz, seamless loops of 18 to 30 s): one per palace (我的家: xylophone and
  recorder; 阿嬤家: plucked like a 月琴; 動物園: bouncy marimba; 城堡: a little trumpet; 海底: harp and
  bubbles; 夜市: busy with a shaker), the map's, the rest's music-box lullaby, and for each palace a
  「關燈了」 version of its tune: slower, softer, on a music box (the lights are out, the child is
  thinking).
- Hiding and finding: a thing set down 「咚」, a door shut 「喀」, a door opening 「咿呀」, the lights
  going down 「呼～」, the door opening a crack 「叮」, found (three notes going up).
- The things' own little sounds (a ball 「咚咚」, the duck 「呱呱」, keys 「叮噹」, an umbrella 「啪」…),
  the silly poses (snoring, shivering, a bath, a dance) and 松果 (「吱吱」, rummaging, 「咦？」).
- No error sound (docs/design.md 「做錯的時候」): a miss is a soft 「咚咚」 on the door.
- Every random choice uses a fixed seed (from the sound's name), so each run writes the same files.

    python3 design/sounds/make_sounds.py              # writes app/assets/sounds/*.wav
    python3 design/sounds/make_sounds.py tap close    # only these
    python3 design/sounds/make_sounds.py preview OUT.m4a   # all of them in a row (needs ffmpeg)
"""
import pathlib
import subprocess
import sys
import tempfile
import wave
import zlib

import numpy as np
from scipy.signal import lfilter

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "app" / "assets" / "sounds"
SR = 22050
LOOP_SR = 16000
LIMIT = 12_500_000      # bytes, the whole folder (15 loops)

NOTE = {f"{n}{o}": 440 * 2 ** ((k - 9) / 12 + o - 4) for o in range(1, 9) for k, n in enumerate("C C# D D# E F F# G G# A A# B".split())}
for _o in range(1, 9):
    for _f, _s in (("Db", "C#"), ("Eb", "D#"), ("Gb", "F#"), ("Ab", "G#"), ("Bb", "A#")):
        NOTE[f"{_f}{_o}"] = NOTE[f"{_s}{_o}"]


# ---------------------------------------------------------------- helpers
def rng(name):
    return np.random.default_rng(zlib.crc32(name.encode()))


def t_of(dur, sr=SR):
    return np.arange(int(dur * sr)) / sr


def env(n, attack=.005, release=.05, sr=SR):
    e = np.ones(n)
    a, r = max(1, min(n, int(attack * sr))), max(1, min(n, int(release * sr)))
    e[:a] = np.linspace(0, 1, a) ** 2
    e[-r:] *= np.linspace(1, 0, r) ** 2
    return e


def adsr(n, a, d, s, r, sr=SR):
    """Attack, decay to sustain level s, release (seconds)."""
    e = np.full(n, s, float)
    ia, idd, ir = int(a * sr), int(d * sr), int(r * sr)
    ia = max(1, min(ia, n))
    e[:ia] = np.linspace(0, 1, ia)
    j = min(n, ia + idd)
    if j > ia:
        e[ia:j] = np.linspace(1, s, j - ia)
    ir = max(1, min(ir, n))
    e[-ir:] *= np.linspace(1, 0, ir) ** 1.5
    return e


def lowpass(x, cutoff, sr=SR):
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / sr)
    spec *= 1 / (1 + (f / cutoff) ** 4)
    return np.fft.irfft(spec, len(x))


def bandpass(x, lo, hi, sr=SR):
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / sr)
    spec *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    return np.fft.irfft(spec, len(x))


def partial(freq, t, sr):
    return np.sin(2 * np.pi * freq * t) if freq < .45 * sr else np.zeros_like(t)


def bell(freq, dur=.8, sr=SR, bright=.6):
    """A soft glockenspiel / music-box note."""
    t = t_of(dur, sr)
    x = (partial(freq, t, sr) * np.exp(-t / (dur * .35))
         + .3 * bright * partial(freq * 2.76, t, sr) * np.exp(-t / (dur * .12))
         + .12 * bright * partial(freq * 5.4, t, sr) * np.exp(-t / (dur * .06)))
    return x * env(len(t), .002, .04, sr)


def kalimba(freq, dur=.9, sr=SR):
    t = t_of(dur, sr)
    x = partial(freq, t, sr) * np.exp(-t / (dur * .3)) + .25 * partial(freq * 3.0, t, sr) * np.exp(-t / .04) + .1 * partial(freq * 5.2, t, sr) * np.exp(-t / .02)
    return x * env(len(t), .003, .05, sr)


def pad(freqs, dur, sr=SR, swell=.6):
    """A soft, slowly swelling chord (a few detuned sines)."""
    t = t_of(dur, sr)
    x = np.zeros_like(t)
    for f in freqs:
        for det in (-.15, .15):
            x += np.sin(2 * np.pi * (f + det) * t) + .25 * partial(2 * f + det, t, sr)
    return x / len(freqs) * adsr(len(t), dur * swell * .5, .1, .9, dur * .45, sr)


def place(total, parts, sr=SR):
    out = np.zeros(int(total * sr))
    for start, sig in parts:
        i = int(start * sr)
        j = min(len(out), i + len(sig))
        if j > i:
            out[i:j] += sig[: j - i]
    return out


def place_loop(total, parts, sr):
    """Like place, but what runs past the end comes back in at the start (a seamless loop)."""
    n = int(total * sr)
    out = np.zeros(n)
    for start, sig in parts:
        i = int(start * sr) % n
        k = 0
        while k < len(sig):
            j = min(n, i + len(sig) - k)
            out[i:j] += sig[k: k + j - i]
            k += j - i
            i = 0
    return out


def resonator(x, freq, bw, sr=SR):
    r = np.exp(-np.pi * bw / sr)
    th = 2 * np.pi * freq / sr
    return lfilter([1 - r], [1, -2 * r * np.cos(th), r * r], x)


def voice(f0, formants, dur, sr=SR, breath=.15, seed="v"):
    """A soft little hum: a buzz whose pitch follows f0 (an array or a number) through formants."""
    n = int(dur * sr)
    f = np.full(n, f0, float) if np.isscalar(f0) else np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(f0)), f0)
    ph = np.cumsum(f) / sr
    buzz = sum(np.sin(2 * np.pi * k * ph) / k ** 1.2 for k in range(1, 14) if True)
    buzz = buzz + breath * rng(seed).standard_normal(n)
    y = sum(g * resonator(buzz, fr, bw, sr) for fr, bw, g in formants)
    return y / max(1e-9, np.abs(y).max())


VOWEL_M = [(300, 90, 1.0), (900, 160, .25), (2300, 220, .08)]      # a closed-mouth "mmm"
VOWEL_U = [(330, 90, 1.0), (850, 140, .3), (2250, 200, .1)]        # "uu"
VOWEL_A = [(750, 110, 1.0), (1200, 130, .6), (2500, 200, .2)]      # "aa"
VOWEL_E = [(450, 100, 1.0), (1900, 160, .4), (2600, 220, .15)]     # "eh"


def noise(n, name):
    return rng(name).standard_normal(n)


def norm(x, peak=.7):
    return x / max(1e-9, np.abs(x).max()) * peak


def fade_edges(x, sr=SR, ms=6):
    k = max(1, int(sr * ms / 1000))
    x = x.copy()
    x[:k] *= np.linspace(0, 1, k)
    x[-k:] *= np.linspace(1, 0, k)
    return x


# ---------------------------------------------------------------- instruments
def xylo(freq, dur=.5, sr=SR):
    """A wooden xylophone / marimba bar: a quick, woody decay."""
    t = t_of(dur, sr)
    x = (partial(freq, t, sr) * np.exp(-t / .16) + .35 * partial(freq * 3.93, t, sr) * np.exp(-t / .035)
         + .1 * partial(freq * 9.2, t, sr) * np.exp(-t / .012))
    return x * env(len(t), .002, .03, sr)


def harmonica(freq, dur=.5, sr=SR):
    """A soft reed: odd and even harmonics, a little vibrato, breathy."""
    t = t_of(dur, sr)
    vib = 1 + .006 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / .15, 0, 1)
    ph = np.cumsum(freq * vib) / sr
    x = sum((.9 ** k) / k * np.sin(2 * np.pi * k * ph) for k in range(1, 8) if k * freq < .45 * sr)
    x = lowpass(x + .04 * rng(f"harm{freq:.0f}").standard_normal(len(t)), 2600, sr)
    return x * adsr(len(t), .03, .08, .75, min(.12, dur * .4), sr)


def piano(freq, dur=1.2, sr=SR):
    """A soft piano-like note."""
    t = t_of(dur, sr)
    x = (partial(freq, t, sr) * np.exp(-t / .7) + .4 * partial(freq * 2.001, t, sr) * np.exp(-t / .35)
         + .15 * partial(freq * 3.003, t, sr) * np.exp(-t / .18) + .06 * partial(freq * 4.01, t, sr) * np.exp(-t / .1))
    return x * env(len(t), .004, .08, sr)


def knock(dur, f, name, sr=SR, decay=.02, cut=1400):
    """A dull wooden knock (a toy's click)."""
    t = t_of(dur, sr)
    x = lowpass(noise(len(t), name), cut, sr) * np.exp(-t / decay) * .7 + np.sin(2 * np.pi * f * t) * np.exp(-t / (decay * 1.4))
    return x


def recorder(freq, dur=.5, sr=SR):
    """A soft recorder (直笛): almost a sine, a breath at the start, a little vibrato."""
    t = t_of(dur, sr)
    vib = 1 + .005 * np.sin(2 * np.pi * 5 * t) * np.clip(t / .2, 0, 1)
    ph = np.cumsum(freq * vib) / sr
    x = np.sin(2 * np.pi * ph) + .12 * np.sin(4 * np.pi * ph) + .05 * np.sin(6 * np.pi * ph)
    x += .05 * lowpass(rng(f"rec{freq:.0f}").standard_normal(len(t)), 3000, sr) * np.exp(-t / .05)
    return x * adsr(len(t), .025, .06, .8, min(.1, dur * .4), sr)


def chirp(f0, f1, dur, name, sr=SR, wobble=0.0):
    """A little bird-like sweep (a chick's 啾)."""
    t = t_of(dur, sr)
    f = np.linspace(f0, f1, len(t)) * (1 + wobble * np.sin(2 * np.pi * 30 * t))
    x = np.sin(2 * np.pi * np.cumsum(f) / sr) + .2 * np.sin(4 * np.pi * np.cumsum(f) / sr)
    return x * np.sin(np.pi * t / dur) ** 1.5



def harp(freq, dur=.9, sr=SR):
    """A plucked harp string."""
    t = t_of(dur, sr)
    x = partial(freq, t, sr) * np.exp(-t / (dur * .45)) + .35 * partial(freq * 2, t, sr) * np.exp(-t / (dur * .2)) + .1 * partial(freq * 3, t, sr) * np.exp(-t / (dur * .1))
    return x * env(len(t), .004, .05, sr)


def yueqin(freq, dur=.5, sr=SR):
    """A bright pluck with a quick tremble (like a 月琴)."""
    t = t_of(dur, sr)
    x = sum((.7 ** k) * partial(freq * k, t, sr) * np.exp(-t / (.25 / k)) for k in range(1, 6))
    return x * (1 + .15 * np.sin(2 * np.pi * 9 * t) * np.exp(-t / .2)) * env(len(t), .002, .04, sr)


def trumpet(freq, dur=.5, sr=SR):
    """A soft toy trumpet: a brassy buzz, softened."""
    t = t_of(dur, sr)
    vib = 1 + .004 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / .2, 0, 1)
    ph = np.cumsum(freq * vib) / sr
    x = sum((.75 ** k) * np.sin(2 * np.pi * k * ph) for k in range(1, 9) if k * freq < .45 * sr)
    return lowpass(x, 2200, sr) * adsr(len(t), .04, .1, .7, min(.12, dur * .4), sr)


# ---------------------------------------------------------------- hiding and finding
def s_tap():
    """Every button: a soft wooden tick."""
    return norm(knock(.08, 1400, "tap", decay=.012, cut=3000), .35)


def s_place():
    """A thing set down in its place: 「咚」."""
    t = t_of(.3)
    x = np.sin(2 * np.pi * np.cumsum(np.linspace(260, 160, len(t))) / SR) * np.exp(-t / .07)
    return norm(x + .3 * knock(.3, 300, "place", decay=.02), .5)


def s_close():
    """A door shut: 「喀」."""
    return norm(place(.3, [(0, knock(.12, 500, "close1", decay=.015, cut=2500)), (.05, .6 * knock(.1, 900, "close2", decay=.01, cut=4000))]), .5)


def s_open():
    """A door opening: 「咿呀」, a little creak going up."""
    t = t_of(.45)
    f = 380 + 260 * (t / .45) ** 1.5
    ph = np.cumsum(f) / SR
    x = sum(np.sin(2 * np.pi * k * ph) / k for k in range(1, 6)) * (1 + .4 * np.sin(2 * np.pi * 34 * t))
    return norm(bandpass(x, 300, 3000) * np.sin(np.pi * t / .45) ** 1.2, .32)


def s_dim():
    """The lights going down: 「呼～」, a soft slide down."""
    t = t_of(1.0)
    f = 900 * np.exp(-t * 1.2)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t) ** 1.5
    air = lowpass(noise(len(t), "dim"), 900) * np.sin(np.pi * t) ** 2 * .3
    return norm(x * .6 + air, .38)


def s_crack():
    """The right door opens a crack, light comes through: a small bright 「叮」."""
    return norm(place(.8, [(0, bell(NOTE["E6"], .7, bright=.5)), (.06, .5 * bell(NOTE["B6"], .5, bright=.3))]), .4)


def s_found():
    """Found it: three notes going up."""
    return norm(place(1.0, [(0, xylo(NOTE["C5"])), (.12, xylo(NOTE["E5"])), (.24, xylo(NOTE["G5"])), (.36, .7 * bell(NOTE["C6"], .6))]), .55)


def s_chirp():
    """松果: 「吱吱」."""
    return norm(place(.4, [(0, chirp(3200, 4200, .07, "c1")), (.12, chirp(3400, 4400, .07, "c2"))]), .4)


def s_rustle():
    """松果 rummaging for the next thing."""
    t = t_of(.45)
    x = bandpass(noise(len(t), "rustle"), 1500, 6000) * (.5 + .5 * np.abs(np.sin(2 * np.pi * 7 * t))) * np.sin(np.pi * t / .45)
    return norm(x, .3)


def s_huh():
    """「咦？」: a little hum going up (a miss is never an error sound)."""
    return norm(voice(np.linspace(260, 420, 20), VOWEL_E, .32, seed="huh") * np.sin(np.pi * t_of(.32) / .32), .32)


def s_wobble():
    """The wrong door wobbles: a very soft 「咚咚」."""
    return norm(place(.4, [(0, knock(.1, 260, "w1", decay=.02, cut=900)), (.14, .8 * knock(.1, 240, "w2", decay=.02, cut=900))]), .3)


def s_whoosh():
    n = int(.45 * SR)
    t = t_of(.45)
    x = np.zeros(n)
    nz = noise(n, "whoosh")
    for i, c in enumerate(np.linspace(600, 2400, 8)):
        seg = slice(i * n // 8, (i + 1) * n // 8)
        x[seg] = bandpass(nz, c * .7, c * 1.3)[seg]
    return norm(lowpass(x, 3000) * np.sin(np.pi * t / .45) ** 2, .35)


def s_basket():
    """A thing brought back into the basket: 「噗」 and a little chime."""
    return norm(place(.6, [(0, .6 * knock(.15, 200, "bask", decay=.03, cut=1200)), (.05, .5 * bell(NOTE["G5"], .5, bright=.2))]), .45)


def s_done():
    """A round done: a little fanfare."""
    return norm(place(1.4, [(0, xylo(NOTE["G5"])), (.12, xylo(NOTE["C6"])), (.24, xylo(NOTE["E6"])), (.4, .7 * recorder(NOTE["G6"], .8)),
                            (.4, .6 * xylo(NOTE["C6"], .7))]), .55)


def s_card():
    """A 回真實生活 card coming out: paper and a soft chime."""
    t = t_of(.25)
    paper = bandpass(noise(len(t), "card"), 2000, 7000) * np.sin(np.pi * t / .25) ** 2 * .5
    return norm(place(.9, [(0, paper), (.15, bell(NOTE["G6"], .6, bright=.3)), (.3, .7 * bell(NOTE["D7"], .5, bright=.3))]), .4)


def s_night():
    """Dusk: 松果 goes to sleep: three falling music-box notes."""
    return norm(place(1.5, [(0, bell(NOTE["G5"], .9, bright=.3)), (.3, bell(NOTE["E5"], .9, bright=.3)), (.6, bell(NOTE["C5"], .9, bright=.3))]), .45)


# ---------------------------------------------------------------- the things and the silly poses
def s_boing():
    """A ball, an apple, a marble: 「咚咚」 bouncing."""
    def one(k, f):
        t = t_of(.16)
        return np.sin(2 * np.pi * np.cumsum(np.linspace(f, f * .6, len(t))) / SR) * np.exp(-t / .05)
    return norm(place(.55, [(0, one(0, 330)), (.2, .7 * one(1, 360)), (.34, .45 * one(2, 390))]), .5)


def s_quack():
    """The duck: 「呱呱」."""
    q = lambda k: voice(np.linspace(520, 430, 10), VOWEL_A, .13, breath=.3, seed=f"q{k}") * np.sin(np.pi * t_of(.13) / .13)
    return norm(place(.4, [(0, q(0)), (.18, q(1))]), .42)


def s_jingle():
    """Keys and a bell: 「叮噹」."""
    return norm(place(.7, [(0, bell(NOTE["A6"], .5, bright=.8)), (.08, .7 * bell(NOTE["E7"], .4, bright=.8)), (.16, .5 * bell(NOTE["C#7"], .4, bright=.8))]), .4)


def s_pop():
    """An umbrella opening: 「啪」."""
    t = t_of(.2)
    return norm(bandpass(noise(len(t), "pop"), 400, 3000) * np.exp(-t / .025) + .5 * np.sin(2 * np.pi * 180 * t) * np.exp(-t / .04), .5)


def s_squeak():
    """A soft toy (a teddy, a sock): a little squeeze 「啾」."""
    return norm(chirp(900, 1500, .18, "sq", wobble=.04), .35)


def s_clink():
    """A cup, a spoon, glasses: 「叮」."""
    return norm(place(.5, [(0, bell(NOTE["E7"], .45, bright=1.0)), (.03, .5 * bell(NOTE["B6"], .3, bright=.6))]), .35)


def s_beep():
    """A toy car, the remote: 「嗶嗶」."""
    one = lambda: np.sin(2 * np.pi * 880 * t_of(.08)) * env(int(.08 * SR), .005, .02)
    return norm(place(.3, [(0, one()), (.14, one())]), .3)


def s_crunch():
    """Food: 「喀滋」."""
    t = t_of(.25)
    x = bandpass(noise(len(t), "crunch"), 1500, 6000) * (np.abs(np.sin(2 * np.pi * 14 * t)) ** 4) * np.exp(-t / .12)
    return norm(x, .35)


def s_page():
    """A book: a page turning."""
    t = t_of(.35)
    return norm(bandpass(noise(len(t), "page"), 2500, 8000) * np.sin(np.pi * t / .35) ** 3, .3)


def s_swish():
    """A hat, a towel, a brush: 「咻」."""
    t = t_of(.3)
    return norm(bandpass(noise(len(t), "swish"), 1200, 5000) * np.sin(np.pi * t / .3) ** 2, .3)


def s_sparkle():
    """A crown, a wand, a starfish: a little glitter."""
    return norm(place(.8, [(i * .06, (.8 - i * .1) * bell(NOTE[n], .4, bright=.9)) for i, n in enumerate(["C7", "E7", "G6", "B6", "D7"])]), .35)


def s_wood():
    """A block, a crayon: a wooden 「叩叩」."""
    return norm(place(.3, [(0, knock(.08, 700, "wd1", decay=.01, cut=4000)), (.12, knock(.08, 800, "wd2", decay=.01, cut=4000))]), .4)


def s_snore():
    """Asleep: a gentle snore and a whistle."""
    t = t_of(1.1)
    breath = lowpass(noise(len(t), "snore"), 500) * np.sin(np.pi * np.clip(t / .55, 0, 1)) ** 2 * (t < .55)
    whistle = .3 * np.sin(2 * np.pi * np.cumsum(np.linspace(1400, 1000, len(t))) / SR) * np.sin(np.pi * np.clip((t - .6) / .45, 0, 1)) * (t > .6)
    return norm(breath + whistle, .3)


def s_brr():
    """Shivering in the fridge: 「抖抖抖」."""
    t = t_of(.5)
    return norm(np.sin(2 * np.pi * 300 * t) * (np.sin(2 * np.pi * 22 * t) > 0) * np.sin(np.pi * t / .5), .28)


def s_splash():
    """A bath: bubbles."""
    parts = []
    r = rng("splash")
    for i in range(7):
        t = t_of(.08)
        f0 = r.uniform(500, 1100)
        parts.append((i * .07, np.sin(2 * np.pi * np.cumsum(np.linspace(f0, f0 * 1.8, len(t))) / SR) * np.exp(-t / .03)))
    return norm(place(.65, parts), .32)


def s_dance():
    """Dancing: a quick happy run on the xylophone."""
    return norm(place(.7, [(i * .08, xylo(NOTE[n], .3)) for i, n in enumerate(["C5", "E5", "G5", "E5", "G5", "C6"])]), .45)


# ---------------------------------------------------------------- the music
def loop(total, parts, sr=LOOP_SR, peak=.42):
    x = place_loop(total, parts, sr)
    return x / max(1e-9, np.abs(x).max()) * peak


def music_box(freq, dur=.8, sr=LOOP_SR):
    return bell(freq, dur, sr, bright=.25)


# Each palace's tune: (bpm, beats, melody [(beat, note, length)], bass [(beat, root)], instrument, extra)
TUNES = {
    "home": (104, 32, [(0, "C5", 1), (1, "E5", 1), (2, "G5", 1), (3, "E5", 1), (4, "F5", 1), (5, "A5", 1), (6, "G5", 2),
                       (8, "E5", 1), (9, "G5", 1), (10, "C6", 1), (11, "A5", 1), (12, "G5", 2), (14, "E5", 2),
                       (16, "F5", 1), (17, "E5", 1), (18, "D5", 1), (19, "E5", 1), (20, "G5", 2), (22, "D5", 2),
                       (24, "E5", 1), (25, "D5", 1), (26, "C5", 1), (27, "D5", 1), (28, "C5", 4)],
             [(0, "C3"), (4, "F2"), (8, "C3"), (12, "G2"), (16, "F2"), (20, "C3"), (24, "G2"), (28, "C3")], "xylo"),
    "grandma": (92, 32, [(0, "D5", 1), (1, "E5", .5), (1.5, "D5", .5), (2, "B4", 1), (3, "A4", 1), (4, "D5", 2), (6, "E5", 2),
                         (8, "G5", 1), (9, "E5", 1), (10, "D5", 1), (11, "E5", 1), (12, "A4", 4),
                         (16, "B4", 1), (17, "D5", 1), (18, "E5", 1), (19, "G5", 1), (20, "A5", 2), (22, "G5", 2),
                         (24, "E5", 1), (25, "D5", 1), (26, "B4", 1), (27, "A4", 1), (28, "D5", 4)],
                [(0, "D3"), (4, "G2"), (8, "B2"), (12, "A2"), (16, "G2"), (20, "D3"), (24, "A2"), (28, "D3")], "yueqin"),
    "zoo": (118, 40, [(0, "G4", .5), (.5, "C5", .5), (1, "E5", 1), (2, "G5", 1), (3, "E5", 1), (4, "A5", 1), (5, "G5", 1), (6, "E5", 2),
                      (8, "F5", 1), (9, "A5", 1), (10, "G5", 1), (11, "F5", 1), (12, "E5", 2), (14, "C5", 2),
                      (16, "G4", .5), (16.5, "C5", .5), (17, "E5", 1), (18, "G5", 1), (19, "C6", 1), (20, "B5", 1), (21, "A5", 1), (22, "G5", 2),
                      (24, "F5", 1), (25, "E5", 1), (26, "D5", 1), (27, "B4", 1), (28, "C5", 4),
                      (32, "E5", 1), (33, "D5", 1), (34, "C5", 1), (35, "D5", 1), (36, "C5", 4)],
            [(0, "C3"), (4, "A2"), (8, "F2"), (12, "C3"), (16, "C3"), (20, "F2"), (24, "G2"), (28, "C3"), (32, "G2"), (36, "C3")], "xylo"),
    "castle": (96, 32, [(0, "C5", 1), (1, "C5", .5), (1.5, "E5", .5), (2, "G5", 2), (4, "E5", 1), (5, "G5", 1), (6, "C6", 2),
                        (8, "A5", 1), (9, "G5", 1), (10, "F5", 1), (11, "E5", 1), (12, "D5", 4),
                        (16, "C5", 1), (17, "C5", .5), (17.5, "E5", .5), (18, "G5", 2), (20, "A5", 1), (21, "B5", 1), (22, "C6", 2),
                        (24, "G5", 1), (25, "E5", 1), (26, "D5", 1), (27, "G4", 1), (28, "C5", 4)],
               [(0, "C3"), (4, "C3"), (8, "F2"), (12, "G2"), (16, "C3"), (20, "F2"), (24, "G2"), (28, "C3")], "trumpet"),
    "sea": (80, 32, [(0, "E5", 2), (2, "G5", 1), (3, "B5", 1), (4, "A5", 2), (6, "E5", 2), (8, "D5", 2), (10, "E5", 1), (11, "G5", 1), (12, "E5", 4),
                     (16, "C5", 2), (18, "E5", 1), (19, "G5", 1), (20, "A5", 2), (22, "G5", 2), (24, "E5", 2), (26, "D5", 1), (27, "C5", 1), (28, "E5", 4)],
            [(0, "A2"), (4, "F2"), (8, "G2"), (12, "A2"), (16, "F2"), (20, "C3"), (24, "G2"), (28, "A2")], "harp"),
    "market": (124, 40, [(0, "D5", .5), (.5, "E5", .5), (1, "F#5", 1), (2, "A5", 1), (3, "F#5", 1), (4, "B5", 1), (5, "A5", 1), (6, "F#5", 2),
                         (8, "G5", 1), (9, "F#5", 1), (10, "E5", 1), (11, "F#5", 1), (12, "D5", 2), (14, "A4", 2),
                         (16, "D5", .5), (16.5, "E5", .5), (17, "F#5", 1), (18, "A5", 1), (19, "D6", 1), (20, "B5", 1), (21, "A5", 1), (22, "F#5", 2),
                         (24, "G5", 1), (25, "A5", 1), (26, "B5", 1), (27, "C#6", 1), (28, "D6", 4),
                         (32, "A5", 1), (33, "F#5", 1), (34, "E5", 1), (35, "F#5", 1), (36, "D5", 4)],
               [(0, "D3"), (4, "B2"), (8, "G2"), (12, "A2"), (16, "D3"), (20, "B2"), (24, "G2"), (28, "D3"), (32, "A2"), (36, "D3")], "xylo"),
}

INSTRUMENTS = {"xylo": xylo, "yueqin": yueqin, "trumpet": trumpet, "harp": harp}


def tune(name, dark=False):
    bpm, beats, mel, bass, inst = TUNES[name]
    if dark:
        bpm = max(bpm * .78, beats * 60 / 28)      # slower, but a loop of at most 28 s
    b, sr = 60 / bpm, LOOP_SR
    play = INSTRUMENTS[inst]
    parts = []
    for beat, nt, ln in mel:
        if dark:
            parts.append((beat * b, .8 * music_box(NOTE[nt], max(.7, ln * b * 1.4), sr)))
        elif inst == "trumpet":
            parts.append((beat * b, .7 * trumpet(NOTE[nt], ln * b * .92, sr)))
        elif name == "home" and 16 <= beat < 28:
            parts.append((beat * b, .55 * recorder(NOTE[nt], ln * b * .95, sr)))
        else:
            parts.append((beat * b, play(NOTE[nt], max(.35, ln * b), sr)))
    for beat, root in bass:
        if dark:
            parts.append((beat * b, .35 * pad([NOTE[root] * 2, NOTE[root] * 3], 4 * b * 1.1, sr)))
        else:
            parts.append((beat * b, .5 * xylo(NOTE[root], .8, sr)))
            parts.append(((beat + 2) * b, .4 * xylo(NOTE[root] * 1.5, .6, sr)))
    if name == "market" and not dark:
        for k in range(beats * 2):
            t = t_of(.06, sr)
            sh = bandpass(noise(len(t), f"shake{k % 4}"), 3000, 7500, sr) * np.sin(np.pi * t / .06) ** 2
            parts.append((k * b / 2, (.1 if k % 2 else .06) * sh))
    if name == "sea":
        r = rng("bubbles" + ("d" if dark else ""))
        for k in range(10):
            t = t_of(.1, sr)
            f0 = r.uniform(500, 1000)
            bub = np.sin(2 * np.pi * np.cumsum(np.linspace(f0, f0 * 1.7, len(t))) / sr) * np.exp(-t / .035)
            parts.append((r.uniform(0, beats * b), .12 * bub))
    return loop(beats * b, parts, peak=.3 if dark else .42)


def m_map():
    """The map: a light walking tune on the music box and xylophone, 100 bpm, 32 beats."""
    b, sr = 60 / 100, LOOP_SR
    mel = [(0, "G5"), (1, "E5"), (2, "C5"), (3, "E5"), (4, "F5"), (5, "D5"), (6, "G5"), (8, "A5"), (9, "G5"), (10, "E5"), (11, "C5"), (12, "D5"),
           (16, "G5"), (17, "E5"), (18, "C6"), (19, "B5"), (20, "A5"), (21, "F5"), (22, "D5"), (24, "E5"), (25, "D5"), (26, "C5"), (28, "C5")]
    parts = [(beat * b, .8 * music_box(NOTE[nt], .9, sr)) for beat, nt in mel]
    for k, root in enumerate(["C3", "F2", "G2", "C3", "A2", "F2", "G2", "C3"]):
        parts.append((k * 4 * b, .5 * xylo(NOTE[root], .9, sr)))
        parts.append(((k * 4 + 2) * b, .35 * xylo(NOTE[root] * 2, .5, sr)))
    return loop(32 * b, parts)


def m_rest():
    """A music-box lullaby at dusk, 56 bpm, 24 beats."""
    b, sr = 60 / 56, LOOP_SR
    mel = [(0, "E5", 2), (2, "D5", 1), (3, "C5", 1), (4, "D5", 2), (6, "G4", 2), (8, "E5", 2), (10, "G5", 1), (11, "E5", 1),
           (12, "D5", 4), (16, "C5", 2), (18, "D5", 1), (19, "E5", 1), (20, "C5", 4)]
    ch = [(0, ["C4", "E4", "G4"]), (4, ["G3", "B3", "D4"]), (8, ["A3", "C4", "E4"]), (12, ["G3", "B3", "D4"]), (16, ["F3", "A3", "C4"]),
          (20, ["C4", "E4", "G4"])]
    parts = [(beat * b, .7 * bell(NOTE[nt], max(.6, ln * b * 1.6), sr, .25)) for beat, nt, ln in mel]
    for beat, notes in ch:
        parts.append((beat * b, .45 * pad([NOTE[x] for x in notes], 4 * b * 1.15, sr)))
    return loop(24 * b, parts, peak=.38)



# ---- 0.2 (each with its own seed, so the sounds above stay the same)
def s_lights_on():
    """少了什麼？, 誰換位置了？: the lights come back on: a soft slide up and a little 「叮」."""
    t = t_of(.7)
    f = 420 * np.exp(t * 1.6)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / .7) ** 1.5
    air = lowpass(noise(len(t), "lights_on"), 1200) * np.sin(np.pi * t / .7) ** 2 * .2
    return norm(place(.9, [(0, .55 * x + air), (.42, .6 * bell(NOTE["G6"], .45, bright=.4))]), .38)


def s_swap():
    """誰換位置了？: two things trade places: 「咻、咻」, one going up, one coming down."""
    return norm(place(.6, [(0, chirp(700, 1300, .16, "swap1")), (.2, chirp(1300, 700, .16, "swap2"))]), .34)


def s_hello_again():
    """明天還記得嗎？: 「又見面了！」, a sunny little morning tune."""
    notes = [("G5", 0), ("C6", .14), ("E6", .28), ("G6", .42)]
    return norm(place(1.2, [(at, (.8 if i < 3 else 1) * kalimba(NOTE[n], .7)) for i, (n, at) in enumerate(notes)]), .5)


SOUNDS = {
    "tap": s_tap, "place": s_place, "close": s_close, "open": s_open, "dim": s_dim, "crack": s_crack, "found": s_found, "chirp": s_chirp,
    "rustle": s_rustle, "huh": s_huh, "wobble": s_wobble, "whoosh": s_whoosh, "basket": s_basket, "done": s_done, "card": s_card, "night": s_night,
    "boing": s_boing, "quack": s_quack, "jingle": s_jingle, "pop": s_pop, "squeak": s_squeak, "clink": s_clink, "beep": s_beep,
    "crunch": s_crunch, "page": s_page, "swish": s_swish, "sparkle": s_sparkle, "wood": s_wood, "snore": s_snore, "brr": s_brr,
    "splash": s_splash, "dance": s_dance,
    "lights_on": s_lights_on, "swap": s_swap, "hello_again": s_hello_again,
}
MUSIC = {"music_map": m_map, "music_rest": m_rest,
         **{f"music_{p}": (lambda p=p: tune(p)) for p in TUNES},
         **{f"music_{p}_dark": (lambda p=p: tune(p, dark=True)) for p in TUNES}}
LONG = {"snore": 1.5}
def write(path, x, sr):
    pcm = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(pcm.tobytes())


def make(names=None):
    OUT.mkdir(parents=True, exist_ok=True)
    wanted = set(names or [*SOUNDS, *MUSIC])
    for name, f in SOUNDS.items():
        if name not in wanted:
            continue
        x = fade_edges(np.asarray(f(), float))
        d = len(x) / SR
        if d > LONG.get(name, 1.5):
            raise SystemExit(f"{name}: {d:.2f} s is too long")
        if np.abs(x).max() > .75:
            raise SystemExit(f"{name}: too loud")
        write(OUT / f"{name}.wav", x, SR)
        print(f"  {name:20s} {d:5.2f} s  peak {np.abs(x).max():.2f}")
    for name, f in MUSIC.items():
        if name not in wanted:
            continue
        x = np.asarray(f(), float)
        d = len(x) / LOOP_SR
        jump = abs(x[0] - x[-1])
        if not 16 <= d <= 30 or jump > .05:
            raise SystemExit(f"{name}: {d:.1f} s, seam jump {jump:.3f}")
        write(OUT / f"{name}.wav", x, LOOP_SR)
        print(f"  {name:20s} {d:5.2f} s  loop seam {jump:.3f}")
    known = {f"{n}.wav" for n in [*SOUNDS, *MUSIC]}
    extra = [p.name for p in OUT.glob("*.wav") if p.name not in known]
    if extra:
        raise SystemExit(f"files nobody makes: {extra}")
    size = sum(p.stat().st_size for p in OUT.glob("*.wav"))
    if size > LIMIT:
        raise SystemExit(f"{size} bytes: over {LIMIT}")
    print(f"{len(known)} sounds, {size:,} bytes")


def preview(out):
    with tempfile.TemporaryDirectory(dir="/dev/shm") as tmp:
        parts = []
        for name in [*MUSIC, *SOUNDS]:
            parts.append(str(OUT / f"{name}.wav"))
        lst = pathlib.Path(tmp) / "list.txt"
        lst.write_text("".join(f"file '{p}'\n" for p in parts))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", str(lst), "-ar", "22050", "-c:a", "aac", "-b:a", "96k", out], check=True)
    print(out)


if __name__ == "__main__":
    args = sys.argv[1:]
    if args[:1] == ["preview"]:
        preview(args[1])
    else:
        make(args or None)
