"""Compose les deux musiques de la cinématique, calées à la seconde sur les images, et le crissement de la plume.
chronique.ogg suit scripts/cine/bd.gd ; prelude.ogg suit scripts/cine/film.gd. Tout est synthétisé, aucun enregistrement."""
import numpy as np, subprocess, os, wave
from multiprocessing import Pool
S = 44100; D = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "jeu/assets"); R = np.random.RandomState(11)
NOMS = {n: i for i, n in enumerate(["C", "C#", "D", "Eb", "E", "F", "F#", "G", "G#", "A", "Bb", "B"])}
def hz(n): return 440. * 2 ** ((NOMS[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12)
t = lambda d: np.arange(int(d * S)) / S
def filtre(x, bas=20, haut=20000): F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / S); return np.fft.irfft(F / np.sqrt(1 + (f / haut) ** 6) * (f ** 2 / (f ** 2 + bas ** 2)), len(x))
def env(T, d, a, r): return np.clip(T / a, 0, 1) * np.clip((d - T) / r, 0, 1)
def corde(f, d, k=.9965):      # luth
    n = int(S / f); b = filtre(R.uniform(-1, 1, max(n, 64)), 60, 4600)[:n]; m = int(d * S); o = np.empty(m + n); o[:n] = b
    for i in range(n, m + n, n - 1): j = min(n - 1, m + n - i); g = o[i - n:i - n + j + 1]; g = np.append(g, 0) if len(g) < j + 1 else g; o[i:i + j] = k * (.5 * g[:j] + .5 * g[1:j + 1])
    return o[:m] * np.clip((d - t(d)) / .1, 0, 1)
def archet(f, d, a=.25, r=.5, vib=.004, br=9): T = t(d); p = 2 * np.pi * f * np.cumsum(1 + vib * np.sin(2 * np.pi * 5.1 * T) * np.clip(T / .7 - .3, 0, 1)) / S; return (sum(np.sin(p * k + k) / k ** 1.15 * np.exp(-k / br) for k in range(1, 14)) + filtre(R.uniform(-1, 1, len(T)), 900, 3600) * .035) * env(T, d, a, r) * .5
def flute(f, d, a=.07): T = t(d); p = 2 * np.pi * f * np.cumsum(1 + .0045 * np.sin(2 * np.pi * 4.8 * T) * np.clip(T / .5 - .3, 0, 1)) / S; return (np.sin(p) + .22 * np.sin(2 * p) + .07 * np.sin(3 * p) + filtre(R.uniform(-1, 1, len(T)), f * .9, f * 2.2) * .10) * env(T, d, a, .18) * .5
def cor(f, d, a=.12): T = t(d); b = np.clip(T / .3, 0, 1) * .5 + .5; return sum(np.sin(2 * np.pi * f * k * T + k * .4) / k ** (1.9 - .7 * b) for k in range(1, 10)) * env(T, d, a, .45) * .42
def nappe(fs, d, a=1.4, r=1.6): T = t(d); return sum(np.sin(2 * np.pi * f * T * (1 + e) + k * 1.7) * .5 / k ** 1.2 for f in fs for k in (1, 2, 3) for e in (-.0013, .0015)) * env(T, d, a, r) / len(fs)
def choeur(fs, d, a=.9, r=1.2):
    T = t(d); o = np.zeros(len(T))
    for f in fs:
        for v in range(3): o += (((f * (1 + (v - 1) * .0045) * np.cumsum(1 + .005 * np.sin(2 * np.pi * (4.6 + v * .5) * T + v)) / S) % 1) * 2 - 1)
    F = np.fft.rfft(o); q = np.fft.rfftfreq(len(o), 1 / S); return np.fft.irfft(F * (np.exp(-((q - 640) / 170) ** 2) + .55 * np.exp(-((q - 1080) / 190) ** 2) + .16 * np.exp(-((q - 2500) / 420) ** 2) + .32 * np.exp(-(q / 330) ** 2)), len(o)) * env(T, d, a, r) * .5 / len(fs)
def tambour(f=58, d=.7, c=.4): T = t(d); return np.sin(2 * np.pi * f * (T + .035 * (1 - np.exp(-T * 26)))) * np.exp(-T * 6.5) + filtre(R.uniform(-1, 1, len(T)), 90, 1100) * np.exp(-T * 30) * c
def cloche(f, d=6.): T = t(d); return sum(np.sin(2 * np.pi * f * r * T + i) * np.exp(-T * (.55 + .5 * i)) / (1 + .45 * i) for i, r in enumerate((.5, 1, 1.19, 1.5, 2, 2.74, 3.76, 5.1))) * .4 * np.clip(T / .004, 0, 1)
def tremolo(f, d, monte=True): T = t(d); return archet(f, d, .05, .12, 0, 12) * (.55 + .45 * np.sin(2 * np.pi * 11 * T)) * ((T / d) ** 1.7 if monte else np.ones(len(T)))
class Bande:
    def __init__(s, L): s.g = np.zeros(int(L * S)); s.d = s.g.copy(); s.L = L
    def __call__(s, a, x, v=1., pan=0.):
        i = int(a * S); n = min(len(x), len(s.g) - i)
        if n > 0: s.g[i:i + n] += x[:n] * v * min(1, 1 - pan); s.d[i:i + n] += x[:n] * v * min(1, 1 + pan)
    def suite(s, ici, q, notes, f, v=1., pan=0., lie=1.15, **k):
        for n, l in notes:
            if n != "r": s(ici, f(hz(n), l * q * lie, **k), v, pan)
            ici += l * q
        return ici
    def arpege(s, a, fin, pas, notes, v=.4, d=1.6, pan=.0):
        i = 0
        while a < fin - .02: s(a, corde(hz(notes[i % len(notes)]), d), v * R.uniform(.75, 1), pan + .25 * np.sin(i * 1.9)); a += pas; i += 1
    def ecrire(s, nom, gain=.86):
        n = int(2.6 * S); T = np.arange(n) / S; o = []
        for i, x in enumerate((s.g, s.d)): x = x - .55 * filtre(x, 20, 135); h = np.random.RandomState(5 + i).normal(0, 1, n) * np.exp(-T * 2.9); h = filtre(h, 160, 3800); h /= np.sqrt((h ** 2).sum()); m = len(x) + n; w = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m)[:len(x)]; o.append(x + w * .30)
        y = np.stack(o, 1); y = np.tanh(y / np.percentile(np.abs(y), 99.7) * .8); y = y / np.abs(y).max() * gain; f = f"{D}/musique/{nom}.wav"
        with wave.open(f, "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(S); w.writeframes((y * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f, "-c:a", "libvorbis", "-q:a", "5", f[:-3] + "ogg"], check=True); os.remove(f); print(nom, round(len(y) / S, 1), "s")
def acc(s): return [hz(n) for n in s.split()]
def chronique():
    b = Bande(94); q = .8325
    # planche I : la vallée en paix, luth et flûte
    for i, (ac, ba) in enumerate([("F3 C4 F4 A4", "F2"), ("C3 G3 C4 E4", "C3"), ("D3 A3 D4 F4", "D2"), ("C3 G3 E4 C4", "C3"), ("F3 C4 A4 F4", "F2"), ("Bb2 F3 D4 Bb3", "Bb2"), ("C3 G3 C4 G4", "C3"), ("D3 A3 D4 F4", "D2")]):
        a = 1.4 + i * 4 * q; b.arpege(a, a + 4 * q, q / 2, ac.split(), .42, 1.7, -.15); b(a, nappe([hz(ba), hz(ba) * 1.5], 4 * q + 1.2, .6, 1.2), .30)
        if i > 1: b(a, tambour(66, .6, .2), .20)
    b.suite(1.4 + 2 * q, q, [("A4", 1.5), ("C5", .5), ("D5", 1), ("C5", 1), ("G4", 2), ("A4", .5), ("G4", .5), ("F4", 1.5), ("G4", .5), ("A4", 1), ("D4", 1), ("E4", 2), ("r", 1), ("C5", 1.5), ("D5", .5), ("F5", 1), ("E5", 1), ("D5", 2), ("C5", 1), ("A4", 1), ("G4", 3)], flute, .34, .2, 1.05)
    b(16.2, choeur(acc("F3 C4 A4"), 5.6, 1.4, 1.4), .34); b(20.4, choeur(acc("C3 G3 C4 E4"), 4.2, .8, 1.6), .42); b(20.6, cloche(hz("C5"), 4.), .16)
    # planche II : le glas, la fuite, la dispute, la couronne
    for a in (28.4, 31.0, 33.6): b(a, cloche(hz("D3"), 6.5), .55); b(a, tambour(46, 1., .1), .4)
    b(28.2, nappe(acc("D2 A2"), 8.4), .5); b.suite(28.9, 1., [("D4", 1.7), ("C4", .8), ("A3", 1.7), ("Bb3", .8), ("A3", 1.9)], archet, .34, -.1, 1.1, a=.35, r=.5)
    b.arpege(35.4, 41.5, 1 / 6, "D3 A3 D4 A3 F4 A3 D3 G3 D4 G3 Eb4 G3".split(), .40, .6, .1); b(35.4, nappe(acc("D2 F2"), 6.4, .3, .8), .45)
    for i in range(18): b(35.4 + i / 3, tambour(62 if i % 2 else 50, .4, .3), .30)
    b(41.6, nappe(acc("D2 G#2"), 7.6, .5, 1.4), .55)
    for a, n in ((43., "D2 A2 Eb3"), (45.1, "D2 G#2 D3 Eb3")): b(a, tambour(44, 1.2, .8), 1.); [b(a, cor(hz(x), 1.5, .03), .3) for x in n.split()]
    b(46.9, archet(hz("G#3"), 2.4, .5, 1.), .22); b(49.2, tremolo(hz("D3"), 3.2), .5, -.3); b(49.2, tremolo(hz("A3"), 3.2), .42, .3); b(49.9, tremolo(hz("Eb4"), 2.5), .34)
    b(52.6, tambour(38, 2.2, 1.), 1.5); b(52.6, cloche(hz("D2"), 6.), .8); b(53.0, nappe(acc("D2 D3"), 6.6, .8, 2.4), .34)
    b.suite(53.9, .95, [("D4", 1), ("F4", 1), ("A4", 1.4), ("G4", 1.6)], flute, .26, .1, 1.05)
    # planche III : les forges, la marche
    a = 60.22
    for i in range(38): b(a + i * .5, tambour(50 if i % 2 == 0 else 72, .6, .35), (.30 + .018 * i) * (1. if i % 2 == 0 else .55)); b(a + i * .5, corde(hz("D2" if i % 4 < 3 else "C3"), .9), .62)
    b(59.8, nappe(acc("D2 A2"), 13.4, 1.2, 1.), .4)
    for a, x in ((65.4, [("D3", .5), ("F3", .5), ("A3", 1), ("G3", 1.4)]), (67.4, [("D4", .5), ("F4", .5), ("A4", 1), ("G4", 1.2)]), (69.8, [("Eb4", .6), ("D4", 1.6)])): b.suite(a, .5 if a < 69 else 1., x, cor, .44, -.4 if a < 67 else .4, 1.1)
    b(72.8, choeur(acc("D3 A3 D4 F4"), 3.5, .4, .5), .75); b(76.2, choeur(acc("Bb2 F3 D4 G4"), 3.2, .2, .25), .85); b.suite(72.8, .5, [("D4", 1.5), ("F4", .5), ("A4", 2), ("G4", 1), ("F4", 1), ("D4", 1.5), ("F4", .5), ("Bb4", 2), ("A4", 2.6)], archet, .42, 0., 1.05, a=.06, r=.12); b(77.6, tremolo(hz("D4"), 1.75), .5)
    b(79.45, tambour(40, 2., .9), 1.1); b(79.6, nappe(acc("D2 A2"), 11.4, 1., 3.5), .42); b.suite(81.4, 1.05, [("D4", 1), ("F4", 1), ("A4", 1.2), ("G4", 2.0)], corde, .55, 0., 2.2); b(86.2, archet(hz("Eb3"), 4.8, 1.8, 2.2), .22); b(86.4, nappe(acc("D2 Eb2"), 5., 2., 2.), .4); b.ecrire("chronique")
def prelude():
    b = Bande(98.5)
    b(.4, nappe(acc("D2 A2 D3"), 9.6, 2., 2.), .5); b.suite(1.6, 1., [("D3", .7), ("A3", 2.4)], cor, .30, -.3, 1.05); b.suite(5.2, 1., [("D3", .4), ("A3", .4), ("D4", 2.2)], cor, .26, .3, 1.05); b(1.2, choeur(acc("D3 A3 F4"), 7.4, 2.2, 2.4), .34)
    b(8.8, nappe(acc("D2 A2"), 21.5, 2., 1.5), .32)
    for a, n in ((10.2, "D3"), (12.8, "F3"), (15.4, "A2"), (18., "Bb2"), (20.6, "D3"), (23.2, "G2"), (25.6, "A2")): b(a, corde(hz(n), 3.), .5); b(a + .4, corde(hz(n) * 2, 2.6), .28, .2); b(a + .8, corde(hz(n) * 3, 2.4), .2, -.2)
    b.suite(16., 1., [("A4", 1.3), ("G4", .7), ("F4", 1.1), ("D4", 1.7)], archet, .26, .1, 1.1, a=.4, r=.6)
    for i in range(9): b(26.4 + i * .5, tambour(48, .7, .3), .16 + .055 * i)
    b.suite(28.2, .5, [("D3", 1), ("F3", 1), ("A3", 2.6)], cor, .42, 0., 1.05); b(27.8, tremolo(hz("D3"), 2.8), .34)
    b(31., nappe(acc("D2 Eb3"), 9., 1.5, 2.), .34); b(39., nappe(acc("D2 A2 C3"), 8.4, 1.5, .8), .36); b(31.2, archet(hz("A4"), 7.4, 2.5, 2.5, .003, 4), .10); b(38.4, archet(hz("G#4"), 6., 2., 2., .003, 4), .09)
    for a in (31.4, 33.8, 36.2, 38.6, 41., 43.4): b(a, corde(hz("D2"), 2.4), .6); b(a + .3, corde(hz("Eb3"), 2.), .22, .3); b(a, tambour(42, .8, .1), .26); b(a + .32, tambour(40, .8, .1), .16)
    b(44.6, tremolo(hz("D3"), 2.95), .6, -.3); b(44.6, tremolo(hz("A3"), 2.95), .5, .3); b(45.4, tremolo(hz("D4"), 2.15), .5)
    # extraits : une mesure par plan
    m = 2.3; q = m / 4; o = 47.6; A = ["D3 A3 D4 F4", "D3 A3 D4 F4", "Bb2 F3 D4 F4", "C3 G3 E4 G4", "D3 A3 F4 A4", "Bb2 F3 D4 G4", "G2 D3 Bb3 D4", "A2 E3 A3 C#4"]
    for i, ac in enumerate(A):
        a = o + i * m; v = .8 + .05 * i; b(a, tambour(42, 1., .9), .95 * v)
        for u, f, g in ((1, 66, .45), (1.5, 72, .35), (2, 48, .8), (2.75, 72, .3), (3, 60, .55), (3.5, 74, .45)): b(a + u * q, tambour(f, .5, .5), g * v)
        n = ac.split(); b.arpege(a, a + m, q / 2, [n[0], n[1], n[2], n[1], n[3], n[1], n[2], n[1]], .5, .9, .1); b(a, choeur(acc(ac), m + .25, .12, .3), .55 * v); b(a, archet(hz(n[0]) / 2, m, .05, .15, 0, 12), .42)
    b.suite(o + m, q, [("D4", 1.5), ("F4", .5), ("A4", 2), ("Bb4", 1.5), ("A4", .5), ("F4", 2), ("G4", 1.5), ("E4", .5), ("C4", 2), ("D4", 1), ("F4", 1), ("A4", 2), ("D5", 1.5), ("C5", .5), ("Bb4", 2), ("Bb4", 1), ("A4", 1), ("G4", 2), ("A4", 2), ("C#5", 1.9)], cor, .48, 0., 1.02, a=.03)
    b(66., tambour(38, 2.4, 1.), 1.5); b(66., cloche(hz("D2"), 6.), .6); [b(66., cor(hz(n), 1.4, .02), .35) for n in ("D3", "A3", "D4")]
    # le vieux cercle : presque rien, un cœur qui bat
    b(66.8, nappe(acc("D2 A2"), 15.5, 2.5, 1.5), .30); b(69., archet(hz("D5"), 6., 2.4, 2.4, .003, 4), .08); b(75., archet(hz("Eb5"), 5.6, 2., 2., .003, 4), .085)
    for i in range(12): a = 68. + i * 1.2; b(a, tambour(40, .6, .06), .30 + .012 * i); b(a + .26, tambour(37, .6, .06), .18)
    b.suite(77.9, 1., [("D4", .8), ("F4", .8), ("A4", 1.2)], corde, .34, 0., 2.); b(80.5, tremolo(hz("A3"), 1.75), .55, -.3); b(80.5, tremolo(hz("Eb4"), 1.75), .5, .3)
    b(82.5, tambour(40, 1.6, 1.), 1.2); b(82.6, nappe(acc("D2 G#2"), 2.6, .1, .3), .5); b(83.4, tremolo(hz("D3"), 1.6), .6)
    for i in range(14): b(85. + i * .1437, tambour(46 if i % 4 == 0 else 68, .5, .6), .62 + (.35 if i % 4 == 0 else 0))
    b(85., choeur(acc("D3 A3 D4 F4"), 2.05, .06, .1), .95); b.suite(85., .5, [("D4", 1), ("F4", 1), ("A4", 2)], cor, .55, 0., 1., a=.02); b(85., archet(hz("D2"), 2., .03, .1, 0, 12), .6)
    b(87., nappe(acc("D2 Eb3"), 2., .2, .4), .42); b.suite(87.1, .42, [("D5", 1), ("F5", 1), ("A5", 1), ("G5", 1.1)], flute, .20, .2, 1.); b(88.6, tremolo(hz("D3"), 1.), .8); b(88.6, tremolo(hz("A3"), 1.), .7)
    b(89.62, tambour(36, 1.6, 1.), 1.1)
    b(90.9, choeur(acc("D3 A3 D4 A4"), 5.6, .25, 2.6), .7); b(90.9, tambour(38, 2., .7), .9); [b(90.9, cor(hz(n), 4.4, .08), .30) for n in ("D3", "A3", "D4")]; b(90.9, nappe(acc("D2 A2"), 6.4, .2, 3.), .5); b.suite(92.4, .62, [("D4", 1), ("F4", 1), ("A4", 1), ("G4", 1), ("D4", 2.6)], corde, .6, 0., 2.4); b.ecrire("prelude")
def plume():
    d = .85; T = t(d); x = filtre(R.uniform(-1, 1, len(T)), 1900, 7200); g = np.zeros(len(T))
    for a, l in ((0., .16), (.19, .09), (.31, .2), (.55, .08), (.66, .14)): u = np.clip((T - a) / l, 0, 1); g += np.sin(u * np.pi) ** .6 * R.uniform(.5, 1)
    x = x * g * (.7 + .3 * np.sin(2 * np.pi * 47 * T)); x = x / np.abs(x).max() * .5
    with wave.open(f"{D}/sons/plume.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(S); w.writeframes((x * 32767).astype("<i2").tobytes())
def _f(n): globals()[n]()
if __name__ == "__main__":
    with Pool(3) as p: p.map(_f, ["chronique", "prelude", "plume"], 1)
