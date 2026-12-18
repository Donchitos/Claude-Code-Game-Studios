"""Builds the three background music tracks (calm, technical, a bit warm).

Small synth instruments (FM electric piano, pad, bass, pluck, bell, drums) play
written chord progressions; a shared hall reverb glues them. About two
minutes each; the game plays them as a playlist with pauses in between.

    python3 tools/audio/make_music.py [track names...]

Writes assets/audio/music/<name>.ogg.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import dsp  # noqa: E402
from dsp import SR, secs, tt  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "audio", "music")

NOTE = {"C": 0, "Db": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "Gb": 6, "F#": 6, "C#": 1, "G#": 8, "G": 7, "Ab": 8, "A": 9, "Bb": 10, "B": 11}


def midi(name):
    """'A4' -> 69."""
    pitch = name[:-1]
    octave = int(name[-1])
    return 12 * (octave + 1) + NOTE[pitch]


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def chord(*names):
    return [midi(n) for n in names]


# --- instruments (mono, return samples) -------------------------------------------

def ep(m, dur, vel=0.8):
    """FM electric piano."""
    n = secs(dur + 0.6)
    t = tt(n)
    f = hz(m)
    idx = vel * 1.6 * np.exp(-t * 3.0) + 0.25
    body = np.sin(2 * np.pi * f * t + idx * np.sin(2 * np.pi * f * t))
    tine = 0.25 * vel * np.sin(2 * np.pi * f * t + 0.6 * np.sin(2 * np.pi * f * 14 * t)) * np.exp(-t * 30)
    env = np.minimum(1, t / 0.003) * np.exp(-t * (1.1 + m / 90))
    rel = np.clip((dur + 0.25 - t) / 0.25, 0, 1)
    return (body + tine) * env * rel * vel


def pad(ms, dur, cutoff=1800.0, attack=1.2, release=1.6):
    n = secs(dur + release)
    t = tt(n)
    out = np.zeros(n)
    for m in ms:
        for cents in (-7, 0, 7):
            f = hz(m) * 2 ** (cents / 1200)
            count = int(min(30, cutoff * 2 / f))
            amps = [(1 / k) / np.sqrt(1 + (k * f / cutoff) ** 4) for k in range(1, count + 1)]
            out += dsp.additive(f, n, amps)
    env = np.minimum(1, t / attack) * np.clip((dur + release - t) / release, 0, 1)
    slow = 1 + 0.08 * np.sin(2 * np.pi * 0.2 * t)
    return out * env * slow / (len(ms) * 3)


def bass(m, dur, vel=0.8):
    n = secs(dur + 0.1)
    t = tt(n)
    f = hz(m)
    x = np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * 2 * f * t) + 0.1 * np.sin(2 * np.pi * 3 * f * t)
    env = np.minimum(1, t / 0.006) * (0.7 + 0.3 * np.exp(-t * 6)) * np.clip((dur + 0.08 - t) / 0.08, 0, 1)
    return dsp.soft_clip(x * env * vel, 1.5) * 0.8


def pluck(m, dur=0.6, vel=0.6, bright=1.0):
    n = secs(dur)
    f = hz(m)
    count = int(min(16, 6000 / f))
    amps = [(1 / k) * (1 if k % 2 else 0.5) for k in range(1, count + 1)]
    decays = [3 + k * 2.5 / bright for k in range(1, count + 1)]
    x = dsp.additive(f, n, amps, decays)
    return dsp.fade(x * np.minimum(1, tt(n) / 0.002) * vel, 0.0, 0.05)


def bell(m, dur=2.5, vel=0.5):
    n = secs(dur)
    t = tt(n)
    f = hz(m)
    idx = 1.8 * np.exp(-t * 2.5)
    x = dsp.fm(f, 3.5, idx, n) * np.exp(-t * 1.6) + 0.3 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t * 2.5)
    return dsp.fade(x * vel, 0.002, 0.05)


def seq_synth(m, dur, cutoff=1500.0, vel=0.6):
    """Short filtered square for pulsing 16ths."""
    n = secs(dur)
    f = hz(m)
    count = int(min(20, 8000 / f))
    amps = [(1 / k if k % 2 else 0) / np.sqrt(1 + (k * f / cutoff) ** 4) for k in range(1, count + 1)]
    x = dsp.additive(f, n, amps)
    return dsp.fade(x * dsp.env_exp(n, 9, 0.002) * vel, 0.002, 0.02)


def kick(vel=0.9):
    n = secs(0.45)
    t = tt(n)
    f = 45 + 80 * np.exp(-t * 35)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 7)
    x += 0.15 * dsp.norm(dsp.filt(dsp.white(n), dsp.bp(3000, 1))) * np.exp(-t * 200)
    return dsp.fade(x * vel, 0.0005, 0.02)


def hat(vel=0.3, open_=False):
    n = secs(0.3 if open_ else 0.06)
    x = dsp.norm(dsp.filt(dsp.white(n), dsp.hp(7000, 2)))
    return dsp.fade(x * dsp.env_exp(n, 9 if open_ else 70, 0.0005) * vel, 0.0005, 0.01)


def rim(vel=0.4):
    n = secs(0.15)
    t = tt(n)
    x = 0.6 * np.sin(2 * np.pi * 420 * t) * np.exp(-t * 60)
    x += dsp.norm(dsp.filt(dsp.white(n), dsp.bp(2200, 1.2))) * np.exp(-t * 45) * 0.7
    return dsp.fade(x * vel, 0.0005, 0.01)


def clap(vel=0.4):
    n = secs(0.25)
    x = np.zeros(n)
    for k, d in enumerate((0, 0.011, 0.022)):
        m = secs(0.2)
        b = dsp.norm(dsp.filt(dsp.white(m), dsp.bp(1500, 1.0))) * dsp.env_exp(m, 30 if k == 2 else 120, 0.0005)
        dsp.place(x, b, secs(d), 0.6)
    return dsp.fade(x * vel, 0.0005, 0.02)


def shaker(vel=0.15):
    n = secs(0.09)
    x = dsp.norm(dsp.filt(dsp.white(n), dsp.bp(6500, 1.0)))
    return dsp.fade(x * dsp.env_adsr(n, 0.02, 0.02, 0.6, 0.05) * vel, 0.0, 0.01)


def metal(vel=0.25, f=820):
    """Industrial accent: short inharmonic FM ping."""
    n = secs(0.5)
    t = tt(n)
    x = dsp.fm(f, 1.414, 2.5 * np.exp(-t * 18), n) * np.exp(-t * 9)
    return dsp.fade(x * vel, 0.0005, 0.02)


# --- arrangement helpers -----------------------------------------------------------

class Song:
    def __init__(self, bpm, bars, beats=4):
        self.bpm = bpm
        self.spb = 60.0 / bpm
        self.beats = beats
        self.length = bars * beats * self.spb
        n = secs(self.length + 4.0)
        self.dry = np.zeros((2, n))
        self.ducked = np.zeros((2, n))  # pads/sustains that dip under the kick
        self.send = np.zeros(n)   # reverb send (mono)
        self.duck = np.ones(n)    # sidechain from the kick

    def t(self, bar, beat=0.0):
        return (bar * self.beats + beat) * self.spb

    def add(self, sig, bar, beat=0.0, gain=1.0, p=0.0, rev=0.2, swing=0.0, duck=False):
        at = self.t(bar, beat)
        if swing and (beat * 2) % 2 == 1:
            at += swing * self.spb * 0.5
        pos = secs(at)
        st = dsp.pan(sig * gain, p)
        bus = self.ducked if duck else self.dry
        for c in range(2):
            dsp.place(bus[c], st[c], pos)
        dsp.place(self.send, sig * gain * rev, pos)

    def sidechain(self, bar, beat, depth=0.35, rel=0.25):
        pos = secs(self.t(bar, beat))
        m = secs(rel)
        if pos + m < len(self.duck):
            self.duck[pos:pos + m] = np.minimum(self.duck[pos:pos + m], 1 - depth * np.linspace(1, 0, m) ** 2)

    def render(self, rev_len=2.8, rev_decay=2.2, rev_bright=5000.0):
        irs = dsp.reverb_ir(rev_len, rev_decay, rev_bright)
        wet = np.array([dsp.convolve(self.send, ir)[: self.dry.shape[1]] for ir in irs])
        mix = self.dry + self.ducked * self.duck + wet * 0.9
        mix = dsp.soft_clip(mix / (np.max(np.abs(mix)) + 1e-9), 1.1)
        end = secs(self.length + 3.5)
        mix = mix[:, :end]
        mix[:, : secs(0.5)] *= np.linspace(0, 1, secs(0.5))
        mix[:, -secs(3.0):] *= np.linspace(1, 0, secs(3.0)) ** 2
        return dsp.norm(mix, 0.89)


def voicing(ch, low=55, high=74):
    """Moves chord notes into a comfortable piano range."""
    out = []
    for m in ch:
        while m < low:
            m += 12
        while m > high:
            m -= 12
        out.append(m)
    return sorted(set(out))


# --- tracks ---------------------------------------------------------------------------

def fruehschicht():
    """88 BPM, F major: electric piano, warm bass, light drums, plucked arpeggio."""
    s = Song(88, 44)
    prog = [chord("F2", "A3", "C4", "E4"), chord("A2", "C4", "E4", "G4"), chord("D2", "F3", "A3", "C4", "E4"),
            chord("Bb1", "D3", "F3", "A3"), chord("G2", "Bb3", "D4", "F4", "A4"), chord("C2", "F3", "Bb3", "D4"),
            chord("F2", "A3", "C4", "E4"), chord("Bb1", "D3", "F3", "A3", "C4")]
    sections = [("intro", 4), ("a", 8), ("b", 8), ("a2", 8), ("brk", 4), ("b2", 8), ("out", 4)]
    bar = 0
    for name, length in sections:
        for i in range(length):
            ch = prog[(bar) % len(prog)]
            root, tones = ch[0], voicing(ch[1:])
            if name in ("intro", "brk", "out"):
                s.add(pad(tones, s.spb * 4, 1400), bar, 0, 0.5, 0, 0.6)
                if name != "out" or i < 2:
                    for k, m in enumerate(tones):
                        s.add(ep(m, s.spb * 3, 0.45), bar, k * 0.5, 0.5, -0.2 + 0.1 * k, 0.4)
                if name == "brk":
                    s.add(bell(tones[-1] + 12, 3, 0.25), bar, 2, 1, 0.4, 0.7)
            else:
                s.add(pad(tones, s.spb * 4, 1200), bar, 0, 0.3, 0, 0.5, duck=True)
                for beat, d, v in ((0, 1.4, 0.75), (1.5, 0.9, 0.55), (3, 0.9, 0.6)):
                    for k, m in enumerate(tones):
                        s.add(ep(m, s.spb * d, v), bar, beat, 0.42, -0.3 + 0.15 * k, 0.3)
                s.add(bass(root, s.spb * 1.4), bar, 0, 0.7, 0, 0.05)
                s.add(bass(root + (7 if i % 2 else 12), s.spb * 0.9, 0.7), bar, 2.5, 0.6, 0, 0.05)
                s.add(bass(root, s.spb * 0.9, 0.6), bar, 3.5, 0.5, 0, 0.05)
                if name in ("b", "a2", "b2"):
                    for beat in (0, 2):
                        s.add(kick(), bar, beat, 0.7, 0, 0.02)
                        s.sidechain(bar, beat)
                    if i % 2 == 1:
                        s.add(kick(0.6), bar, 2.5, 0.6, 0, 0.02)
                    for beat in (1, 3):
                        s.add(rim(), bar, beat, 0.45, 0.15, 0.25)
                    for e in range(8):
                        s.add(hat(0.25 if e % 2 else 0.35), bar, e * 0.5, 0.5, 0.3, 0.1, swing=0.12)
                if name in ("b", "b2"):
                    arp = [m + 12 for m in tones] + [tones[0] + 24]
                    for e in range(8):
                        m = arp[e % len(arp)]
                        s.add(pluck(m, 0.5, 0.5 if e % 2 else 0.65), bar, e * 0.5, 0.33, 0.45 if e % 2 else -0.45, 0.35, swing=0.12)
            bar += 1
    return s.render()


def fliessband():
    """100 BPM, A minor: pulsing 16ths, four-on-the-floor kick, metal accents."""
    s = Song(100, 52)
    prog = [chord("A1", "C4", "E4", "G4", "B4"), chord("F1", "A3", "C4", "E4", "G4"),
            chord("C2", "E4", "G4", "B4", "D5"), chord("G1", "B3", "D4", "E4", "A4")]
    sections = [("intro", 8), ("a", 8), ("b", 16), ("brk", 8), ("b2", 8), ("out", 4)]
    bar = 0
    for name, length in sections:
        for i in range(length):
            ch = prog[(bar // 2) % len(prog)]
            root, tones = ch[0], voicing(ch[1:], 57, 76)
            prog_pos = (bar % 8) / 8
            cutoff = 900 + 1800 * (0.5 - 0.5 * np.cos(2 * np.pi * prog_pos))
            if bar % 2 == 0:
                s.add(pad(tones, s.spb * 8, 1500, 1.5, 2.0), bar, 0, 0.32, 0, 0.6, duck=True)
            if name != "out" or i < 2:
                seq = [tones[0], tones[2], tones[1] + 12, tones[3]]
                for e in range(16):
                    if name == "intro" and i < 4 and e % 2:
                        continue
                    m = seq[e % len(seq)]
                    v = 0.6 if e % 4 == 0 else 0.42
                    s.add(seq_synth(m, 0.35, cutoff if name != "brk" else 700, v), bar, e * 0.25, 0.4, 0.35 * np.sin(e * 0.7), 0.3)
            if name in ("a", "b", "b2"):
                for e in range(8):
                    s.add(bass(root + 12 if e % 2 else root + 12, s.spb * 0.4, 0.8 if e % 2 == 0 else 0.6), bar, e * 0.5, 0.55, 0, 0.03)
                for beat in range(4):
                    s.add(kick(0.85), bar, beat, 0.75, 0, 0.02)
                    s.sidechain(bar, beat, 0.45, 0.2)
                    s.add(hat(0.3), bar, beat + 0.5, 0.6, 0.25, 0.1)
                if name != "a":
                    for beat in (1, 3):
                        s.add(clap(0.5), bar, beat, 0.5, -0.1, 0.35)
                    for e in range(16):
                        s.add(shaker(0.12 if e % 2 else 0.08), bar, e * 0.25, 0.7, -0.35, 0.05)
                    if i % 2 == 1:
                        s.add(metal(0.22, 820), bar, 3.75, 1, 0.5, 0.5)
                        s.add(metal(0.18, 615), bar, 2.25, 1, -0.5, 0.5)
            if name == "brk":
                if i % 2 == 0:
                    s.add(bell(tones[-1] + 12, 3, 0.2), bar, 0, 1, 0.3, 0.8)
                s.add(bass(root + 12, s.spb * 7, 0.6), bar, 0, 0.5 if i % 2 == 0 else 0, 0, 0.05)
            bar += 1
    return s.render(3.2, 2.0, 4500)


def nachtschicht():
    """70 BPM, D major: slow pads, bells, soft piano, no drums."""
    s = Song(70, 32)
    prog = [chord("D2", "F#3", "A3", "C#4", "E4"), chord("B1", "D3", "F#3", "A3", "E4"),
            chord("G1", "B3", "D4", "F#4", "A4"), chord("A1", "D3", "E3", "G3", "B3")]
    penta = [midi(n) for n in ("D5", "E5", "F#5", "A5", "B5", "D6")]
    for bar in range(32):
        ch = prog[(bar // 2) % len(prog)]
        root, tones = ch[0], voicing(ch[1:], 54, 76)
        if bar % 2 == 0:
            s.add(pad(tones, s.spb * 8, 1100, 2.5, 3.0), bar, 0, 0.55, 0, 0.7)
            s.add(bass(root + 12, s.spb * 7.5, 0.55), bar, 0, 0.5 if 4 <= bar < 30 else 0, 0, 0.1)
        if 4 <= bar < 28:
            for k, m in enumerate(tones[:4]):
                s.add(ep(m, s.spb * 1.8, 0.35), bar, k * 0.75, 0.5, -0.4 + 0.25 * k, 0.5)
        dsp.rng.random()
        for e in range(4):
            if dsp.rng.random() < (0.35 if 8 <= bar < 28 else 0.15):
                s.add(bell(int(dsp.rng.choice(penta)), 3.0, 0.22), bar, e + 0.5 * dsp.rng.integers(0, 2), 1, dsp.rng.uniform(-0.7, 0.7), 0.85)
        if 12 <= bar < 24:
            for e in range(8):
                s.add(shaker(0.06 if e % 2 else 0.09), bar, e * 0.5, 0.6, 0.4, 0.2)
    return s.render(4.0, 1.4, 4000)


TRACKS = {"fruehschicht": fruehschicht, "fliessband": fliessband, "nachtschicht": nachtschicht}


def main(names):
    os.makedirs(OUT, exist_ok=True)
    for i, (name, fn) in enumerate(TRACKS.items()):
        if names and name not in names:
            continue
        dsp.seed(3000 + i)
        x = fn()
        dsp.write(os.path.join(OUT, name + ".ogg"), x, quality=5)
        print("music", name, f"{x.shape[1] / SR:.1f}s")


if __name__ == "__main__":
    main(set(sys.argv[1:]))
