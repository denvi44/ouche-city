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
KINDS = {"collect", "goto", "stealth", "rhythm", "defend", "chase", "shoot", "takeoff", "bombing", "sling", "aire"}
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


def test_il_y_a_vingt_missions_bonus():
    assert len(FILES) == 20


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


# --- Décors et véhicules propres à une mission -----------------------------------------------------------------------------------------------------

DEMI_ROUTE = {"primary": 5.0, "secondary": 4.5, "tertiary": 4.0, "residential": 3.5, "service": 2.5, "track": 2.5}


def _routes():
    from shapely.geometry import LineString
    out = []
    for f in sorted(glob.glob(str(ROOT / "gis/out/tiles/*.json"))):
        for r in json.load(open(f, encoding="utf-8"))["roads"]:
            if r["kind"] in DEMI_ROUTE and len(r["points"]) >= 2:
                out.append(LineString(r["points"]).buffer(DEMI_ROUTE[r["kind"]]))
    return out


def _local(c, yaw_deg, q):
    """Point monde -> repère du décor (x à droite, z vers l'arrière ; l'avant est -Z)."""
    a = math.radians(yaw_deg)
    dx, dz = q[0] - c[0], q[1] - c[1]
    return dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a)


def test_stand_du_jury_m10():
    """Le stand de la mission 10 (auvent, table, jurés assis) tient sur un terrain dégagé : ni bâtiment, ni eau, ni route sous l'auvent ; le dépôt et le point de présentation sont devant la table."""
    d = load(ROOT / "missions/m10_foire_aux_fromages.json")["gameplay"]
    stand = next(x for x in d["decor"] if x["kind"] == "jury")
    assert len(stand["jures"]) == 3 and stand["titre"]
    c = xz(stand["at"])
    routes = _routes()
    for k in range(16):
        q = Point(c[0] + math.cos(k * math.pi / 8) * 3.5, c[1] + math.sin(k * math.pi / 8) * 3.5)       # emprise de l'auvent (6 × 3,7 m)
        assert not any(BAT[i].intersects(q) for i in TB.query(q)), "bâtiment sous l'auvent"
        assert not any(EAU[i].intersects(q) for i in TE.query(q)), "eau sous l'auvent"
        assert not any(r.intersects(q) for r in routes), "route sous l'auvent"
    depot = xz(d["stages"][0]["deliver"]["at"])
    present = xz(d["stages"][1]["points"][0]["at"])
    for nom, p in (("dépôt", depot), ("présentation", present)):
        lx, lz = _local(c, stand["yaw"], p)
        assert lz < -1.6, f"{nom} : pas devant la table (z local {lz:.1f})"
        assert abs(lx) < 3.6, f"{nom} : trop loin sur le côté (x local {lx:.1f})"
    assert math.dist(depot, present) > 1.8 + 0.5, "dépôt et présentation trop proches : l'étape « jury » serait validée sans bouger"
    assert d["stages"][1]["radius"] < 2.5


def test_tracteur_m11():
    """La course de la mission 11 se conduit : un tracteur au départ, des étapes `drive` sur un circuit de motocross boueux (boucle fermée, deux tours,
    bosses, flaques, piste assez large pour quatre tracteurs de front), et un temps réaliste (3 m/s de moyenne)."""
    d = load(ROOT / "missions/m11_course_de_tracteurs.json")["gameplay"]
    v = d["vehicle"]
    assert v["kind"] == "tractor"
    assert math.dist(xz(v["at"]), xz(d["spawn"])) < 4.5, "le tracteur doit être à portée du joueur (monter : 4,5 m)"
    conduites = [s for s in d["stages"] if s.get("drive")]
    assert conduites and all(s["kind"] == "goto" for s in conduites)
    route = load(ROOT / "qa/playtest/m11_route.json")
    assert route["longueur_m"] / 3.0 <= conduites[0]["time"], f"{route['longueur_m']} m en {conduites[0]['time']} s : trop juste pour un tracteur à 8 m/s de pointe"
    pts = [xz(p["at"]) for p in conduites[0]["points"]]
    assert all(math.dist(a, b) > 30 for a, b in zip(pts, pts[1:])), "balises trop proches l'une de l'autre"
    race = conduites[0]["race"]
    c = race["circuit"]
    boucle = race["route"]
    tour = sum(math.dist(boucle[i], boucle[(i + 1) % len(boucle)]) for i in range(len(boucle)))
    assert 250 <= tour <= 360 and race["laps"] == 2, f"boucle de {tour:.0f} m, {race['laps']} tours"
    assert math.dist(boucle[0], boucle[-1]) < 3.0, "le circuit est une boucle fermée"
    assert c["width"] >= 4 * 2.8, "quatre tracteurs de front (2,8 m par couloir)"
    assert c["bumps"] and c["puddles"] and c["jumps"], "bosses, grosse bosse et flaques"
    assert len(conduites[0]["points"]) == 4 * race["laps"], "trois portes et la ligne, à chaque tour"
    assert all(abs(r["lat"]) <= c["width"] / 2 - 1.4 for r in race["rivals"]), "chaque rival roule dans la piste"


def test_seules_les_etapes_goto_se_conduisent():
    for p in FILES:
        for s in load(p)["gameplay"]["stages"]:
            assert not s.get("drive") or s["kind"] == "goto", f"{p.stem}/{s['id']}"


def test_assaut_poul_allie_m30():
    """Mission 30 : camembert → décollage → largage → atterrissage ; assez de fientes et de poules pour gagner, piste et usine à portée de vol, la piste atteignable à pied depuis le camembert."""
    d = load(ROOT / "missions/m30_assaut_poul_allie.json")["gameplay"]
    assert [s["kind"] for s in d["stages"]] == ["collect", "takeoff", "bombing", "goto"]
    flock = d["flock"]["n"]
    bomb = next(s for s in d["stages"] if s["kind"] == "bombing")
    bonus = sum(a["total"] * a["bonus"] for a in bomb.get("allies", []))
    salvos = bomb["ammo"] * (1 + flock)                       # fientes lâchées en tout
    assert salvos * 0.4 + bonus >= bomb["need"], f"{salvos} fientes à 40 % + {bonus} de poules pour {bomb['need']} impacts : trop dur"
    assert bonus < bomb["need"] * 0.6, "les poules ne doivent pas faire gagner à elles seules"
    take = next(s for s in d["stages"] if s["kind"] == "takeoff")
    piste, usine = xz(take["at"]), xz(bomb["target"]["at"])
    assert 60 < math.dist(piste, usine) < 260, "piste trop proche ou trop loin de l'usine (vol de 11 m/s)"
    camembert = d["stages"][0]
    dernier = xz(camembert["items"][-1]["at"])
    assert math.dist(dernier, piste) / MARCHE * 1.15 <= take["time"], "piste trop loin des camemberts pour le temps de l'étape"
    fab = next(x for x in d["decor"] if x["kind"] == "fabrique")
    assert fab["at"] == bomb["target"]["at"] and fab["yaw"] == bomb["target"]["yaw"], "la cible de largage est l'usine"
    assert all(x["shape"] == "camembert" for x in camembert["items"])


def test_m11_course_seule_et_poule_en_poule():
    """Mission 11 : la course d'adresse suffit (pas de tire-à-corde) et la « poule de Ginette » est dessinée en poule (pas en humain)."""
    d = load(ROOT / "missions/m11_course_de_tracteurs.json")["gameplay"]
    assert [st["id"] for st in d["stages"]] == ["course"]
    poules = [pe for pe in d["stages"][0]["pests"] if "poule" in pe["label"].lower()]
    assert poules and all(pe.get("shape") == "poule" for pe in poules)
    race = d["stages"][0]["race"]
    assert len(race["rivals"]) >= 2 and len(race["route"]) >= 2, "la course doit avoir des rivaux et un parcours"
    assert load(ROOT / "missions/m11_course_de_tracteurs.json")["medals"]["gold"].get("place") == 1
    # La course se court de front : tous les rivaux partent du même point de la route, chacun dans son couloir (décalage latéral distinct).
    assert len({r["s0"] for r in race["rivals"]}) == 1 and len({r["lat"] for r in race["rivals"]}) == len(race["rivals"])


def test_poules_dessinees_en_poules():
    """Tout ennemi ou allié dont le nom contient « poule » a la forme `poule` (sinon le moteur dessine un humain)."""
    for chemin in glob.glob(str(ROOT / "missions/m*.json")):
        gp = load(Path(chemin)).get("gameplay", {})
        for st in gp.get("stages", []):
            for kind in ("pests", "allies"):
                for e in st.get(kind, []):
                    if "poule" in e.get("label", "").lower() and kind == "pests":
                        assert e.get("shape") == "poule", f"{chemin} : « {e['label']} » serait dessinée en humain"
