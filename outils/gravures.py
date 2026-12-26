"""Transforme les passes photographiées par tests/gravures.gd en gravures sur bois coloriées à la main.
Usage : python3 outils/gravures.py <dossier des passes> <dossier de sortie> [taille]
Pour chaque sujet : <nom>.png (encre et couleurs) et <nom>_encre.png (le trait seul, avant que l'enlumineur passe)."""
import sys, os, glob, numpy as np
from multiprocessing import Pool
from PIL import Image
N = 768; ENCRE = np.array([.13, .075, .04])
def lire(b, k): return np.frombuffer(open(f"{b}.p{k}", "rb").read(), np.float16).reshape(N, N, 4).astype(np.float32)
_f = np.fft.fftfreq(N)[:, None] ** 2 + np.fft.rfftfreq(N)[None, :] ** 2
def flou(a, r):
    if a.ndim == 3: return np.dstack([flou(a[..., i], r) for i in range(a.shape[2])])
    return np.fft.irfft2(np.fft.rfft2(a) * np.exp(-2 * np.pi ** 2 * r * r * _f), (N, N)).astype(np.float32)
def bruit(rng, ech, n=N):
    g = rng.random((max(2, int(n / ech)) + 1,) * 2).astype(np.float32); return np.asarray(Image.fromarray(g, "F").resize((n, n), Image.BICUBIC)) - .5
def palier(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def decale(a, dx, dy): return np.roll(np.roll(a, dy, 0), dx, 1)
def tordre(a, dx, dy):
    y, x = np.mgrid[0:N, 0:N]; return a[np.clip((y + dy).round().astype(int), 0, N - 1), np.clip((x + dx).round().astype(int), 0, N - 1)]
def graver(t):
    base, sortie, taille = t; nom = os.path.basename(base); rng = np.random.default_rng(sum(map(ord, nom)))
    p = [lire(base, k) for k in range(5)]; al = (p[0][..., 3] > .5).astype(np.float32); n = p[0][..., :3] * 2 - 1; prof = np.where(al > 0, p[1][..., 0], 200.); num = np.where(al > 0, p[1][..., 1], 0)
    tri, tri2, ao, lum = p[1][..., 2], p[3][..., 0], p[3][..., 1], p[3][..., 2]; teinte = p[2][..., :3]; lum_l = np.clip(p[4][..., :3].mean(2), 0, 1) ** .6
    prof_e = np.ptp(prof[al > 0]) if al.any() else 1.
    # contours : silhouette, ruptures de relief, arêtes, changements de matière
    sil = np.zeros((N, N), np.float32); ar = sil.copy(); ma = sil.copy()
    for dx, dy in ((1, 0), (0, 1), (1, 1), (1, -1)):
        A = decale(al, dx, dy); sil = np.maximum(sil, np.abs(A - al)); P = decale(prof, dx, dy); saut = np.abs(P - prof) / prof_e; sil = np.maximum(sil, palier(saut, .035, .07) * .8 * A * al)
        c = 1 - (decale(n, dx, dy) * n).sum(2); ar = np.maximum(ar, palier(c, .12, .5) * A * al); ma = np.maximum(ma, (np.abs(decale(num, dx, dy) - num) > .5) * A * al)
    trembl = (bruit(rng, 26) * 3.2, bruit(rng, 26) * 3.2); press = 1 + bruit(rng, 60) * .55
    sil, ar, ma = [tordre(x, *trembl) for x in (sil, ar, ma)]
    trait = lambda e, r, s: palier(flou(e, r), s * .75, s * 1.25)
    encre = np.maximum.reduce([trait(sil, 2.3, .15 / press.clip(.6, 1.5)), trait(np.maximum(ar * .85, ma), 1.35, .24 / press.clip(.6, 1.5))])
    # hachures : elles suivent les formes et s'épaississent dans l'ombre
    omb = np.clip(1 - lum_l * (.55 + .45 * np.clip(ao, 0, 1)) - .18 + (.5 - teinte.mean(2)) * .35, 0, 1); omb = flou(omb * al, 1.2); omb = omb * (1 + bruit(rng, 40) * .3)
    ep = np.clip((omb - .2) * 1.05, 0, .72); h1 = palier(ep - tri, -.09, .09) * (omb > .2); ep2 = np.clip((omb - .56) * 1.2, 0, .55); h2 = palier(ep2 - tri2, -.09, .09) * (omb > .56)
    noir = palier(omb, .9, .97)
    # détails : joints des pierres, veines du bois, mailles
    det = flou(lum, 5) - lum; et = max(.02, float(det[al > 0].std()) if al.any() else .02); d = palier(det / et, 1.15, 2.1) * .85
    corps = np.maximum.reduce([h1, h2, noir, tordre(d, *trembl)]) * al
    encre = np.maximum(encre, corps * .93); grain = bruit(rng, 1.6) + bruit(rng, 3.); encre = encre * (1 - palier(grain, .52, .85) * .55)
    # lavis : posé à la main, il déborde un peu, laisse du papier dans la lumière et fonce sur les bords
    c = np.where(al[..., None] > 0, teinte, 0); m = flou(al, 2.6); c = flou(c, 2.6) / np.maximum(m, .02)[..., None]; masque = palier(flou(tordre(al, *trembl), 2.), .4, .62)
    c, masque = [tordre(np.roll(np.roll(x, 2, 0), -3, 1), bruit(rng, 90) * 6, bruit(rng, 90) * 6) for x in (c, masque)]
    bord = np.clip(masque - flou(masque, 7), 0, 1) * 1.3; voile = bruit(rng, 120) * .32 + bruit(rng, 34) * .2 + bruit(rng, 5) * .07
    clair = palier(lum_l, .8, .99) * .42; dens = np.clip(.84 + voile + bord * .5 - clair, .25, .97) * masque
    c = np.clip(c * (1.03 - .16 * bord[..., None] - .2 * palier(omb, .3, .9)[..., None]), 0, 1); g = c.mean(2, keepdims=True); c = np.clip(g + (c - g) * 1.22, 0, 1)
    y, x = np.mgrid[0:N, 0:N]; pres = np.minimum.reduce([x, y, N - 1 - x, N - 1 - y]) + bruit(rng, 14) * 16; fondu = palier(pres, 3, 20)      # un sujet coupé par le cadre s'efface au lieu d'être tranché
    def sortir(rgb, a, f):
        a = a.clip(0, 1) * fondu; im = np.dstack([rgb * a[..., None], a]); k = N / taille
        r = np.dstack([np.asarray(Image.fromarray(im[..., i].astype(np.float32), "F").resize((taille, taille), Image.LANCZOS)) for i in range(4)]).clip(0, 1); r[..., :3] /= np.maximum(r[..., 3:], .004)
        Image.fromarray((r.clip(0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(os.path.join(sortie, f + ".png"), optimize=True)
    a = encre + dens * (1 - encre); rgb = (ENCRE * encre[..., None] + c * (dens * (1 - encre))[..., None]) / np.maximum(a, .004)[..., None]
    sortir(rgb, a, nom); sortir(np.broadcast_to(ENCRE, (N, N, 3)), encre, nom + "_encre"); return nom
if __name__ == "__main__":
    src, dst = sys.argv[1:3]; t = int(sys.argv[3]) if len(sys.argv) > 3 else 384; os.makedirs(dst, exist_ok=True); l = sorted({f[:-3] for f in glob.glob(src + "/*.p0")})
    with Pool(8) as p: r = p.map(graver, [(b, dst, t) for b in l], 1)
    print(len(r), "gravures")
