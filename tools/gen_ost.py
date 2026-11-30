"""Procedural orchestral OST generator for Reinhard Simulator.

Renders two seamless loops (original compositions):
  ost_battle.wav  - heroic D minor theme: string ostinato, brass melody, choir, taiko/timpani
  ost_menu.wav    - calm royal theme: strings, harp arpeggios, soft choir, bells

Seamless looping: one pass is rendered and everything ringing past the loop end
(releases, reverb tails) is wrapped onto the start.
Usage: python -I ost.py <output_dir>
"""
import sys
import wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 32000
rng = np.random.default_rng(7)


def midi_hz(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def env_adsr(n, a, d, s, r, sr=SR):
    a_n, d_n, r_n = int(a * sr), int(d * sr), int(r * sr)
    sus_n = max(0, n - a_n - d_n)
    e = np.concatenate([
        np.linspace(0, 1, max(a_n, 1), endpoint=False),
        np.linspace(1, s, max(d_n, 1), endpoint=False),
        np.full(sus_n, s),
    ])[:n]
    rel = s * np.linspace(1, 0, max(r_n, 1)) if len(e) == 0 else e[-1] * np.linspace(1, 0, max(r_n, 1))
    return np.concatenate([e, rel])


def lowpass(x, fc, order=2):
    sos = butter(order, min(fc, SR * 0.45), btype="low", fs=SR, output="sos")
    return sosfilt(sos, x)


def highpass(x, fc, order=2):
    sos = butter(order, fc, btype="high", fs=SR, output="sos")
    return sosfilt(sos, x)


def bandpass(x, lo, hi, order=2):
    sos = butter(order, [lo, min(hi, SR * 0.45)], btype="band", fs=SR, output="sos")
    return sosfilt(sos, x)


def saw(freq, n, phase=0.0, harmonics=None):
    """Band-limited sawtooth via additive synthesis."""
    t = np.arange(n) / SR
    h_max = harmonics or max(1, int((SR * 0.45) // freq))
    h_max = min(h_max, 40)
    out = np.zeros(n)
    for k in range(1, h_max + 1):
        out += np.sin(2 * np.pi * freq * k * t + phase * k) / k
    return out * 0.6


# ---------------------------------------------------------------- instruments
def strings_note(m, dur, vel=1.0, attack=0.25, release=0.6, bright=2400):
    e = env_adsr(int(dur * SR), attack, 0.2, 0.85, release)
    n = len(e)
    f = midi_hz(m)
    t = np.arange(n) / SR
    vib = 1.0 + 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t / 0.4, 0, 1)
    sig = np.zeros(n)
    for det in (-0.08, 0.0, 0.07):
        fr = f * 2 ** (det / 12)
        ph = 2 * np.pi * np.cumsum(fr * vib) / SR
        hs = min(30, int((SR * 0.45) // fr))
        for k in range(1, hs + 1):
            sig += np.sin(ph * k + rng.uniform(0, 6.28)) / k
    sig = lowpass(sig / 3.0, bright)
    return sig * e * vel * 0.18


def spiccato_note(m, dur, vel=1.0):
    e = env_adsr(int(dur * SR), 0.008, 0.09, 0.25, 0.08)
    n = len(e)
    f = midi_hz(m)
    sig = saw(f, n, harmonics=18) + 0.6 * saw(f * 1.003, n, harmonics=18)
    sig = lowpass(sig, 1800)
    return sig * e * vel * 0.22


def brass_note(m, dur, vel=1.0):
    e = env_adsr(int(dur * SR), 0.05, 0.15, 0.8, 0.25)
    n = len(e)
    f = midi_hz(m)
    t = np.arange(n) / SR
    vib = 1.0 + 0.005 * np.sin(2 * np.pi * 5.5 * t) * np.clip((t - 0.25) / 0.4, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    sig = np.zeros(n)
    for k in range(1, 22):
        sig += np.sin(ph * k) / (k ** 0.9)
    # filter "blat": brightness opens with the attack
    bright_env = 600 + 2600 * np.clip(t / 0.12, 0, 1) * np.exp(-t * 0.6)
    lo = lowpass(sig, 900)
    hi = lowpass(sig, 3200)
    mix = np.clip((bright_env - 600) / 2600, 0, 1)
    sig = lo * (1 - mix) + hi * mix
    return sig * e * vel * 0.09


def choir_note(m, dur, vel=1.0, vowel="a"):
    e = env_adsr(int(dur * SR), 0.45, 0.3, 0.9, 0.9)
    n = len(e)
    f = midi_hz(m)
    t = np.arange(n) / SR
    formants = {"a": [(730, 90, 1.0), (1090, 110, 0.5), (2440, 160, 0.25)],
                "o": [(570, 80, 1.0), (840, 100, 0.45), (2410, 160, 0.15)]}[vowel]
    sig = np.zeros(n)
    for det in (-0.1, 0.0, 0.09, 0.15):
        fr = f * 2 ** (det / 12)
        vib = 1.0 + 0.006 * np.sin(2 * np.pi * (4.6 + det) * t + rng.uniform(0, 6))
        ph = 2 * np.pi * np.cumsum(fr * vib) / SR
        hs = min(40, int((SR * 0.45) // fr))
        for k in range(1, hs + 1):
            hk = fr * k
            amp = sum(a * np.exp(-((hk - fc) / bw) ** 2 * 0.5) for fc, bw, a in formants) + 0.02
            sig += np.sin(ph * k) * amp / np.sqrt(k)
    sig /= 4
    return sig * e * vel * 0.10


def harp_note(m, vel=1.0):
    f = midi_hz(m)
    n = int(1.8 * SR)
    t = np.arange(n) / SR
    sig = sum(np.sin(2 * np.pi * f * k * t) * np.exp(-t * (2.2 + k * 1.3)) / k for k in range(1, 7))
    sig *= np.clip(t / 0.003, 0, 1)
    return sig * vel * 0.16


def bell_note(m, vel=1.0):
    f = midi_hz(m)
    n = int(3.0 * SR)
    t = np.arange(n) / SR
    ratios = [(1.0, 1.0, 1.1), (2.0, 0.5, 1.6), (2.76, 0.35, 2.2), (5.4, 0.2, 3.5), (8.93, 0.1, 5.0)]
    sig = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * d) for r, a, d in ratios)
    return sig * np.clip(t / 0.002, 0, 1) * vel * 0.07


def taiko(vel=1.0, pitch=55.0):
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    f = pitch * (1 + 1.4 * np.exp(-t * 28))
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 7)
    skin = lowpass(rng.standard_normal(n), 900) * np.exp(-t * 35) * 0.5
    return (body + skin) * vel * 0.55


def timpani(m, vel=1.0):
    n = int(1.6 * SR)
    t = np.arange(n) / SR
    f = midi_hz(m)
    sig = (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 1.5 * t) * np.exp(-t * 4)
           + 0.3 * np.sin(2 * np.pi * f * 1.98 * t) * np.exp(-t * 5))
    sig *= np.exp(-t * 2.6)
    sig += lowpass(rng.standard_normal(n), 400) * np.exp(-t * 30) * 0.4
    return sig * vel * 0.35


def cymbal_swell(dur, vel=1.0):
    n = int(dur * SR)
    noise = highpass(rng.standard_normal(n), 5000)
    e = np.linspace(0, 1, n) ** 3
    return noise * e * vel * 0.06


def cymbal_crash(vel=1.0):
    n = int(2.5 * SR)
    t = np.arange(n) / SR
    return highpass(rng.standard_normal(n), 3500) * np.exp(-t * 1.8) * vel * 0.09


# ---------------------------------------------------------------- mixer
class Track:
    def __init__(self, seconds):
        self.n = int(seconds * SR)
        self.buses = {}

    def add(self, bus, sig, at, pan=0.0):
        L = self.buses.setdefault(bus, np.zeros((2, self.n + SR * 6)))
        i = int(at * SR)
        j = min(i + len(sig), L.shape[1])
        if i >= L.shape[1]:
            return
        gl = np.cos((pan + 1) * np.pi / 4)
        gr = np.sin((pan + 1) * np.pi / 4)
        L[0, i:j] += sig[: j - i] * gl * 1.414
        L[1, i:j] += sig[: j - i] * gr * 1.414


def make_ir(seconds=2.6, decay=2.2):
    n = int(seconds * SR)
    t = np.arange(n) / SR
    ir = np.zeros((2, n))
    for c in range(2):
        noise = rng.standard_normal(n) * np.exp(-t * decay)
        noise = lowpass(noise, 5200)
        noise[: int(0.012 * SR)] *= np.linspace(0, 1, int(0.012 * SR))
        ir[c] = noise / np.sqrt(np.sum(noise ** 2))
    return ir


def mixdown(track, sends, ir, master_gain=1.0):
    total = None
    for bus, (gain, wet) in sends.items():
        if bus not in track.buses:
            continue
        x = track.buses[bus] * gain
        if total is None:
            total = np.zeros_like(x)
        total += x
        if wet > 0:
            for c in range(2):
                total[c] += fftconvolve(x[c], ir[c])[: x.shape[1]] * wet
    return total * master_gain


def finalize(stereo, loop_seconds, path):
    """Wrap the overflow past the loop length onto the start and write a 16-bit WAV."""
    L = int(loop_seconds * SR)
    # Single pass: whatever rings past the loop end (releases, reverb) is wrapped
    # onto the start, so the last sample flows exactly into the first one.
    out = stereo[:, :L].copy()
    tail = stereo[:, L:]
    k = min(tail.shape[1], L)
    out[:, :k] += tail[:, :k]
    peak = np.max(np.abs(out))
    out = np.tanh(out / peak * 1.25) / np.tanh(1.25) * 0.89
    pcm = (out.T * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print("wrote", path, round(loop_seconds, 2), "s")


# ---------------------------------------------------------------- music data
# D minor. Chords as MIDI root + quality.
D, E, F, G, A, Bb, C = 62, 64, 65, 67, 69, 70, 72
CHORDS = {
    "Dm": [50, 57, 62, 65], "Bb": [46, 53, 58, 62], "F": [41, 53, 57, 60], "C": [48, 55, 60, 64],
    "Gm": [43, 55, 58, 62], "A": [45, 57, 61, 64], "D": [50, 57, 62, 66], "Am": [45, 57, 60, 64],
    "Eb": [51, 58, 63, 67],
}


def render_battle(out_dir):
    bpm = 112.0
    beat = 60.0 / bpm
    bar = beat * 4
    prog = (["Dm", "Bb", "F", "C", "Dm", "Bb", "Gm", "A"]          # A: build
            + ["Dm", "Bb", "F", "C", "Gm", "Bb", "A", "A"]         # B: brass theme
            + ["Bb", "C", "Dm", "F", "Bb", "C", "D", "A"])         # C: heroic climax
    bars = len(prog)
    loop = bars * bar
    tr = Track(loop * 2)

    # Brass melody (section B and C), list per bar of (beat_offset, midi, beats)
    mel_B = [
        [(0, 74, 1.5), (1.5, 72, 0.5), (2, 69, 2)],
        [(0, 70, 1), (1, 72, 1), (2, 74, 2)],
        [(0, 72, 1.5), (1.5, 70, 0.5), (2, 69, 1), (3, 65, 1)],
        [(0, 67, 3), (3, 69, 1)],
        [(0, 70, 1.5), (1.5, 69, 0.5), (2, 67, 1), (3, 70, 1)],
        [(0, 74, 2), (2, 77, 2)],
        [(0, 76, 3), (3, 73, 1)],
        [(0, 76, 4)],
    ]
    mel_C = [
        [(0, 77, 1.5), (1.5, 74, 0.5), (2, 70, 2)],
        [(0, 79, 1.5), (1.5, 76, 0.5), (2, 72, 2)],
        [(0, 81, 2), (2, 77, 1), (3, 74, 1)],
        [(0, 77, 1), (1, 79, 1), (2, 81, 2)],
        [(0, 82, 1.5), (1.5, 81, 0.5), (2, 79, 1), (3, 77, 1)],
        [(0, 79, 1.5), (1.5, 77, 0.5), (2, 76, 2)],
        [(0, 78, 3), (3, 81, 1)],
        [(0, 76, 2), (2, 73, 2)],
    ]

    for pass_i in range(1):
        base = pass_i * loop
        for b, ch in enumerate(prog):
            t0 = base + b * bar
            notes = CHORDS[ch]
            sec = b // 8
            # string pad (sustained chord), louder each section
            for k, m in enumerate(notes[1:]):
                tr.add("strings", strings_note(m, bar, vel=0.55 + 0.2 * sec, attack=0.3), t0, pan=-0.35 + k * 0.35)
            tr.add("strings", strings_note(notes[0] - 12, bar, vel=0.6 + 0.15 * sec, attack=0.15, bright=900), t0, pan=0.0)
            # low string ostinato: 8ths root-root-fifth pattern
            root = notes[0] - 12
            patt = [0, 0, 12, 0, 0, 12, 7, 12]
            for i, iv in enumerate(patt):
                acc = 1.0 if i % 2 == 0 else 0.7
                tr.add("ost", spiccato_note(root + iv, beat * 0.5, vel=acc * (0.7 + 0.15 * sec)), t0 + i * beat * 0.5, pan=0.25)
            # high string ostinato in section B/C (16ths on chord tones)
            if sec >= 1:
                tones = [notes[1] + 12, notes[2] + 12, notes[3] + 12, notes[2] + 12]
                for i in range(16):
                    tr.add("ost", spiccato_note(tones[i % 4], beat * 0.25, vel=0.38 + 0.1 * (i % 4 == 0)), t0 + i * beat * 0.25, pan=-0.4)
            # percussion
            if sec == 0:
                for hit_b, v in [(0, 1.0), (2.5, 0.6), (3, 0.8)]:
                    tr.add("perc", taiko(v * 0.8), t0 + hit_b * beat, pan=0.1)
            else:
                for hit_b, v in [(0, 1.0), (1, 0.55), (1.5, 0.5), (2, 0.9), (3, 0.6), (3.5, 0.75)]:
                    tr.add("perc", taiko(v), t0 + hit_b * beat, pan=rng.uniform(-0.2, 0.2))
                tr.add("perc", timpani(notes[0] - 24 + (12 if notes[0] < 45 else 0), 0.7), t0, pan=0.0)
            if b % 8 == 7:
                tr.add("fx", cymbal_swell(bar), t0, pan=0.0)
                for i in range(4):  # timpani roll into next section
                    tr.add("perc", timpani(notes[0] - 24 + 12, 0.35 + i * 0.12), t0 + (2 + i * 0.5) * beat)
            if b % 8 == 0:
                tr.add("fx", cymbal_crash(0.9 if sec else 0.6), t0, pan=0.2)
            # choir: section A soft "o", section C full "a"
            if sec == 0 and b % 2 == 0:
                tr.add("choir", choir_note(notes[2], bar * 2, vel=0.5, vowel="o"), t0, pan=-0.2)
            if sec == 2:
                for k, m in enumerate(notes[1:]):
                    tr.add("choir", choir_note(m, bar, vel=0.75, vowel="a"), t0, pan=-0.3 + 0.3 * k)
            # brass melody
            mel = mel_B if sec == 1 else (mel_C if sec == 2 else None)
            if mel:
                for off, m, ln in mel[b % 8]:
                    v = 0.85 if sec == 1 else 1.0
                    tr.add("brass", brass_note(m - 12, ln * beat, vel=v), t0 + off * beat, pan=0.15)
                    if sec == 2:  # horns double an octave lower, trumpets on top
                        tr.add("brass", brass_note(m - 24, ln * beat, vel=0.7), t0 + off * beat, pan=-0.2)
            # section A: bell motif foreshadowing the theme
            if sec == 0 and b in (2, 3, 6, 7):
                for off, m, ln in mel_B[b % 8][:2]:
                    tr.add("bells", bell_note(m + 12, 0.55), t0 + off * beat, pan=0.4)

    ir = make_ir(2.8, 2.0)
    sends = {"strings": (1.0, 0.55), "ost": (0.9, 0.25), "perc": (1.1, 0.3), "fx": (0.6, 0.5),
             "choir": (1.0, 0.7), "brass": (1.1, 0.4), "bells": (1.0, 0.6)}
    mix = mixdown(tr, sends, ir)
    finalize(mix, loop, f"{out_dir}/ost_battle.wav")


def render_menu(out_dir):
    bpm = 76.0
    beat = 60.0 / bpm
    bar = beat * 4
    prog = ["Dm", "Bb", "F", "C", "Gm", "Bb", "Eb", "A",
            "Dm", "Bb", "F", "C", "Gm", "C", "D", "A"]
    loop = len(prog) * bar
    tr = Track(loop * 2)
    melody = [  # (beat, midi, beats) solo strings/flute-like
        [(0, 74, 3), (3, 72, 1)], [(0, 74, 2), (2, 77, 2)], [(0, 76, 3), (3, 72, 1)], [(0, 72, 4)],
        [(0, 70, 2), (2, 72, 2)], [(0, 74, 3), (3, 70, 1)], [(0, 70, 2), (2, 67, 2)], [(0, 69, 4)],
        [(0, 74, 3), (3, 76, 1)], [(0, 77, 2), (2, 74, 2)], [(0, 81, 3), (3, 79, 1)], [(0, 76, 4)],
        [(0, 74, 2), (2, 79, 2)], [(0, 76, 3), (3, 72, 1)], [(0, 78, 3), (3, 76, 1)], [(0, 73, 4)],
    ]
    for pass_i in range(1):
        base = pass_i * loop
        for b, ch in enumerate(prog):
            t0 = base + b * bar
            notes = CHORDS[ch]
            for k, m in enumerate(notes):
                tr.add("strings", strings_note(m - (12 if k == 0 else 0), bar, vel=0.5, attack=0.8, release=1.2, bright=1600),
                       t0, pan=-0.4 + k * 0.27)
            # harp arpeggio, up and down
            arp = [notes[0], notes[1], notes[2], notes[3], notes[2] + 12, notes[3] + 12, notes[2] + 12, notes[1] + 12]
            for i, m in enumerate(arp):
                tr.add("harp", harp_note(m, 0.75 if i else 0.95), t0 + i * beat * 0.5, pan=0.35)
            if b >= 8:
                tr.add("choir", choir_note(notes[2], bar, vel=0.45, vowel="o"), t0, pan=-0.2)
            for off, m, ln in melody[b]:
                tr.add("lead", strings_note(m, ln * beat, vel=0.9, attack=0.18, release=0.5, bright=3000), t0 + off * beat, pan=0.1)
            if b % 4 == 0:
                tr.add("perc", timpani(notes[0] - 12 if notes[0] < 47 else notes[0] - 24, 0.4), t0)
                tr.add("bells", bell_note(notes[2] + 12, 0.45), t0, pan=-0.3)
            if b == 15:
                tr.add("fx", cymbal_swell(bar, 0.6), t0)
    ir = make_ir(3.4, 1.5)
    sends = {"strings": (1.0, 0.7), "harp": (1.0, 0.5), "choir": (1.0, 0.8), "lead": (1.0, 0.6),
             "perc": (1.0, 0.5), "bells": (1.0, 0.7), "fx": (1.0, 0.6)}
    mix = mixdown(tr, sends, ir)
    finalize(mix, loop, f"{out_dir}/ost_menu.wav")


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    which = sys.argv[2] if len(sys.argv) > 2 else "both"
    if which in ("both", "battle"):
        render_battle(out)
    if which in ("both", "menu"):
        render_menu(out)
