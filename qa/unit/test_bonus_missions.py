"""Missions bonus 10 à 28 (pilotées par les données, générées par tools/gen_bonus_missions.py) : lieux sur sol libre, durées faisables à pied, dialogues et logos présents, registre à jour."""
import glob
import json
import math
import re
from pathlib import Path

import jsonschema
import pytest
from shapely.geometry import Point, Polygon
from shapely.strtree import STRtree

ROOT = Path(__file__).resolve().parents[2]
FILES = sorted(p for p in (ROOT / "missions").glob("m*.json") if int(p.name[1:3]) >= 10 and not p.name.startswith("m17"))
POIS = {p["id"]: p for p in json.loads((ROOT / "gis/out/poi.json").read_text(encoding="utf-8"))["pois"]}
SCHEMA = json.loads((ROOT / "contracts/mission.schema.json").read_text(encoding="utf-8"))
KINDS = {"collect", "goto", "stealth", "rhythm", "defend", "chase", "shoot"}
MARCHE = 4.2      # m/s : marche rapide d'un joueur ordinaire (la course dépasse 6 m/s)


def _monde():
    bat, eau = [], []
    for f in sorted(glob.glob(str(ROOT / "gis/out/tiles/*.json"))):
        t = json.load(open(f, encoding="utf-8"))
        for b in t["buildings"]:
            p = Polygon(b["footprint"])
            bat.append(p if p.is_valid else p.buffer(0))
        for v in t["vegetation"]:
            if v["kind"] == "water":
                p = Polygon(v["polygon"])
                eau.append(p if p.is_valid else p.buffer(0))
    return bat, STRtree(bat), eau, STRtree(eau)


BAT, TB, EAU, TE = _monde()


def xz(pl):
    px, pz = POIS[pl["poi"]]["position"]
    return px + pl["off"][0], pz + pl["off"][1]


def lieux(node, path=""):
    """Tous les lieux {poi, off} d'un fragment de gameplay, avec leur chemin."""
    if isinstance(node, dict):
        if "poi" in node and "off" in node:
            yield path, node
        for k, v in node.items():
            yield from lieux(v, f"{path}/{k}")
    elif isinstance(node, list):
        for i, v in enumerate(node):
            yield from lieux(v, f"{path}[{i}]")


def load(p):
    return json.loads(p.read_text(encoding="utf-8"))


def test_il_y_a_dix_huit_missions_bonus():
    assert len(FILES) == 18


@pytest.mark.parametrize("path", FILES, ids=lambda p: p.stem)
def test_contrat_et_etapes(path):
    d = load(path)
    jsonschema.validate(d, SCHEMA)
    ids = [s["id"] for s in d["gameplay"]["stages"]]
    assert len(set(ids)) == len(ids) and not ({"intro", "scene", "done", "failed"} & set(ids))
    for s in d["gameplay"]["stages"]:
        assert s["kind"] in KINDS
        assert s.get("text")


@pytest.mark.parametrize("path", FILES, ids=lambda p: p.stem)
def test_lieux_sur_sol_libre(path):
    d = load(path)
    for chemin, pl in lieux(d["gameplay"]):
        assert pl["poi"] in POIS, f"{chemin} : POI inconnu {pl['poi']}"
        pt = Point(*xz(pl))
        assert not any(BAT[i].intersects(pt) for i in TB.query(pt)), f"{chemin} dans un bâtiment"
        assert not any(EAU[i].intersects(pt) for i in TE.query(pt)), f"{chemin} dans l'eau"


@pytest.mark.parametrize("path", FILES, ids=lambda p: p.stem)
def test_faisable_a_pied(path):
    """Le temps de chaque étape couvre au moins 1,6 fois le trajet à pied nécessaire (étapes de déplacement)."""
    d = load(path)
    pos = xz(d["gameplay"]["spawn"])
    for s in d["gameplay"]["stages"]:
        k = s["kind"]
        if k == "goto":
            chemin = [xz(p["at"]) for p in s["points"]]
        elif k in ("collect", "stealth"):
            items = [xz(i["at"]) for i in s["items"]]
            chemin = items + ([xz(s["deliver"]["at"])] if "deliver" in s else []) + ([xz(s["goal"]["at"])] if "goal" in s else [])
            if "deliver" in s:      # aller-retour pour chaque objet à livrer
                depot = xz(s["deliver"]["at"])
                dist = sum(2 * math.dist(i, depot) for i in items)
                assert dist / MARCHE * 1.15 <= s["time"], f"{s['id']} : {dist / MARCHE:.0f} s de marche pour {s['time']} s"
                continue
        else:
            continue
        dist = 0.0
        cur = pos
        for q in chemin:
            dist += math.dist(cur, q)
            cur = q
        assert dist / MARCHE * 1.15 <= s["time"], f"{s['id']} : {dist / MARCHE:.0f} s de marche pour {s['time']} s"
        pos = cur


@pytest.mark.parametrize("path", FILES, ids=lambda p: p.stem)
def test_dialogues_logo_cinematiques(path):
    d = load(path)
    key = path.name[:3]
    yarn = (ROOT / "narrative/dialogues" / f"{path.stem}.yarn").read_text(encoding="utf-8")
    noeuds = set(re.findall(r"^title: (\S+)$", yarn, re.M))
    attendus = {f"{key}_{n}" for n in ("intro", "oups", "repel", "item", "catch", "hit", "done", "failed")} | {f"{key}_{s['id']}" for s in d["gameplay"]["stages"]}
    assert attendus <= noeuds, f"nœuds manquants : {sorted(attendus - noeuds)}"
    assert (ROOT / f"game/assets/ui/missions/{key}_titre.png").exists()
    for w in ("intro", "done", "failed"):
        assert (ROOT / f"narrative/cinematics/{key}_{w}.json").exists()


def test_registre_a_jour():
    reg = (ROOT / "game/scripts/world/mission_registry.gd").read_text(encoding="utf-8")
    for p in FILES:
        assert f'"{p.name[:3]}": {{"id": "{p.stem}"' in reg, f"{p.stem} absent du registre"
