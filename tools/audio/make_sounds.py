"""Builds every sound effect and ambience loop of the factory mode.

No recordings: each sound is made from noise, sines and filters (dsp.py), so
there are no licence questions and every sound can be tuned here and rebuilt.

    python3 tools/audio/make_sounds.py [names...]

Writes Ogg Vorbis files to assets/audio/sfx (one-shots) and
assets/audio/loops (seamless loops). assets/data/factory_sounds.json says
which game event uses which file and how loud.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import dsp  # noqa: E402
from dsp import SR, secs, tt  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
SFX = os.path.join(ROOT, "assets", "audio", "sfx")
LOOPS = os.path.join(ROOT, "assets", "audio", "loops")
LOOP_S = 8.0


# --- building blocks ---------------------------------------------------------

def clank(f0, dur=0.6, ratios=(1.0, 2.76, 5.40, 8.93), decay=9.0, bright=1.0, noise=0.6):
    """Metal hit: inharmonic partials plus a short noise transient."""
    n = secs(dur)
    t = tt(n)
    x = np.zeros(n)
    for i, r in enumerate(ratios):
        f = f0 * r
        if f > SR * 0.45:
            continue
        x += (0.8 ** i) * bright ** i * np.sin(2 * np.pi * f * t + dsp.rng.uniform(0, 6)) * np.exp(-decay * (1 + 0.6 * i) * t)
    tr = dsp.filt(dsp.white(n), dsp.bp(f0 * 4, 1.2)) * dsp.env_exp(n, 90)
    x = x + noise * dsp.norm(tr) * 0.5
    return dsp.fade(x * dsp.env_exp(n, 0.0, 0.0008))


def thud(f_start=120, f_end=45, dur=0.45, decay=9.0, body=0.5):
    n = secs(dur)
    t = tt(n)
    f = f_end + (f_start - f_end) * np.exp(-t * 30)
    x = dsp.sine(f, n) * dsp.env_exp(n, decay, 0.001)
    nb = dsp.filt(dsp.white(n), dsp.lp(400, 2)) * dsp.env_exp(n, decay * 2.5, 0.001)
    return dsp.fade(x + body * dsp.norm(nb) * 0.6)


def click(fc=3000, dur=0.02, tone=0.4):
    n = secs(dur)
    x = dsp.norm(dsp.filt(dsp.white(n), dsp.bp(fc, 1.5))) * dsp.env_exp(n, 300, 0.0003)
    x += tone * dsp.sine(fc * 0.7, n) * dsp.env_exp(n, 220, 0.0003)
    return dsp.fade(x, 0.0003, 0.003)


def hiss(dur=0.5, fc=5000, q=0.8, attack=0.01, decay=6.0):
    n = secs(dur)
    x = dsp.norm(dsp.filt(dsp.white(n), dsp.bp(fc, q)))
    return dsp.fade(x * dsp.env_exp(n, decay, attack))


def bell(f, dur=1.2, ratio=3.5, index=2.0, decay=3.5):
    n = secs(dur)
    t = tt(n)
    idx = index * np.exp(-t * 6)
    x = dsp.fm(f, ratio, idx, n) * dsp.env_exp(n, decay, 0.002)
    x += 0.25 * np.sin(2 * np.pi * f * 2 * t) * dsp.env_exp(n, decay * 1.8, 0.002)
    return dsp.fade(x)


def mix(n, *parts):
    """parts: (signal, start_s, gain)."""
    out = np.zeros(n)
    for sig, at, g in parts:
        dsp.place(out, sig, secs(at), g)
    return out


def with_room(x, wet=0.18, length=0.8, decay=6.0, bright=5000):
    """Short room tail, kept mono (3D sounds are positioned by the game)."""
    st = dsp.room(x, wet, length, decay, bright)
    return st.mean(axis=0)


# --- one-shots -----------------------------------------------------------------

def ui_klick():
    n = secs(0.06)
    x = dsp.sine(2100, n) * dsp.env_exp(n, 120, 0.0005) * 0.6
    return dsp.fade(mix(n, (x, 0, 1), (click(4200, 0.01, 0.2), 0, 0.5)), 0.0003, 0.005)


def ui_hover():
    n = secs(0.03)
    return dsp.fade(dsp.sine(3100, n) * dsp.env_exp(n, 220, 0.0005), 0.0003, 0.004)


def ui_oeffnen():
    n = secs(0.22)
    w = dsp.sweep(dsp.white(n), 700, 5000, "bp", 1.2) * dsp.env_adsr(n, 0.05, 0.05, 0.6, 0.12)
    a = dsp.sine(1500, secs(0.05)) * dsp.env_exp(secs(0.05), 90)
    b = dsp.sine(2250, secs(0.06)) * dsp.env_exp(secs(0.06), 80)
    return dsp.fade(mix(n, (dsp.norm(w) * 0.25, 0, 1), (a, 0.0, 0.5), (b, 0.05, 0.45)))


def ui_schliessen():
    n = secs(0.2)
    w = dsp.sweep(dsp.white(n), 4500, 700, "bp", 1.2) * dsp.env_adsr(n, 0.02, 0.05, 0.6, 0.12)
    a = dsp.sine(2000, secs(0.05)) * dsp.env_exp(secs(0.05), 90)
    b = dsp.sine(1330, secs(0.06)) * dsp.env_exp(secs(0.06), 80)
    return dsp.fade(mix(n, (dsp.norm(w) * 0.22, 0, 1), (a, 0.0, 0.45), (b, 0.05, 0.45)))


def ui_fehler():
    n = secs(0.3)

    def bonk():
        m = secs(0.09)
        x = dsp.additive(190, m, [1, 0, 0.33, 0, 0.2, 0, 0.14]) * dsp.env_exp(m, 30, 0.002)
        return dsp.filt(x, dsp.lp(1200, 2))
    return dsp.fade(mix(n, (bonk(), 0, 0.8), (bonk(), 0.12, 0.7)))


def ui_umschalten():
    n = secs(0.08)
    return mix(n, (click(2600, 0.015), 0, 0.7), (click(1800, 0.02), 0.035, 0.8))


def bauen(variant):
    f0 = [430, 520, 385][variant]
    n = secs(0.9)
    x = mix(n,
            (thud(140, 50, 0.4, 10, 0.6), 0, 0.9),
            (clank(f0, 0.6, decay=10), 0.005, 0.55),
            (click(2500 + 400 * variant, 0.02), 0.06, 0.3),
            (click(3300, 0.02), 0.11, 0.2))
    return dsp.fade(with_room(x, 0.15))


def abreissen(variant):
    n = secs(1.1)
    crunch = dsp.sweep(dsp.colored(secs(0.5), 1.0, False), 2500, 300, "lp") * dsp.env_exp(secs(0.5), 7, 0.002)
    parts = [(dsp.norm(crunch), 0, 0.7), (thud(110, 40, 0.5, 7), 0.0, 0.6)]
    for i in range(5):
        parts.append((clank(dsp.rng.uniform(500, 1400), 0.3, decay=16), 0.05 + i * dsp.rng.uniform(0.05, 0.12), 0.25 - i * 0.03))
    for i in range(10):
        parts.append((click(dsp.rng.uniform(1500, 5000), 0.015), dsp.rng.uniform(0.1, 0.7), 0.12))
    return dsp.fade(with_room(mix(n, *parts), 0.18))


def drehen():
    n = secs(0.16)
    return mix(n, (click(2200, 0.02), 0, 0.6), (click(2500, 0.02), 0.045, 0.6), (click(2900, 0.02), 0.09, 0.7))


def band_legen():
    n = secs(0.3)
    return dsp.fade(mix(n, (click(1800, 0.02), 0, 0.6), (clank(900, 0.25, decay=18, noise=0.3), 0.01, 0.35), (thud(160, 80, 0.15, 25, 0.3), 0, 0.4)))


def rohr_legen():
    n = secs(1.0)
    ring = clank(640, 1.0, ratios=(1.0, 2.32, 4.25, 6.63), decay=4.0, noise=0.4)
    return dsp.fade(with_room(mix(n, (ring, 0, 0.6), (thud(150, 70, 0.2, 20, 0.3), 0, 0.35))))


def alarm():
    n = secs(1.1)
    return dsp.fade(mix(n, (bell(784, 0.7, ratio=1.0, index=1.2, decay=5), 0, 0.5), (bell(587, 0.8, ratio=1.0, index=1.2, decay=4.5), 0.28, 0.5)))


def lieferung():
    n = secs(1.6)
    notes = [1046.5, 1318.5, 1568.0]
    return dsp.fade(with_room(mix(n, *[(bell(f, 1.0, ratio=1.0, index=0.8, decay=4.5), i * 0.11, 0.35) for i, f in enumerate(notes)]), 0.25, 1.2, 4))


def upgrade():
    n = secs(1.2)
    notes = [523.3, 659.3, 784.0, 1046.5]
    parts = [(bell(f, 0.8, ratio=1.0, index=1.0, decay=5), i * 0.07, 0.3) for i, f in enumerate(notes)]
    sh = dsp.sweep(dsp.white(secs(0.6)), 1500, 8000, "bp", 1.0) * dsp.env_adsr(secs(0.6), 0.2, 0.1, 0.5, 0.3)
    parts.append((dsp.norm(sh) * 0.12, 0.05, 1))
    return dsp.fade(with_room(mix(n, *parts), 0.25, 1.2, 4))


def stockwerk():
    n = secs(1.4)
    return dsp.fade(with_room(mix(n, (bell(880, 1.2, ratio=2.0, index=1.0, decay=3), 0, 0.4), (bell(659.3, 1.2, ratio=2.0, index=1.0, decay=3), 0.22, 0.4)), 0.2))


def verkauf():
    """Cash register: drawer clunk plus two bright bells."""
    n = secs(1.3)
    parts = [(thud(180, 90, 0.15, 25, 0.5), 0, 0.5), (click(2400, 0.02), 0.0, 0.4),
             (bell(2093, 0.9, ratio=1.0, index=0.6, decay=5), 0.06, 0.35),
             (bell(2637, 1.0, ratio=1.0, index=0.6, decay=4.5), 0.14, 0.35)]
    for i in range(4):
        parts.append((clank(dsp.rng.uniform(3000, 4200), 0.25, ratios=(1.0, 2.3), decay=20, noise=0.1), 0.2 + i * 0.05, 0.12))
    return dsp.fade(with_room(mix(n, *parts), 0.2))


def presse_schlag():
    n = secs(1.0)
    x = mix(n,
            (hiss(0.18, 3000, 0.7, 0.05, 12), 0, 0.25),
            (thud(90, 35, 0.6, 6, 0.9), 0.17, 1.0),
            (clank(230, 0.6, decay=7, noise=0.8), 0.172, 0.5),
            (hiss(0.35, 4500, 0.8, 0.005, 9), 0.4, 0.2))
    return dsp.fade(with_room(x, 0.2))


def ofen_fauchen():
    n = secs(1.2)
    x = dsp.sweep(dsp.colored(n, 1.5, False), 200, 1400, "lp") * dsp.env_adsr(n, 0.15, 0.3, 0.5, 0.6)
    x = dsp.norm(x) + 0.4 * thud(70, 40, 1.2, 3, 0.4)
    return dsp.fade(x)


def saege_schnitt():
    n = secs(1.0)
    t = tt(n)
    f = 1500 + 120 * np.sin(2 * np.pi * 3 * t)
    tone = dsp.sine(f, n) * 0.4 + dsp.sine(f * 2.01, n) * 0.2
    nz = dsp.norm(dsp.filt(dsp.white(n), dsp.bp(3500, 0.7)))
    env = dsp.env_adsr(n, 0.15, 0.2, 0.8, 0.3)
    return dsp.fade((tone + 0.5 * nz) * env)


def roboter_servo():
    n = secs(0.8)
    t = tt(n)
    f = 600 + 500 * np.sin(np.pi * t / 0.8) ** 2
    x = dsp.sine(f, n) * 0.5 + dsp.sine(f * 2, n) * 0.25 + dsp.sine(f * 3, n) * 0.1
    x *= dsp.env_adsr(n, 0.05, 0.1, 0.9, 0.12)
    return dsp.fade(mix(n, (x, 0, 0.6), (click(2400, 0.02), 0.74, 0.5)))


def dampf_zisch():
    return hiss(0.6, 5200, 0.9, 0.004, 5.5)


def klirren():
    n = secs(0.6)
    parts = [(clank(dsp.rng.uniform(2200, 3200), 0.4, ratios=(1.0, 2.4, 4.1), decay=14, noise=0.2), i * dsp.rng.uniform(0.06, 0.12), 0.4) for i in range(3)]
    return dsp.fade(mix(n, *parts))


def stanzen():
    n = secs(0.5)
    return dsp.fade(with_room(mix(n, (clank(330, 0.4, decay=14, noise=1.0), 0, 0.7), (thud(160, 60, 0.2, 18, 0.6), 0, 0.6), (click(3500, 0.02), 0.002, 0.4)), 0.15))


def diesel(n, rate=26.0, lp_hz=380):
    """Diesel idle: a pulse train, low-passed, with jitter."""
    x = np.zeros(n)
    period = SR / rate
    pos = 0.0
    while pos < n:
        p = int(pos)
        m = min(secs(0.03), n - p)
        x[p:p + m] += dsp.white(m) * np.exp(-np.arange(m) / (SR * 0.006))
        pos += period * dsp.rng.uniform(0.94, 1.06)
    return dsp.norm(dsp.filt(x, dsp.lp(lp_hz, 2)))


def lkw_ankunft():
    n = secs(2.2)
    eng = diesel(secs(1.6)) * dsp.env_adsr(secs(1.6), 0.05, 0.2, 0.9, 0.6)
    psst = hiss(0.8, 3800, 0.6, 0.004, 3.5)
    return dsp.fade(with_room(mix(n, (eng, 0, 0.6), (psst, 1.2, 0.6)), 0.15))


def zug_ankunft():
    n = secs(3.0)
    t2 = tt(secs(1.0))
    horn = (np.sin(2 * np.pi * 311 * t2) + np.sin(2 * np.pi * 370 * t2) + 0.4 * np.sin(2 * np.pi * 622 * t2))
    horn = dsp.filt(horn, dsp.lp(1500, 2)) * dsp.env_adsr(secs(1.0), 0.06, 0.1, 0.9, 0.25)
    sq_n = secs(1.6)
    sq = dsp.sine(2600 + 40 * np.sin(2 * np.pi * 6 * tt(sq_n)), sq_n) * dsp.env_adsr(sq_n, 0.3, 0.2, 0.8, 0.8)
    rumble = dsp.norm(dsp.filt(dsp.colored(secs(2.4), 2.0, False), dsp.lp(200, 2))) * dsp.env_adsr(secs(2.4), 0.3, 0.3, 0.8, 1.0)
    return dsp.fade(with_room(mix(n, (horn, 0, 0.35), (rumble, 0.4, 0.6), (sq, 1.0, 0.08), (hiss(0.6, 3800, 0.6, 0.005, 4), 2.3, 0.3)), 0.3, 1.6, 3))


def stapler_piep():
    n = secs(1.3)
    parts = []
    for i in range(3):
        m = secs(0.22)
        b = dsp.filt(dsp.additive(1150, m, [1, 0, 0.3, 0, 0.15]), dsp.lp(3000)) * dsp.env_adsr(m, 0.005, 0.05, 1.0, 0.02)
        parts.append((b, i * 0.42, 0.4))
    return dsp.fade(mix(n, *parts))


def stapler_heben():
    n = secs(1.3)
    t = tt(n)
    f = 330 + 70 * t / 1.3
    x = dsp.sine(f, n) * 0.4 + dsp.sine(f * 2, n) * 0.2 + dsp.sine(f * 3, n) * 0.1
    x += 0.2 * dsp.norm(dsp.filt(dsp.white(n), dsp.bp(1200, 1.0)))
    return dsp.fade(x * dsp.env_adsr(n, 0.12, 0.1, 0.9, 0.2))


ONESHOTS = {
    "ui_klick": ui_klick, "ui_hover": ui_hover, "ui_oeffnen": ui_oeffnen,
    "ui_schliessen": ui_schliessen, "ui_fehler": ui_fehler, "ui_umschalten": ui_umschalten,
    "bauen_1": lambda: bauen(0), "bauen_2": lambda: bauen(1), "bauen_3": lambda: bauen(2),
    "abreissen_1": lambda: abreissen(0), "abreissen_2": lambda: abreissen(1),
    "drehen": drehen, "band_legen": band_legen, "rohr_legen": rohr_legen,
    "alarm": alarm, "lieferung": lieferung, "verkauf": verkauf, "upgrade": upgrade, "stockwerk": stockwerk,
    "presse_schlag": presse_schlag, "ofen_fauchen": ofen_fauchen, "saege_schnitt": saege_schnitt,
    "roboter_servo": roboter_servo, "dampf_zisch": dampf_zisch, "klirren": klirren, "stanzen": stanzen,
    "lkw_ankunft": lkw_ankunft, "zug_ankunft": zug_ankunft,
    "stapler_piep": stapler_piep, "stapler_heben": stapler_heben,
}


# --- loops (LOOP_S seconds, seamless) --------------------------------------------

def L():
    return secs(LOOP_S)


def lfo(cycles, n, depth=1.0, phase=0.0):
    """Modulation with a whole number of cycles per loop, so it loops."""
    return 1.0 + depth * np.sin(2 * np.pi * cycles * np.arange(n) / n + phase)


def hum(n, base=50.0, amps=(0.0, 1.0, 0.5, 0.35, 0.2, 0.1)):
    # base*k must fit the loop: 50 Hz * 8 s = 400 whole cycles.
    t = tt(n)
    return sum(a * np.sin(2 * np.pi * base * k * t) for k, a in enumerate(amps, start=1) if a)


def fan(n, fc=700, q=0.7):
    return dsp.norm(dsp.filt(dsp.white(n), dsp.bp(fc, q), circular=True))


def scatter(n, make, rate, gain=1.0, jitter=1.0):
    """Place sounds at random times (about rate per second), wrapping around."""
    buf = np.zeros(n)
    count = max(1, int(rate * n / SR))
    for _ in range(count):
        dsp.place(buf, make(), int(dsp.rng.uniform(0, n)), gain * dsp.rng.uniform(1 - 0.4 * jitter, 1.0), wrap=True)
    return buf


def regular(n, make, every_s, gain=1.0, offset_s=0.0):
    buf = np.zeros(n)
    k = int(round(n / secs(every_s)))
    step = n / k
    for i in range(k):
        dsp.place(buf, make(), int(offset_s * SR + i * step) % n, gain, wrap=True)
    return buf


def loop_ofen():
    n = L()
    roar = dsp.filt(dsp.colored(n, 1.6), dsp.lp(320, 2), circular=True) * lfo(3, n, 0.25)
    roar = dsp.norm(roar)
    crack = scatter(n, lambda: click(dsp.rng.uniform(2000, 6000), 0.01, 0.0), 10, 0.08)
    return roar * 0.8 + crack + hum(n, 50, (0.0, 0.15, 0.08))


def loop_chemie():
    n = L()
    pump = regular(n, lambda: thud(80, 50, 0.35, 8, 0.8) + 0.3 * hiss(0.35, 1200, 0.8, 0.05, 6), 0.8, 0.6)

    def bubble():
        m = secs(0.06)
        f = dsp.rng.uniform(250, 700)
        return dsp.sine(f * (1 + 2.5 * tt(m) / 0.06), m) * dsp.env_exp(m, 60, 0.003)
    bub = scatter(n, bubble, 18, 0.25)
    flow = fan(n, 900, 0.8) * 0.12
    return pump + bub + flow + hum(n, 50, (0.0, 0.2, 0.1))


def loop_motor():
    n = L()
    rot = lfo(200, n, 0.15)   # 25 Hz rotor wobble
    return hum(n) * 0.35 * rot + fan(n, 650, 0.6) * 0.25 * lfo(2, n, 0.1)


def loop_presse():
    n = L()
    hyd = (dsp.sine(175, n) * 0.25 + dsp.sine(350, n) * 0.12) * lfo(4, n, 0.3)
    hits = regular(n, lambda: dsp.filt(presse_schlag(), dsp.lp(3000, 1)), 2.0, 0.7)
    return hyd + hits + hum(n, 50, (0.0, 0.2, 0.1))


def loop_saege():
    n = L()
    t = tt(n)
    whine = (np.sin(2 * np.pi * 180 * t) * 0.3 + np.sin(2 * np.pi * 360 * t) * 0.2 + np.sin(2 * np.pi * 1440 * t) * 0.05)
    cuts = regular(n, lambda: saege_schnitt() * 0.8, 4.0, 0.7, 0.6)
    return whine + cuts + fan(n, 500, 0.6) * 0.15


def loop_elektronik():
    n = L()
    base = hum(n, 50, (0.0, 0.3, 0.1)) * 0.5 + fan(n, 1800, 0.8) * 0.06
    servos = regular(n, lambda: roboter_servo() * 0.6, 2.0, 0.5, 0.3)
    picks = regular(n, lambda: click(2800, 0.015, 0.3), 0.5, 0.25)
    beeps = regular(n, lambda: dsp.sine(1760, secs(0.08)) * dsp.env_adsr(secs(0.08), 0.003, 0.02, 1.0, 0.02), 8.0, 0.08, 5.1)
    return base + servos + picks + beeps


def loop_textil():
    n = L()

    def clack():
        return dsp.fade(mix(secs(0.08), (click(1400, 0.03, 0.6), 0, 1), (thud(300, 180, 0.08, 40, 0.3), 0, 0.5)))
    clacks = regular(n, clack, 0.333, 0.5) + regular(n, lambda: click(1100, 0.03, 0.5), 0.333, 0.3, 0.12)
    swish = regular(n, lambda: hiss(0.2, 2500, 0.6, 0.05, 12), 0.666, 0.15, 0.2)
    return clacks + swish + loop_motor() * 0.4


def loop_lebensmittel():
    n = L()
    rattle = scatter(n, lambda: click(dsp.rng.uniform(900, 1800), 0.02, 0.3), 30, 0.12)
    clinks = scatter(n, lambda: clank(dsp.rng.uniform(2300, 3400), 0.3, ratios=(1.0, 2.4), decay=16, noise=0.1), 3, 0.2)
    steam = regular(n, lambda: hiss(0.8, 4500, 0.8, 0.08, 3.5), 4.0, 0.2, 1.7)
    return rattle + clinks + steam + loop_motor() * 0.5


def loop_montage():
    n = L()

    def wrench():
        m = secs(0.45)
        x = dsp.norm(dsp.filt(dsp.white(m), dsp.bp(1600, 0.8))) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 38 * tt(m))))
        return dsp.fade(x * dsp.env_adsr(m, 0.01, 0.05, 0.9, 0.05))
    w = regular(n, wrench, 4.0, 0.35, 0.4) + regular(n, wrench, 8.0, 0.25, 2.9)
    psst = regular(n, lambda: hiss(0.3, 5000, 0.9, 0.003, 9), 4.0, 0.25, 1.6)
    clanks = scatter(n, lambda: clank(dsp.rng.uniform(400, 900), 0.5, decay=9), 1.2, 0.25)
    return w + psst + clanks + loop_motor() * 0.4 + regular(n, lambda: roboter_servo() * 0.5, 4.0, 0.4, 3.1)


def loop_mineral():
    n = L()
    tumble = scatter(n, lambda: thud(dsp.rng.uniform(150, 260), 60, 0.12, 30, 1.0), 25, 0.25)
    grind = dsp.filt(dsp.colored(n, 1.0), dsp.bp(500, 0.6), circular=True)
    rumble = dsp.filt(dsp.colored(n, 2.0), dsp.lp(150, 2), circular=True)
    return tumble + dsp.norm(grind) * 0.15 * lfo(2, n, 0.2) + dsp.norm(rumble) * 0.4 + hum(n, 50, (0.0, 0.2))


def loop_turbine():
    n = L()
    t = tt(n)
    low = np.sin(2 * np.pi * 60 * t) * 0.4 + np.sin(2 * np.pi * 120 * t) * 0.25
    whine = np.sin(2 * np.pi * 905 * t) * 0.04 * lfo(1, n, 0.3)
    air = fan(n, 400, 0.5) * 0.35
    return low + whine + air


def loop_band():
    n = L()
    rollers = scatter(n, lambda: click(dsp.rng.uniform(700, 1300), 0.02, 0.4), 14, 0.3)
    belt = dsp.filt(dsp.colored(n, 1.0), dsp.bp(350, 0.8), circular=True)
    return rollers + dsp.norm(belt) * 0.25 + hum(n, 50, (0.0, 0.25, 0.1)) * 0.5


def loop_stapler():
    n = L()
    t = tt(n)
    whine = np.sin(2 * np.pi * 1100 * t) * 0.12 + np.sin(2 * np.pi * 550 * t) * 0.18
    tires = dsp.filt(dsp.colored(n, 1.0), dsp.bp(600, 0.6), circular=True)
    return whine * lfo(2, n, 0.15) + dsp.norm(tires) * 0.3


def loop_halle():
    """Room tone of the hall, stereo, with distant work noises in the reverb."""
    n = secs(16.0)
    air = dsp.norm(dsp.filt(dsp.colored(n, 1.8), dsp.lp(250, 2), circular=True)) * 0.5
    far = scatter(n, lambda: clank(dsp.rng.uniform(250, 900), 0.6, decay=6), 0.5, 0.3)
    far += scatter(n, lambda: thud(110, 50, 0.4, 8, 0.6), 0.25, 0.3)
    far = dsp.filt(far, dsp.lp(2500, 1), circular=True)
    st = dsp.room(far, 0.85, 2.5, 1.8, 3500, circular=True)
    base = np.array([air, np.roll(air, secs(1.3))])
    return base + st * 0.8


def loop_aussen():
    n = secs(16.0)
    wind = dsp.filt(dsp.colored(n, 1.2), dsp.lp(900, 2), circular=True)
    wind = dsp.norm(wind) * lfo(2, n, 0.35) * 0.5

    def chirp():
        m = secs(0.12)
        f0 = dsp.rng.uniform(2800, 4200)
        f = f0 * (1 + 0.25 * np.sin(np.pi * tt(m) / 0.12))
        return dsp.sine(f, m) * dsp.env_adsr(m, 0.01, 0.03, 0.7, 0.04)
    birds = scatter(n, chirp, 0.8, 0.05)
    left = wind + birds
    right = np.roll(wind, secs(2.1)) + np.roll(birds, secs(5.3)) * 0.7
    return np.array([left, right])


LOOPS_DEF = {
    "loop_ofen": loop_ofen, "loop_chemie": loop_chemie, "loop_motor": loop_motor,
    "loop_presse": loop_presse, "loop_saege": loop_saege, "loop_elektronik": loop_elektronik,
    "loop_textil": loop_textil, "loop_lebensmittel": loop_lebensmittel, "loop_montage": loop_montage,
    "loop_mineral": loop_mineral, "loop_turbine": loop_turbine, "loop_band": loop_band,
    "loop_stapler": loop_stapler, "loop_halle": loop_halle, "loop_aussen": loop_aussen,
}


def trim(x, floor_db=-60.0):
    """Cuts the silent tail (reverb below floor_db) and fades the end."""
    lim = 10 ** (floor_db / 20)
    idx = np.nonzero(np.abs(x) > lim)[0]
    end = idx[-1] + 1 if len(idx) else len(x)
    return dsp.fade(x[:end], 0.0, 0.01)


def main(names):
    os.makedirs(SFX, exist_ok=True)
    os.makedirs(LOOPS, exist_ok=True)
    for i, (name, fn) in enumerate(sorted(ONESHOTS.items())):
        if names and name not in names:
            continue
        dsp.seed(1000 + i)
        x = trim(dsp.norm(fn(), 0.89))
        dsp.write(os.path.join(SFX, name + ".ogg"), x)
        print("sfx ", name, f"{len(x) / SR:.2f}s")
    for i, (name, fn) in enumerate(sorted(LOOPS_DEF.items())):
        if names and name not in names:
            continue
        dsp.seed(2000 + i)
        x = fn()
        x = x - (x.mean(axis=-1, keepdims=True))
        x = dsp.rms_norm(x, -18.0)
        x = np.clip(x, -0.95, 0.95)
        dsp.write(os.path.join(LOOPS, name + ".ogg"), x)
        print("loop", name, f"{x.shape[-1] / SR:.2f}s", "stereo" if x.ndim == 2 else "mono")


if __name__ == "__main__":
    main(set(sys.argv[1:]))
