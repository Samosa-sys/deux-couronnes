"""Télécharge depuis Poly Haven (CC0) les textures, ciels et modèles du jeu.
Relancer ce script ne retélécharge que ce qui manque.  Usage : python3 telecharger_polyhaven.py"""
import json, os, urllib.request, concurrent.futures as cf
RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TEX = os.path.join(RACINE, "jeu/assets/textures"); BRUT = os.path.join(RACINE, "blender/polyhaven")
TEXTURES = """castle_wall_slates castle_brick_01 medieval_blocks_03 roof_slates_03 dark_wooden_planks medieval_wood wood_trunk_wall
leafy_grass grass_path_2 brown_mud_leaves_01 rock_face_03 pine_bark rough_linen brown_leather""".split()
CIELS = {"jour": "kloofendal_48d_partly_cloudy_puresky", "soir": "belfast_sunset_puresky", "nuit": "qwantani_night_puresky"}
MODELES = """fir_sapling grass_medium_02 fern_02 shrub_03 rock_moss_set_01 rock_09 rock_07 boulder_01 antique_estoc kite_shield
picke_dirty_01 wooden_axe_03 treasure_chest tree_stump_01 wooden_crate_02 wine_barrel_01 stone_fire_pit large_castle_door""".split()
def lire(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "game-prototype/1.0"}), timeout=90).read()
def fichiers(i): return json.loads(lire("https://api.polyhaven.com/files/" + i))
def prendre(url, dest):
    if os.path.exists(dest): return 0
    os.makedirs(os.path.dirname(dest), exist_ok=True); d = lire(url)
    open(dest + ".tmp", "wb").write(d); os.replace(dest + ".tmp", dest); return len(d)
def taches():
    with cf.ThreadPoolExecutor(12) as ex: F = dict(zip(TEXTURES + list(CIELS.values()) + MODELES, ex.map(fichiers, TEXTURES + list(CIELS.values()) + MODELES)))
    T = []
    for t in TEXTURES:
        for cle, nom in (("Diffuse", "couleur"), ("nor_gl", "normale"), ("arm", "arm")):
            if cle in F[t]: T.append((F[t][cle]["1k"]["jpg"]["url"], f"{TEX}/{t}/{nom}.jpg"))
            else: print("absent", t, cle)
    for n, c in CIELS.items(): T.append((F[c]["hdri"]["2k"]["hdr"]["url"], f"{TEX}/ciels/{n}.hdr"))
    for m in MODELES:
        g = F[m]["gltf"]["1k"]["gltf"]; T.append((g["url"], f"{BRUT}/{m}/{m}.gltf"))
        for chemin, v in g["include"].items():
            assert ".." not in chemin and not chemin.startswith("/"); T.append((v["url"], f"{BRUT}/{m}/{chemin}"))
    return T
if __name__ == "__main__":
    T = taches()
    with cf.ThreadPoolExecutor(12) as ex: tot = sum(ex.map(lambda t: prendre(*t), T))
    print(len(T), "fichiers,", round(tot / 1e6, 1), "Mo téléchargés")
