# Musiques de mission

**Retiré (24 nov. 2026, demande du propriétaire)** : la fonction « mettre sa propre musique » (dossier du joueur, bouton « Mes musiques », réglage « Musiques personnalisées ») et la **radio des véhicules** (touches R et T, indicateur dans le tableau de bord, valse synthétisée « Radio Pommiers »).
Il ne reste que les musiques **livrées avec le jeu** : on dépose des fichiers **mp3, ogg ou wav** dans `game/assets/musique_perso/<sous-dossier>/` ; Godot les importe et ils sont inclus dans les builds. Ne les versionnez **que** si vous avez les droits de diffusion (voir `LICENSES/ATTRIBUTIONS.md`).

| Sous-dossier | Usage |
| --- | --- |
| `titre/` | écran titre |
| `m01/` … `m08/` | musique d'ambiance de la mission (se tait pendant la battle de sono) |
| `m03_rythme/` | musique des manches de rythme de la battle de sono, **la même pour toute la mission 3** (128 BPM, grosse caisse sur le premier temps) |
| `m03_musette_remix/`, `m03_techno_foraine/`, `m03_tube_ete_2003/` | une musique par playlist, utilisée seulement si `m03_rythme/` est vide |

Les titres passent dans l'ordre alphabétique (préfixez `01_`, `02_`…). Un fichier illisible est ignoré. Pas de fichier = pas de musique d'ambiance (la mission garde ses sons).

**Niveau sonore** : la musique de mission démarre **à bas niveau pendant la cinématique d'introduction**, puis **monte progressivement quand le jeu reprend la main** ; elle rebaisse vite quand une cinématique (de fin) démarre (`Sfx.music_target_db`, `Sfx._process`).

## Technique

`game/scripts/audio/music_library.gd` (recherche, titres, chargement) ; `Sfx.play_mission_music` (`sfx.gd`). Tests : `qa/unit/run_gdscript_tests.gd` (mp3 réel dans `qa/unit/data/test.mp3`).

## Musiques livrées avec le jeu (état actuel)

| Dossier | Morceau |
| --- | --- |
| `titre/` | Pulse de Normandie |
| `m01/` (Le Calva de Tonton Gégé) | Fête de la Moisson |
| `m02/` (Tuning du samedi soir, la fusée de Dylan) | Zinzin du Tuning, puis son remix « smooth hardtech » |
| `m09/` (Le siège des Bretons) | Breton-Norman Clash (extended), tout du long |
| `m03_rythme/` (manches de rythme) | Under A Thousand Suns |
| `m05/` (Les vaches sont de sortie) | Bal des Vaches Mécaniques |
| `m08/` (Les oies font grève, le train des Parisiens) | Saloon Shuffle (remix) |

Mission 3 : aucune autre musique que celle des manches de rythme. Sans musique livrée : m04, m06, m07 (la mission garde ses sons) ; la radio du véhicule garde la valse synthétique.
Rythme de la mission 3 : les flèches sont calées sur **128 BPM** (le jeu et les boucles synthétiques). Un morceau d'un autre tempo les désynchroniserait. « Under A Thousand Suns » (`m03_rythme/`) est à 128 BPM, sa grosse caisse tombe à 0,054 s (`Sfx.RHYTHM_TRACK_OFFSET`) ; la musique démarre avec le décompte de 6 temps.
Le dossier utilisateur (`user://musique/`) passe avant les fichiers livrés dans une même catégorie : y déposer un fichier ajoute des titres à la liste.

## Missions 4 à 30 : humeurs (`MusicLibrary.MOODS`)

| Humeur | Dossier | Morceaux | Missions |
| --- | --- | --- | --- |
| fête | `bonus_fete/` | Fête de la Moisson (remix) | 4, 10 (+ repli de 14, 18, 22, 26) |
| course | `bonus_course/` | Quick Draw Quest | 11, 19, 30 (+ repli de 16, 23) |
| ferme | `bonus_ferme/` | Spurs on the Barn Floor | 7, 12, 17, 25… (+ repli de 6, 13, 20, 24, 29) |
| calme (privé) | `packs_privees/Musique/bonus_calme/` | The Mountain | 6, 13, 26, 29 |
| comique (privé) | `packs_privees/Musique/bonus_comique/` | Funny Funny Music ×2 | 14, 18, 20, 22 |
| western (privé) | `packs_privees/Musique/bonus_western/` | Spaghetti Western | 16, 23 |

Les dossiers « privé » viennent du dépôt `ouche-city-packs` (morceaux tiers à la licence non confirmée : jamais dans le dépôt public).
