# 0022 — Passage de Godot 4.4.1 à 4.7.2-stable

- **Date** : 2026-11-28
- **Statut** : acceptée (propriétaire du projet), remplace la version fixée par la décision 0001

## Contexte

La décision 0001 figeait Godot 4.4.1. Depuis, 4.5 (sept. 2025), 4.6 (janv. 2026) et 4.7 (juin 2026) sont sorties ; la dernière corrective est **4.7.2-stable** (18 août 2026).
La 0001 demandait, avant tout passage en 4.5+, une décision dédiée et des captures avant/après de la scène témoin : c'est l'objet de ce document.

## Ce qui a été vérifié

Guides officiels « Upgrading from Godot 4.4 to 4.5 », « 4.5 to 4.6 », « 4.6 to 4.7 », confrontés au code :

- **API cassées pour GDScript** (renommages, suppressions) : aucune n'est utilisée par le projet (`get_rpc_config`, `JSONRPC.set_scope`, interpolation physique du RenderingServer, OpenXR, TextServer, AudioEffectSpectrumAnalyzer…).
- **Changements de comportement** : sans effet ici. Pas de glow ni de brouillard volumétrique (rendu modifié en 4.6), pas d'AnimationTree / BlendSpace, pas de navigation serveur, pas de Jolt, pas de SoftBody, pas de comparaison `InputEvent.device == 0`. Le seul `duplicate(true)` porte sur un dictionnaire (test unitaire), non concerné.
- **Défauts changés en 4.7** (stretch `canvas_items` / `expand`) : le projet les fixait déjà explicitement.
- **macOS** : minimum relevé à macOS 11 ; le jeu vise macOS 12+, sans impact.
- **Fichiers .tscn** : à partir de 4.6, l'éditeur n'écrit plus `load_steps` et enregistre des identifiants uniques de nœuds. Les fichiers restent lisibles dans les deux sens ; le premier enregistrement d'une scène dans l'éditeur 4.7 produit un gros diff, c'est attendu. Les scènes n'ont **pas** été réécrites en masse (Projet > Outils > Mettre à jour les fichiers du projet) pour garder un diff lisible ; à faire dans un commit dédié si on le souhaite.

## Essais (Mac Apple Silicon, 28 nov. 2026)

- Import headless du projet en 4.7.2 : aucune erreur de script ni de shader.
- `qa/unit/run_gdscript_tests.gd` : 319 tests, 0 échec. Démarrage solo : `mode=SOLO` sans erreur.
- `make test-godot` complet : voir le résultat consigné dans `docs/reprise/10-etat-courant.md`.
- Captures de la scène témoin (`qa/screenshots/capture.sh`, 32 vues, 12 h et 21 h), deux passes en 4.4.1 et deux en 4.7.2 : l'écart 4.4 ↔ 4.7 reste dans le bruit d'une passe à l'autre d'une même version.
  Les seules grosses différences (flaque des lampadaires à 21 h, façades de l'église, place de la foire) apparaissent aussi entre deux passes 4.7, ou entre deux passes 4.4 : `LampLights` ne réaffecte ses 8 lumières que toutes les 0,3 s, et la capture n'attend que 8 images après chaque déplacement de caméra.
  Une sonde isolée (OmniLight `omni_attenuation = 0` sur `toon_sol.gdshader`) donne un rendu identique au pixel près entre 4.4.1 et 4.7.2 : le cel-shading (paliers, seuillage de l'atténuation) n'a pas bougé.

## Décision

Godot **4.7.2-stable**, rendu Forward+ inchangé. La version est inscrite dans :
`game/project.godot` (en-tête et `config/features`), `deploy/unraid/Dockerfile` et `server/Dockerfile` (`ARG GODOT_VERSION`), `.github/workflows/ci.yml` (GitHub abandonné, gardé cohérent).

## Conséquences

- Builder Unraid : il faut reconstruire l'image (`docker compose up -d --build` dans `deploy/unraid/`), qui télécharge Godot 4.7.2 et ses modèles d'export. Le serveur de jeu dédié aussi (`gameserver`). Client et serveur doivent tourner sur la même version (protocole multijoueur).
- Mac : copie durable `/Users/vincentdenise/Projets/outils/Godot-4.7.2.app` ; l'ancienne `Godot.app` (4.4.1) est gardée pour revenir en arrière.
- Retour arrière : rétablir 4.4.1-stable aux quatre endroits ci-dessus ; tant que les scènes n'ont pas été réenregistrées en 4.7, rien d'autre à faire.
- Pistes ouvertes par 4.5+ (non engagées) : stencil buffer pour des contours de décor indépendants du moteur de rendu (cf. 0005), précompilation des shaders (moins de saccades au premier affichage sous Metal).
- Les skills `godot-master` (pack gd-agentic-skills, installé hors dépôt dans `.claude/skills/`) visent 4.7+ : leurs conseils s'appliquent désormais tels quels.
