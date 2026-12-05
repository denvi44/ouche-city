# 10 — État courant et passation (à lire en premier si tu reprends au milieu)

**Mis à jour le 24 novembre 2026.** Branche `claude/blissful-meitner-cywnil`. Ce fichier est tenu à jour à chaque lot de travail : si tu reprends, mets-le à jour toi aussi avant de t'arrêter.

## Où j'en suis exactement
1. **Missions 1 à 30 jouables.** 1 à 9 : scripts dédiés (`mission_m0N.gd`). 17 : script dédié (`missions/mission_m17.gd`, stade, buvette). **10 à 16 et 18 à 30 : moteur générique
   piloté par les données** (`game/scripts/world/missions/mission_generic.gd`), un bloc `gameplay` par mission dans `missions/mNN_*.json` (voir « Missions bonus » ci-dessous).
2. **Joueurs testeurs (bots)** : mission 1 complète au volant (`qa/playtest/m01_playtest.gd`, argent, 22/24 bouteilles), mission 17 (`qa/playtest/m17_playtest.gd`),
   missions bonus par un joueur « logique » qui se téléporte et appuie sur E au bon moment (`qa/integration/bonus_flow.gd`, `bonus_all.sh` : 18/18 OK).
3. **Correctif récent** : la camionnette de la mission 1 démarrait à contre-sens de l'itinéraire (cap·route −0,97, demi-tour impossible en rue étroite). `MissionM01._build_hazards`
   l'oriente maintenant vers la route au démarrage (si personne n'est au volant).
4. **Retours du propriétaire après son premier essai des missions bonus (24 nov. 2026)**, tous traités :
   - **Mission 10** : il n'y avait pas de stand du jury → décor `jury` (auvent rayé, table nappée, bannière « FOIRE AUX FROMAGES », trois jurés **assis** sur des chaises, avec pancartes nominatives).
     `CharacterModel.seated` donne la pose assise ; le dépôt des camemberts est au bout gauche de la table, la présentation au jury face à eux.
   - **Mission 11** : la course se faisait à pied → véhicule de mission `TractorCar` (`game/scripts/player/tractor_car.gd`, 29 km/h de pointe) : E pour monter / descendre, étape `drive: true`.
   - **Enchaînement sans repasser par le menu** : plus de touche Entrée (28/11, décision 0023) : balade libre puis point de rendez-vous de la mission suivante, à pied, en voiture ou en vol pour l'oie ; « Continuer » du menu enchaîne aussi sur les missions bonus.
5. **PNJ sans murs** (retour du propriétaire : « l'espion breton passe à travers des murs ») : tous les PNJ du moteur générique (nuisibles, gardes, fuyards, cible de tir) contournent désormais
   les bâtiments ET les obstacles physiques du monde. `game/scripts/ai/wall_grid.gd` (contours des bâtiments de la carte en grille de 40 m + sonde physique `_occupied`, sphère de 0,35 m à hauteur de corps) ;
   `MissionGeneric._walk` suit un itinéraire par les rues (`RoadNav`) recalculé chaque seconde et ne fait jamais un pas dans un mur (`WallGrid.step` longe le mur) ; `_legs` contourne les trajets de gardes et de tir ;
   les gardes ne voient plus à travers un mur ; pas de contact d'un nuisible à travers un mur. Contrôle : `qa/integration/npc_walls_audit.gd` (`npc_walls_all.sh`, 19 missions) — il échoue avec l'ancien
   déplacement en ligne droite (7 trajets sur 10 traversaient un mur sur la mission 10) et passe avec le nouveau.
   **Sens de marche** : `qa/integration/facing_audit.gd` mesure si le visage regarde dans le sens du déplacement ; il a trouvé que les PNJ du moteur générique marchaient de dos (le visage d'un `CharacterModel`
   regarde -Z alors que le nœud tourne de `f` vers +Z) : modèle tourné de π dans `_make_ent_node`. Le `GooseModel` est modelé tête vers +Z (le test le sait). Les joueurs et compagnons étaient déjà corrects.
6. **Mission 29 « La cave de la carrière »** (demande du propriétaire : une mission avec la distillerie et la carrière) : cour de la distillerie (`usine_calva`, deux contrôleurs à cône de vision + un flaireur qui suit),
   fût de 1987 à porter à pied (≈ 780 m à travers le village) jusqu'à la cave d'affinage au fond de la carrière (`carriere_pierres`, décor `cave` : portail de pierre, lanternes, racks de fûts, enseigne), puis défense de la
   cave contre les contrôleurs et trinquer au tempo avec l'Inspectrice. Les objets peuvent avoir une forme (`"shape": "fut"` = tonneau). Bot de marche réel : `qa/playtest/m29_playtest.gd` (178 s sur 470 s).
   La carrière n'est reliée à aucune route (rampe côté ouest, cuvette de 14° de pente) : pas de véhicule pour cette mission.
7. **Eau « toon »** (pack Renka, MIT) : `game/shaders/eau_toon.gdshader` (mousse cellulaire, mousse de rive par le tampon de profondeur, bandes de couleur), paramètres de notre palette dans `game/assets/materials/eau.tres`
   (utilisé par tous les plans d'eau des tuiles). `CityBuilder.water_disc(rayon)` dessine la mare des oies (lit creusé, mousse de rive). La mare de la carrière a été supprimée à la demande du propriétaire (un disque d'eau posé à même le sol serait tout blanc : pas de profondeur). Rendu Forward+ (le tampon de profondeur est lu) ; la texture d'écran du shader d'origine a été retirée (copie coûteuse inutile). Licence : `LICENSES/MIT-RenkaToonWater.txt` + `ATTRIBUTIONS.md`.
8. **Autorail diesel** (retour du propriétaire : « un train plus réaliste, comme un TER à combustible ») : `PropKit.train()` refait en autorail régional de fiction (trois caisses de 17,6 m, cabine aux deux bouts,
   nez orange, caisse bleue, filet jaune, toit gris avec échappements et grilles de radiateur, réservoir de gazole, bogies sur les rails, pomme rouge en logo ; **aucune marque réelle**, pas de « SNCF » ni de « TER »).
   Mêmes dimensions que l'ancien train (nez à +9,2 m : `MissionM08._place_train` en dépend) ; testé dans `run_gdscript_tests.gd`. **Piège PropKit** : ne jamais mélanger `add_box` et `add_rbox` dans la même couleur
   (la pièce chanfreinée disparaît à la fusion) : donner une teinte à part. Pancartes des oies : texte mis à l'échelle de la planche (`MissionM08.sign_text_scale`, testé). Mare de la carrière supprimée.
9. **Mission 30 « Assaut Poul(allié) »** (idée du propriétaire : le nouveau maire inaugure une usine de fast fashion, Mémé Odette envoie ses oies larguer une pluie de fientes qui la fait fondre ; avant, les oies mangent du camembert ;
   elles marchent d'abord puis décollent en formation de guerre aérienne ; des poules alliées donnent l'assaut au sol). Joueurs = oies (`avatar: "oie"` dans le registre, comme la 8). Nouveautés du moteur générique :
   - **Vol** : `Player.flying` / `fly_y` (`_simulate_flight`) : altitude fixe, gauche/droite = virage, avant/arrière = vitesse, aucune collision, caméra qui se range derrière ; `GooseModel.flying` (ailes grandes ouvertes). Répliqué par `data.flying` / `fly_y` / `fly_face` (`_apply_flight`) ;
     les compagnons IA disparaissent pendant le vol (la formation les remplace).
   - **Formation** : `gameplay.flock` {n, at} → `data.flock` : au sol les oies suivent le chef, en vol elles se rangent en V (`_tick_flock`) ; affichage `_refresh_flock`.
   - **Étapes** `takeoff` (piste d'envol, E décolle ; `heading_to` donne le cap) et `bombing` (E = salve : une fiente du chef + une par oie de la formation, gravité, impacts dans le rectangle `target` ; `allies` = poules à pied, `bonus` impacts chacune ; `need` impacts) ;
     entités `drop`, `splat`, `ally` ; objets `shape: "camembert"` ; nuisibles `shape: "poule"` (`PropKit.hen`).
   - **Décors** `fabrique` (usine VITEFRINGUE : halle, enseigne, cheminées, estrade, ruban, maire et invités ; **fond** quand `data.melt` monte : `Corps` s'affaisse, `Nappe` verte, `Flaque`) et `pnj` (personnage immobile).
   Tests : `bonus_flow.gd` gère `takeoff`/`bombing` (le bot attend sa formation avant de larguer) ; `test_assaut_poul_allie_m30` ; murs et sens de marche OK. **Non vérifié** : le pilotage au clavier/manette en conditions réelles (le bot ne pilote pas), et la jouabilité en ligne à plusieurs.
10. **Décision du propriétaire (24 nov. 2026) : on garde les personnages procéduraux cartoon** (`CharacterModel`, `GooseModel`) ; pas de migration vers le mannequin de la Universal Animation Library (essai de rendu fait : squelette de 53 os à 1,83 m, habillage par région d'os avec le shader toon et les contours du jeu
    fonctionnait, mais le style est trop athlétique). Ne pas relancer ce chantier sans nouvel accord.
11. **Mentions IGN retirées à l'écran** (demande du propriétaire : la carte du jeu ne correspond plus au résultat) : le crédit du HUD n'affiche plus « Source : IGN » et le README ne cite plus l'IGN. **On garde** `LICENSES/ATTRIBUTIONS.md` et le champ `attribution`
    des JSON de la ville (métadonnées) : tant que les bâtiments, routes et le relief du jeu viennent des données IGN (Licence Ouverte Etalab 2.0), la licence impose de citer la source. À supprimer seulement si la carte est entièrement remplacée.
12. **Végétation des packs** (demande du propriétaire) : `tools/plan_vegetation.py` calcule des positions (`gis/out/pack_vegetation.json`, `make veg` puis `make city`) : touffes d'herbe, pierres, champignons sur le sol libre, haies de bocage (buissons) et clôtures de bois le long des routes
    de campagne (plus de 16 m de tout bâtiment), clôtures de verger, arbres tordus/mousses/roches au bord des plans d'eau et de la mare des oies. `PackVegetation` (`game/scripts/world/pack_vegetation.gd`) les instancie en `MultiMesh` par carreaux de 50 m avec portée de visibilité ;
    shader `toon_atlas.gdshader` + contour du jeu. **Sans les packs** (`make packs`, dépôt privé) la ville garde sa végétation d'origine. Test : `qa/unit/test_pack_vegetation.py` (rien dans bâtiment/chaussée/eau, budget d'instances, déterminisme).
13. **Musique et radio** (demandes du propriétaire) : la musique de mission démarre à bas niveau pendant la cinématique d'introduction et monte quand le jeu reprend la main (`Sfx._process`, `music_target_db`, testé) ; **retirés** : « mettre sa propre musique »
    (dossier utilisateur, bouton et réglage), **la radio des véhicules** (touches R/T, tableau de bord, valse synthétisée) ; restent les musiques livrées (`game/assets/musique_perso/`, voir `docs/musiques-perso.md`). Les actions `radio_toggle` et `radio_next` n'existent plus.
14. **À faire ensuite** (dans l'ordre) : voir « Prochaines étapes conseillées ».

## Missions bonus 10 à 29 (moteur générique) — comment ça marche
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
- **Décor propre à une mission** : `gameplay.decor` = liste de `{"kind": "jury", "at": lieu, "yaw": degrés, …}` construits à l'identique chez tous les pairs (`MissionGeneric._make_decor`, pour l'instant seul `jury` existe ;
  ajouter un genre = une branche de `_make_decor`). Le générateur pose le décor avec `zone()` (disque de 4,4 m sans bâtiment, eau ni route, presque plat) et `stand()`.
- **Véhicule de mission** : `gameplay.vehicle` = `{"kind": "tractor", "at": lieu, "yaw": degrés, "label": …}` ; le véhicule s'appelle « Van » sur tous les pairs et devient `world.van` / `player.vehicle`.
  Une étape `"drive": true` (genre `goto` seulement) permet de monter (E, à moins de 4,5 m) ; E redescend ; changer d'étape ou finir la mission fait descendre le conducteur. Le conducteur est répliqué par `data.driver`.
  Les balises d'une course doivent être sur des **rues assez larges** (couloir libre ≥ 4,8 m) : `route_large()` du générateur calcule l'itinéraire, **refuse de générer** si une balise est inatteignable et écrit
  `qa/playtest/m11_route.json` (utilisé par `qa/playtest/m11_playtest.gd`, bot qui conduit pour de vrai : 133 s sur 220 s). Pour placer un point sur une route : `sur_axe(poi, dx, dz)`.
- Visuels : objets = caisses colorées + nom flottant ; PNJ = `CharacterModel` coloré + nom ; gardes = cône rouge au sol ; objectif = colonne lumineuse. Rien de spécifique par mission.

## Limites honnêtes (missions bonus)
- Gameplay **arcade et générique** : décor propre seulement pour la 10 (stand du jury), la 11 (tracteur) et le stade de la 17, pas d'animation dédiée (slip, vache qui tire, fronde…), pas de musique dédiée.
  C'est le prochain chantier si le propriétaire veut aller plus loin mission par mission (le doc `docs/missions-supplementaires.md` décrit l'ambition complète).
- Les PNJ contournent les murs (voir plus haut) mais ne s'asseyent ni ne s'animent : ce sont des mannequins colorés qui glissent ; les gardes voient à travers les clôtures (seuls les bâtiments de la carte bloquent leur vue).
- Le bot `bonus_flow.gd` se **téléporte** : il valide la logique et la fin de mission, pas la difficulté réelle à pied. La faisabilité à pied est vérifiée par le calcul
  (`test_bonus_missions.py::test_faisable_a_pied`, marche à 4,2 m/s, marge 15 %). Aucun humain n'a encore joué ces missions.
- Compagnons IA : désactivés par défaut (réglage « compagnons_aident », menu pause) ; activés, ils suivent le joueur et tiennent leurs rôles (les missions bonus n'ont pas de `companion_roles()`). Plus aucun nom flottant au-dessus des personnages (sauf les autres joueurs en ligne).
- Logos générés automatiquement (titre Impact + sous-titre néon Brush Script) ; le propriétaire a fourni à la main ceux des missions 1 à 8.

## Packs d'assets du propriétaire (licences) — ne rien commiter sans lire ce paragraphe
Fournis dans `~/Downloads/musique_jeu/` : **MIT** (commitables avec mention dans `LICENSES/ATTRIBUTIONS.md`) : Low Poly Terrain Builder, Renka Stylized Toon Water (rochers de Quaternius en CC0) ;
**CC0** : Universal Animation Library (squelette humanoïde : nos personnages sont procéduraux, pas squelettes) ; **EmacEArt (redistribution interdite)** : Swamp Remake, Stylized Procedural Sky.
Les packs EmacEArt vivent dans le dépôt Gitea **privé** `ouche-city-packs` (cloné à côté de ce dépôt : `~/Projets/ouche-city-packs`), copiés dans `game/assets/packs_privees/` par `make packs` (ignoré par git, jamais sur GitHub).
Le code doit tester leur présence (`FileAccess.file_exists` / `ResourceLoader.exists`) et avoir un repli : la CI GitHub construit sans eux. Le builder Unraid doit faire `make packs` avant l'export.
Décor de détail du pack Swamp Remake (plan `tools/plan_vegetation.py`, catégories `branche`, `racine`, `caillou`, `planche`, `pieu`, `pomme` : branches et racines en sous-bois, cailloux au bord des champs, planches au bord de l'eau, piquets et pommes tombées dans les vergers). Non utilisés : les `EA_Swamp_Wall` (falaises de 10 à 30 m, trop grosses sans mise en scène), lianes, îlots, UAL (personnages restés cartoon).

## Dépôts, builds, droits
- **Multijoueur hors périmètre (5 déc. 2026, décision du propriétaire)** : le builder lance `make test NET=0`, qui saute les tests réseau (`two_players`, `drive_online`, `mNN_online`). En local, `make test` les lance toujours ; `make test NET=0` pour faire comme le builder. Problème connu laissé de côté : sur machine lente, le délai ENet par défaut (5 s) éjecte un client pendant la construction du monde (correctif testé : `set_timeout(32, 15000, 60000)` sur les pairs ENet, commit d7666e5 de la branche `claude/project-thread-zhwov6`, non fusionné).
- **Godot 4.7.2 (28 nov. 2026, décision 0022)** : migration faite sur la branche `claude/project-thread-zhwov6` (pas encore sur `claude/blissful-meitner-cywnil`, que surveille le builder). Import sans erreur, 319 tests unitaires et `make test-godot` complet verts en 4.7.2 sur le Mac (34 min), captures 4.4/4.7 identiques au bruit près. Après fusion : `docker compose up -d --build` sur Unraid (builder ET gameserver), sinon le builder reste en 4.4.1. Scènes non réenregistrées au format 4.6+ (gros diff au premier enregistrement dans l'éditeur, attendu).
- GitHub `denvi44/ouche-city` (CI GitHub Actions) et **Gitea** sur le serveur Unraid du propriétaire (`http://192.168.1.28:3001`, SSH port 2222, remote `gitea`).
  Le builder Unraid interroge Gitea toutes les 5 min et publie les zips Windows/macOS sur `http://192.168.1.28:8080`.
- **GitHub abandonné (28 nov. 2026)** : GitHub Actions est bloqué par l'abonnement ; on ne pousse plus sur `origin`. Seul le builder Unraid fait foi.
- Builder Unraid (`deploy/unraid/build-loop.sh`) : par build, `STATUS` (ok / echec), `PACKS` (present / absent), `build.log` ; `latest` = dernier build réussi, `last` = dernier build ; seuls les `KEEP_BUILDS` (10) derniers sont gardés ;
  contrôle des exports + démarrage à vide en solo ; build macOS signé ad hoc (`codesign/codesign=1`, signature intégrée de Godot, pas de notarisation). Le script se relance tout seul quand sa version change dans le dépôt ;
  un changement du `Dockerfile` demande toujours `docker compose up -d --build` sur Unraid.
- Pousser sur Gitea : clé dédiée `~/.ssh/id_ed25519_gitea` (`git config --local core.sshCommand "ssh -i ~/.ssh/id_ed25519_gitea -o IdentitiesOnly=yes"`). Ne jamais demander de mot de passe ni de jeton.
- Bug signalé non reproduit : « Entrée à la fin de la mission 1 ferme le jeu » (build exportée). Il faut le `godot.log` du joueur.

## Chiffres de contrôle (24 novembre 2026)
pytest 508 ; tests GDScript des missions bonus 12 ; `bonus_all.sh` 19/19 ; `npc_walls_all.sh` 19/19 (aucun PNJ dans un mur) ; `facing_all.sh` 6/6 (m01, m08, m10, m12, m22, m29 : visage devant) ;
`cinematic_audit` sans échec (missions 1 à 9, 17, 10 à 29) ; audit de faisabilité m01 à m09 OK (m01 742/1110 s, m04 la plus serrée : marge 10 %) ; bots : m01 602/1110 s, m11 (tracteur) 133/220 s, m29 (marche) 178/470 s.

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
1. Faire rejouer les missions 10 et 11 au propriétaire ; recueillir ses retours sur les autres missions bonus (un retour = un décor ou un véhicule manquant, comme pour la 10 et la 11).
2. Donner à chaque mission bonus son identité : décors dédiés (stand du jury, fronde entre deux tilleuls, aire de pique-nique, food-trucks…), animations (`CharacterModel.play_wedgie`
   existe déjà pour la 14), musiques, compagnons qui tiennent un rôle (`companion_roles`).
3. Gardes : ligne de vue par rayon physique (clôtures, décors) et accroupissement ; animation de marche des PNJ.
4. Bots « à pied » (comme `m01_playtest`) pour 2 ou 3 missions bonus représentatives (une infiltration, une défense, un rythme) pour mesurer la difficulté réelle.
5. Reste du backlog : `08-backlog.md`.


## Performances (chargement et saccades)

- `FROUCH_PROFIL=1` imprime la durée de chaque phase du chargement du monde (`CityBuilder.prof`). Sur un Apple M3 : monde construit en ≈ 5,5 s (7 s avec les carrosseries ambiantes), contre 14 s avant.
- Les gains venaient de : un index spatial des chaussées pour les arbres (`_roadway_index`), des maillages de MultiMesh construits une fois et partagés (`StreetFurniture._shared_mesh`), des commerces rangés par boîte englobante (`shop_spots`), `height_at` par clé entière, et, côté vie ambiante, un index des bâtiments (`_blocked`), des carrosseries préconstruites et au plus 2 passants + 1 voiture par tick.
- Mesure des saccades : un script qui téléporte la camionnette le long de la route et relève les temps d'image (aucune image au-dessus de 50 ms après ces changements). Le préchauffage des shaders a été essayé : aucun effet mesurable sur Metal, retiré.
- `qa/integration/camera_clip_audit.gd` (avec fenêtre, pas en headless) : la caméra ne doit pas finir dans un mur (51 % des vues avant la caméra à sphère, ≈ 3 % après).
