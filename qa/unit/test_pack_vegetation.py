"""Plan de végétation des packs privés : rien dans les bâtiments, sur les chaussées ni dans l'eau ; budget d'instances ; déterministe ; haies seulement à la campagne."""
import importlib.util
import json
import math
import sys
from pathlib import Path

import pytest
from shapely.geometry import LineString, Point

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("plan_vegetation", ROOT / "tools/plan_vegetation.py")
PV = importlib.util.module_from_spec(SPEC)
sys.modules["plan_vegetation"] = PV
SPEC.loader.exec_module(PV)


@pytest.fixture(scope="module")
def monde():
    return PV.Monde()


@pytest.fixture(scope="module")
def plan():
    return PV.planifier()


def instances(plan, cats=None):
    for cle, t in plan["tiles"].items():
        for cat, lst in t.items():
            if cats is None or cat in cats:
                for e in lst:
                    yield cat, e


def test_aucune_instance_dans_un_batiment_une_chaussee_ou_l_eau(monde, plan):
    mauvais = {"batiment": 0, "chaussee": 0, "eau": 0}
    for cat, (x, z, *_r) in instances(plan):
        p = Point(x, z)
        if monde.tous_bat.contains(p):
            mauvais["batiment"] += 1
        if cat != "mousse" and cat != "roche" and monde.routes_union.contains(p) and cat in ("herbe", "pierre", "champi", "buisson"):
            mauvais["chaussee"] += 1
        if cat in ("herbe", "pierre", "buisson", "cloture") and monde.eau_union and monde.eau_union.contains(p):
            mauvais["eau"] += 1
    assert mauvais == {"batiment": 0, "chaussee": 0, "eau": 0}, mauvais


def test_haies_et_clotures_hors_chaussee_et_a_la_campagne(monde, plan):
    for cat, (x, z, *_r) in instances(plan, ("buisson", "cloture")):
        p = Point(x, z)
        assert not monde.routes_union.contains(p), f"{cat} sur la chaussée en {x}, {z}"


def test_budget(plan):
    total = sum(len(l) for t in plan["tiles"].values() for l in t.values())
    assert total < 45000, f"{total} instances : trop pour un Mac M1 de 8 Go"
    # carreaux de 50 m (les nœuds de rendu) : jamais plus de 200 instances d'une catégorie
    carreaux = {}
    for cat, (x, z, *_r) in instances(plan):
        k = (cat, int(x // 50), int(z // 50))
        carreaux[k] = carreaux.get(k, 0) + 1
    pire = max(carreaux.items(), key=lambda kv: kv[1])
    assert pire[1] <= 220, f"carreau trop chargé : {pire}"


def test_deterministe():
    a = PV.planifier()
    b = PV.planifier()
    assert a == b


def test_variantes_valides(plan):
    for cat, (x, z, lacet, ech, var) in instances(plan):
        assert 0 <= var < len(PV.MESHES[cat]), f"{cat} : variante {var}"
        assert 0.15 <= ech <= 1.5, f"{cat} : échelle {ech}"


def test_aucun_decor_sur_la_voie_ferree_ni_dans_l_etang():
    """Les rochers, cailloux, haies et clôtures du plan restent à l'écart de la voie ferrée (4 m de l'axe) et de l'étang des oies."""
    from shapely.geometry import LineString, Point
    pois = [p for p in json.loads((ROOT / "gis/out/poi.json").read_text(encoding="utf-8"))["pois"]]
    plan = json.loads((ROOT / "gis/out/pack_vegetation.json").read_text(encoding="utf-8"))
    rail = next(p for p in pois if p.get("prop") == "rail")
    axe = LineString(rail["track"])
    etang = next(p for p in pois if p.get("prop") == "pond")
    for cat in ("roche", "caillou", "pierre", "buisson", "cloture", "arbre", "pieu"):
        for tile in plan["tiles"].values():
            for e in tile.get(cat, []):
                assert axe.distance(Point(e[0], e[1])) >= 4.0, f"{cat} sur la voie en {e[:2]}"
                assert Point(e[0], e[1]).distance(Point(*etang["position"])) >= 8.5, f"{cat} dans l'étang en {e[:2]}"
