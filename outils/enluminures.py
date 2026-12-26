"""Parchemin, encres, lettrines et rinceaux de l'interface, et mise au ton des pièces rendues par blender/scripts/interface.py.
Usage : python3 outils/enluminures.py <dossier des pièces> <dossier de sortie>
Tout est dessiné deux fois plus grand que dans le jeu, sauf la grande page."""
import sys, os, math, cairo, numpy as np
from PIL import Image, ImageFilter
PIECES, D = sys.argv[1:3]; os.makedirs(D, exist_ok=True); RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENCRE = (.15, .085, .045); VERMILLON = (.66, .16, .10); AZUR = (.15, .29, .50); SINOPLE = (.27, .40, .20); OR = (.80, .57, .19); PATE = (.965, .895, .72)
rng = np.random.default_rng(12)
def bruit(w, h, ex, ey=None, g=None):
    ey = ey or ex; a = (g or rng).random((max(2, int(h / ey) + 2), max(2, int(w / ex) + 2))).astype(np.float32); return np.asarray(Image.fromarray(a, "F").resize((w, h), Image.BICUBIC)) - .5
def fractal(w, h, e, n=4): return sum(bruit(w, h, e / 2 ** i) / 1.8 ** i for i in range(n))
def palier(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def flou(a, r):
    if a.ndim == 3: return np.dstack([flou(a[..., i], r) for i in range(a.shape[2])])
    h, w = a.shape; f = np.fft.fftfreq(h)[:, None] ** 2 + np.fft.rfftfreq(w)[None, :] ** 2; return np.fft.irfft2(np.fft.rfft2(a) * np.exp(-2 * np.pi ** 2 * r * r * f), (h, w))
def ecrire(rgb, a, nom, q=None):
    if a is None: Image.fromarray((np.clip(rgb, 0, 1) * 255 + .5).astype(np.uint8), "RGB").save(f"{D}/{nom}.jpg", quality=q or 92); return
    Image.fromarray((np.clip(np.dstack([rgb, a]), 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(f"{D}/{nom}.png", optimize=True)
# --- cairo -------------------------------------------------------------------
def toile(w, h, k=1.): s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h); c = cairo.Context(s); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND); c.scale(k, k); return s, c
def pixels(s):
    s.flush(); a = np.ndarray((s.get_height(), s.get_width(), 4), np.uint8, s.get_data(), strides=(s.get_height() and s.get_stride(), 4, 1)).astype(np.float32) / 255; al = a[..., 3]; return a[..., 2::-1] / np.maximum(al, .004)[..., None], al
def plume(rgb, al, force=1.6, graine=3):
    """Le tracé tremble et l'encre prend plus ou moins bien : dessiné à la main, pas à la règle."""
    h, w = al.shape; g = np.random.default_rng(graine); dx, dy = bruit(w, h, 22, g=g) * 2 * force, bruit(w, h, 22, g=g) * 2 * force; y, x = np.mgrid[0:h, 0:w]; yy, xx = np.clip((y + dy).round().astype(int), 0, h - 1), np.clip((x + dx).round().astype(int), 0, w - 1)
    return rgb[yy, xx], al[yy, xx] * (1 - palier(bruit(w, h, 2.2, g=g) + bruit(w, h, 5, g=g), .42, .8) * .5) * (.93 + bruit(w, h, 40, g=g) * .2).clip(0, 1)
def feuille_v(c, x, y, a, t, couleur, trait=1.):
    """Feuille de vigne à trois lobes, cernée d'encre."""
    c.save(); c.translate(x, y); c.rotate(a); c.scale(t, t); c.move_to(0, 0); c.curve_to(.1, -.55, .35, -.75, .42, -.5); c.curve_to(.62, -.72, .82, -.42, .7, -.24); c.curve_to(.95, -.22, 1.12, -.06, 1.22, 0); c.curve_to(1.12, .06, .95, .22, .7, .24); c.curve_to(.82, .42, .62, .72, .42, .5); c.curve_to(.35, .75, .1, .55, 0, 0); c.close_path()
    c.set_source_rgb(*couleur); c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(.09 * trait); c.stroke(); c.move_to(.05, 0); c.line_to(.95, 0); c.set_line_width(.05 * trait); c.stroke(); c.restore()
def fleur(c, x, y, t, couleur):
    for i in range(5): a = i * math.tau / 5 - math.pi / 2; c.arc(x + math.cos(a) * t * .55, y + math.sin(a) * t * .55, t * .42, 0, math.tau); c.set_source_rgb(*couleur); c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(t * .1); c.stroke()
    c.arc(x, y, t * .34, 0, math.tau); c.set_source_rgb(*OR); c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(t * .1); c.stroke()
def rinceau(c, x, y, a, l, courb, ep, g, coul, prof=0, taille=11., tige=ENCRE):
    """Une tige qui s'enroule, porte ses feuilles de part et d'autre et finit en fleur."""
    n = int(l / 3); cote = 1; pas = max(5, int(taille * 1.5 / 3)); c.set_source_rgb(*tige)
    for i in range(n):
        t = i / n; k = courb * (.35 + 2.3 * t * t); x2, y2 = x + math.cos(a) * 3, y + math.sin(a) * 3; c.set_source_rgb(*tige); c.set_line_width(ep * (1 - .6 * t)); c.move_to(x, y); c.line_to(x2, y2); c.stroke(); x, y = x2, y2; a += k * 3
        if i % pas == pas - 1 and i < n - 3:
            if prof > 0 and i % (pas * 3) == pas - 1: rinceau(c, x, y, a - np.sign(courb) * 1.0, l * .5, -courb * 1.9, ep * .8, g, coul, prof - 1, taille * .85, tige)
            else: feuille_v(c, x, y, a + cote * 1.0, taille * (1 - .35 * t), coul[int(g.integers(len(coul)))], 1.)
            cote = -cote
    fleur(c, x, y, taille * .62, coul[int(g.integers(len(coul)))])
# --- parchemin ---------------------------------------------------------------
grain_ = np.asarray(Image.open(RACINE + "/jeu/assets/textures/brown_leather/normale.jpg").convert("RGB")).astype(np.float32) / 255
def peau(w, h, k=1.):
    """Couleur d'une peau de parchemin : nuages, fibres, pores et taches."""
    b = np.array([.905, .822, .64]); n = fractal(w, h, 420 * k) * .10 + fractal(w, h, 90 * k, 3) * .045; fib = bruit(w, h, 60 * k, 2.2 * k) * .028 + bruit(w, h, 2.4 * k, 44 * k) * .02; t = np.tile(grain_[..., 0], (h // grain_.shape[0] + 1, w // grain_.shape[1] + 1))[:h, :w] - .5; pores = -palier(bruit(w, h, 3.2 * k) + bruit(w, h, 70 * k) * .5, .43, .62) * .055
    v = 1 + n + fib + t * .10 + pores; r = b * v[..., None]; tache = palier(fractal(w, h, 260 * k, 3), .2, .62)[..., None] * .24; return np.clip(r * (1 - tache * (1 - np.array([.90, .80, .64]))), 0, 1)
def bord(w, h, m, f, g=None): y, x = np.mgrid[0:h, 0:w]; return np.minimum.reduce([x - m, y - m, w - 1 - m - x, h - 1 - m - y]) + (bruit(w, h, 46, g=g) * 1.1 + bruit(w, h, 15, g=g) * .6 + bruit(w, h, 6, g=g) * .3) * f
def roussi(r, d, l, force=1.): k = np.exp(-np.clip(d, 0, None) / l)[..., None] * force; return r * (1 - k * (1 - np.array([.66, .46, .27])))
def ombre(al, dx, dy, r, f): m = 48; return np.clip(flou(np.roll(np.roll(np.pad(al, m), dy, 0), dx, 1), r) * f, 0, 1)[m:-m, m:-m]
def poser(rgb, al, om, coul=(.03, .02, .01)): a = al + om * (1 - al); return (rgb * al[..., None] + np.array(coul) * (om * (1 - al))[..., None]) / np.maximum(a, .004)[..., None], a
def page():
    w, h = 1920, 1094; r = peau(w, h, 1.2); y, x = np.mgrid[0:h, 0:w]; d = np.minimum.reduce([x, y, w - x, h - y]).astype(np.float32); r = roussi(r, d + bruit(w, h, 120) * 60, 95, .62)
    s, c = toile(w, h); k = w / 1478; g = np.random.default_rng(5); m = 46 * k + 9
    for o, e, col in ((0, 1.5, VERMILLON), (22, 1.1, ENCRE), (25.5, .8, ENCRE)): c.set_source_rgba(*col, .8); c.set_line_width(e); c.rectangle(m + o, m + o, w - 2 * (m + o), h - 2 * (m + o)); c.stroke()
    coul = [VERMILLON, AZUR, SINOPLE, OR, OR]
    # une frise de feuilles court entre les deux filets
    def frise(x0, y0, x1, y1):
        l = math.hypot(x1 - x0, y1 - y0); u = ((x1 - x0) / l, (y1 - y0) / l); q = (-u[1], u[0]); n = int(l / 4); an = math.atan2(u[1], u[0]); P = lambda i: (x0 + u[0] * i * 4 + q[0] * 4.2 * math.sin(i * .17), y0 + u[1] * i * 4 + q[1] * 4.2 * math.sin(i * .17))
        c.set_source_rgb(*SINOPLE); c.set_line_width(1.6); c.move_to(*P(0)); [c.line_to(*P(i)) for i in range(n)]; c.stroke()
        for i in range(4, n - 3, 9): sg = 1 if math.cos(i * .17) > 0 else -1; feuille_v(c, *P(i), an + sg * .95, 8.2, coul[int(g.integers(5))], 1.1)
    o = 11; frise(m + 30, m + o, w - m - 30, m + o); frise(m + 30, h - m - o, w - m - 30, h - m - o); frise(m + o, m + 30, m + o, h - m - 30); frise(w - m - o, m + 30, w - m - o, h - m - 30)
    for px in (m + o, w - m - o):
        for py in (m + o, h - m - o): fleur(c, px, py, 11, VERMILLON)
    p, a = plume(*pixels(s), 1.2); a = (a * .82)[..., None]; r = r * (1 - a) + (p * (.6 + .4 * r / .8)) * a; ecrire(r, None, "page", 91)
def feuille(nom, w, h, f=7, m=20, sombre=.75, vers=1): g = np.random.default_rng(vers); r = peau(w, h, 1.6); d = bord(w, h, m, f, g); al = palier(d, -.8, .9); r = roussi(r, d, 15, sombre); r = r * (1 + palier(2.6 - np.abs(d - 2.4), 0, 2)[..., None] * .10); om = ombre(al, 3, 7, 7, .62); ecrire(*poser(r, al, om), nom)
def carte(nom, fond, trait, voile, or_=False):
    w, h = 360, 220; s, c = toile(w, h); c.set_source_rgb(*trait)
    for o, e in ((9, 3.), (17, 1.3)): c.set_line_width(e); c.rectangle(o, o, w - 2 * o, h - 2 * o); c.stroke()
    for px in (13, w - 13):
        for py in (13, h - 13): c.save(); c.translate(px, py); c.rotate(math.pi / 4); c.rectangle(-9, -9, 18, 18); c.set_source_rgb(*(OR if or_ else fond)); c.fill_preserve(); c.set_source_rgb(*trait); c.set_line_width(2.4); c.stroke(); c.restore()
    p, a = plume(*pixels(s), 1.4, 7); y, x = np.mgrid[0:h, 0:w]; dd = np.minimum.reduce([x - 10, y - 10, w - 11 - x, h - 11 - y]); v = palier(dd, -1, 2) * voile * (1 + bruit(w, h, 50) * .35 + bruit(w, h, 12) * .12); aa = a + v * (1 - a); ecrire((p * a[..., None] + np.array(fond) * (v * (1 - a))[..., None]) / np.maximum(aa, .004)[..., None], aa, nom)
def touche():
    w = h = 72; y, x = np.mgrid[0:h, 0:w]; q = np.maximum(np.abs(x - 35.5), np.abs(y - 33.5)); coin = np.hypot(np.clip(np.abs(x - 35.5) - 20, 0, None), np.clip(np.abs(y - 33.5) - 20, 0, None)); d = 9 - coin; al = palier(d, -1, 1); r = peau(w, h, 1.4) * 1.06; r = r * np.where(((y > 53) & (d > 0))[..., None], .72, 1.); cer = palier(3.4 - np.abs(d - 1.6), 0, 1.6)[..., None]; r = r * (1 - cer) + np.array(ENCRE) * cer; ecrire(*poser(r, al, ombre(al, 1, 3, 3, .5)), "touche")
def banderole():
    w, h = 1000, 190; s, c = toile(w, h)
    def ruban(P): c.move_to(*P[0]); [c.line_to(*p) for p in P[1:]]; c.close_path()
    for sg in (0, 1):
        X = lambda v: v if not sg else w - v
        ruban([(X(26), 54), (X(170), 54), (X(170), 166), (X(26), 166), (X(66), 110)]); c.set_source_rgb(.80, .68, .47); c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(3); c.stroke(); ruban([(X(116), 146), (X(170), 166), (X(170), 146)]); c.set_source_rgb(.38, .25, .14); c.fill_preserve(); c.set_source_rgb(*ENCRE); c.stroke()
    ruban([(116, 26), (w - 116, 26), (w - 116, 146), (116, 146)]); c.set_source_rgb(.93, .85, .67); c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(3.2); c.stroke()
    c.set_line_width(1.6); c.set_source_rgb(*VERMILLON); [(c.move_to(128, y), c.line_to(w - 128, y), c.stroke()) for y in (36, 136)]; p, a = plume(*pixels(s), 1.6, 4); t = peau(w, h, 1.6) / np.array([.905, .822, .64]); ecrire(*poser(p * t, a.clip(0, 1) ** .5, ombre(a, 3, 8, 8, .6)), "banderole")
def emaux():
    for n, c in {"sang": (.62, .10, .07), "bronze": (.78, .54, .18), "azur": (.17, .35, .66), "sinople": (.33, .50, .20), "ivoire": (.88, .76, .56), "fond": (.085, .06, .045), "bois_clair": (.60, .40, .22)}.items():
        w, h = 256, 32; y = np.linspace(0, 1, h)[:, None]; v = .70 + .55 * np.exp(-((y - .30) / .16) ** 2) + .16 * np.exp(-((y - .92) / .12) ** 2) - .25 * palier(y, .5, .85) if n != "fond" else .7 + .5 * y; r = np.array(c) * (v * np.ones((1, w)) * (1 + bruit(w, h, 40, 14) * .22 + bruit(w, h, 6) * .12))[..., None]; ecrire(r, np.ones((h, w)), "email_" + n)
def medaillons():
    n = 264
    for nom, acq in (("rond_encre", 0), ("rond_or", 1)):
        s, c = toile(n, n); q = n / 2
        if acq:
            c.arc(q, q, 112, 0, math.tau); c.arc_negative(q, q, 91, math.tau, 0); c.set_source_rgb(*OR); c.fill()
            for i in range(20): a = i * math.tau / 20; c.arc(q + math.cos(a) * 101.5, q + math.sin(a) * 101.5, 5.6, 0, math.tau); c.set_source_rgb(*(VERMILLON if i % 2 else AZUR)); c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(1.6); c.stroke()
        c.set_source_rgb(*ENCRE)
        for r, e in ((112, 3.6), (91, 2.6)) if acq else ((108, 3.), (101, 1.3)): c.arc(q, q, r, 0, math.tau); c.set_line_width(e); c.stroke()
        for i in range(4 if acq else 0): a = i * math.pi / 2 + math.pi / 4; feuille_v(c, q + math.cos(a) * 112, q + math.sin(a) * 112, a, 17, OR, 1.)
        p, a = plume(*pixels(s), 1.5, 9); ecrire(p * (1 + (bruit(n, n, 7) * .3 + bruit(n, n, 30) * .3)[..., None] * (p[..., :1] > .6)), a, nom)
    y, x = np.mgrid[0:n, 0:n]; d = np.hypot(x - n / 2, y - n / 2)
    for nom, c in (("fond_or", (.86, .66, .27)), ("fond_clair", (.955, .885, .715)), ("fond_terne", (.80, .705, .53))):
        r = np.array(c) * (1 + bruit(n, n, 60) * .16 + bruit(n, n, 9) * .10)[..., None]
        if nom == "fond_or": lx = np.abs(((x + y) / 17.) % 1 - .5), np.abs(((x - y) / 17.) % 1 - .5); pt = np.hypot(((x + y) / 17.) % 1 - .5, ((x - y) / 17.) % 1 - .5); r = r * (1 - palier(.10 - np.minimum(*lx) * 0 - np.minimum(.5 - lx[0], .5 - lx[1]), 0, .06)[..., None] * .22) * (1 + palier(.2 - pt, 0, .1)[..., None] * .20)
        ecrire(r, palier(103 - d, 0, 2.), nom)
def lettrines():
    for i, L in enumerate("ABCDEFGHIJKLMNOPQRSTUVWXYZ"):
        n = 184; s, c = toile(n, n); g = np.random.default_rng(40 + i); f = AZUR if i % 2 else VERMILLON; c.rectangle(8, 8, n - 16, n - 16); c.set_source_rgb(*OR); c.fill(); c.rectangle(17, 17, n - 34, n - 34); c.set_source_rgb(*f); c.fill(); c.save(); c.rectangle(17, 17, n - 34, n - 34); c.clip(); cl = [(.93, .86, .70), (.86, .68, .34), VERMILLON if i % 2 else AZUR]
        for x, y, a, k in ((22, n - 22, -.9, .016), (n - 22, 22, 2.3, .016), (n - 24, n - 20, -2.3, -.019), (22, 22, .7, -.02)): rinceau(c, x, y, a, 130, k, 2.6, g, cl, 0, 13., (.93, .86, .70))
        c.restore(); c.set_source_rgb(*ENCRE)
        for o, e in ((8, 3.2), (17, 2.)): c.set_line_width(e); c.rectangle(o, o, n - 2 * o, n - 2 * o); c.stroke()
        c.select_font_face("C059", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD); c.set_font_size(140); e = c.text_extents(L); c.move_to(n / 2 - e.x_bearing - e.width / 2, n / 2 - e.y_bearing - e.height / 2); c.text_path(L); c.set_source_rgb(*ENCRE); c.set_line_width(9); c.stroke_preserve(); c.set_source_rgb(.90, .69, .29); c.fill()
        p, a = plume(*pixels(s), 1.3, i); ecrire(p * (1 + (bruit(n, n, 8) * .16 + bruit(n, n, 34) * .24)[..., None]), a, "lettrine_" + L)
def filets():
    w, h = 900, 56; s, c = toile(w, h); g = np.random.default_rng(2); q = h / 2
    for sg in (-1, 1): c.set_source_rgb(*ENCRE); c.move_to(w / 2 + sg * 40, q); c.curve_to(w / 2 + sg * 120, q - 16, w / 2 + sg * 190, q + 14, w / 2 + sg * 430, q); c.set_line_width(2.6); c.stroke(); [feuille_v(c, w / 2 + sg * x, q + (-6 if i % 2 else 4), (0 if sg > 0 else math.pi) + (.8 if i % 2 else -.8), 13 - i, (SINOPLE, VERMILLON, OR)[i % 3]) for i, x in enumerate((78, 118, 160, 204, 250))]
    c.save(); c.translate(w / 2, q); c.rotate(math.pi / 4); c.rectangle(-11, -11, 22, 22); c.set_source_rgb(*VERMILLON); c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(3); c.stroke(); c.restore(); [fleur(c, w / 2 + sg * 31, q, 8, AZUR) for sg in (-1, 1)]; ecrire(*plume(*pixels(s), 1.2), "filet")
def petits():
    def signe(nom, n, f, force=1.2, om=False): s, c = toile(n, n); f(c, n); p, a = plume(*pixels(s), force, 6); ecrire(*(poser(p, a, ombre(a, 1, 3, 3, .55)) if om else (p, a)), nom)
    def cocher(c, n): c.set_source_rgb(*VERMILLON); c.set_line_width(8); c.move_to(12, 36); c.curve_to(20, 38, 24, 46, 28, 54); c.curve_to(34, 34, 44, 18, 58, 8); c.stroke()
    def case_(c, n): c.set_source_rgb(*ENCRE); c.set_line_width(4); c.rectangle(12, 12, n - 24, n - 24); c.stroke()
    def cadenas(c, n): c.set_source_rgb(*ENCRE); c.arc(32, 26, 13, math.pi, 0); c.set_line_width(6); c.stroke(); c.rectangle(13, 26, 38, 28); c.set_source_rgb(.55, .50, .43); c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(4); c.stroke(); c.arc(32, 37, 4.5, 0, math.tau); c.fill(); c.move_to(32, 37); c.line_to(32, 47); c.set_line_width(4); c.stroke()
    def soleil(c, n):
        for i in range(16):
            a = i * math.tau / 16; b = .15; r = 46 if i % 2 == 0 else 38; c.move_to(48 + math.cos(a - b) * 22, 48 + math.sin(a - b) * 22)
            if i % 2: c.curve_to(48 + math.cos(a + .12) * 30, 48 + math.sin(a + .12) * 30, 48 + math.cos(a - .16) * 34, 48 + math.sin(a - .16) * 34, 48 + math.cos(a) * r, 48 + math.sin(a) * r)
            else: c.line_to(48 + math.cos(a) * r, 48 + math.sin(a) * r)
            c.line_to(48 + math.cos(a + b) * 22, 48 + math.sin(a + b) * 22); c.close_path(); c.set_source_rgb(.90, .62, .18); c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(2); c.stroke()
        c.arc(48, 48, 22, 0, math.tau); c.set_source_rgb(.95, .74, .30); c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(2.6); c.stroke(); [(c.arc(48 + x, 44, 2.4, 0, math.tau), c.fill()) for x in (-8, 8)]; c.arc(48, 50, 8, .5, math.pi - .5); c.set_line_width(2.4); c.stroke(); c.move_to(48, 44); c.line_to(46, 51); c.line_to(49, 51); c.set_line_width(1.8); c.stroke()
    def lune(c, n): c.arc(46, 48, 34, .75, math.tau - .75); c.curve_to(48, 34, 48, 62, 46 + 34 * math.cos(.75), 48 + 34 * math.sin(.75)); c.close_path(); c.set_source_rgb(.86, .87, .84); c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(3); c.stroke(); c.arc(32, 40, 2.6, 0, math.tau); c.fill(); c.arc(28, 54, 6, .1, 1.5); c.set_line_width(2.2); c.stroke(); [(c.move_to(x, y - t), c.line_to(x + t * .3, y - t * .3), c.line_to(x + t, y), c.line_to(x + t * .3, y + t * .3), c.line_to(x, y + t), c.line_to(x - t * .3, y + t * .3), c.line_to(x - t, y), c.line_to(x - t * .3, y - t * .3), c.close_path(), c.set_source_rgb(.95, .80, .42), c.fill_preserve(), c.set_source_rgb(*ENCRE), c.set_line_width(1.4), c.stroke()) for x, y, t in ((74, 26, 11), (82, 62, 8), (64, 48, 6))]
    def rose(c, n):
        q = n / 2
        for i in range(8):
            a = i * math.tau / 8 - math.pi / 2; r = 54 if i % 2 == 0 else 30
            for sg, col in ((-1, ENCRE), (1, PATE)): c.move_to(q, q); c.line_to(q + math.cos(a) * r, q + math.sin(a) * r); c.line_to(q + math.cos(a + sg * .4) * 13, q + math.sin(a + sg * .4) * 13); c.close_path(); c.set_source_rgb(*col); c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(1.6); c.stroke()
        c.arc(q, q, 38, 0, math.tau); c.set_line_width(1.5); c.stroke(); c.arc(q, q, 5, 0, math.tau); c.set_source_rgb(*VERMILLON); c.fill()
    def sapin(c, n):
        c.set_source_rgb(*ENCRE); c.move_to(16, 30); c.line_to(16, 25); c.set_line_width(3); c.stroke(); c.move_to(16, 2); c.line_to(25, 26); c.line_to(7, 26); c.close_path(); c.set_source_rgb(.45, .52, .30); c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(1.8); c.stroke(); [(c.move_to(17, y), c.line_to(17 + (y - 2) * .3, y + 2), c.set_line_width(1.6), c.stroke()) for y in (11, 16, 21)]
    def mont(c, n): c.move_to(3, 42); c.line_to(20, 12); c.line_to(27, 22); c.line_to(35, 9); c.line_to(52, 42); c.set_source_rgb(.78, .69, .52); c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(2.2); c.stroke(); [(c.move_to(a, b), c.line_to(a + d, b + 12), c.set_line_width(1.5), c.stroke()) for a, b, d in ((21, 16, 3), (24, 24, 3), (36, 13, 4), (39, 20, 4), (42, 27, 4))]
    def lierre(coul): return lambda c, n: feuille_v(c, 5, n / 2, 0, 40, coul, 1.2)
    def fl(coul): return lambda c, n: fleur(c, n / 2, n / 2, n * .42, coul)
    for a in (("coche", 64, cocher), ("case", 64, case_), ("cadenas", 64, cadenas), ("soleil", 96, soleil, 1.), ("lune", 96, lune, 1.), ("rose", 120, rose, .8), ("sapin", 32, sapin, .7), ("mont", 56, mont, .8), ("feuille_verte", 60, lierre(SINOPLE)), ("feuille_or", 60, lierre(OR)), ("feuille_terne", 60, lierre((.70, .60, .44))), ("fleur_rouge", 44, fl(VERMILLON)), ("fleur_bleue", 44, fl(AZUR))): signe(*a)
    def contrat(c, n, couleur=True):
        c.move_to(74, 70); c.curve_to(150, 52, 230, 86, 310, 66); c.line_to(316, 318); c.curve_to(240, 336, 150, 300, 70, 322); c.close_path(); c.set_source_rgb(.95, .88, .70)
        if couleur: c.fill_preserve()
        c.set_source_rgb(*ENCRE); c.set_line_width(6); c.stroke()
        for y in (66, 318): c.save(); c.translate(192, y + 2); c.rotate(-.02); c.rectangle(-146, -17, 292, 34); c.set_source_rgb(.86, .74, .50); couleur and c.fill_preserve(); c.set_source_rgb(*ENCRE); c.stroke(); [(c.arc(x, 0, 17, 0, math.tau), c.set_source_rgb(.72, .56, .34), couleur and c.fill_preserve(), c.set_source_rgb(*ENCRE), c.stroke(), c.arc(x, 0, 7, 0, math.tau), c.set_line_width(4), c.stroke(), c.set_line_width(6)) for x in (-146, 146)]; c.restore()
        g = np.random.default_rng(3); c.set_line_width(5)
        for i in range(6): y = 118 + i * 24; c.move_to(100 if i else 134, y); [c.line_to(x, y + (g.random() - .5) * 9) for x in range(108 if i else 140, 284 if i < 5 else 190, 8)]; c.stroke()
        c.rectangle(98, 100, 28, 28); c.set_source_rgb(*VERMILLON); couleur and c.fill_preserve(); c.set_line_width(3); c.set_source_rgb(*ENCRE); c.stroke()
        for sg in (-1, 1): c.move_to(236, 276); c.line_to(236 + sg * 26, 352); c.line_to(236 + sg * 6, 340); c.close_path(); c.set_source_rgb(*VERMILLON); couleur and c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(4); c.stroke()
        c.arc(236, 274, 30, 0, math.tau); c.set_source_rgb(.70, .13, .09); couleur and c.fill_preserve(); c.set_source_rgb(*ENCRE); c.set_line_width(5); c.stroke(); c.arc(236, 274, 18, 0, math.tau); c.set_line_width(3); c.stroke()
    for nom, col in (("q_contrat_0", True), ("q_contrat_0_encre", False)): s, c = toile(384, 384); contrat(c, 384, col); p, a = plume(*pixels(s), 2.4, 6); Image.fromarray((np.clip(np.dstack([p, a]), 0, 1) * 255).astype(np.uint8), "RGBA").save(f"{os.path.dirname(D.rstrip('/'))}/gravures/{nom}.png")
# --- pièces rendues : contraste, patine, ombre portée -------------------------
def pieces():
    def lire(n): a = np.asarray(Image.open(f"{PIECES}/{n}.png").convert("RGBA")).astype(np.float32) / 255; return a[..., :3], a[..., 3]
    def ton(r, g=1.75, k=1.08, chaud=(1.04, .99, .90), sat=1.): r = np.clip(r ** g * k * np.array(chaud), 0, 1); m = r @ np.array([.3, .5, .2]); return m[..., None] + (r - m[..., None]) * sat
    def sortir(n, r, a, m=0, om=(3, 8, 8, .6)):
        if m: r = np.pad(r, ((m, m), (m, m), (0, 0))); a = np.pad(a, m)
        ecrire(*(poser(r, a, ombre(a, *om)) if om else (r, a)), n)
    r, a = lire("cadre"); r = ton(r, 1.7); h, w = a.shape; inte = np.zeros((h, w), np.float32); inte[104:h - 104, 104:w - 104] = 1; om = ombre(a, 5, 12, 14, .85) * inte + ombre(a, 2, 10, 10, .55) * (1 - inte); ecrire(*poser(r, a, om), "cadre")
    r, a = lire("barre"); sortir("barre", ton(r, 1.95, .98), a, 14)
    r, a = lire("bouton"); b = ton(r, 1.95, 1.); sortir("bouton", b, a, 12); sortir("bouton_survol", np.clip(ton(r, 1.45, 1.12, (1.12, 1., .82)), 0, 1), a, 12); g = b.mean(2, keepdims=True); sortir("bouton_eteint", (g + (b - g) * .25) * .62 + .03, a * .86, 12)
    r, a = lire("bouton_bas"); sortir("bouton_presse", ton(r, 2.1, .9), a, 12, (1, 3, 4, .5))
    for n in ("onglet", "onglet_actif"): r, a = lire(n); r = ton(r, 1.75, 1.05); a[:4] = a[4]; r[:4] = r[4]; r = np.pad(r, ((0, 14), (12, 12), (0, 0)), mode="edge"); a = np.pad(a, ((0, 14), (12, 12))); ecrire(*poser(r, a, ombre(a, 2, 7, 7, .6)), n)
    r, a = lire("jauge"); sortir("jauge", ton(r, 1.8, 1.), a, 6, (1, 3, 3, .55))
    for n in ("ecu_0", "ecu_1", "couronne", "sceau_rouge", "sceau_or", "sceau_vert", "sceau_brun", "clou"): r, a = lire(n); sortir(n, ton(r, 1.65, .98, sat=.80), a, 8, (2, 5, 5, .6))
    r, a = lire("sceau_rouge"); r = ton(r, 1.65, .98, sat=.80); sortir("sceau_bleu", r[..., [2, 1, 0]] * np.array([.62, 1.6, .78]), a, 8, (2, 5, 5, .6))
    r, a = lire("chaine"); sortir("chaine", ton(r, 1.8), a, 0, None)
    r, a = lire("titre"); r = ton(r, 1.55, 1.1); r, a = r[10:-10, 60:-60], a[10:-10, 60:-60]; sortir("titre", r, a, 16, (4, 9, 9, .85))
    r, a = lire("curseur"); r, a = poser(ton(r, 1.7), a, ombre(a, 5, 8, 6, .5)); im = Image.fromarray((np.clip(np.dstack([r, a]), 0, 1) * 255).astype(np.uint8), "RGBA"); im = im.crop((6, 6, 134, 174)); im.resize((36, 47), Image.LANCZOS).save(f"{D}/curseur.png")
page(); feuille("feuille", 560, 400); feuille("feuille_b", 560, 400, 9, 20, .85, 8); feuille("etiquette", 420, 110, 5, 16, .7, 3); touche(); banderole(); emaux(); medaillons(); lettrines(); filets(); petits(); pieces()
carte("carte", (.965, .90, .735), (.36, .23, .13), .55); carte("carte_survol", (.99, .90, .62), VERMILLON, .85, True); carte("carte_eteint", (.80, .71, .54), (.50, .40, .28), .30); carte("carte_fait", (.80, .82, .56), (.27, .38, .19), .50, True)
print("matières :", len(os.listdir(D)))
