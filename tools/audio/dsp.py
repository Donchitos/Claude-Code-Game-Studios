"""Small numpy toolbox for the sound generator (tools/audio/make_sounds.py).

Everything works on float64 arrays at SR samples per second. Filters run in
the frequency domain: for loops that is a circular filter, so a loop stays
seamless after filtering and reverb.
"""
import subprocess
import wave

import numpy as np

SR = 44100
rng = np.random.default_rng(1234)


def seed(n):
    """Restart the random source so every sound is reproducible."""
    global rng
    rng = np.random.default_rng(n)


def secs(n):
    return int(round(n * SR))


def tt(n):
    return np.arange(n) / SR


# --- sources ---------------------------------------------------------------

def white(n):
    return rng.standard_normal(n)


def colored(n, slope, circular=True):
    """Noise with power ~ 1/f^slope (1 = pink, 2 = brown)."""
    x = white(n)
    return norm(filt(x, lambda f: 1.0 / np.maximum(f, 20.0) ** (slope / 2.0), circular))


def sine(f, n, phase=0.0):
    if np.isscalar(f):
        return np.sin(2 * np.pi * f * tt(n) + phase)
    return np.sin(2 * np.pi * np.cumsum(f) / SR + phase)


def additive(f, n, amps, decays=None):
    """Sum of harmonics k*f with amplitudes amps[k-1]; optional per-harmonic decay (1/s)."""
    t = tt(n)
    out = np.zeros(n)
    for k, a in enumerate(amps, start=1):
        if a == 0 or k * f > SR * 0.45:
            continue
        h = a * np.sin(2 * np.pi * k * f * t + rng.uniform(0, 6.28))
        if decays is not None:
            h *= np.exp(-decays[k - 1] * t)
        out += h
    return out


def saw_amps(count, cutoff_k=None):
    a = [1.0 / k for k in range(1, count + 1)]
    if cutoff_k:
        a = [v / np.sqrt(1 + (k / cutoff_k) ** 4) for k, v in enumerate(a, start=1)]
    return a


def fm(fc, ratio, index_env, n, fb=0.0):
    """Two-operator FM: carrier fc, modulator fc*ratio, index over time."""
    t = tt(n)
    mod = np.sin(2 * np.pi * fc * ratio * t)
    return np.sin(2 * np.pi * fc * t + index_env * mod)


# --- envelopes -------------------------------------------------------------

def env_exp(n, decay, attack=0.002):
    t = tt(n)
    a = np.minimum(1.0, t / max(attack, 1e-5))
    return a * np.exp(-decay * t)


def env_adsr(n, a, d, s, r):
    t = tt(n)
    dur = n / SR
    e = np.where(t < a, t / max(a, 1e-5), s + (1 - s) * np.exp(-(t - a) / max(d, 1e-5)))
    rel_start = max(dur - r, 0)
    e = np.where(t > rel_start, e * np.clip((dur - t) / max(r, 1e-5), 0, 1), e)
    return e


def fade(x, fin=0.005, fout=0.01):
    x = x.copy()
    i = min(len(x), secs(fin))
    o = min(len(x), secs(fout))
    if i:
        x[:i] *= np.linspace(0, 1, i)
    if o:
        x[-o:] *= np.linspace(1, 0, o)
    return x


# --- filters (frequency domain) -------------------------------------------

def filt(x, resp, circular=False):
    """Apply a magnitude response resp(freqs) to x. Non-circular pads to avoid wrap."""
    n = len(x)
    m = n if circular else n * 2
    X = np.fft.rfft(x, m)
    f = np.fft.rfftfreq(m, 1 / SR)
    y = np.fft.irfft(X * resp(f), m)
    return y[:n]


def lp(fc, order=2):
    return lambda f: 1.0 / np.sqrt(1 + (f / fc) ** (2 * order))


def hp(fc, order=2):
    return lambda f: 1.0 / np.sqrt(1 + (fc / np.maximum(f, 1e-3)) ** (2 * order))


def bp(fc, q=1.0):
    """Band around fc; q = width in 1/octaves (bigger = narrower)."""
    return lambda f: np.exp(-0.5 * (np.log2(np.maximum(f, 1.0) / fc) * q) ** 2)


def chain(*rs):
    def r(f):
        out = np.ones_like(f)
        for x in rs:
            out = out * x(f)
        return out
    return r


def sweep(x, fc0, fc1, kind="lp", q=2.0, win=2048):
    """Time-varying filter by overlap-add: cutoff glides fc0 -> fc1 (log)."""
    n = len(x)
    hop = win // 4
    w = np.hanning(win)
    out = np.zeros(n + win)
    norm_ = np.zeros(n + win)
    pad = np.concatenate([x, np.zeros(win)])
    for s in range(0, n, hop):
        frac = s / max(n - 1, 1)
        fc = fc0 * (fc1 / fc0) ** frac
        seg = pad[s:s + win] * w
        X = np.fft.rfft(seg)
        f = np.fft.rfftfreq(win, 1 / SR)
        if kind == "lp":
            r = lp(fc, 2)(f)
        elif kind == "hp":
            r = hp(fc, 2)(f)
        else:
            r = bp(fc, q)(f)
        out[s:s + win] += np.fft.irfft(X * r, win) * w
        norm_[s:s + win] += w * w
    return out[:n] / np.maximum(norm_[:n], 1e-3)


# --- space -----------------------------------------------------------------

def reverb_ir(length=2.0, decay=3.0, bright=6000.0, stereo=True):
    n = secs(length)
    t = tt(n)
    chans = []
    for _ in range(2 if stereo else 1):
        ir = white(n) * np.exp(-decay * t)
        ir = filt(ir, lp(bright, 1))
        ir[: secs(0.008)] *= np.linspace(0, 1, secs(0.008))
        chans.append(ir / np.sqrt(np.sum(ir ** 2)))
    return chans


def convolve(x, ir, circular=False):
    n = len(x)
    if circular:
        k = np.zeros(n)
        k[: min(n, len(ir))] = ir[: min(n, len(ir))]
        return np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(k), n)
    m = 1
    while m < n + len(ir):
        m *= 2
    y = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)
    return y[: n + len(ir)]


def room(x, wet=0.25, length=1.6, decay=3.5, bright=5000.0, circular=False):
    """Mono in, stereo out (2, n) with a short hall."""
    irs = reverb_ir(length, decay, bright)
    outs = []
    for ir in irs:
        w = convolve(x, ir, circular)
        d = np.zeros(len(w))
        d[: len(x)] = x
        outs.append(d * (1 - wet) + w * wet)
    return np.array(outs)


# --- mixing helpers ---------------------------------------------------------

def place(buf, sig, pos, gain=1.0, wrap=False):
    """Add sig into buf at sample pos (wraps around for loops)."""
    n = len(buf)
    if wrap:
        idx = (np.arange(len(sig)) + pos) % n
        np.add.at(buf, idx, sig * gain)
    else:
        end = min(n, pos + len(sig))
        if pos < n and end > pos:
            buf[pos:end] += sig[: end - pos] * gain


def pan(sig, p):
    """Mono -> stereo, p in -1..1, constant power."""
    a = (p + 1) * np.pi / 4
    return np.array([sig * np.cos(a), sig * np.sin(a)])


def norm(x, peak=1.0):
    m = np.max(np.abs(x))
    return x * (peak / m) if m > 0 else x


def rms_norm(x, db=-20.0):
    r = np.sqrt(np.mean(x ** 2))
    return x * (10 ** (db / 20) / r) if r > 0 else x


def soft_clip(x, drive=1.0):
    return np.tanh(x * drive) / np.tanh(drive)


def loop_xfade(x, overlap=0.5):
    """Make a non-circular signal loop: crossfade its tail into its head."""
    o = secs(overlap)
    body = x[:-o].copy() if x.ndim == 1 else x[:, :-o].copy()
    tail = x[-o:] if x.ndim == 1 else x[:, -o:]
    ramp = np.linspace(0, 1, o)
    if x.ndim == 1:
        body[:o] = body[:o] * ramp + tail * (1 - ramp)
    else:
        body[:, :o] = body[:, :o] * ramp + tail * (1 - ramp)
    return body


# --- output ----------------------------------------------------------------

def write(path_ogg, x, quality=5):
    """Writes x (mono 1-D or stereo (2, n)) as Ogg Vorbis via ffmpeg."""
    x = np.asarray(x)
    if x.ndim == 1:
        data = x[:, None]
    else:
        data = x.T
    pcm = (np.clip(data, -1, 1) * 32767).astype("<i2")
    tmp = path_ogg + ".tmp.wav"
    with wave.open(tmp, "wb") as w:
        w.setnchannels(data.shape[1])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis",
                    "-q:a", str(quality), path_ogg], check=True)
    import os
    os.remove(tmp)
