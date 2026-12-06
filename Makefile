# Frouch City — commandes de production (agent 10).
GODOT ?= godot
PY ?= python3
## NET=0 (par défaut) saute les tests réseau multijoueur (2 joueurs, conduite en ligne, missions en ligne) : multijoueur hors périmètre pour l'instant (5 déc. 2026).
## `make test NET=1` les relance. Défaut à 0 pour que le builder Unraid les saute même avec une ancienne image Docker (build-loop.sh y est copié).
NET ?= 0
NETRUN := $(if $(filter 0,$(NET)),echo "test réseau ignoré (NET=0) :",)

.PHONY: packs veg calva gis gis-fetch city test test-py test-godot screenshots server capture-titre

## Télécharge les données ouvertes (réseau requis) : IGN puis OSM si joignable.
gis-fetch:
	$(PY) -m gis.fetch_ign
	-$(PY) -m gis.fetch

## Génère les tuiles depuis le cache, puis les importe dans le projet Godot.
gis:
	$(PY) -m gis.build
	$(MAKE) city

## Copie les sorties du cartographe dans le projet Godot (res://assets/city), sans retouche.
city:
	rm -rf game/assets/city && mkdir -p game/assets/city
	cp -r gis/out/tiles gis/out/poi.json gis/out/road_graph.json gis/out/manifest.json game/assets/city/
	cp gis/out/pack_vegetation.json game/assets/city/
	rm -rf game/assets/missions && mkdir -p game/assets/missions && cp missions/*.json game/assets/missions/
	rm -rf game/assets/annexes && mkdir -p game/assets/annexes && cp missions/annexes/*.json game/assets/annexes/
	rm -rf game/assets/dialogues && mkdir -p game/assets/dialogues && cp narrative/dialogues/*.yarn game/assets/dialogues/
	rm -rf game/assets/cinematics && mkdir -p game/assets/cinematics && cp narrative/cinematics/*.json game/assets/cinematics/

## Cachettes des 100 bouteilles de calva (annexe) : à relancer si la carte change ; puis `make city`.
calva:
	$(PY) tools/plan_calva.py

## Plan de la végétation des packs (positions seulement, aucun asset) : à relancer si la carte change ; puis `make city`.
veg:
	$(PY) tools/plan_vegetation.py

## Packs privés (licence EmacEArt : pas de redistribution) : copiés depuis le dépôt Gitea privé `ouche-city-packs` cloné à côté de ce dépôt ; absents = le jeu se construit sans eux.
packs:
	@if [ -d ../ouche-city-packs ]; then mkdir -p game/assets/packs_privees && rsync -a --delete --exclude project.godot --exclude .git --exclude README.md --exclude Scenes --exclude Prefabs --exclude Documentation --exclude '*.import' --exclude icon.svg --exclude StylizedProceduralSky ../ouche-city-packs/ game/assets/packs_privees/ && echo "packs privés copiés dans game/assets/packs_privees"; else echo "../ouche-city-packs absent : build sans les packs privés"; fi

test: test-py test-godot

test-py:
	$(PY) -m pytest -q qa/unit

test-godot:
	$(GODOT) --headless --path game --import >/dev/null 2>&1 || true
	$(GODOT) --headless --path game -s ../qa/unit/run_gdscript_tests.gd
	$(NETRUN) bash qa/integration/two_players.sh || bash qa/integration/two_players.sh
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m01_flow.gd -- --no-companions || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m01_flow.gd -- --no-companions
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/companion_flow.gd -- --sec=600 --need=4 || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/companion_flow.gd -- --sec=600 --need=4
	$(NETRUN) bash qa/integration/drive_online.sh || bash qa/integration/drive_online.sh
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m02_flow.gd -- --mission=m02 --no-companions || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m02_flow.gd -- --mission=m02 --no-companions
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m02_companions.gd -- --mission=m02 || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m02_companions.gd -- --mission=m02
	$(NETRUN) bash qa/integration/m02_online.sh || bash qa/integration/m02_online.sh
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m03_flow.gd -- --mission=m03 --no-companions || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m03_flow.gd -- --mission=m03 --no-companions
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m03_companions.gd -- --mission=m03 || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m03_companions.gd -- --mission=m03
	$(NETRUN) bash qa/integration/m03_online.sh || bash qa/integration/m03_online.sh
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/stage_walk_audit.gd || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/stage_walk_audit.gd
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m04_flow.gd -- --mission=m04 --no-companions || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m04_flow.gd -- --mission=m04 --no-companions
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m04_companions.gd -- --mission=m04 || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m04_companions.gd -- --mission=m04
	$(NETRUN) bash qa/integration/m04_online.sh || bash qa/integration/m04_online.sh
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m05_flow.gd -- --mission=m05 --no-companions || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m05_flow.gd -- --mission=m05 --no-companions
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m05_companions.gd -- --mission=m05 || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m05_companions.gd -- --mission=m05
	$(NETRUN) bash qa/integration/m05_online.sh || bash qa/integration/m05_online.sh
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m06_flow.gd -- --mission=m06 --no-companions || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m06_flow.gd -- --mission=m06 --no-companions
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m06_companions.gd -- --mission=m06 || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m06_companions.gd -- --mission=m06
	$(NETRUN) bash qa/integration/m06_online.sh || bash qa/integration/m06_online.sh
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m07_flow.gd -- --mission=m07 --no-companions || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m07_flow.gd -- --mission=m07 --no-companions
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m07_companions.gd -- --mission=m07 || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m07_companions.gd -- --mission=m07
	$(NETRUN) bash qa/integration/m07_online.sh || bash qa/integration/m07_online.sh
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m08_flow.gd -- --mission=m08 --no-companions || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m08_flow.gd -- --mission=m08 --no-companions
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m08_companions.gd -- --mission=m08 || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m08_companions.gd -- --mission=m08
	$(NETRUN) bash qa/integration/m08_online.sh || bash qa/integration/m08_online.sh
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m09_flow.gd -- --mission=m09 --no-companions || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m09_flow.gd -- --mission=m09 --no-companions
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m09_companions.gd -- --mission=m09 || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m09_companions.gd -- --mission=m09
	$(NETRUN) bash qa/integration/m09_online.sh || bash qa/integration/m09_online.sh
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/hud_audit.gd || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/hud_audit.gd
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/chain_audit.gd || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/chain_audit.gd
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/after_mission_audit.gd || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/after_mission_audit.gd
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m17_flow.gd -- --mission=m17 --no-companions || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m17_flow.gd -- --mission=m17 --no-companions
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m21_flow.gd -- --mission=m21 --no-companions || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m21_flow.gd -- --mission=m21 --no-companions
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m23_flow.gd || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m23_flow.gd
	$(GODOT) --headless --path game -s ../qa/unit/run_stealth_tests.gd
	$(GODOT) --headless --path game -s ../qa/unit/run_m21_tests.gd
	$(GODOT) --headless --path game -s ../qa/unit/run_stade_tests.gd
	$(GODOT) --headless --path game -s ../qa/unit/run_m17_tests.gd
	$(GODOT) --headless --path game -s ../qa/unit/run_generic_tests.gd
	GODOT=$(GODOT) sh qa/integration/bonus_all.sh || GODOT=$(GODOT) sh qa/integration/bonus_all.sh
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m11_circuit.gd -- --mission=m11 --no-companions || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/m11_circuit.gd -- --mission=m11 --no-companions
	GODOT=$(GODOT) sh qa/integration/npc_walls_all.sh || GODOT=$(GODOT) sh qa/integration/npc_walls_all.sh
	GODOT=$(GODOT) sh qa/integration/facing_all.sh || GODOT=$(GODOT) sh qa/integration/facing_all.sh
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/movement_audit.gd || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/movement_audit.gd
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/vehicle_slope_audit.gd || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/vehicle_slope_audit.gd
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/focus_audit.gd || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/focus_audit.gd
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/poi_orphans_audit.gd
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/solidity_audit.gd -- --mission=m01 --no-companions
	$(GODOT) --headless --path game -s ../qa/integration/controls_audit.gd
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/cinematic_audit.gd || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/cinematic_audit.gd
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/cinematic_overlap_audit.gd
	$(GODOT) --headless --path game -s ../qa/integration/menu_save_audit.gd -- --save=/tmp/frouch_menu_test.json
	$(GODOT) --headless --path game -s ../qa/integration/landmarks_audit.gd
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/guide_mode.gd || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/guide_mode.gd
	$(GODOT) --headless --path game -s ../qa/integration/props_audit.gd
	$(GODOT) --headless --path game -s ../qa/integration/parking_audit.gd
	$(GODOT) --headless --path game -s ../qa/integration/site_audit.gd
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/ambient_audit.gd || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/ambient_audit.gd
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/hero_audit.gd || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/integration/hero_audit.gd
	$(GODOT) --headless --path game -s ../qa/integration/roads_cover_audit.gd
	$(GODOT) --headless --path game -s ../qa/integration/island_audit.gd
	$(GODOT) --headless --fixed-fps 60 --path game -s ../qa/feasibility/audit.gd || $(GODOT) --headless --fixed-fps 60 --path game -s ../qa/feasibility/audit.gd

## Captures 1920×1080 de la scène témoin (GPU conseillé ; sinon rendu Compatibility).
screenshots:
	bash qa/screenshots/capture.sh

server:
	docker build -f server/Dockerfile -t frouch-city-server .

## Écran titre : un cadre par plan de drone (Vulkan requis ; sans écran : xvfb-run -a godot --rendering-driver vulkan …).
capture-titre:
	$(GODOT) --path game -s ../qa/screenshots/capture_titre.gd -- --out=qa/screenshots/out/titre
