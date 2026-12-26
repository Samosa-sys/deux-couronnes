"""Transforme les cases photographiées par tests/planches.gd en gravures coloriées, plan par plan, pour la bande dessinée animée.
Usage : python3 outils/planches.py <dossier des cases> <dossier de sortie> [case1,case2]
Pour chaque plan et chaque image : <case>_<plan>_<n>.png, où L = encre et A = découpe, et <case>_<plan>_<n>_c.jpg, les couleurs.
planches.json donne la place de chaque plan dans sa case. Les ciels sont dessinés ici."""
import sys, os, json, glob, numpy as np
from multiprocessing import Pool
from PIL import Image
W, H = 1600, 900
# ton : couleur générale ; ombre : couleur des ombres ; ciel : dessin du ciel ; clair : force de la lumière
TONS = {"vallee": ((.98, 1.0, .88), (.66, .62, .66), "aube"), "partage": ((1.03, 1.0, .9), (.62, .56, .5), "jour"), "serment": ((1.05, .98, .84), (.62, .52, .46), "gloire"),
        "veillee": ((.74, .78, .98), (.30, .32, .52), "nuit"), "vol": ((.58, .70, 1.0), (.26, .31, .54), "lune"), "accusation": ((1.0, .93, .84), (.52, .44, .44), "orage"),
        "brisee": ((1.0, .92, .82), (.50, .42, .42), "orage"), "enclume": ((.80, .68, .72), (.30, .26, .40), "nuit"), "rouge": ((1.05, .95, .84), (.60, .40, .34), "soir"),
        "bleu": ((.90, .97, 1.04), (.44, .48, .62), "aube"), "murs": ((1.02, .95, .82), (.56, .46, .42), "soir"), "voleur": ((.62, .72, 1.0), (.27, .31, .54), "lune")}
NUIT = {"veillee": .45, "vol": .62, "enclume": .35, "voleur": .55}      # part des couleurs que la nuit efface
_f = {}
def flou(a, r):
    if a.ndim == 3: return np.dstack([flou(a[..., i], r) for i in range(a.shape[2])])
    h, w = a.shape; p = int(r * 3) + 2; b = np.pad(a, p, mode="edge"); hh, ww = b.shape; k = (hh, ww)
    if k not in _f: _f[k] = np.fft.fftfreq(hh)[:, None] ** 2 + np.fft.rfftfreq(ww)[None, :] ** 2
    return np.fft.irfft2(np.fft.rfft2(b) * np.exp(-2 * np.pi ** 2 * r * r * _f[k]), k)[p:p + h, p:p + w].astype(np.float32)
def bruit(rng, ech, w=W, h=H): g = rng.random((max(2, int(h / ech)) + 2, max(2, int(w / ech)) + 2)).astype(np.float32); return np.asarray(Image.fromarray(g, "F").resize((w, h), Image.BICUBIC)) - .5
def fbm(rng, ech, n=4): return sum(bruit(rng, ech / 2 ** i) * .55 ** i for i in range(n))
def palier(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def decale(a, dx, dy): return np.roll(np.roll(a, dy, 0), dx, 1)
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
def tordre(a, dx, dy): return a[np.clip((Y + dy).round().astype(int), 0, H - 1), np.clip((X + dx).round().astype(int), 0, W - 1)]
def lire(b, k): return np.frombuffer(open(f"{b}.{k}", "rb").read(), np.float16).reshape(H, W, 4)[..., :3].astype(np.float32)
def srgb(x): x = np.clip(x, 0, 1); return np.where(x < .0031, x * 12.92, 1.055 * x ** (1 / 2.4) - .055)
def hachures(pos, prof, ppm, sens, ep, pas):
    """Traits parallèles accrochés au relief : leur écart à l'écran reste constant, quelle que soit la distance."""
    p = pas * prof / ppm; oct_ = np.log2(np.maximum(p, 1e-4)); o = np.floor(oct_); fr = oct_ - o; u = (pos @ (np.array(sens) / np.linalg.norm(sens))) / 2 ** o
    d1 = np.abs(u - np.round(u)) * 2; d2 = 1 - d1; f = 1. / (1 + fr); e1 = ep / (1 + fr * .0); a = palier(e1 * (1 - .5 * fr) - d1, -.13, .13); b = palier(ep * (.5 - .5 * fr) * 2 * (1 - fr) - d2, -.13, .13); return np.maximum(a, b * (fr < .75))
def graver(t):
    src, dst, case, inf, l, i = t; base = f"{src}/{case}_{l['nom']}_{i}"; rng = np.random.default_rng(sum(map(ord, case + l["nom"]))); frem = np.random.default_rng(i + 5)
    ton, omb_c, _ = TONS[case]; alb, lum, nor, dep = lire(base, "c"), lire(base, "l"), lire(base, "n"), lire(base, "d"); prof = dep[..., 0] + dep[..., 1]; al = (prof < 1500).astype(np.float32); prof = np.where(al > 0, prof, 2000.)
    ppm = H / (2 * np.tan(np.radians(inf["fov"]) / 2)); x, y, z, o = (np.array(inf[k], np.float32) for k in "x y z pos".split())
    ray = x * ((X - W / 2) / ppm)[..., None] - y * ((Y - H / 2) / ppm)[..., None] - z; pos = o + ray * np.minimum(prof, 400)[..., None]
    n = nor * 2 - 1; n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-3)
    # contours : silhouettes, ruptures de distance, arêtes, changements de couleur
    sil = np.zeros((H, W), np.float32); ar = sil.copy(); co = sil.copy(); c0 = srgb(alb); c1 = flou(c0, 1.2)
    for dx, dy in ((1, 0), (0, 1), (1, 1), (1, -1)):
        A = decale(al, dx, dy); P = decale(prof, dx, dy); m = np.minimum(P, prof); pente = np.abs(P - prof) / m; P2 = decale(prof, -dx, -dy); courb = np.abs(P + P2 - 2 * prof) / m
        sil = np.maximum(sil, np.maximum(np.abs(A - al), palier(courb, .02, .06) * A * al)); ar = np.maximum(ar, palier(1 - (decale(n, dx, dy) * n).sum(2), .16, .55) * A * al * (pente < .05)); co = np.maximum(co, palier(np.abs(decale(c1, dx, dy) - c1).sum(2), .07, .2) * A * al)
    for a in (sil, ar, co): a[:2] = a[-2:] = 0; a[:, :2] = a[:, -2:] = 0
    if l["loin"]: q = 1 - palier(prof, l["loin"] * .86, l["loin"] * .95); al_ = q * al; sil *= q; ar *= q; co *= q
    else: al_ = al
    if l["pres"]: q = palier(prof, l["pres"] * 1.04, l["pres"] * 1.14); sil *= q
    fouillis = flou(np.maximum(ar, sil), 9); garde = 1 - palier(fouillis, .13, .32) * .8; ar *= garde; co *= garde; sil = sil * (1 - palier(fouillis, .16, .4) * .55)
    loin = np.clip(prof / 60., 0, 1) * al; tr = (bruit(rng, 30) * 3.4 + bruit(frem, 40) * 1.6, bruit(rng, 30) * 3.4 + bruit(frem, 40) * 1.6); press = (1 + bruit(rng, 70) * .6).clip(.6, 1.5); sil, ar, co = [tordre(a, *tr) for a in (sil, ar, co)]
    trait = lambda e, r, s: palier(flou(e, r), s * .72, s * 1.28)
    encre = np.maximum.reduce([trait(sil, 1.9, .17 / press) * (1 - loin * .35), trait(sil, 1.1, .25 / press), trait(np.maximum(ar * .9, co * .75), 1.1, .27 / press) * (1 - loin * .5)])
    # lumière et ombre : elles décident des hachures
    lu = lum @ np.array([.3, .55, .15], np.float32); lu = np.where(al > 0, lu, 0); v = lu[al > 0]; hi = np.percentile(v, 93) if v.size else 1.; lo = np.percentile(v, 5) if v.size else 0.; lu = np.clip((lu - lo * .7) / max(1e-3, hi - lo * .7), 0, 1) ** .62
    fonce = 1 - srgb(alb) @ np.array([.3, .55, .15], np.float32); o_ = np.clip(1 - lu + (fonce - .62) * .5, 0, 1); fo = palier(fouillis, .12, .34); o_ = o_ * (1 - fo * .42); o_ = flou(o_ * al, 1.3) * (1 + bruit(rng, 50) * .3) * (1 - loin * .55)
    h1 = hachures(pos, prof, ppm, (.42, .86, .3), np.clip((o_ - .24) * .95, 0, .7), 9.5) * (o_ > .24); h2 = hachures(pos, prof, ppm, (-.7, .5, .5), np.clip((o_ - .60) * 1.2, 0, .55), 9.5) * (o_ > .6); noir = palier(o_, .95, 1.03) * .85 * (1 - fo)
    lc = c0 @ np.array([.3, .55, .15], np.float32); det = flou(lc, 5) - lc; s = max(.025, float(det[al > 0].std())) if al.any() else .03; de = palier(tordre(det, *tr) / s, 1.7, 2.8) * .5 * garde * (1 - palier(flou((det / s > 1.5).astype(np.float32), 8), .05, .13) * .85) * (1 - loin)
    encre = np.maximum(encre, np.maximum.reduce([h1 * .92, h2 * .9, noir, de]) * al); grain = bruit(rng, 1.7) + bruit(rng, 3.2); encre *= 1 - palier(grain, .5, .85) * .5; encre = np.clip(encre, 0, 1)
    # couleurs : lavis posé à la main, plus clair dans la lumière, foncé et froid dans l'ombre
    m = flou(al, 3.); c = flou(c0 * al[..., None], 3.) / np.maximum(m, .02)[..., None]; g = c.mean(2, keepdims=True); c = g + (c - g) * 1.12; c = np.clip(c, 0, 1); L = c.max(2, keepdims=True); c = g + (c - g) * (.35 + .65 * palier(L, .12, .4)); c = c / np.maximum(c.max(2, keepdims=True), .03) * (.24 + .76 * L ** .62); g = c @ np.array([.3, .55, .15], np.float32); c = c * .86 + g[..., None] * np.array([.99, .95, .84], np.float32) * .14
    chaud = lum / np.maximum(lum.max(2, keepdims=True), 1e-3); chaud = flou(np.where(al[..., None] > 0, chaud, 1), 8.); f = flou(o_, 5.)[..., None]; ti = palier(chaud[..., :1] - chaud[..., 2:], .1, .5); eff = NUIT.get(case, 0.) * (1 - ti * .8) * (.45 if l["nom"] not in ("fond",) else 1.); c = c * (1 - eff) + (c @ np.array([.3, .55, .15], np.float32))[..., None] * eff; ti = palier(chaud[..., :1] - chaud[..., 2:], .1, .5); c = c * (1 - .55 * ti + .55 * ti * chaud / np.maximum(chaud.mean(2, keepdims=True), .1)); c = c * (np.array(ton, np.float32) * (1 - palier(f, .25, .95)) + np.array(omb_c, np.float32) * palier(f, .25, .95))
    d = palier(prof, 40, 260)[..., None] * .6; c = c * (1 - d) + np.array(ton, np.float32) * np.array([.80, .83, .84], np.float32) * d
    voile = 1 + (bruit(rng, 130) * .22 + bruit(rng, 36) * .14 + bruit(rng, 6) * .05); c = np.clip(tordre(c, bruit(rng, 90) * 7, bruit(rng, 90) * 7) * voile[..., None], 0, 1)
    dec = palier(flou(tordre(al_, *tr), 1.1), .35, .65); a = np.maximum(dec, encre * (flou(al, 2.) > .02))
    ys, xs = np.nonzero(a > .02)
    if not len(ys): return None
    if l["nom"] in ("fond", "loin", "pres", "banniere"): b = (0, 0, W, H)
    else: b = tuple(int(q) for q in (max(0, xs.min() - 3) & ~1, max(0, ys.min() - 3) & ~1, min(W, xs.max() + 4), min(H, ys.max() + 4)))
    C = lambda q: q[b[1]:b[3], b[0]:b[2]]; nom = f"{case}_{l['nom']}_{i}"
    Image.fromarray((np.dstack([C(encre), C(a)]) * 255 + .5).astype(np.uint8), "LA").save(f"{dst}/{nom}.png", optimize=True); im = Image.fromarray((C(c) * 255).astype(np.uint8)); im.resize((max(1, im.width // 2), max(1, im.height // 2)), Image.LANCZOS).save(f"{dst}/{nom}_c.jpg", quality=86); return nom, list(b)
def ciel(t):
    """Ciels gravés : lignes de burin qui s'épaississent dans l'ombre, nuages en volutes, soleil ou lune."""
    dst, genre = t; w, h = 1800, 900; rng = np.random.default_rng(sum(map(ord, genre))); y, x = np.mgrid[0:h, 0:w].astype(np.float32); B = lambda e: bruit(rng, e, w, h); nu = sum(B(q) * k for q, k in ((420, 1.), (190, .6), (80, .34), (34, .2), (15, .1))); nu = nu + (y / h - .45) * .35; r = lambda cx, cy: np.hypot(x - cx * w, (y - cy * h))
    P = {"aube": ((250, 214, 160), (168, 190, 200), .30), "jour": ((236, 226, 196), (142, 182, 200), .25), "gloire": ((252, 222, 150), (206, 176, 128), .2), "nuit": ((70, 82, 116), (32, 40, 72), .78), "lune": ((92, 106, 142), (34, 42, 78), .72), "orage": ((206, 186, 160), (120, 116, 124), .5), "soir": ((248, 176, 104), (176, 112, 104), .36)}[genre]
    v = (1 - y / h)[..., None]; c = (np.array(P[0]) * (1 - v) + np.array(P[1]) * v) / 255.; m = palier(nu, .06, .1); clair = 1.16 if genre not in ("nuit", "lune") else 1.35; c = c * (1 - m[..., None]) + np.clip(c * clair + (.10 if genre not in ("nuit", "lune") else .04), 0, 1) * m[..., None]
    fonce = np.full((h, w), P[2], np.float32) + (.5 - y / h) * .25; omb = palier(sum(np.roll(nu, d, 0) for d in (0, 12, 24)) / 3 - nu, .0, .05); fonce = np.where(m > .5, P[2] * .4 + omb * .42, fonce)
    cx, cy = {"lune": (.68, .3), "gloire": (.5, .62), "aube": (.72, .78), "soir": (.3, .74)}.get(genre, (.5, .2)); R = r(cx, cy); lisse = 0
    if genre in ("gloire", "aube", "soir"):
        an = np.arctan2(y - cy * h, x - cx * w); ray = palier(np.sin(an * 34 + 1.), -.2, .5); fonce = np.where(m < .5, fonce * .55 + ray * .28 * palier(R, 60, 240) * (1 - palier(R, 500, 1300)), fonce); c = np.clip(c + (np.array([.16, .10, .0]) * (1 - palier(R, 0, 620))[..., None]), 0, 1)
    u = (y + 9 * B(140) + 3 * B(40)) / 8.; tr = np.abs(u - np.round(u)) * 2; e = palier(np.clip(fonce, 0, .84) - tr, -.12, .12)
    bord = np.zeros((h, w), np.float32)
    for s in (.08, .2, .34): q = np.abs(nu - s); g = np.hypot(*np.gradient(nu)) + 1e-4; bord = np.maximum(bord, palier(1.7 - q / g, 0, 1) * (1 if s < .1 else .55))
    e = np.maximum(e, bord)
    if genre in ("lune", "nuit"):
        for _ in range(170): sx, sy = rng.integers(0, w), rng.integers(0, int(h * .72)); k = rng.uniform(1.2, 2.8); q = np.exp(-((x[max(0, sy - 9):sy + 9, max(0, sx - 9):sx + 9] - sx) ** 2 + (y[max(0, sy - 9):sy + 9, max(0, sx - 9):sx + 9] - sy) ** 2) / k ** 2); z = np.s_[max(0, sy - 9):sy + 9, max(0, sx - 9):sx + 9]; q = q * (m[z] < .5); e[z] *= 1 - q; c[z] = c[z] * (1 - q[..., None]) + np.array([.98, .94, .8]) * q[..., None]
    if genre == "lune":
        d = 1 - palier(R, 62, 65); c = c * (1 - d[..., None]) + np.array([.97, .93, .80]) * d[..., None]; e = e * (1 - palier(-R, -72, -68)); e = np.maximum(e, palier(2.2 - np.abs(R - 64), 0, 1.4)); e = np.maximum(e, palier(.5 - np.abs((y + 8 * np.sin(x / 40)) / 7 % 1 - .5) * 2 - .1, 0, .2) * palier(np.hypot(x - cx * w + 26, y - cy * h + 14), 58, 66) * d)
        for q in (110, 160, 215): e *= 1 - .7 * palier(6 - np.abs(R - q), 0, 5) * (m < .5)
    e *= 1 - palier(B(1.7) + B(3.2), .5, .85) * .5
    Image.fromarray((np.dstack([np.clip(e, 0, 1), np.ones((h, w))]) * 255).astype(np.uint8), "LA").save(f"{dst}/ciel_{genre}.png", optimize=True); Image.fromarray((np.clip(flou(c.astype(np.float32), 3) * (1 + B(120) * .16 + B(30) * .1)[..., None], 0, 1) * 255).astype(np.uint8)).resize((w // 2, h // 2), Image.LANCZOS).save(f"{dst}/ciel_{genre}_c.jpg", quality=88); return genre
if __name__ == "__main__":
    src, dst = sys.argv[1:3]; veut = sys.argv[3].split(",") if len(sys.argv) > 3 else None; os.makedirs(dst, exist_ok=True); J = f"{dst}/planches.json"; R = json.load(open(J)) if os.path.exists(J) else {}; T = []
    for f in sorted(glob.glob(src + "/*.json")):
        case = os.path.basename(f)[:-5]; inf = json.load(open(f))
        if veut and case not in veut: continue
        R[case] = {"ciel": TONS[case][2], "plans": {l["nom"]: [] for l in inf["couches"]}}; T += [(src, dst, case, inf, l, i) for l in inf["couches"] for i in range(int(l["images"]))]
    with Pool(int(os.environ.get("N", 6))) as p:
        for t, r in zip(T, p.map(graver, T, 1)):
            if r: R[t[2]]["plans"][t[4]["nom"]].append(r[1])
        p.map(ciel, [(dst, g) for g in ("aube", "jour", "gloire", "nuit", "lune", "orage", "soir") if not os.path.exists(f"{dst}/ciel_{g}.png")], 1)
    json.dump(R, open(J, "w")); print(len(T), "images")
