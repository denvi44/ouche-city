# 11 — Consignes de session (pour une autre session Claude)

Mis à jour le 27 novembre 2026. À lire avec `10-etat-courant.md` et `CLAUDE.md`. Le propriétaire parle **français** : réponds en français, messages de commit en français.

## 1. Le propriétaire et sa façon de travailler
- Il joue le jeu lui-même et renvoie des retours bruts (« les voitures s'arrêtent », « la casse ne ressemble pas à une casse »). Traite **tout** ce qui est listé, vérifie en jeu/en capture, puis rends compte point par point.
- Réponses courtes, action d'abord, une seule question de fin quand une décision lui revient (fusion dans main, etc.).
- **Fusion dans `main` : seulement quand il le demande** (« fusionne »). Commit + push sur la branche de travail dès qu'il le dit ; jamais de push forcé.
- Il veut des **captures d'écran** pour toute chose visible (planches de contact des cinématiques, vues du monde). Les envoyer, ne pas seulement les décrire.
- Style **cartoon** : garder `CharacterModel` / `GooseModel` procéduraux, pas de mannequin réaliste. Tout est fictif (aucune marque ni personne réelle).
- **L'histoire se joue en solo uniquement** : PNJ ambiants, voitures, compagnons doivent être solides (`SoloSolids`), les compagnons ne suivent pas le joueur.
- Packs EmacEArt : jamais dans le dépôt public (voir mémoire `frouch-packs-licences`, dépôt Gitea privé `ouche-city-packs`).

## 2. Environnement
| Élément | Valeur |
| --- | --- |
| Dépôt | `/Users/vincentdenise/Projets/ouche-city` |
| Branche de travail | `claude/blissful-meitner-cywnil` (fusionnée dans `main` au commit 075ae1d) |
| Remote du jeu | `gitea` = `ssh://git@192.168.1.28:2222/leepoko/ouche-city.git` (clé `~/.ssh/id_ed25519_gitea`) ; `origin` = GitHub |
| Builder | Unraid http://192.168.1.28:8080 : construit chaque commit poussé sur Gitea |
| Godot | **4.7.2** (décision 0022), copie durable : `/Users/vincentdenise/Projets/outils/Godot-4.7.2.app/Contents/MacOS/Godot` ; `outils/Godot.app` est l'ancienne 4.4.1, gardée pour un retour arrière (le Makefile attend `godot` : `make GODOT=<chemin> …`, et exporter aussi `GODOT` pour les scripts `qa/integration/*.sh`) |
| Python | un venv avec `pip install -r gis/requirements*.txt` + pytest (si le venv est cassé, en recréer un) |
| Gitea | parfois injoignable (timeout) : réessayer plus tard |

`deploy/oc.bundle` (non suivi) est un artefact local : ne pas le committer.

## 3. Commandes utiles (depuis la racine du dépôt)
```bash
G=/Users/vincentdenise/Projets/outils/Godot-4.7.2.app/Contents/MacOS/Godot
make city                      # recopie gis/out, missions, narrative dans game/assets (à relancer après toute modif de ces dossiers)
$G --headless --path game -s ../qa/integration/props_audit.gd        # décors : pas sur la route ni dans un mur
$G --headless --path game -s ../qa/integration/cinematic_audit.gd   # caméras des cinématiques : sujet visible
$G --headless --path game -s ../qa/integration/solidity_audit.gd    # rien de traversable
$G --headless --path game -s ../qa/integration/focus_audit.gd
# parcours de mission (les drapeaux sont OBLIGATOIRES, sinon « monde de la mission : … » échoue)
$G --headless --fixed-fps 60 --path game -s ../qa/integration/m02_flow.gd -- --mission=m02 --no-companions
$G --headless --fixed-fps 60 --path game -s ../qa/integration/m02_companions.gd -- --mission=m02
$G --headless --fixed-fps 60 --path game -s ../qa/integration/companion_flow.gd
$G --headless --path game -s ../qa/unit/run_all.gd                   # ≈ 319 tests unitaires
```
- Toujours **chercher « SCRIPT ERROR »** dans la sortie : un faux « OK » peut cacher une erreur de compilation.
- Tests complets : `make test` (≈ 40 min) ou la CI. Détail dans `03-commandes-et-tests.md`.
- Regénérer les missions bonus : `tools/gen_bonus_missions.py` ; recaler les caméras bonus : `tools/fit_cameras.gd` (headless, `--fixed-fps 60`) puis `make city`. Les cinématiques m01 à m09 sont écrites à la main (`narrative/cinematics/*.json`, champs `cam.at` + `off`, `look`, `cam_to`).
- Doublage : `tools/export_dialogues.py` → `docs/doublage/` (dialogues, textes, blocs de 30 s max, zip, csv).

## 4. Pièges rencontrés
- `gis/out/poi.json` est **patché à la main** : ne pas relancer un `gis.build` complet (dérive des autres POI). Pour déplacer un décor, éditer le POI puis `make city`.
- Un POI `prop` doit passer `props_audit` (hors chaussée, hors bâtiment, demi-largeur de route + 0,3 m). Si le décor déborde, décaler le POI, pas l'audit.
- Un décor volumineux peut masquer le sujet d'un plan : `cinematic_audit` le signale (« sujet masqué ») ; ajuster `cam.off` / `cam_to.off` du plan.
- `SoloSolids` : l'énumération `Net.Mode` se lit via `net.get_script().get_script_constant_map()["Mode"]` (l'identifiant `Net` n'existe pas dans les audits autonomes).
- Heredocs shell non quotés + backticks = expansion : utiliser `<<'EOF'`.
- `PropKit` : ne jamais mélanger `add_box` et `add_rbox` dans la même couleur.
- Visage d'un `CharacterModel` = -Z ; pour qu'un PNJ regarde un point, tourner le nœud de `atan2(dx, dz)` (voir `mission_m07.gd`, file d'attente tournée vers les toilettes).

## 5. État au 27 novembre 2026
Dernier lot (commit 0fc0c1a, fusionné) : regards croisés en cinématique ; rochers retirés (`pack_vegetation.gd` `MASQUES`, `tools/plan_vegetation.py` `RETIRES`) ; voitures ambiantes sans blocage (`ambient_life.gd`, mode `ghost`) ; m02 : casse refaite, garde à ronde (`guard.gd`), négociation à prix plancher caché (`mission_m02.gd` : `HAGGLE`, `RESERVES`) ; m07 : file d'attente face aux toilettes ; décor `junkyard` décalé (POI `casse_dugenou` à y = 2012.66).

**À juger par le propriétaire en jeu** : difficulté du garde de la m02 ; absence de rochers sur toute la carte (vérifié seulement sur la piste de drag) ; regards croisés sur les cinématiques autres que m01/m02/m07 (planches non recapturées).

## 6. Fin de session
Mettre à jour `10-etat-courant.md` et ce fichier, committer en français avec la ligne `Co-Authored-By` demandée par l'harnais, pousser sur `gitea`, puis demander s'il faut fusionner dans `main`.
