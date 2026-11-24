# 10 — État courant et passation (à lire en premier si tu reprends au milieu)

**Mis à jour le 24 novembre 2026.** Branche `claude/blissful-meitner-cywnil`. Ce fichier est tenu à jour à chaque lot de travail : si tu reprends, mets-le à jour toi aussi avant de t'arrêter.

## Où j'en suis exactement
1. **Missions 1 à 28 jouables.** 1 à 9 : scripts dédiés (`mission_m0N.gd`). 17 : script dédié (`missions/mission_m17.gd`, stade, buvette). **10 à 16 et 18 à 28 : moteur générique
   piloté par les données** (`game/scripts/world/missions/mission_generic.gd`), un bloc `gameplay` par mission dans `missions/mNN_*.json` (voir « Missions bonus » ci-dessous).
2. **Joueurs testeurs (bots)** : mission 1 complète au volant (`qa/playtest/m01_playtest.gd`, argent, 22/24 bouteilles), mission 17 (`qa/playtest/m17_playtest.gd`),
   missions bonus par un joueur « logique » qui se téléporte et appuie sur E au bon moment (`qa/integration/bonus_flow.gd`, `bonus_all.sh` : 18/18 OK).
3. **Correctif récent** : la camionnette de la mission 1 démarrait à contre-sens de l'itinéraire (cap·route −0,97, demi-tour impossible en rue étroite). `MissionM01._build_hazards`
   l'oriente maintenant vers la route au démarrage (si personne n'est au volant).
4. **À faire ensuite** (dans l'ordre) : voir « Prochaines étapes conseillées ».

## Missions bonus 10 à 28 (moteur générique) — comment ça marche
- **Source de vérité : `tools/gen_bonus_missions.py`** (spécifications Python : lieux, étapes, répliques, cinématiques). Il écrit `missions/mNN_*.json`, `narrative/dialogues/mNN_*.yarn`,
  `narrative/cinematics/mNN_{intro,done,failed}.json`, le bloc `EXTRA` de `game/scripts/world/mission_registry.gd` et `tools/bonus_missions.json`.
  **Ne modifie pas ces fichiers à la main : modifie le générateur puis régénère.**
- Chaîne complète après une modification :
  1. `venv/bin/python3 tools/gen_bonus_missions.py` (shapely requis) — recale chaque lieu sur un sol libre (hors bâtiment et hors eau, d'après `gis/out/tiles`).
  2. `godot --headless --fixed-fps 60 --path game -s ../tools/fit_cameras.gd` — recale les caméras des cinématiques sur des plans dégagés avec la vraie physique (même critère que `cinematic_audit`).
  3. `make city` (copie dans `game/assets/`), puis `godot --headless --path game --import`.
  4. Logos : `PY=venv/bin/python3 sh tools/gen_bonus_logos.sh` (polices Impact + Brush Script de macOS ; `tools/make_logo.py`).
  5. Tests : `pytest qa/unit` (dont `test_bonus_missions.py`), `run_generic_tests.gd`, `GODOT=… sh qa/integration/bonus_all.sh`, `cinematic_audit.gd`.
- Genres d'étapes (`kind`) : `collect` (prendre/livrer, `deliver` = porter un objet à la fois), `goto` (points dans l'ordre), `stealth` (gardes à cône de vision, jauge d'alerte,
  100 % = une faute), `rhythm` (E au tempo : `beats`, `period`, `window`), `defend` (PNJ qui avancent vers une cible : E les repousse ; `max_leaks`), `chase` (attraper des PNJ qui fuient),
  `shoot` (tirer quand la cible passe au repère). Toute étape peut porter des `pests` (PNJ gênants : `mistake`, `leak`, `alert`, `repel` vrai/faux).
- Médailles : `medals.gold.mistakes` et `.time` (part du temps total des étapes), `silver.mistakes` ; `max_mistakes` = échec au-delà. Temps écoulé = échec (sauf `defend` réussi).
- Lieux = `{"poi": id, "off": [dx, dz]}` relatifs à un POI existant ; **aucun nouveau POI** (les cinématiques bonus ont le droit d'ancrer sur les POI cités par leur gameplay :
  règle dans `qa/unit/test_cinematics.py::_lieux_de_jeu`).
- Visuels : objets = caisses colorées + nom flottant ; PNJ = `CharacterModel` coloré + nom ; gardes = cône rouge au sol ; objectif = colonne lumineuse. Rien de spécifique par mission.

## Limites honnêtes (missions bonus)
- Gameplay **arcade et générique** : pas de décor propre à chaque mission (sauf le stade, déjà là pour la 17), pas d'animation dédiée (slip, vache qui tire, fronde…), pas de musique dédiée.
  C'est le prochain chantier si le propriétaire veut aller plus loin mission par mission (le doc `docs/missions-supplementaires.md` décrit l'ambition complète).
- Les gardes voient **à travers les murs** (cône 2D sans lancer de rayon) ; les PNJ marchent en ligne droite (pas de navigation).
- Le bot `bonus_flow.gd` se **téléporte** : il valide la logique et la fin de mission, pas la difficulté réelle à pied. La faisabilité à pied est vérifiée par le calcul
  (`test_bonus_missions.py::test_faisable_a_pied`, marche à 4,2 m/s, marge 15 %). Aucun humain n'a encore joué ces missions.
- Compagnons IA : ils guident (mode par défaut) mais ne savent pas faire les tâches des missions bonus (`companion_roles()` vide).
- Logos générés automatiquement (titre Impact + sous-titre néon Brush Script) ; le propriétaire a fourni à la main ceux des missions 1 à 8.

## Dépôts, builds, droits
- GitHub `denvi44/ouche-city` (CI GitHub Actions) et **Gitea** sur le serveur Unraid du propriétaire (`http://192.168.1.28:3001`, SSH port 2222, remote `gitea`).
  Le builder Unraid interroge Gitea toutes les 5 min et publie les zips Windows/macOS sur `http://192.168.1.28:8080`.
- Pousser sur Gitea : clé dédiée `~/.ssh/id_ed25519_gitea` (`git config --local core.sshCommand "ssh -i ~/.ssh/id_ed25519_gitea -o IdentitiesOnly=yes"`). Ne jamais demander de mot de passe ni de jeton.
- Bug signalé non reproduit : « Entrée à la fin de la mission 1 ferme le jeu » (build exportée). Il faut le `godot.log` du joueur.

## Chiffres de contrôle (24 novembre 2026)
pytest 491 ; tests GDScript des missions bonus 12 ; `bonus_all.sh` 18/18 ; `cinematic_audit` sans échec (missions 1 à 9, 17, 10 à 28) ; audit de faisabilité m01 à m09 OK
(m01 742/1110 s, m04 la plus serrée : marge 10 %) ; bot m01 : 602/1110 s, argent, 3/3 checkpoints dans le bon sens.

## Pièges rencontrés (lis avant de toucher)
1. **Ne jamais éditer `game/`, lancer `make city` ou `--import` pendant que `make test` tourne** ; pour comparer deux états : `git worktree add --detach /tmp/wt_xxx <commit>`.
2. **Une erreur de compilation GDScript n'affiche pas « ÉCHEC »** : vérifie toujours la ligne finale (« N tests, 0 échec(s) », « --- … : OK ») et cherche `SCRIPT ERROR` / `Compile Error`.
3. Les scripts lancés avec `-s` ne compilent pas les identifiants d'autoload (`Settings`, `Net`, `Progress`) **ni les `class_name` qui en dépendent** (`MissionGeneric`, `MissionM17`…) :
   passe par `load("res://…")` ou compare `get_script().resource_path`. Sinon Godot plante (signal 11) au lieu d'afficher une erreur claire.
4. Régénérer les données SIG = `python3 -m gis.build` puis `make city`, puis **tout retester** ; puis relancer `tools/gen_bonus_missions.py` et `tools/fit_cameras.gd` (les lieux et caméras bonus dépendent des tuiles).
5. Types GDScript : `var x := tableau[i]` exige un type explicite ; `var s := world.get_world_3d().direct_space_state` aussi.
6. macOS : `sed -i ''` (et non `sed -i`) ; le python système n'a pas shapely : utilise le venv.
7. Les bots de conduite : la camionnette doit démarrer dans le sens de l'itinéraire (sinon demi-tour impossible) ; l'audit met `player.collision_mask = 1` pour ignorer le mobilier.
8. Les captures demandent Vulkan (voir `03`).

## Prochaines étapes conseillées (dans l'ordre)
1. Pousser sur Gitea et vérifier la build Unraid (zips Windows et macOS) ; faire jouer une mission bonus au propriétaire et recueillir ses retours.
2. Donner à chaque mission bonus son identité : décors dédiés (stand du jury, fronde entre deux tilleuls, aire de pique-nique, food-trucks…), animations (`CharacterModel.play_wedgie`
   existe déjà pour la 14), musiques, compagnons qui tiennent un rôle (`companion_roles`).
3. Gardes : ligne de vue réelle (rayon physique) et accroupissement ; PNJ : navigation sur `RoadNav`.
4. Bots « à pied » (comme `m01_playtest`) pour 2 ou 3 missions bonus représentatives (une infiltration, une défense, un rythme) pour mesurer la difficulté réelle.
5. Reste du backlog : `08-backlog.md`.
