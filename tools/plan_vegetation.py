#!/usr/bin/env python3
"""Plan de la végétation détaillée posée avec les packs d'assets privés (herbes, pierres, champignons, haies de bocage, clôtures, arbres et mousses du marais).

Calcule des POSITIONS seulement (aucun asset n'est lu ici) : le jeu les instancie si les packs sont présents (`PackVegetation`), sinon il garde sa végétation actuelle.
Tout est évité : bâtiments (marge), chaussées (largeur + trottoir + marge), plans d'eau. Déterministe (graine fixe), donc testable (qa/unit/test_pack_vegetation.py).

Usage : python3 tools/plan_vegetation.py   -> gis/out/pack_vegetation.json   (puis `make city`)
Repère : x est, z sud, mètres. Format : {"version", "meshes": {catégorie: [noms]}, "tiles": {"x_y": {catégorie: [[x, z, lacet, échelle, variante], ...]}}}
"""
import glob
import json
import math
import random
from pathlib import Path

from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union
from shapely.prepared import prep
from shapely.strtree import STRtree

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "gis/out/pack_vegetation.json"
SEED = 2026
TAILLE_TUILE = 250.0

MESHES = {
    "herbe": ["EA_Swamp_Grass_01a", "EA_Swamp_Grass_01b", "EA_Swamp_Grass_Hill_01a"],
    "pierre": ["EA_Swamp_Stones_01a", "EA_Swamp_Stones_01b"],
    "champi": ["EA_Swamp_Fungus_01a", "EA_Swamp_Fungus_02a"],
    "buisson": ["EA_Bush1c", "EA_Bush2d"],
    "cloture": ["EA_Fence_01a", "EA_Fence_02a"],
    "arbre": ["EA_Swamp_tree10", "EA_Swamp_tree4", "EA_Swamp_tree5", "EA_Swamp_BrokenTree_01a"],
    "mousse": ["EA_Swamp_Moss_01a", "EA_Swamp_Moss_01b"],
    "roche": ["EA_Swamp_RockBig_01a", "EA_Swamp_RockBig_Moss_01a"],
    # Décor de détail (ajouté après coup, toujours en queue de plan pour ne pas déplacer les positions existantes).
    "branche": ["EA_branch3", "EA_branch4"],                                   # branches tombées sous les arbres
    "racine": ["EA_Swamp_Root_03a", "EA_Swamp_Root_03b"],                      # racines basses au sol en sous-bois
    "caillou": ["EA_Rock31", "EA_Rock31_Big"],                                 # petits rochers au bord des champs
    "planche": ["EA_Planks_01a", "EA_Planks_02a"],                             # planches échouées au bord de l'eau
    "pieu": ["EA_Pin_01a", "EA_Pin_01b", "EA_Pin_02a"],                        # piquets le long des clôtures de verger
    "pomme": ["EA_Swamp_Fruit_03a", "EA_Swamp_Fruit_03b", "EA_Swamp_Fruit_04a"],   # fruits tombés sous les arbres des vergers
}
# Routes carrossables bordées de haies (pas les sentiers ni les voies piétonnes).
ROUTES_HAIES = {"residential", "tertiary", "secondary", "track", "service", "unclassified"}
PAS_HAIE = 7.5               # m entre deux buissons (haie aérée : buissons de ~3 m de large + contour = coût de rendu élevé)
PANNEAU = 2.4                # m entre deux panneaux de clôture
RURAL = 16.0                 # une haie n'est posée qu'à plus de 16 m de tout bâtiment (les rues du village restent nettes)


def charger():
    bat, routes, eau, foret, verger, arbres = [], [], [], [], [], []
    for f in sorted(glob.glob(str(ROOT / "gis/out/tiles/*.json"))):
        t = json.load(open(f, encoding="utf-8"))
        for b in t["buildings"]:
            p = Polygon(b["footprint"])
            bat.append(p if p.is_valid else p.buffer(0))
        for r in t["roads"]:
            if len(r["points"]) >= 2:
                routes.append((r, LineString(r["points"])))
        for v in t["vegetation"]:
            p = Polygon(v["polygon"])
            p = p if p.is_valid else p.buffer(0)
            {"water": eau, "forest": foret, "orchard": verger}.get(v["kind"], []).append(p)
        arbres += [(a[0], a[1]) for a in t.get("trees", [])]
    return bat, routes, eau, foret, verger, arbres


def demi_chaussee(r):
    return float(r.get("width", 4.0)) / 2.0 + float(r.get("sidewalk", 0.0))


class Monde:
    def __init__(self):
        self.bat, self.routes, self.eau, self.foret, self.verger, self.arbres = charger()
        self.tous_bat = prep(unary_union(self.bat))
        self.bat_marge = {m: prep(unary_union([b.buffer(m) for b in self.bat])) for m in (1.2, 3.5)}
        self.bat_rural = prep(unary_union([b.buffer(RURAL) for b in self.bat]))
        self.route_geom = [LineString(r["points"]).buffer(demi_chaussee(r) + 0.9) for r, _ in self.routes if len(r["points"]) >= 2]
        for poi in json.loads((ROOT / "gis/out/poi.json").read_text(encoding="utf-8"))["pois"]:      # la voie ferrée courbe : rien dans les 7 m de son tracé
            if poi.get("track"):
                self.route_geom.append(LineString(poi["track"]).buffer(7.0))
        for f in sorted(glob.glob(str(ROOT / "missions/m*.json"))):                     # couloir des courses (mission 11) : champ dégagé de 17 m de part et d'autre de l'axe
            for st in json.load(open(f, encoding="utf-8")).get("gameplay", {}).get("stages", []):
                if st.get("race", {}).get("route"):
                    self.route_geom.append(LineString(st["race"]["route"]).buffer(17.0))
        self.routes_union = prep(unary_union(self.route_geom))
        self.eau_union = prep(unary_union([e.buffer(1.0) for e in self.eau])) if self.eau else None
        self.foret_union = prep(unary_union(self.foret)) if self.foret else None

    def libre(self, x, z, marge_bat=1.2):
        p = Point(x, z)
        if self.bat_marge[marge_bat].contains(p) or self.routes_union.contains(p):
            return False
        return not (self.eau_union and self.eau_union.contains(p))

    def en_foret(self, x, z):
        return bool(self.foret_union and self.foret_union.contains(Point(x, z)))


def cle_tuile(x, z):
    return "%d_%d" % (int(x // TAILLE_TUILE), int(z // TAILLE_TUILE))


def ajoute(sortie, cat, x, z, rng, echelle=(0.85, 1.25), lacet=None, variante=None):
    if lacet is None:
        lacet = rng.uniform(0, math.tau)
    if variante is None:
        variante = rng.randrange(len(MESHES[cat]))
    sortie.setdefault(cle_tuile(x, z), {}).setdefault(cat, []).append([round(x, 1), round(z, 1), round(lacet, 2), round(rng.uniform(*echelle), 2), variante])


def pose(monde, sortie, cat, x, z, rng, echelle=(0.85, 1.25), lacet=None, variante=None, marge=1.2):
    """Ajoute l'instance seulement si le point final (après le jitter et l'arrondi au décimètre, qui écrit le fichier) est libre."""
    x, z = round(x, 1), round(z, 1)
    if monde.libre(x, z, marge):
        ajoute(sortie, cat, x, z, rng, echelle, lacet, variante)


def sol_ouvert(monde, sortie, rng):
    """Touffes d'herbe, pierres et champignons en bouquets sur le sol libre (hors forêt : herbe ; sous bois : champignons)."""
    xs = [r["points"][0][0] for r, _ in monde.routes]
    # emprise : celle des tuiles chargées
    boites = [json.load(open(f, encoding="utf-8")) for f in sorted(glob.glob(str(ROOT / "gis/out/tiles/*.json")))]
    for t in boites:
        ox, oz = t["origin"]
        pas = 13.0
        for i in range(int(TAILLE_TUILE / pas)):
            for j in range(int(TAILLE_TUILE / pas)):
                cx = ox + (i + rng.random()) * pas
                cz = oz + (j + rng.random()) * pas
                if not monde.libre(cx, cz):
                    continue
                if monde.en_foret(cx, cz):
                    if rng.random() < 0.22:
                        for _ in range(rng.randint(1, 3)):
                            pose(monde, sortie, "champi", cx + rng.uniform(-1.2, 1.2), cz + rng.uniform(-1.2, 1.2), rng, (0.7, 1.2))
                    continue
                for _ in range(rng.randint(3, 6)):
                    pose(monde, sortie, "herbe", cx + rng.uniform(-1.8, 1.8), cz + rng.uniform(-1.8, 1.8), rng, (0.8, 1.3))
                if rng.random() < 0.12:
                    pose(monde, sortie, "pierre", cx + rng.uniform(-2, 2), cz + rng.uniform(-2, 2), rng, (0.6, 1.1))


def densifie(pts, pas):
    """Points régulièrement espacés de `pas` mètres le long de la polyligne (distance cumulée, indépendante de la densité des sommets), avec le cap local."""
    out = []
    reste = 0.0                       # distance déjà parcourue depuis le dernier point émis
    for a, b in zip(pts, pts[1:]):
        d = math.dist(a, b)
        if d < 1e-6:
            continue
        cap = math.atan2(b[0] - a[0], b[1] - a[1])
        t = pas - reste if reste > 0 else 0.0
        while t < d:
            out.append(((a[0] + (b[0] - a[0]) * t / d, a[1] + (b[1] - a[1]) * t / d), cap))
            t += pas
        reste = d - (t - pas)
    return out


def haies(monde, sortie, rng):
    """Haies de bocage (buissons) et clôtures de bois le long des routes de campagne, de chaque côté, avec des trouées d'accès tous les 40 m environ."""
    for r, ligne in monde.routes:
        if r["kind"] not in ROUTES_HAIES or ligne.length < 40:
            continue
        decal = demi_chaussee(r) + 1.5
        pts = densifie(r["points"], PAS_HAIE)
        for cote in (-1.0, 1.0):
            courant = []
            runs = []
            for (px, pz), cap in pts:
                nx, nz = math.cos(cap), -math.sin(cap)          # normale du tronçon (cap = atan2(dx, dz))
                x, z = px + nx * decal * cote, pz + nz * decal * cote
                ok = monde.libre(x, z, 3.5) and not monde.bat_rural.contains(Point(x, z))
                if ok:
                    courant.append((x, z, cap))
                else:
                    if len(courant) >= 4:
                        runs.append(courant)
                    courant = []
            if len(courant) >= 4:
                runs.append(courant)
            for run in runs:
                cloture = rng.random() < 0.28
                i = 0
                for x, z, cap in run:
                    i += 1
                    if i % 9 == 0:
                        continue                                  # trouée d'accès
                    if cloture:
                        pose(monde, sortie, "cloture", x, z, rng, (0.95, 1.05), lacet=cap + math.pi / 2, variante=i % 2, marge=3.5)
                    else:
                        pose(monde, sortie, "buisson", x + rng.uniform(-0.3, 0.3), z + rng.uniform(-0.3, 0.3), rng, (0.38, 0.55), marge=3.5)


def vergers(monde, sortie, rng):
    """Clôture de bois sur le pourtour des vergers (sauf près des routes et des bâtiments)."""
    for poly in monde.verger:
        anneau = list(poly.exterior.coords)
        for (a, cap) in densifie(anneau, PANNEAU):
            x, z = a
            pose(monde, sortie, "cloture", x, z, rng, (0.98, 1.02), lacet=cap + math.pi / 2, variante=rng.randrange(2), marge=3.5)


def marais(monde, sortie, rng, mare_poi):
    """Décor de marais au bord des plans d'eau (polygones d'eau et mare des oies) : arbres tordus, mousses, roches, champignons."""
    anneaux = []
    for e in monde.eau:
        anneaux.append(list(e.buffer(2.2).exterior.coords))
    if mare_poi:
        cx, cz = mare_poi
        anneaux.append([(cx + math.cos(a * math.tau / 40) * 9.5, cz + math.sin(a * math.tau / 40) * 9.5) for a in range(40)] + [(cx + 9.5, cz)])
    for anneau in anneaux:
        for (x, z), cap in densifie(anneau, 5.0):
            u = rng.random()
            px, pz = x + rng.uniform(-1.2, 1.2), z + rng.uniform(-1.2, 1.2)
            if u < 0.10:
                pose(monde, sortie, "arbre", px, pz, rng, (0.45, 0.7), marge=3.5)
            elif u < 0.45:
                pose(monde, sortie, "mousse", px, pz, rng, (0.7, 1.3))
            elif u < 0.60:
                pose(monde, sortie, "roche", px, pz, rng, (0.2, 0.4))
            elif u < 0.75:
                pose(monde, sortie, "champi", px, pz, rng, (0.8, 1.4))


def pied_des_arbres(monde, sortie, rng):
    """Un arbre sur sept porte au pied un champignon ou une touffe de mousse."""
    for (x, z) in monde.arbres:
        if rng.random() < 0.14:
            pose(monde, sortie, "champi" if rng.random() < 0.6 else "mousse", x + 1.2, z + 0.8, rng, (0.7, 1.1))


def detail(monde, sortie, rng, mare_poi):
    """Décor de détail pour le réalisme : branches et racines en sous-bois, cailloux au bord des champs, planches au bord de l'eau, piquets de verger, pommes tombées."""
    for f in sorted(glob.glob(str(ROOT / "gis/out/tiles/*.json"))):
        t = json.load(open(f, encoding="utf-8"))
        ox, oz = t["origin"]
        pas = 17.0
        for i in range(int(TAILLE_TUILE / pas)):
            for j in range(int(TAILLE_TUILE / pas)):
                cx = ox + (i + rng.random()) * pas
                cz = oz + (j + rng.random()) * pas
                if not monde.libre(cx, cz):
                    continue
                if monde.en_foret(cx, cz):
                    for _ in range(rng.choice((0, 1, 1, 2))):
                        pose(monde, sortie, "branche", cx + rng.uniform(-3, 3), cz + rng.uniform(-3, 3), rng, (0.8, 1.3))
                    if rng.random() < 0.35:
                        pose(monde, sortie, "racine", cx + rng.uniform(-3, 3), cz + rng.uniform(-3, 3), rng, (0.7, 1.2))
                elif rng.random() < 0.22:
                    for _ in range(rng.randint(1, 3)):
                        pose(monde, sortie, "caillou", cx + rng.uniform(-1.5, 1.5), cz + rng.uniform(-1.5, 1.5), rng, (0.7, 1.4))
    anneaux = [list(e.buffer(2.0).exterior.coords) for e in monde.eau]
    if mare_poi:
        cx, cz = mare_poi
        anneaux.append([(cx + math.cos(a * math.tau / 40) * 10.5, cz + math.sin(a * math.tau / 40) * 10.5) for a in range(40)] + [(cx + 10.5, cz)])
    for anneau in anneaux:
        for (x, z), cap in densifie(anneau, 14.0):
            if rng.random() < 0.6:
                pose(monde, sortie, "planche", x + rng.uniform(-1, 1), z + rng.uniform(-1, 1), rng, (0.8, 1.2), lacet=cap + rng.uniform(-0.4, 0.4), marge=3.5)
    for poly in monde.verger:
        for k, ((x, z), cap) in enumerate(densifie(list(poly.exterior.coords), PANNEAU)):
            if k % 4 == 0:
                pose(monde, sortie, "pieu", x, z, rng, (0.9, 1.1), marge=3.5)
        zone = prep(poly)
        for (x, z) in monde.arbres:
            if zone.contains(Point(x, z)):
                for _ in range(rng.randint(1, 4)):
                    pose(monde, sortie, "pomme", x + rng.uniform(-1.8, 1.8), z + rng.uniform(-1.8, 1.8), rng, (0.55, 0.85))


RETIRES = {"roche", "caillou", "pierre"}          # rochers et gros cailloux : mal placés sur la carte, retirés du plan (voir `--filtrer`)
GROS = {"roche", "caillou", "arbre", "buisson", "cloture", "pieu", "pierre"}     # encombrants : tenus à l'écart des lieux de mission


def zones_lieux(pois: list) -> tuple[list, list]:
    """Zones à garder libres, (gros décors, tous décors) : voie ferrée (9 m / 2,5 m de part et d'autre), gare, étang (le disque d'eau fait 7,5 m), lieux de mission."""
    gros, tous = [], []
    for p in pois:
        x, z = p["position"]
        if p.get("prop") == "rail" and "length" in p:
            d = (math.sin(p["facing"]), math.cos(p["facing"]))
            L = p["length"] / 2.0
            axe = LineString([(x - d[0] * L, z - d[1] * L), (x + d[0] * L, z + d[1] * L)])
            if p.get("track"):
                axe = LineString(p["track"])
            gros.append(axe.buffer(9.0))
            tous.append(axe.buffer(2.5))
        elif p.get("prop") == "gare":
            d = (math.sin(p["facing"]), math.cos(p["facing"]))
            r = (d[1], -d[0])
            s = p.get("side", 1)
            quai = Polygon([(x + d[0] * a * 44 + r[0] * s * b, z + d[1] * a * 44 + r[1] * s * b) for a, b in ((-1, -4), (1, -4), (1, 36), (-1, 36))])
            gros.append(quai)
            tous.append(quai)
        elif p.get("prop") == "pond":
            tous.append(Point(x, z).buffer(8.5))
            gros.append(Point(x, z).buffer(12.0))
        elif p.get("prop") == "colline":
            gros.append(Point(x, z).buffer(p.get("radius", 40.0) + 6.0))      # la colline des lanternes reste dégagée
        elif p.get("step") or p.get("prop"):
            gros.append(Point(x, z).buffer(p.get("radius", 4.0) * 0.5 + 2.5))
    return gros, tous


def filtrer_lieux(plan: dict, pois: list) -> int:
    """Retire du plan les décors qui tomberaient sur la voie ferrée, la gare, l'étang ou un lieu de mission (rochers sur les rails…)."""
    gros, tous = zones_lieux(pois)
    ug, ut = unary_union(gros), unary_union(tous)
    pg, pt = prep(ug), prep(ut)
    retires = 0
    for tile in plan["tiles"].values():
        for cat, lst in tile.items():
            if cat in RETIRES:
                retires += len(lst)
                tile[cat] = []
                continue
            zone = pg if cat in GROS else pt
            gardes = [e for e in lst if not zone.contains(Point(e[0], e[1])) and not (cat in GROS and pt.contains(Point(e[0], e[1])))]
            retires += len(lst) - len(gardes)
            tile[cat] = gardes
    return retires


def planifier():
    rng = random.Random(SEED)
    monde = Monde()
    pois = {p["id"]: p for p in json.loads((ROOT / "gis/out/poi.json").read_text(encoding="utf-8"))["pois"]}
    sortie = {}
    sol_ouvert(monde, sortie, rng)
    haies(monde, sortie, rng)
    vergers(monde, sortie, rng)
    mare = tuple(pois["etang_oies"]["position"]) if "etang_oies" in pois else None
    marais(monde, sortie, rng, mare)
    pied_des_arbres(monde, sortie, rng)
    detail(monde, sortie, rng, mare)
    plan = {"version": 1, "meshes": MESHES, "tiles": sortie}
    filtrer_lieux(plan, list(pois.values()))
    return plan


def main():
    import sys
    if "--filtrer" in sys.argv:          # filtre le plan déjà écrit sans le recalculer (le recalcul suit l'évolution des tuiles et déplacerait d'autres décors)
        plan = json.loads(OUT.read_text(encoding="utf-8"))
        pois = json.loads((ROOT / "gis/out/poi.json").read_text(encoding="utf-8"))["pois"]
        print("décors retirés des voies, gare, étang et lieux :", filtrer_lieux(plan, pois))
    else:
        plan = planifier()
    OUT.write_text(json.dumps(plan, separators=(",", ":"), ensure_ascii=False) + "\n", encoding="utf-8")
    total = {}
    for t in plan["tiles"].values():
        for c, l in t.items():
            total[c] = total.get(c, 0) + len(l)
    print("plan de végétation :", total, "(%d tuiles)" % len(plan["tiles"]))


if __name__ == "__main__":
    main()
