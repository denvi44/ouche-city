# 09 — Recettes

**Ajouter une mission** : JSON `missions/mNN_*.json` (schéma) → `mission_mNN.gd` (hérite `MissionBase`, tout l'état côté serveur) → ajouter l'id à `MISSION_IDS` (`world.gd`) → lieux dans `gis/fiction.py` (labels + `lieux_missionNN`, appeler dans `build.py`) → `make gis` → dialogue Yarn → cinématiques intro/done/failed → rôles `CompanionBrain` → tests flow/companions/online → audit feasibility → décision `docs/decisions/`.
**Ajouter un POI** : label dans `fiction.py`, fonction de placement déterministe, champ `prop` autorisé dans `poi.schema.json` (bump de version si nouveau), construction dans `city_builder.gd`, test dans `qa/unit/test_contracts.py`.
**Ajouter un édifice** : fonction dans `landmarks.gd`, `facility` dans `LABELS_PUBLICS`, test de nombre de pièces (`run_gdscript_tests.gd`), capture `capture_edifices.gd`.
**Ajouter un son** : `Synth` → `Sfx` → test.
**Ajouter un dialogue** : `.yarn` dans `narrative/dialogues/`, nœud référencé par l'étape.
**Ajouter un plan de drone à l'écran titre** : entrée dans `DroneShots.shots` (orbit / fly / crane, lieu pris dans `poi.json`), test déjà générique (`run_gdscript_tests.gd`), capture `qa/screenshots/capture_titre.gd`. Décision 0018.
**Ajouter une cinématique** : JSON `narrative/cinematics/`, ancré sur un POI, `cinematic_audit`.
**Avant de commit** : `make test`. Ne jamais lancer `make city`/`--import` pendant une régression en cours.

## Ajouter ou modifier une mission bonus (10 et suivantes)
1. Dans `tools/gen_bonus_missions.py`, ajoute un appel `add(key="mNN", slug=…, title=…, sub=…, hero=…, summary=…, roles=…, spawn=at(poi, dx, dz), stages=[…], intro=[…], done=[…], failed=[…], lines={…})`.
   Étapes : `collect`, `goto`, `stealth`, `rhythm`, `defend`, `chase`, `shoot` (aides du même nom) ; `pest(...)` pour les PNJ gênants. `lines` doit contenir `intro`, `done`, `failed`,
   `oups`, `repel`, `item`, `catch`, `hit` et un nœud par identifiant d'étape. Locuteurs autorisés : liste de `qa/unit/test_contracts.py::test_dialogues_valides`.
2. Lance la chaîne de génération (voir `10-etat-courant.md`, « Missions bonus ») : générateur, `fit_cameras.gd`, `make city`, `--import`, logos.
3. Ajoute la clé à `qa/integration/bonus_all.sh` et vérifie `pytest qa/unit/test_bonus_missions.py`, `bonus_flow.gd -- --mission=mNN`, `cinematic_audit.gd`.
