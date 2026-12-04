#!/usr/bin/env python3
"""Annexe « Les 100 bouteilles de calva » : place les 100 bouteilles cachées dans tout le village (positions seulement).

Sortie : missions/annexes/calva_bouteilles.json (copié dans game/assets/annexes/ par `make city`).
Relancer seulement si la carte change (les positions sont tirées d'une graine fixe : même carte = mêmes cachettes).

Cachettes, par familles (quotas) :
- « mur »     : au pied d'un mur, dans les ruelles et les cours du bourg (0,8 à 1,6 m d'une façade) ;
- « cour »    : arrière-cours et jardins (2 à 7 m d'un bâtiment, loin des routes) ;
- « arbre »   : au pied d'un arbre ou en lisière de bois ;
- « champ »   : bords de champs et de haies, à la campagne ;
- « lieu »    : près des lieux connus (église, carrière, gare, stade, étang, colline des lanternes, distillerie…).
Règles : jamais dans un bâtiment, sur une chaussée, dans l'eau, sur une voie ferrée ni sur un lieu de mission ; 25 m au moins entre deux
bouteilles ; à moins de 45 m d'une route (on y arrive à pied) ; réparties sur toute la carte (au plus 6 par carré de 150 m).
"""
import json
import math
import random
import sys
from pathlib import Path

from shapely.geometry import Point
from shapely.ops import unary_union
from shapely.prepared import prep

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from plan_vegetation import Monde, zones_lieux  # noqa: E402

OUT = ROOT / "missions/annexes/calva_bouteilles.json"
SEED = 1987                       # millésime du fût de la mission 29
TOTAL = 100
ECART = 25.0                      # m entre deux bouteilles
CARRE = 150.0                     # répartition : carrés de 150 m…
PAR_CARRE = 6                     # … au plus 6 bouteilles chacun
ROUTE_MAX = 45.0                  # m : une bouteille reste à portée d'une route
QUOTAS = {"mur": 34, "cour": 16, "arbre": 18, "champ": 16, "lieu": 16}
LIEUX = ["eglise", "mairie", "carriere_pierres", "gare_pays_frouch", "stade_communal", "etang_oies", "colline_lanternes", "usine_calva",
         "hopital_frouch", "ecole_pommiers", "college_bocage", "donjon", "supermarche", "comite_fetes", "casse_dugenou", "pre_vaches"]
INDICES = {
    "mur": ["contre le mur, derrière une poubelle", "au pied de la façade, dans l'ombre", "dans le recoin d'une ruelle", "sous un rebord de fenêtre"],
    "cour": ["dans l'arrière-cour", "derrière le tas de bois", "au fond du jardin", "sous la brouette retournée"],
    "arbre": ["au pied d'un pommier", "entre les racines", "en lisière du bois", "dans les feuilles mortes"],
    "champ": ["au bord du champ", "dans la haie", "le long de la clôture", "dans l'herbe haute"],
    "lieu": ["à deux pas d'un lieu connu", "là où tout le monde passe sans regarder", "cachée en pleine vue", "derrière un coin de mur"],
}


class Placeur:
    def __init__(self):
        self.m = Monde()
        pois = json.loads((ROOT / "gis/out/poi.json").read_text(encoding="utf-8"))["pois"]
        self.pois = {p["id"]: p for p in pois}
        gros, tous = zones_lieux(pois)
        self.interdit = prep(unary_union(gros + tous))
        self.bat_union = unary_union(self.m.bat)
        self.bat_pres = {d: prep(self.bat_union.buffer(d)) for d in (0.8, 1.6, 2.0, 7.0)}
        self.routes_proches = prep(unary_union([g for _, g in self.m.routes]).buffer(ROUTE_MAX))
        self.routes_loin = prep(unary_union([g for _, g in self.m.routes]).buffer(8.0))
        self.places = []
        self.carres = {}

    def ok(self, x, z):
        p = Point(x, z)
        if self.bat_pres[0.8].contains(p) or self.m.routes_union.contains(p):
            return False
        if self.m.eau_union and self.m.eau_union.contains(p):
            return False
        if self.interdit.contains(p) or not self.routes_proches.contains(p):
            return False
        if any(math.hypot(x - a["x"], z - a["z"]) < ECART for a in self.places):
            return False
        return self.carres.get(self.carre(x, z), 0) < PAR_CARRE

    @staticmethod
    def carre(x, z):
        return (int(x // CARRE), int(z // CARRE))

    def famille_ok(self, fam, x, z):
        p = Point(x, z)
        if fam == "mur":
            return self.bat_pres[1.6].contains(p)
        if fam == "cour":
            return self.bat_pres[7.0].contains(p) and not self.bat_pres[2.0].contains(p) and not self.routes_loin.contains(p)
        if fam == "champ":
            return not self.bat_pres[7.0].contains(p)
        return True

    def pose(self, fam, x, z, rng):
        x, z = round(x, 2), round(z, 2)
        if not (self.ok(x, z) and self.famille_ok(fam, x, z)):
            return False
        self.places.append({"x": x, "z": z, "yaw": round(rng.uniform(0, math.tau), 2), "lying": rng.random() < 0.3,
                            "kind": fam, "hint": rng.choice(INDICES[fam])})
        k = self.carre(x, z)
        self.carres[k] = self.carres.get(k, 0) + 1
        return True


FROMAGERIE = "commerce_18180"     # Le Comptoir à Fromages, près de l'église
MAISON = "chez_soi"               # la maison de la mission 7


def devant(pl, poi_id, recul):
    """Point devant la façade la plus proche du POI (à `recul` m du mur, côté rue) et cap vers la rue (radians, convention Godot :
    un modèle dont le visage regarde -Z est tourné de `yaw` pour regarder dehors)."""
    from shapely.ops import nearest_points
    poi = pl.pois[poi_id]
    x, z = poi["position"]
    p = Point(x, z)
    bat = None
    for t in sorted((ROOT / "gis/out/tiles").glob("*.json")):
        for b in json.load(open(t, encoding="utf-8"))["buildings"]:
            if b["id"] == poi.get("building"):
                from shapely.geometry import Polygon
                bat = Polygon(b["footprint"])
    if bat is None:
        return {"x": x, "z": z, "yaw": 0.0}
    q = nearest_points(bat.exterior, p)[0]
    c = bat.centroid
    dx, dz = q.x - c.x, q.y - c.y
    # normale sortante : du point de façade vers le POI s'il est dehors, sinon depuis le centre
    if not bat.contains(p) and q.distance(p) > 0.05:
        dx, dz = p.x - q.x, p.y - q.y
    d = math.hypot(dx, dz) or 1.0
    dx, dz = dx / d, dz / d
    for r in (recul, recul + 0.6, recul + 1.2, recul + 2.0):
        ox, oz = q.x + dx * r, q.y + dz * r
        if not pl.bat_pres[0.8].contains(Point(ox, oz)):
            break
    return {"x": round(ox, 2), "z": round(oz, 2), "yaw": round(math.atan2(-dx, -dz), 3)}


## Identifiant -> décalage (m) : 60 était sous une boîte aux lettres.
RETOUCHES = {60: (0.0, -1.5)}


def planifier():
    rng = random.Random(SEED)
    pl = Placeur()
    m = pl.m
    # « lieu » : un tirage autour de chaque lieu connu (anneau de 6 à 22 m).
    lieux = [pl.pois[i] for i in LIEUX if i in pl.pois]
    n = 0
    for poi in lieux:
        cx, cz = poi["position"]
        for _ in range(200):
            a, r = rng.uniform(0, math.tau), rng.uniform(6.0, 22.0)
            if pl.pose("lieu", cx + math.cos(a) * r, cz + math.sin(a) * r, rng):
                n += 1
                break
        if n >= QUOTAS["lieu"]:
            break
    # « mur » : un point de façade au hasard, poussé de 0,9 à 1,4 m vers l'extérieur.
    bats = [b for b in m.bat if b.area > 25.0]
    rng.shuffle(bats)
    n = 0
    for b in bats:
        if n >= QUOTAS["mur"]:
            break
        ring = b.exterior
        for _ in range(6):
            q = ring.interpolate(rng.uniform(0, ring.length))
            c = b.centroid
            dx, dz = q.x - c.x, q.y - c.y
            d = math.hypot(dx, dz) or 1.0
            off = rng.uniform(0.95, 1.4)
            if pl.pose("mur", q.x + dx / d * off, q.y + dz / d * off, rng):
                n += 1
                break
    # « arbre » : au pied des arbres des tuiles (à 0,9-1,6 m du tronc).
    arbres = list(m.arbres)
    rng.shuffle(arbres)
    n = 0
    for (ax, az) in arbres:
        if n >= QUOTAS["arbre"]:
            break
        a = rng.uniform(0, math.tau)
        if pl.pose("arbre", ax + math.cos(a) * 1.2, az + math.sin(a) * 1.2, rng):
            n += 1
    # « cour » et « champ » : tirage uniforme sur l'emprise des tuiles.
    xs = [b.bounds for b in m.bat]
    minx, minz = min(b[0] for b in xs) - 150, min(b[1] for b in xs) - 150
    maxx, maxz = max(b[2] for b in xs) + 150, max(b[3] for b in xs) + 150
    for fam in ("cour", "champ"):
        n = 0
        for _ in range(60000):
            if n >= QUOTAS[fam]:
                break
            if pl.pose(fam, rng.uniform(minx, maxx), rng.uniform(minz, maxz), rng):
                n += 1
    # Complément (si un quota n'a pas pu être tenu) : n'importe quelle cachette valable.
    for _ in range(60000):
        if len(pl.places) >= TOTAL:
            break
        pl.pose("champ" if rng.random() < 0.5 else "cour", rng.uniform(minx, maxx), rng.uniform(minz, maxz), rng)
    places = pl.places[:TOTAL]
    # Ordre stable (d'ouest en est) : l'index d'une bouteille est son identifiant dans la sauvegarde.
    places.sort(key=lambda p: (p["x"], p["z"]))
    for i, p in enumerate(places):
        p["id"] = i
        # Retouches à la main : cachettes recouvertes par le décor de bourg du jeu (HomeDressing, calculé dans Godot ; vérifié par annexes_audit).
        dx, dz = RETOUCHES.get(i, (0.0, 0.0))
        p["x"], p["z"] = round(p["x"] + dx, 2), round(p["z"] + dz, 2)
    fromagere = devant(pl, FROMAGERIE, 1.6)
    fromagere["shop"] = pl.pois[FROMAGERIE]["label"]
    maison = devant(pl, MAISON, 2.2)
    return {"version": 1, "annexe": "calva_100", "seed": SEED, "count": len(places), "fromagere": fromagere, "maison": maison, "bottles": places}


def main():
    plan = planifier()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(plan, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    fam = {}
    for b in plan["bottles"]:
        fam[b["kind"]] = fam.get(b["kind"], 0) + 1
    print("bouteilles de calva :", plan["count"], fam)


if __name__ == "__main__":
    main()
