"""Annexe « Les 100 bouteilles de calva » : cachettes valables, réparties, copiées dans le jeu ; sauvegarde v2 compatible."""
import json
import math
from pathlib import Path

from shapely.geometry import Point, Polygon
from shapely.ops import unary_union

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "missions/annexes/calva_bouteilles.json"


def _plan():
    return json.loads(SRC.read_text(encoding="utf-8"))


def _tuiles():
    bat, eau = [], []
    for f in sorted((ROOT / "gis/out/tiles").glob("*.json")):
        t = json.loads(f.read_text(encoding="utf-8"))
        for b in t["buildings"]:
            p = Polygon(b["footprint"])
            bat.append(p if p.is_valid else p.buffer(0))
        for v in t["vegetation"]:
            if v["kind"] == "water":
                p = Polygon(v["polygon"])
                eau.append(p if p.is_valid else p.buffer(0))
    return unary_union(bat), unary_union(eau) if eau else None


def test_copie_dans_le_jeu():
    dst = ROOT / "game/assets/annexes/calva_bouteilles.json"
    assert dst.exists() and dst.read_bytes() == SRC.read_bytes(), "lancer make city"


def test_cent_bouteilles_identifiees():
    plan = _plan()
    b = plan["bottles"]
    assert plan["count"] == len(b) == 100
    assert [x["id"] for x in b] == list(range(100))


def test_cachettes_valables():
    """Hors bâtiment (0,6 m de marge pour le corps du joueur), hors de l'eau, 25 m au moins entre deux."""
    bat, eau = _tuiles()
    b = _plan()["bottles"]
    for x in b:
        p = Point(x["x"], x["z"])
        assert bat.distance(p) >= 0.6, f"bouteille {x['id']} dans ou contre un bâtiment"
        assert eau is None or not eau.contains(p), f"bouteille {x['id']} dans l'eau"
    for i, a in enumerate(b):
        for c in b[i + 1:]:
            assert math.hypot(a["x"] - c["x"], a["z"] - c["z"]) >= 25.0 - 1e-6


def test_reparties_dans_tout_le_village():
    """Au moins 20 carrés de 150 m différents, aucun carré n'en porte plus de 6, et toutes les familles de cachettes sont représentées."""
    b = _plan()["bottles"]
    carres = {}
    for x in b:
        k = (int(x["x"] // 150), int(x["z"] // 150))
        carres[k] = carres.get(k, 0) + 1
    assert len(carres) >= 20 and max(carres.values()) <= 6
    familles = {x["kind"] for x in b}
    assert {"mur", "cour", "arbre", "champ", "lieu"} <= familles


def test_fromagere_et_maison():
    """La fromagère se tient devant le Comptoir à Fromages (une fromagerie), la maison est celle de la mission 7, à 300-500 m l'une de l'autre."""
    plan = _plan()
    pois = {p["id"]: p for p in json.loads((ROOT / "gis/out/poi.json").read_text(encoding="utf-8"))["pois"]}
    f, m = plan["fromagere"], plan["maison"]
    shop = pois["commerce_18180"]
    assert shop["trade"] == "fromagerie" and f["shop"] == shop["label"]
    assert math.hypot(f["x"] - shop["position"][0], f["z"] - shop["position"][1]) < 8.0
    home = pois["chez_soi"]["position"]
    assert math.hypot(m["x"] - home[0], m["z"] - home[1]) < 8.0
    assert 300.0 < math.hypot(f["x"] - m["x"], f["z"] - m["z"]) < 500.0


def test_sauvegarde_v2():
    """Le contrat de sauvegarde passe en v2 avec le champ facultatif `annexes` ; une sauvegarde v1 (sans ce champ) reste valide."""
    s = json.loads((ROOT / "contracts/save.schema.json").read_text(encoding="utf-8"))
    assert s["version"] == 2
    assert "annexes" in s["properties"] and "annexes" not in s["required"]
    calva = s["properties"]["annexes"]["properties"]["calva_100"]["properties"]
    assert calva["cheese"]["enum"] == ["none", "offered", "carrying", "home"]
    try:
        import jsonschema
    except ImportError:
        return
    v1 = {"schemaVersion": 1, "playerId": "solo", "updatedAt": "2026-12-04T12:00:00Z", "money": 0, "missions": {}, "reputation": {}, "position": [0, 0, 0]}
    jsonschema.validate(v1, s)
    v2 = dict(v1, annexes={"calva_100": {"found": [0, 5, 99], "cheese": "home", "tries": 2, "best_nausea": 41}})
    jsonschema.validate(v2, s)


def test_compteur_commun_annexes():
    """Les annexes ont UN SEUL compteur pour tout le jeu (annexes.json), pas un par saison."""
    s = json.loads((ROOT / "contracts/annexes.schema.json").read_text(encoding="utf-8"))
    assert s["version"] == 1 and set(s["required"]) == {"schemaVersion", "annexes"}
    assert s["properties"]["annexes"]["properties"]["calva_100"]["properties"]["cheese"]["enum"] == ["none", "offered", "carrying", "home"]
    src = (ROOT / "game/scripts/world/annexes/annexe_calva.gd").read_text(encoding="utf-8")
    assert "annexe_state(ID)" in src and "pr.data.annexes" not in src
    try:
        import jsonschema
    except ImportError:
        return
    jsonschema.validate({"schemaVersion": 1, "updatedAt": "2026-12-04T19:00:00Z", "annexes": {"calva_100": {"found": [0, 7], "cheese": "none", "tries": 0, "best_nausea": None}}}, s)
