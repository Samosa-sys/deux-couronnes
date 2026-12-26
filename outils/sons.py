"""Synthétise tous les sons et la musique du jeu (aucun enregistrement externe)."""
import numpy as np, subprocess, os, wave
S = 44100; D = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "jeu/assets"); R = np.random.RandomState(7)
t = lambda d: np.arange(int(d * S)) / S
bruit = lambda d: R.uniform(-1, 1, int(d * S))
def filtre(x, bas=20, haut=20000):
    F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / S); return np.fft.irfft(F / np.sqrt(1 + (f / haut) ** 6) * (f ** 2 / (f ** 2 + bas ** 2)), len(x))
dec = lambda d, k: np.exp(-t(d) * k)
def pose(L, *P):
    o = np.zeros(int(L * S))
    for x, a in P: i = int(a * S); n = min(len(x), len(o) - i); o[i:i + n] += x[:n]
    return o
def ecrire(n, x, dossier="sons", gain=.85, ogg=False, stereo=None):
    x = x / (np.abs(x).max() + 1e-9) * gain; y = x if stereo is None else np.stack([x, stereo / (np.abs(stereo).max() + 1e-9) * gain], 1); f = f"{D}/{dossier}/{n}.wav"
    if not ogg: k = min(300, len(x) // 4); y = y.copy(); y[-k:] = (y[-k:].T * np.linspace(1, 0, k)).T
    w = wave.open(f, "wb"); w.setnchannels(1 if stereo is None else 2); w.setsampwidth(2); w.setframerate(S); w.writeframes((y * 32767).astype("<i2").tobytes()); w.close()
    if ogg: subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f, "-c:a", "libvorbis", "-q:a", "4", f[:-3] + "ogg"], check=True); os.remove(f)
def metal(d, f0, k, n=9): return sum(np.sin(2 * np.pi * f0 * r * t(d) + R.rand() * 6) * dec(d, k * (1 + .5 * i)) / (1 + i * .35) for i, r in enumerate((1, 1.51, 2.27, 2.94, 3.76, 4.61, 5.3, 6.8, 8.1)[:n]))
def souffle(d, f0, f1, k=2.2):
    x = bruit(d); T = t(d) / d; o = np.zeros_like(x); y = z = 0.; e = np.sin(np.pi * T ** .7) ** k; F = f0 + (f1 - f0) * np.sin(np.pi * T) 
    g = 2 * np.sin(np.pi * F / S)
    for i in range(len(x)): y += g[i] * z; h = x[i] - y - .35 * z; z += g[i] * h; o[i] = z
    return o * e
for i, (a, b) in enumerate(((500, 2300), (600, 2700), (350, 1700))): ecrire(f"epee_{i+1}", souffle(.28 + .08 * (i == 2), a, b), gain=.6)
for i in range(3): ecrire(f"choc_metal_{i+1}", pose(.6, (metal(.6, 820 + 170 * i, 11) * .5, 0), (filtre(bruit(.05), 800) * dec(.05, 70), 0)))
for i in range(3): ecrire(f"choc_chair_{i+1}", pose(.3, (np.sin(2 * np.pi * (110 - 10 * i) * t(.25) * np.exp(-t(.25) * 5)) * dec(.25, 19), 0), (filtre(bruit(.12), 200, 1900) * dec(.12, 34) * .7, 0)))
ecrire("parade", pose(.9, (metal(.9, 1180, 6.5), 0), (np.sin(2 * np.pi * 140 * t(.2)) * dec(.2, 22) * 1.4, 0), (filtre(bruit(.04), 1500) * dec(.04, 90) * 2, 0)))
for i in range(3): ecrire(f"pioche_{i+1}", pose(.45, (metal(.4, 1900 + 230 * i, 24, 5) * .5, 0), (filtre(bruit(.14), 300, 3800) * dec(.14, 32), 0), (filtre(bruit(.25), 500, 5000) * dec(.25, 16) * .22, .07)))
for i in range(3): ecrire(f"hache_{i+1}", pose(.4, (np.sin(2 * np.pi * (190 + 22 * i) * t(.2)) * dec(.2, 26), 0), (filtre(bruit(.1), 250, 2600) * dec(.1, 42), 0), (filtre(bruit(.2), 900, 4200) * dec(.2, 24) * .25, .05)))
for i in range(4): ecrire(f"pas_{i+1}", pose(.22, (filtre(bruit(.09), 90, 700 + 90 * i) * dec(.09, 38), 0), (filtre(bruit(.12), 1500, 6000) * dec(.12, 34) * .16, .02)), gain=.5)
ecrire("piece", pose(.5, *[(metal(.3, 2600 + 420 * i, 17, 4) * .6, .055 * i) for i in range(4)]), gain=.55)
ecrire("construire", pose(.9, *[(filtre(bruit(.12), 180, 2200) * dec(.12, 34) + np.sin(2 * np.pi * (170 + 20 * i) * t(.12)) * dec(.12, 28), .19 * i) for i in range(4)]))
def cor(notes, d):
    L = sum(n[1] for n in notes) + .6; o = []; a = 0
    for f, l in notes: T = t(l + .4); e = np.clip(T / .09, 0, 1) * np.clip((l + .4 - T) / .4, 0, 1); v = 1 + .004 * np.sin(2 * np.pi * 5 * T); o.append((sum(np.sin(2 * np.pi * f * k * T * v) / k ** 1.25 * np.clip(T * 9 / k, 0, 1) for k in range(1, 9)) * e, a)); a += l
    return pose(L, *o)
ecrire("alerte", cor([(196, .28), (196, .16), (293.7, .8)], 1), gain=.7); ecrire("cor_nuit", cor([(147, .7), (110, 1.4)], 1), gain=.7); ecrire("cor_jour", cor([(147, .35), (196, .35), (220, .35), (293.7, 1.1)], 1), gain=.65)
ecrire("victoire", cor([(196, .22), (196, .22), (196, .22), (261.6, .7), (220, .25), (261.6, .25), (329.6, .5), (392, 1.6)], 1)); ecrire("defaite", cor([(220, .6), (207.6, .6), (196, .6), (146.8, 1.9)], 1))
ecrire("arc", pose(.35, (np.sin(2 * np.pi * 180 * t(.18) * (1 - t(.18))) * dec(.18, 24), 0), (souffle(.24, 900, 3200) * .8, .02)), gain=.6); ecrire("fleche", pose(.25, (np.sin(2 * np.pi * 240 * t(.12)) * dec(.12, 36), 0), (filtre(bruit(.05), 700, 5000) * dec(.05, 70), 0)), gain=.7)
ecrire("piege", pose(.6, (metal(.5, 640, 12), 0), (filtre(bruit(.1), 300, 3000) * dec(.1, 38) * 2, .02), (np.sin(2 * np.pi * 80 * t(.2)) * dec(.2, 18) * 1.4, .02)))
ecrire("ecroulement", pose(2.2, *[(filtre(bruit(.5), 50, 500 + R.rand() * 1400) * dec(.5, 8 + R.rand() * 8) * R.uniform(.4, 1), R.rand() ** 1.6 * 1.5) for _ in range(26)], (np.sin(2 * np.pi * 46 * t(1.2)) * dec(1.2, 3) * .8, 0)))
ecrire("clic", pose(.09, (np.sin(2 * np.pi * 820 * t(.05)) * dec(.05, 90), 0)), gain=.35); ecrire("refus", pose(.3, (np.sin(2 * np.pi * 150 * t(.1)) * dec(.1, 22), 0), (np.sin(2 * np.pi * 120 * t(.14)) * dec(.14, 20), .11)), gain=.5)
def corde(f, d, k=.996, br=.5):
    n = int(S / f); b = filtre(R.uniform(-1, 1, n), 60, 5200) if n > 40 else R.uniform(-1, 1, n); m = int(d * S); o = np.empty(m + n); o[:n] = b
    for i in range(n, m + n, n - 1): j = min(n - 1, m + n - i); seg = o[i - n:i - n + j + 1]; seg = np.append(seg, 0) if len(seg) < j + 1 else seg; o[i:i + j] = k * (br * seg[:j] + (1 - br) * seg[1:j + 1])
    return o[:m] * np.clip((d - t(d)) / .08, 0, 1)
ecrire("savoir", pose(2.4, *[(corde(f, 1.9), .11 * i) for i, f in enumerate((293.7, 370, 440, 587.3, 740))]), gain=.7); ecrire("panneau", pose(.5, (corde(220, .4), 0), (corde(330, .4), .05)), gain=.4); ecrire("roulade", filtre(bruit(.38), 150, 1500) * np.sin(np.pi * t(.38) / .38) ** 2, gain=.5)
ecrire("coeur", pose(1., (np.sin(2 * np.pi * 52 * t(.2)) * dec(.2, 16), 0), (np.sin(2 * np.pi * 48 * t(.2)) * dec(.2, 16) * .7, .24)), gain=.8)
def boucle(x, f=1.): n = int(f * S); r = np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = y[:n] * r + x[-n:] * (1 - r); return y
v = filtre(bruit(13), 60, 420); T = t(13); ecrire("vent", boucle(v * (.6 + .4 * np.sin(T * .9) * np.sin(T * .37 + 1)) + filtre(bruit(13), 1500, 5000) * .02), gain=.45, ogg=True)
f = filtre(bruit(9), 80, 600) * .25; 
for _ in range(110): i = int(R.rand() * 8.5 * S); c = filtre(bruit(.03), 900, 6000) * dec(.03, 150) * R.uniform(.2, 1); f[i:i + len(c)] += c
ecrire("feu", boucle(f), gain=.5, ogg=True)
T = t(11); g = np.zeros_like(T)
for k in range(5): p = R.uniform(.8, 1.5); g += np.sin(2 * np.pi * (3900 + 260 * k) * T) * (np.sin(2 * np.pi * (17 + k) * T) > 0) * (((T + k * .37) % p) < .28) * R.uniform(.2, .6)
ecrire("grillons", boucle(filtre(g, 2000, 6500)), gain=.22, ogg=True)
# Musique : luth, bourdon et tambour, en ré dorien
N = dict(D2=73.4, A2=110, C3=130.8, D3=146.8, E3=164.8, F3=174.6, G3=196, A3=220, B3=246.9, C4=261.6, D4=293.7, E4=329.6, F4=349.2, G4=392, A4=440, B4=493.9, C5=523.3, D5=587.3, r=0)
def echo(x, d, g): y = x.copy(); n = int(d * S); [y.__setitem__(slice(n * k, None), y[n * k:] + x[:-n * k] * g ** k) for k in (1, 2, 3)]; return y
def nappe(fs, d): T = t(d); return sum(np.sin(2 * np.pi * f * T * (1 + e) + k) * .5 / k for f in fs for k in (1, 2, 3) for e in (-.0012, .0014)) * np.clip(T / 1.2, 0, 1) * np.clip((d - T) / 1.2, 0, 1)
def morceau(nom, bpm, mel, accords, perc, vol):
    q = 60 / bpm; L = sum(m[1] for m in mel) * q; P = []; a = 0
    for n, l in mel:
        if n != "r": P.append((corde(N[n], min(2.6, l * q + 1.1)) * R.uniform(.7, 1), a))
        a += l * q
    B = []; a = 0; W = []
    for ac, l in accords:
        B.append((nappe([N[ac[0]], N[ac[1]]], l * q + 1.) * .16 * vol, a)); s = 0
        while s < l - .1: k = int(s * 2); W.append((corde(N[ac[k % len(ac)]], 1.6) * .42 * R.uniform(.7, 1), a + s * q)); s += .5
        a += l * q
    G = []; b = 0
    while b < a / q - .01:
        for u, g, fr in perc: G.append(((np.sin(2 * np.pi * fr * t(.34) * np.exp(-t(.34) * 2.4)) * dec(.34, 11) + filtre(bruit(.34), 100, 900) * dec(.34, 26) * .4) * g, (b + u) * q))
        b += 4
    m = echo(pose(L + 3, *P), .31, .3); w = echo(pose(L + 3, *W), .23, .25); o = pose(L + 3, *B) + pose(L + 3, *G); n = int(L * S); rep = lambda x: x[:n] + np.pad(x[n:], (0, n - len(x[n:]))); g, d = m * .62 + w * .85 + o, m * .85 + w * .55 + o; ecrire(nom, rep(g), "musique", .8, True, rep(d))
A1 = [("D4", 1.5), ("E4", .5), ("F4", 1), ("A4", 1), ("G4", 1.5), ("F4", .5), ("E4", 2), ("C4", 1.5), ("D4", .5), ("E4", 1), ("G4", 1), ("F4", 1), ("E4", 1), ("D4", 2)]; B1 = [("A4", 1.5), ("B4", .5), ("C5", 1), ("A4", 1), ("G4", 1), ("E4", 1), ("A4", 2), ("F4", 1), ("G4", 1), ("A4", 1), ("F4", 1), ("E4", 1.5), ("C4", .5), ("D4", 2)]
K1 = [(("D3", "A3", "D4", "F4"), 4), (("C3", "G3", "C4", "E4"), 4), (("C3", "G3", "E4", "G3"), 4), (("D3", "A3", "D4", "A3"), 4)]; K2 = [(("F3", "A3", "C4", "F4"), 4), (("C3", "G3", "E4", "C4"), 4), (("D3", "A3", "F4", "D4"), 4), (("A2", "E3", "A3", "D4"), 4)]
morceau("calme", 76, A1 + B1 + A1 + [("r", 8), ("r", 8)], K1 + K2 + K1 + K1, [(0, .35, 62)], 1.)
C1 = [("D4", .5), ("D4", .5), ("F4", .5), ("G4", .5), ("A4", 1), ("G4", .5), ("F4", .5), ("G4", .5), ("G4", .5), ("A4", .5), ("C5", .5), ("A4", 2), ("C5", .5), ("A4", .5), ("G4", .5), ("F4", .5), ("E4", 1), ("C4", 1), ("D4", .5), ("E4", .5), ("F4", .5), ("E4", .5), ("D4", 2)]
morceau("combat", 126, C1 + C1 + [(n, l) for n, l in B1] + C1, K1 * 2 + K2 + K1, [(0, 1, 58), (1, .5, 90), (1.5, .6, 78), (2, .9, 58), (3, .6, 90), (3.5, .7, 70)], 1.3)
print(sorted(os.listdir(D + "/sons")), os.listdir(D + "/musique"))
