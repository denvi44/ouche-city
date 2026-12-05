"""Cinématiques (narration) : conformes au contrat, ancrées sur de vrais lieux de la mission, durées raisonnables,
copiées dans le projet Godot (make city) et sans marque réelle."""
import json
import re
from pathlib import Path

import jsonschema
import pytest

ROOT = Path(__file__).resolve().parents[2]
FILES = sorted((ROOT / "narrative/cinematics").glob("*.json"))
SCHEMA = json.loads((ROOT / "contracts/cinematic.schema.json").read_text(encoding="utf-8"))
POIS = {p["id"]: p for p in json.loads((ROOT / "gis/out/poi.json").read_text(encoding="utf-8"))["pois"]}
MISSIONS = {f"m0{i}" for i in range(1, 10)} | {f"m{i}" for i in range(10, 31)}          # + missions bonus du registre (MissionRegistry)


def _lieux_de_jeu(mission):
    """Missions bonus (pilotées par les données) : les lieux de la mission sont ceux de son bloc gameplay."""
    f = next(iter((ROOT / "missions").glob(f"{mission}_*.json")), None)
    if f is None:
        return set()
    return set(re.findall(r'"poi": "([a-z0-9_]+)"', f.read_text(encoding="utf-8")))
# Lieux montrés en cinématique sans être un lieu de jeu : m16, l'intro montre Dylan seul dans sa cour (lieu de m15) avant la course au garage.
DECOR_D_INTRO = {("m16", "intro", "cour_dylan")}
DYNAMIQUES = {"bretons", "dylan"}       # ancres calculées par la mission au moment de la lecture (mission 9 : le groupe de Bretons)
STUDIO = set(re.findall(r'"(studio_[a-z_]+)": \{"pos"', (ROOT / "game/scripts/cinematic/radio_studio.gd").read_text(encoding="utf-8")))      # ancres du studio de Radio Pommiers (scènes « studio »)


def load(p):
    return json.loads(p.read_text(encoding="utf-8"))


def test_il_y_a_des_cinematiques_pour_chaque_mission():
    names = {p.stem for p in FILES}
    for m in MISSIONS:
        assert f"{m}_intro" in names, f"{m} : pas d'introduction"
        assert f"{m}_done" in names, f"{m} : pas de scène de réussite"


def test_histoire_liee_entre_les_missions():
    """Chaque mission réussie enchaîne sur la suivante (scène « à suivre » qui annonce le chapitre) ; la dernière a son épilogue."""
    names = {p.stem for p in FILES}
    for i in range(1, 8):
        assert f"m0{i}_bridge" in names, f"m0{i} : pas de scène de liaison vers la mission suivante"
        b = load(ROOT / f"narrative/cinematics/m0{i}_bridge.json")
        suivante = json.loads(next((ROOT / "missions").glob(f"m0{i + 1}_*.json")).read_text(encoding="utf-8"))["title"]
        assert b["subtitle"] == f"Chapitre {i + 1} · {suivante}", f"m0{i}_bridge annonce « {b['subtitle']} », la suite est « {suivante} »"
    assert "m08_epilogue" in names, "la dernière mission a un épilogue"


def test_inspectrice_du_label_a_chaque_mission():
    """Fil rouge : après chaque mission de la saison 1, l'inspectrice Hautefeuille passe et tamponne elle-même (une seule inspectrice, comme dans le pitch)."""
    for i in range(1, 9):
        d = load(ROOT / f"narrative/cinematics/m0{i}_label.json")
        qui = [s["caption"]["who"] for s in d["shots"] if "caption" in s]
        # Mission 1 : l'inspectrice n'est pas encore en ville (décision du 29/11/2026) ; Ginette tient le carnet en attendant.
        attendu = ["Ginette", "Ginette"] if i == 1 else ["Inspectrice Hautefeuille", "Inspectrice Hautefeuille"]
        assert qui == attendu, f"m0{i}_label : {qui}"
        assert "tamponnée" in d["shots"][-1]["caption"]["text"]
    assert not any(p.stem.endswith("_label") and int(p.stem[1:3]) > 8 for p in FILES), "le carnet n'a que huit cases"


def test_flash_radio_apres_chaque_mission():
    """Paulo présente l'action entre deux missions : une scène radio au studio pour chacune."""
    names = {p.stem for p in FILES}
    assert len(STUDIO) >= 5
    for m in MISSIONS:
        assert f"{m}_radio" in names, f"{m} : pas de flash de Radio Pommiers"
        d = load(ROOT / f"narrative/cinematics/{m}_radio.json")
        assert d.get("studio") and any(s.get("caption", {}).get("who") == "Paulo" for s in d["shots"])


@pytest.mark.parametrize("path", FILES, ids=lambda p: p.stem)
def test_cinematique_valide(path):
    d = load(path)
    jsonschema.validate(d, SCHEMA)
    assert d["id"] == path.stem
    # une scène « opening » (le barrage de la mission 1) porte le nom de son issue : m01_barrage_<issue>
    assert d["id"] == f"{d['mission']}_{d['when']}" or (d["when"] == "opening" and d["id"].startswith(f"{d['mission']}_barrage_")) or (d["when"] == "scene" and d["id"].startswith(f"{d['mission']}_scene_"))
    assert d["mission"] in MISSIONS
    if d["when"] == "intro":
        assert d.get("title") and d.get("subtitle"), "l'introduction a un carton de titre"
    if d["when"] in ("bridge", "epilogue"):
        assert d.get("title") and d.get("subtitle"), "la scène de liaison a un carton (« À suivre… », chapitre suivant)"
    total = sum(s["dur"] for s in d["shots"])
    assert total <= {"intro": 24, "epilogue": 24, "scene": 26, "radio": 20}.get(d["when"], 14), f"trop longue : {total:.1f} s"
    assert any("caption" in s for s in d["shots"]), "au moins une légende (accessibilité : rien ne passe que par l'image)"


@pytest.mark.parametrize("path", FILES, ids=lambda p: p.stem)
def test_lieux_existent_et_appartiennent_a_la_mission(path):
    d = load(path)
    for s in d["shots"]:
        refs = [s["cam"], s["look"]] + [s[k] for k in ("cam_to", "look_to") if k in s]
        for r in refs:
            if d.get("studio"):
                assert r["at"] in STUDIO, f"scène au studio : {r['at']} n'est pas une ancre du studio"
                continue
            assert r["at"] in POIS or r["at"] in DYNAMIQUES, f"POI inconnu : {r['at']}"
            ok_missions = [d["mission"]] + (["m0%d" % (int(d["mission"][1:]) + 1)] if d["when"] == "bridge" else [])   # la liaison peut montrer les lieux de la suite
            if r["at"] in DYNAMIQUES or (d["mission"], d["when"], r["at"]) in DECOR_D_INTRO:
                continue
            assert any(m.startswith(k) for m in POIS[r["at"]].get("missions", []) for k in ok_missions) or r["at"] in _lieux_de_jeu(d["mission"]), f"{r['at']} n'est pas un lieu de {ok_missions}"
        if "cam_to" in s:
            assert s["cam_to"]["at"] == s["cam"]["at"], "le travelling reste autour d'un même lieu"
        # La caméra ne se pose jamais dans le sol et ne regarde pas son propre point.
        assert s["cam"]["off"][1] >= 1.0 or s["cam"]["off"][1] > s["look"]["off"][1] + 0.5      # sous le point d'ancrage : seulement pour un sujet encore plus bas (m22 : la rue en contrebas)


@pytest.mark.parametrize("path", FILES, ids=lambda p: p.stem)
def test_fiction_et_langue(path):
    d = load(path)
    texte = " ".join([d.get("title", ""), d.get("subtitle", "")] + [s.get("caption", {}).get("text", "") for s in d["shots"]])
    assert not re.search(r"subaru|renault|peugeot|citro[eë]n|leclerc|carrefour|google|gta", texte, re.I)
    for s in d["shots"]:
        c = s.get("caption")
        if c:
            assert c["text"].strip() and c["who"].strip()
            assert c["text"][0].isupper() or c["text"][0] in "«…♪"


def test_copie_dans_godot():
    """game/assets/cinematics doit être une copie exacte de narrative/cinematics (make city)."""
    for src in FILES:
        dst = ROOT / "game/assets/cinematics" / src.name
        assert dst.exists() and dst.read_bytes() == src.read_bytes(), f"{src.name} : lancer make city"


def test_export_inclut_les_cinematiques():
    cfg = (ROOT / "game/export_presets.cfg").read_text(encoding="utf-8")
    assert cfg.count("assets/cinematics/*.json") >= 2, "les cinématiques doivent être exportées (Windows et macOS)"
