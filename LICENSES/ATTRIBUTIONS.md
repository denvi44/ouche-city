# Attributions

Tenu à jour par l'agent `accessibilite-conformite` (11) et l'agent `cartographe` (01). Chaque source ajoutée est datée.

## Données cartographiques

| Source | Usage | Licence | Mention | Date d'extraction |
| --- | --- | --- | --- | --- |
| OpenStreetMap | POI, arbres, typologies (complément) | ODbL 1.0 (base dérivée publiée sous ODbL) | © contributeurs OpenStreetMap | pas encore extrait (API Overpass injoignable depuis l'environnement CI, voir docs/decisions/0003) |
| IGN RGE ALTI (service d'altimétrie Géoplateforme, ressource `ign_rge_alti_wld`) | Relief, grille 50 m | Licence Ouverte Etalab 2.0 | Source : IGN | 2026-11-20 |
| IGN BD TOPO V3 (WFS Géoplateforme : bâtiment, tronçon de route, zone de végétation, surface hydrographique) | Emprises et hauteurs de bâtiments, routes et noms de voies (BAN), végétation, eau | Licence Ouverte Etalab 2.0 | Source : IGN | 2026-11-20 |

Fichiers bruts : `gis/cache/ign_bdtopo.json`, `gis/cache/ign_alti.json` (datés dans leur champ `extrait_le`).

La mention « © contributeurs OpenStreetMap » apparaît aussi dans les crédits du jeu et sur la carte en jeu.

## Musique, sons, polices

| Élément | Origine | Licence |
| --- | --- | --- |
| Effets sonores (klaxon, moteurs, chocs, verre, meuglement, cloches, vent, oiseaux…) | Synthèse par le code, `game/scripts/audio/synth.gd` | Œuvre originale du projet, aucune ressource tierce |
| « Valse du Pommier » (Radio Pommiers) | Composition originale du projet, générée par `Synth.music_pommier` | Œuvre originale du projet |
| Polices | Police par défaut du moteur Godot (Open Sans, licence OFL) | SIL Open Font License 1.1 |

## Musiques personnalisées

Les mp3 déposés par le joueur dans `user://musique/` ne sont jamais distribués avec le jeu ni envoyés en ligne. Tout fichier placé dans `game/assets/musique_perso/` doit être accompagné de sa licence ici.

## Police des menus

Bebas Neue — © 2019 The Bebas Neue Project Authors (https://github.com/dharmatype/Bebas-Neue), licence SIL Open Font 1.1 (texte : `LICENSES/OFL-BebasNeue.txt`). Fichier : `game/assets/fonts/BebasNeue-Regular.ttf`.

Blason de l'écran titre (`game/assets/ui/blason.png`) : illustration fournie par le propriétaire du projet (blason de Normandie détourné), détourée à partir de l'illustration fournie ; usage autorisé par lui dans le jeu.

## Musiques des missions (`game/assets/musique_perso/`)

Pulse de Normandie, Fête de la Moisson, Zinzin du Tuning (+ remix « smooth hardtech »), Breton-Norman Clash (extended), Bal des Vaches Mécaniques, Saloon Shuffle (remix) : morceaux fournis par le propriétaire du projet, qui les a créés ou en détient les droits ; usage autorisé par lui dans le jeu.

Fête de la Moisson (remix), Quick Draw Quest, Spurs on the Barn Floor (`bonus_fete/`, `bonus_course/`, `bonus_ferme/` : musiques d'ambiance des missions 10 à 30) : morceaux fournis par le propriétaire du projet, qui les a créés ou en détient les droits ; usage autorisé par lui dans le jeu.

The Mountain, Funny Funny Music (deux morceaux) et Spaghetti Western (`Musique/` du dépôt privé `ouche-city-packs`, copiés dans `game/assets/packs_privees/Musique/` par `make packs`) : morceaux tiers dont la licence n'est pas confirmée (noms de fichiers de type Pixabay) ; **jamais committés dans ce dépôt public**, absents des builds publics.

Under A Thousand Suns (musique des manches de rythme de la mission 3) : morceau fourni par le propriétaire du projet, qui l'a créé ou en détient les droits ; usage autorisé par lui dans le jeu.

## Eau (shader)

`game/shaders/eau_toon.gdshader` est dérivé de « Stylized Toon Water » de Renka (https://renka-exe.itch.io/), licence MIT (texte : `LICENSES/MIT-RenkaToonWater.txt`) ; modifié (renommé, texture d'écran retirée).
Les rochers de ce pack (CC0, Quaternius, Stylized Nature MegaKit) n'ont pas été importés.

## Polices des logos « À suivre » et « Radio Pommiers »

`game/assets/ui/radio_pommiers.png` est générée par `tools/make_logo.py` (hors macOS, `TITLE_FONT`) avec Anton et Pacifico ; `game/assets/ui/missions/a_suivre.png` (étiquette de cidre) par `tools/make_a_suivre.py etiquette` avec Pacifico, Alfa Slab One et Special Elite. Anton, Pacifico, Alfa Slab One : SIL Open Font 1.1 ; Special Elite : Apache 2.0 (Google Fonts). Aucun fichier de police n'est embarqué dans le jeu.

## Polices du style BD pop-art (2026-12-05)

Bangers — © 2010 The Bangers Project Authors (https://github.com/googlefonts/bangers), SIL Open Font License 1.1 (texte : `LICENSES/OFL-Bangers.txt`). Fichier : `game/assets/fonts/Bangers-Regular.ttf` (titres, boutons, onomatopées).
Lilita One — © 2011 The Lilita Project Authors (https://github.com/googlefonts/LilitaOne), SIL Open Font License 1.1 (texte : `LICENSES/OFL-LilitaOne.txt`). Fichier : `game/assets/fonts/LilitaOne-Regular.ttf` (textes courants du HUD et des menus, lisibles en petit).
