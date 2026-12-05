# Frouch City

GTA-like en cel-shading, made in Normandie : une reproduction de Frouch (Eure), jouable seul ou à plusieurs en ligne, avec des missions « Normandie profonde ».

- **Plateformes (phase 1)** : Windows 10/11 et macOS 12+ (Apple Silicon + Intel), cross-play.
- **Moteur** : Godot 4.4.1, GDScript.
- **Production** : pilotée par une équipe d'agents IA (Claude Code), voir `CLAUDE.md` et `.claude/agents/`.

## Jouer (M0)

Ouvrir `game/` dans Godot 4.4.1, puis lancer (F5). Menu : *Jouer en solo* (mission 1), *Tuning du samedi soir* (mission 2, une fois la mission 1 terminée), *Battle de sono* (mission 3, une fois la mission 2 terminée), *Le méchoui de la Saint-Jean* (mission 4, une fois la mission 3 terminée), *Les vaches sont de sortie* (mission 5, une fois la mission 4 terminée), *Les courses de 8 h* (mission 6, une fois la mission 5 terminée), *Le jus de pomme de Tonton Gégé* (mission 7, une fois la mission 6 terminée), *Les oies font grève* (mission 8 : vous êtes l'oie meneuse et bloquez le Train des Vacances, une fois la mission 7 terminée), *Touches et souris*, *Héberger*, *Rejoindre*.

En ligne de commande :

```sh
godot --path game -- --solo                 # partie solo directe (mission 1)
godot --path game -- --solo --mission=m02   # mission 2 directement
godot --path game -- --solo --mission=m03   # mission 3 directement
godot --path game -- --solo --mission=m04   # mission 4 directement
godot --path game -- --solo --mission=m05   # mission 5 directement
godot --path game -- --solo --mission=m06   # mission 6 directement
godot --path game -- --solo --mission=m07   # mission 7 directement
godot --path game -- --solo --mission=m08   # mission 8 directement (m09 : le siège des Bretons)
godot --path game -- --host                 # héberger (port 24680/UDP)
godot --path game -- --join=192.168.1.20    # rejoindre
godot --headless --path game -- --server    # serveur dédié (ou : make server)
```

Contrôles : ZQSD/WASD (position physique), souris, Espace (sauter ; frein à main en voiture), Maj (sprinter ; turbo en voiture), E (interagir), H (klaxon), 1 à 5 (choix), Échap (pause : volumes, sous-titres, ouvrir aux amis).

## Produire la ville

```sh
make gis-fetch   # télécharge les données ouvertes de départ (relief, bâtiments, routes) dans gis/cache/
make gis         # tuiles gis/out/ → copie sans retouche dans game/assets/city/
```

Le pipeline est déterministe ; la zone (rue Sainte-Foy, rayon 560 m) se règle dans `gis/config/emprise.toml`.

## Tests et captures

```sh
make test          # contrats JSON, pipeline SIG, GDScript, réseau (serveur dédié + 2 bots)
make screenshots   # captures 1920×1080 de la scène témoin (qa/screenshots/out/<date>/)
```

## Missions écrites

| Fichier | Mission |
| --- | --- |
| `missions/m01_calva_gege.json` | Le Calva de Tonton Gégé (jouable) |
| `missions/m02_tuning_samedi.json` | Tuning du samedi soir (jouable) |
| `missions/m03_battle_sono.json` | Battle de sono (jouable) |
| `missions/m04_mechoui_saint_jean.json` | Le méchoui de la Saint-Jean (jouable) |
| `missions/m05_vaches_en_goguette.json` | Les vaches sont de sortie (jouable) |
| `missions/m06_courses_de_8h.json` | Les courses de 8 h (jouable) |
| `missions/m07_jus_de_pomme.json` | Le jus de pomme de Tonton Gégé (jouable) |
| `narrative/dialogues/*.yarn` | Dialogues des six missions (voir `narrative/README.md`) |

Scénarios, dialogues et règles détaillées : document « Frouch City — Plan de production ».

## Modifications récentes

Résumé des travaux fusionnés dans `main` entre le 29/11 et le 05/12/2026 (détail : `git log`, décisions dans `docs/decisions/`).

**Structure du jeu**
- Un seul jeu en trois saisons ouvertes l'une après l'autre : saison 1 = missions 1 à 9, saison 2 = 10 à 19, saison 3 = 20 à 30 ; sauvegarde par saison.
- Jeu en ligne masqué pour le moment (Héberger, Rejoindre, Ouvrir aux amis).
- Revue des temps et distances des 30 missions, départs de mission régénérés après fusion.

**Missions**
- m20 : enquête aux étendoirs de 7 minutes, la coupable est Mémé Odette, tancarvilles et témoins en charabia, Kévin indique l'est du village.
- m22 : fronde à viser depuis la terrasse de la mairie, plus facile (zone d'impact élargie, 12 essais), objets portés.
- m15 (4 pièces reconnaissables) et m16 (vache dans l'axe de la route, jet de Marguerite sur les voleurs enduits de bouse), intro chez Dylan.
- m17 (shorts de foot, Gégé derrière le comptoir) et Kenavo again rééquilibré ; m19, m21 et m11 (circuit de boue) ajustées.
- Annexes de la balade : 100 bouteilles de calva (3 saisons, aucune bouteille sur la carte) et fromage à rapporter sans vomir ; un seul compteur pour tout le jeu.
- Inspectrices : carnet d'épreuves du Label, tampon en fin de mission ; une seule Inspectrice Hautefeuille.
- Checkpoints traversables qui disparaissent, radar de m02.

**Cinématiques**
- Les deux personnages ne se chevauchent plus (interlocuteur côte à côte), audit des chevauchements.
- Contre-plongées pour la jaquette et défauts vus d'en bas corrigés (foulard d'Odette, barbe de Kévin, gilet du fermier).

**Décor, PNJ et collisions**
- Décor de bourg : boîtes aux lettres, haies, pommiers et buissons, voitures garées, commerçants et PNJ de métier hors de la chaussée, klaxon des véhicules garés.
- Parkings : plus de voiture dans l'eau, toute place sur une dalle de bitume.
- Collisions du bourg (mur de la mairie, herbe sur la route), escalade des murs bas.
- Visages des personnages réparés et uniformisés ; vêtements collés au corps.

**Sons et voix**
- Voix en charabia inventé pour les 30 missions, import Godot.
- Bruitages et ambiances de lieu par mission, vrais meuglements et pets de vache, klaxons, musiques ; scratch DJ chez Paulo.
- Jingles radio de début, de réussite et d'échec (ElevenLabs).

**Interface**
- Minicarte et grande carte orientées cap en haut (elles tournent avec le joueur), HUD sans nom de rue.

## Documentation

`docs/gdd.md`, `docs/style-guide.md`, décisions dans `docs/decisions/`, budgets dans `qa/budgets.md`, contrats dans `contracts/`.

## Licences des données

Voir `LICENSES/ATTRIBUTIONS.md` : sources de données de départ et licences (Licence Ouverte Etalab 2.0, ODbL), packs d'assets (MIT, CC0, licence EmacEArt). Le village, ses personnages, commerces et marques sont fictifs.
