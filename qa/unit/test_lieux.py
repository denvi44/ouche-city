"""Les lieux ajoutés au monde (stade, étang, catapulte, scène…) ne chevauchent ni route, ni bâtiment, ni plan d'eau.
Chaque lieu a une empreinte (cercle ou carré, y compris son socle de nivellement). Les lieux conçus pour être SUR une route (barrage, camionnette, voie ferrée, piste…)
sont exclus. Les trois lieux de la ville (stand, scène, WC publics) qui mordent volontairement sur le bord d'une chaussée sont listés : pas de nouveau cas."""
import glob
import json
from pathlib import Path

import pytest
from shapely.geometry import LineString, Point, Polygon, box
from shapely.strtree import STRtree

ROOT = Path(__file__).resolve().parents[2]
SUR_ROUTE = {"van", "barrier", "car", "strip", "rail", "junkyard", "garage", "supermarket", "coop", "gare"}
# Rayon (m) de l'empreinte au sol de chaque décor, socle compris ; "carre" : demi-côté d'un socle carré.
EMPREINTE = {"stade": ("carre", 69.0), "pond": ("cercle", 12.0), "catapult": ("cercle", 4.0), "stage": ("cercle", 4.5), "fete": ("cercle", 5.5),
             "pyre": ("cercle", 3.0), "pressoir": ("cercle", 2.5), "wc": ("cercle", 1.8), "stand": ("cercle", 3.0), "carriere": ("cercle", 25.0),
             "fumier": ("cercle", 2.0), "pen": ("cercle", 8.0)}
DEJA_LA = {"stand_comite", "camp_clos_fleuri", "wc_publics"}           # existants : au bord d'une chaussée, déjà validés à l'écran


def _monde():
    routes, batiments, eau = [], [], []
    for f in sorted(glob.glob(str(ROOT / "game/assets/city/tiles/*.json"))):
        t = json.load(open(f, encoding="utf-8"))
        for r in t["roads"]:
            if r["kind"] in ("footway", "path", "steps", "cycleway", "track", "pedestrian"):
                continue
            routes.append(LineString(r["points"]).buffer(float(r.get("width", 5)) / 2 + float(r.get("sidewalk", 0))))
        for b in t["buildings"]:
            p = Polygon(b["footprint"])
            batiments.append(p if p.is_valid else p.buffer(0))
        for v in t["vegetation"]:
            if v["kind"] == "water":
                p = Polygon(v["polygon"])
                eau.append(p if p.is_valid else p.buffer(0))
    return routes, batiments, eau


def _empreinte(p):
    kind, r = EMPREINTE.get(p["prop"], ("cercle", 3.0))
    x, z = p["position"]
    return box(x - r, z - r, x + r, z + r) if kind == "carre" else Point(x, z).buffer(r)


def test_lieux_sans_chevauchement():
    routes, batiments, eau = _monde()
    pois = json.load(open(ROOT / "game/assets/city/poi.json", encoding="utf-8"))["pois"]
    arbres = {"route": STRtree(routes), "bâtiment": STRtree(batiments), "eau": STRtree(eau)}
    couches = {"route": routes, "bâtiment": batiments, "eau": eau}
    problemes = []
    for p in pois:
        if not p.get("prop") or p["prop"] in SUR_ROUTE or p["id"] in DEJA_LA:
            continue
        emp = _empreinte(p)
        for nom, arbre in arbres.items():
            for i in arbre.query(emp):
                if couches[nom][i].intersects(emp):
                    problemes.append(f"{p['id']} ({p['prop']}) chevauche un(e) {nom}")
    assert not problemes, "\n".join(sorted(set(problemes)))


def test_le_stade_est_dans_un_site_degage():
    """Le stade garde une marge d'au moins 3 m autour de son socle (route, bâtiment, eau)."""
    routes, batiments, eau = _monde()
    p = next(q for q in json.load(open(ROOT / "game/assets/city/poi.json", encoding="utf-8"))["pois"] if q["id"] == "stade_communal")
    emp = _empreinte(p).buffer(3.0)
    for couche in (routes, batiments, eau):
        assert not any(g.intersects(emp) for g in couche)
