# 05 — Les missions (étapes, fichiers, réglages, limites)

Gabarit commun : `missions/mXX_*.json` (titre, `requires`, rôles, compagnons, étapes, médailles, récompenses, paramètres) ; `game/scripts/world/mission_mXX.gd` ; `narrative/dialogues/mXX_*.yarn` ;
`narrative/cinematics/mXX_{intro,done,failed}.json` ; tests `qa/integration/mXX_{flow,companions}.gd` + `mXX_online.sh` ; décision `docs/decisions/00NN-*.md`. Chaîne de déblocage : m01 → m02 → … → m08 (`rewards.unlocks`).
Les temps ci-dessous sont les **limites** et les résultats des bots de `qa/feasibility/audit.gd`.

| # | Mission | Étapes (état `step`) | Compagnons | Limite / résultat bot | À savoir |
| --- | --- | --- | --- | --- | --- |
| 1 | Le Calva de Tonton Gégé | `crates` (cave → poulailler → grange → fumier, une balise à la fois), `road` (conduite avec nids-de-poule, tracteur, vaches), `checkpoint` (barrage : bluff/diversion), `fair` (stand) | Gégé arrimeur, Ginette négociatrice, Paulo guetteur, Kévin diversion | 1110 s / 746 s | Cargaison fragile (bouteilles), police gendarmes ; la camionnette ne doit pas être bloquée par du mobilier (couche 2) |
| 2 | Tuning du samedi soir | `parts` (casse → annonce → magasin, ou garage si assez de pièces), `assembly`, `test_drive`, `meet` (jury), `drag` | Ginette chineuse, Kévin mécano, Gégé ambianceur | 720 s / 437 s | Voiture `Car` ; piste de drag cherchée sur le terrain le plus plat |
| 3 | Battle de sono | `setup` (3 objets), `round` ×3 (rythme, sabotages, gendarmes), fin | Kévin électricien, Ginette videur, Gégé saboteur | 297 s de mise en place / rythme 100 % | Mini-jeu de rythme ; nuisance sonore ; 3 manches |
| 4 | Méchoui de la Saint-Jean | `gather` (agneau, broche, charbon), `fire`, `serve` (4 tables), `bonfire` | Gégé cuisinier, Ginette gardienne, Kévin serveur | 570 s / 335 s | Chiens qui volent les gigots, cuisson à surveiller |
| 5 | Les vaches sont de sortie | `herd` (8 vaches, sifflet), `gate` | Kévin rabatteur, Ginette guetteuse, Gégé barrière | 480 s / ≈ 402 s | Agents « purs état » répliqués ; Kévin garde sa vache et vise les retardataires si un humain est actif |
| 6 | Les courses de 8 h | `shop` (liste, 2 km/h), `pay` (file + mini-jeu de pièces), `exit` | Ginette bavarde, Gégé caddie | 540 s / or en 236 s | Vitesse plafonnée (`Player.speed_cap`), clients qui s'impatientent, éviction |
| 7 | Le jus de pomme | `run` (pression qui monte), `door`, fin (accident, toilettes publiques, chez soi) | Ginette portier, Kévin diversion, Paulo file | 150 s | Serrer (E), endurance, Mme Hubert, chien, clé sous le pot ; **nuages de fumée** et sons (`smoke_puff.gd`) |
| 8 | Les oies font grève | `gather` (HONK ! rassemble les oies de la mare), `block` (tenir la voie 30 s) | Kévin rabatteuse, Ginette sentinelle, Gégé ferme-file | 480 s / argent en 145 s | Joueur = oie (`goose_model.gd`) ; le train freine toujours ; garde-barrière ; gare et voyageurs ; spawn près de la mare (`spawn_hint`) |
| 9 | Le siège des Bretons (bonus) | `defend` (porter dix camemberts des étals à la catapulte, beurre lancé SUR les joueurs, 240 s), `launch` (le tir : cinématique `m09_launch`, fumée verte, fuite des Bretons), `done` / `failed` | Gégé et Kévin font la navette, Ginette guette (Kévin = héros : pas de double IA). Bretons déterministes (`breton_pos` d'après `elapsed`). Beurre décidé par le serveur et répliqué (`bshots`) : vraie trajectoire balistique visant un joueur à portée (avance partielle, erreur ≤ 2,2 m), sinon une façade ; anneau d'alerte pendant la chute ; flaque (`slicks`) à l'endroit exact de l'impact ; une flaque fait GLISSER (`Player.traction` = 0,07 : on garde son élan, on peine à tourner et à s'arrêter) ; bloc reçu de plein fouet = joueur beurré 2,5 s. Musique `musique_perso/m09`. |

## Réglages (où tourner les boutons)
JSON de mission (durées, seuils de médailles, nombre d'agents) en priorité, puis les constantes en tête de `mission_mXX.gd`. Après un réglage : relancer le flow et `qa/feasibility/audit.gd --only=mXX --companions`.
Exemples : m05 `timeLimitSec` 480 ; m06 mini-jeu `MINI_SPEED` 0,8 et zone 0,36-0,64 ; m07 `GOLD_PRESSURE` 0,75, serrer 0,3 ×/2,5 m/s ; m08 `holdSec` 30, `minBlockers` 5, `delaySec` du garde-barrière 8.

## Limites connues par mission
m01 : le bot de conduite ne sait pas faire demi-tour (pas de test de conduite sur les rues de vallée). m02-m03 : pas de vraie IA de pilotage adverse (Dylan suit un script). m04 : pas de météo.
m06 : intérieur du supermarché seulement. m07 : humour scatologique volontairement hors champ (onomatopées, fumée). m08 : voyageurs immobiles, pas de passage à niveau routier ni de barrières animées.
Toutes : pas de voix, pas d'animations de scène ; cinématiques = caméra + légendes.

## Histoire et enchaînement
Voir `narrative/histoire.md` : fil rouge du Label, calendrier (samedi → vendredi), scènes `bridge` entre missions et `m08_epilogue`.
Mission 3 : à l'entrée dans la première manche, `hud_lines` affiche « Comment jouer » ; `PICK_FIRST` = 20 s, `PICK_TIME` = 10 s.


## Missions bonus 10 à 30
Mission 17 « Le Picogny FC » (16 h, horloge figée) : script dédié (`missions/mission_m17.gd`), stade, **buvette agrandie (14 × 6,7 m)** ; plus d'étape de préparation : le joueur commence DANS le bar, derrière le comptoir, et fait des allers-retours entre **trois fûts** (prunes, calva, sucre, contre le mur du fond, `FUTS_L`) et le comptoir : chaque client (bulle de commande au-dessus de lui) veut un breuvage précis, un gobelet à la fois (E au fût = prendre/changer, E au comptoir = servir ; mauvais breuvage refusé, rouges et noirs seulement). La puissance monte de 25 % par breuvage différent servi à un Picogny (100 % = les trois), seconde mi-temps en cinématique ; tests `run_m17_tests.gd`, `m17_flow.gd`, bot `m17_playtest.gd`.
Les autres sont **générées** par `tools/gen_bonus_missions.py` et jouées par le moteur `mission_generic.gd` (détail, chaîne de génération et limites : `10-etat-courant.md`).
Déblocage : 10 après 9, puis chacune après la précédente ; 17 après 9 ; 18 après 17. Menu : liste « Choisir une mission » (défilante).

| # | Mission | Étapes (`id` (genre)) | Héros | Temps total des étapes | Fautes max |
| --- | --- | --- | --- | --- | --- |
| 10 | La foire aux fromages | `fromages` (collect) → `jury` (goto) ; **décor : stand du jury, trois jurés assis** | gege | 380 s | 4 |
| 11 | Course de tracteurs | `slalom` (goto, **au volant du `TractorCar`**, 4 balises + arrivée sur rues larges) **contre 3 tracteurs rivaux** (`race` : parcours + rivaux, partent derrière le joueur ; Dylan cale à mi-course ; rang affiché « 2e place sur 4 », médaille or = 1er, argent = top 3) | gege | 220 s | 4 |
| 12 | L'Inspectrice débarque | `cacher` (stealth) | ginette | 300 s | 4 |
| 13 | La nuit des lanternes | `lanternes` (collect) → `colline` (goto) → `feu` (rhythm) | ginette | 540 s | 9 |
| 14 | Le tir de slip | `tirs` (stealth) | kevin | 300 s | 3 |
| 15 | Splinter Tuning | `casse` (stealth) | kevin | 470 s | 2 |
| 16 | Dylan veut ses pièces | `voleurs` (defend) → `salve` (rhythm) | kevin | 120 s | 5 |
| 18 | Miss Patelin 2027 | `calendrier` (collect) | gege | 600 s | 6 |
| 19 | Top à la vachette | `drapeau` (goto) → `course` (goto) | gege | 240 s | 6 |
| 20 | C'est pas mon soutif ! | `indices` (collect) → `lavoir` (goto) → `revelation` (rhythm) | ginette | 450 s | 5 |
| 21 | Kenavo again ! | `buvette` (defend) | gege | 150 s | 5 |
| 22 | Pastèque en piqué | `pasteques` (collect) → `tir` (shoot) | paulo | 320 s | 5 |
| 23 | Les sangliers contre-attaquent | `pique_nique` (chase) | gege | 150 s | 5 |
| 24 | Ta mère la caissière | `caisse` (rhythm) → `vol` (defend, foule de clients : voir ci-dessous) | ginette | 130 s | 5 |
| 25 | Savonnette les Bains | `poussee` (rhythm) → `descente` (goto) | kevin | 90 s | 5 |
| 26 | Frouch Beach | `serviettes` (stealth) | gege | 300 s | 4 |
| 27 | DJ Musette | `mix` (rhythm) → `feu` (rhythm) | paulo | 0 s | 6 |
| 28 | Kikinoa Clash | `vague1` (defend) → `vague2` (defend) | gege | 240 s | 6 |
| 29 | La cave de la carrière | `fut` (stealth + livraison à pied, distillerie → carrière) → `inspection` (defend) → `trinquer` (rhythm) ; **décor : cave d'affinage** | gege | 470 s + 130 s + 14 temps | 5 |
| 30 | Assaut Poul(allié) | `camembert` (collect) → `piste` (takeoff) → `bombe` (bombing, en vol, poules alliées) → `fonte` (goto) ; **décors : usine VITEFRINGUE qui fond, Mémé Odette** ; joueurs = oies | odette | 170 s + 140 s + 170 s + 90 s | 5 |

### Heure du jour et lumière

- Chaque mission bonus a une heure (`HOURS` dans `tools/gen_bonus_missions.py`, clé `gameplay.hour {from, to, span}` : l'heure glisse de `from` à `to` sur `span` s de mission, la nuit peut tomber en cours de route ; m13 et m27/m29 finissent de nuit, m15/m16 se jouent de nuit). `MissionGeneric._tick_hour` fige le cycle libre et pilote `day_night.hour`.
- **La Cindy** (héros `cindy`, identifiant -6, m20 et m22) : jeune femme en dessin animé (style `feminine` de `CharacterModel` : taille fine, haut court, mini-jupe, cheveux longs blonds, lèvres rouges, lunettes de soleil, loupe). Pose `mood: "inspect"` (buste penché, loupe à l'œil, lunettes relevées) jouée par `MissionGeneric._refresh_inspect` à chaque indice examiné de la m20 (étape `inspect: true`), avec un gros plan chez celui qui examine. Objets de la m20 par `shape` : `fil_soutif` (fil à linge + soutien-gorge rose), `botte`, `ticket` ; PNJ connus `gege`/`kevin` (leur vraie tenue), `mamie`.
- **m22** (script `mission_m22.gd`, étape `kind: "sling"`) : la fronde géante (deux tilleuls, poche = soutien-gorge rose) est sur la terrasse derrière la mairie et tire sur la rue des Fontaines, ~28 m plus bas, où Dylan fait des allers-retours devant le barnum de son rassemblement tuning. Étape 1 : trois pastèques de l'étal du primeur à la fronde (= munitions). Étape 2 : saisir la poche (E, la caméra se tourne vers la vallée), RECULER pour tendre (`pull_state`), se décaler pour viser, lâcher (E) ; trajectoire balistique décidée au lâcher par le serveur (`simulate` : voiture, barnum, façade ou sol) et rejouée par chaque pair ; trajectoire prévue en pointillés pour le tireur. Dylan : 1re touche il accélère (pare-brise rose, essuie-glaces), 2e il panique (`panic_legs` : freins, demi-tours), 3e il cale. Barnum (packs, flamant gonflable, barbecue) renversable, sans faute. Raté = faute. Réglage « plus facile » (05/12) : zone d'impact généreuse (`HIT_PAD` 1,2 m autour de la voiture, l'éclaboussure se pose sur la carrosserie via `car_splash`), 9 pastèques à l'étal (12 essais au total pour 3 touches), `max_mistakes` 9, argent à ≤ 3 fautes ; l'or reste à 0 faute et 65 % du temps. Paulo (PNJ serveur) recharge depuis l'étal quand il reste ≤ 1 pastèque. Les arbres du talus dans l'axe du tir sont masqués (`_clear_line_of_fire`). Test : `qa/integration/m22_flow.gd` ; captures : `qa/screenshots/capture_m22.gd`.
- **Objets portés** : `Player.carry_kind` → `CharacterModel.held_kind` → `PropKit.carried(kind)` (camembert, caisse_calva, pasteque, assiette, gobelet, fut, serviette, pieces, lanterne ; inconnu = caisse, jamais un camembert). Les missions pilotées par les données le déduisent de l'objet ramassé (`PropKit.carried_kind_for`). Capture : `qa/screenshots/capture_objets_portes.gd`.
- **m21** (`mission_m21.gd`, script dédié comme la m17) : même buvette que la m17, deux barmans — le joueur sert du calva (fût de gauche), le barman breton (PNJ du serveur : va au fût, remplit, sert) du chouchen (fût de droite). Les supporters ne choisissent pas : le premier gobelet tendu les convertit ; victoire = strictement plus de supporters servis que le Breton. Tests : `qa/unit/run_m21_tests.gd`, `qa/integration/m21_flow.gd` (m21 est exclue de `bonus_all.sh`).
- Entités « humaines » de l'étape `collect` : `k: npc` photographié → état `posed` (immobile, saut de joie, flash) ; seule l'étape `stealth` (m14) met la victime en `hurt` (gémit, gros plan). `shape: mamie` habille une Miss (chignon blanc, lunettes, foulard). Étape `defend` avec `cow: true` (m16) : Marguerite sur sa remorque, 10 m du garage côté voleurs, la queue se lève à chaque tir (`data.tail_t`).
- Les missions 1 à 9 ont leur `START_HOUR` (m02 : 18 h 30 → 22 h).
- La nuit réagit partout : fenêtres allumées (shader façade), phares (`vehicle.gd`), lucioles, verre des lampadaires/lanternes (`PropKit.set_lamp_night`) et **flaques de lumière des lampadaires** (`LampLights` : 8 `OmniLight3D` posées sur les têtes de lampadaire les plus proches de la caméra, `StreetFurniture.lamp_heads`). `omni_attenuation = 0` : le shader toon seuille l'atténuation (0,45–0,55), une décroissance en 1/d éteindrait la lumière.

### Musiques d'ambiance des missions 4 à 30

`MusicLibrary.MOODS` associe chaque mission sans dossier à elle à une humeur (`bonus_fete`, `bonus_course`, `bonus_ferme` livrés dans `game/assets/musique_perso/` ; `bonus_calme`, `bonus_comique`, `bonus_western` dans le pack privé `ouche-city-packs/Musique/`, copié par `make packs` dans `game/assets/packs_privees/Musique/`, absents des builds publics : retombée sur l'humeur suivante, sinon silence). m15 reprend `m02` (Zinzin du Tuning), m21 et m28 reprennent `m09` (Breton-Norman Clash). Aucune musique sur les missions de rythme (m24, m25, m27).

### Mission 7 : parcours en deux temps

D'abord les **toilettes publiques** (flèche, objectif et cinématique d'introduction y mènent ; une file de cinq clients) : on y est rangé automatiquement dans la file (9 s, 4,5 s si Paulo la garde), « trop de monde, la queue ne bouge pas » ; **ensuite seulement** la maison (flèche et objectif changent, la porte devient l'objectif). Plus d'issue « soulagé au public » (médaille de bronze supprimée du jeu, la fonction pure `medal_for` la gère encore). Départ à 10 % de pression (détour de 279 m).

### Corrections de jouabilité m02, m04, m08 (et HUD)

- **HUD** : un menu ouvert (`Menu…` + `  [n] …`) s'affiche en entier (`Hud.journal_view`) ; avant, seul le journal des deux dernières lignes passait, donc on ne voyait que la dernière option (m02 : marchandage et boutique, m03).
- **m02** : l'annonce du père Bernard est un étal visible (`_build_annonce` : tréteau, pot d'échappement chromé qui disparaît une fois acheté, panneau « POT D'ÉCHAPPEMENT 120 € »). Le menu dit ce qu'on marchande (« Offrir 48 € pour le pot… ») ; le POI `annonce_vendeur` parle du pot (et non plus de jantes).
- **m04** : le socle de la place (`LIFT_PROPS["fete"]`, pyramide de ~17 m de demi-côté, surélevée de ~2 m) cachait les tables, posées à la hauteur du terrain. `MissionM04._surface` (rayon sur le « Socle ») sert aux tables et aux chiens ; tables rapprochées du foyer.
- **m08** : la gare est APRÈS le passage à niveau (u ≈ +110, `_gare` de `gis/fiction.py`) : les oies bloquent le train avant la gare. Le train ne freine plus dès que des oies sont sur la voie (il s'arrêtait à 200 m en rase campagne) mais à sa distance de freinage (`BRAKE_COMFORT`). Les plans de cinématique qui posaient Odette/Gégé au centre de la mare les posent sur la terre ferme (`etang_oies` off [0, 1.4, 11], z local = vers le passage à niveau). `poi.json` : seule la gare a été déplacée à la main (une régénération complète de `gis.build` décale d'autres POI, à traiter à part).

### Cinématiques en gros plan, m01 lisible, décor (session suivante)

- `CinematicPlayer.closeup_state` : quand quelqu'un parle, la caméra se resserre sur son visage (2,6 → 1,9 m, fov 36). Un plan lointain/aérien garde d'abord 40 % du plan d'ensemble puis s'approche (`speaker_spot` pose l'orateur au sol sous le point regardé) ; la caméra est ramenée devant tout mur (rayon). Prologue de la m01 : lettre de l'inspectrice Hautefeuille + Ginette devant la mairie (voir `narrative/histoire.md`).
- **m01** : le stand du Comité est après le barrage, sur l'avenue du Bosc-Tenney (`gis/fiction.py`, patché à la main dans `poi.json`) : plus de demi-tour. Checkpoints répartis sur tout le trajet (`GATE_AT`), chevrons jaunes peints sur la route (`GUIDE_STEP`, `GUIDE_AHEAD`).
- Sons : `step_ok` (petit jingle d'étape : checkpoints, barrière qui se lève) ; `MissionScripted._watch_end` joue `jingle_win` / `jingle_fail` pour les missions bonus, m17 et m21.
- Décor : `tools/plan_vegetation.py --filtrer` retire du plan de végétation les rochers et clôtures sur la voie ferrée, la gare, l'étang et les lieux de mission ; les sentiers (largeur ≤ 3 m) épousent la pente (`add_ribbon`), les routes ont un talus (`_add_banks`) : plus de chemins en surplomb (mairie).

### Histoire en solo : figurants solides (`SoloSolids`)

L'histoire se joue uniquement en solo : voitures et passants de décor (`AmbientLife`) et PNJ de mission (`MissionGeneric` : guard, pest, runner, npc, ally) ont un corps `AnimatableBody3D` sur la couche 8 (`game/scripts/core/solo_solids.gd`), vue par les joueurs humains et les véhicules (`SoloSolids.extra()`) uniquement quand `Net.mode == SOLO`. Hors solo rien ne change. Les compagnons IA restent non bloquants (couche 4). Les audits de mur (masque 1) ne voient pas cette couche. `qa/integration/solidity_audit.gd` vérifie murs, objets et figurants.

- **Compagnons** : par défaut (option « compagnons qui aident » désactivée) ils ne suivent jamais le joueur : chacun naît et reste à son poste de mission (`CompanionBrain.post_name`, `_stay_at_post`) ; en solo ils sont solides (couche 8). `qa/screenshots/capture_cinematiques_toutes.gd` rejoue toutes les cinématiques et enregistre un plan par image (`--only=m01,m05`, `--scale=6`).

### m24 : foule de clients et flair (06/12)

Une seule étape `vol` (plus de scan). Les `pests` sont des **clients** (`route` + `shape: "client"`, `_tick_shopper` de `mission_generic.gd`). Un client honnête (`role: honest`) va à son rayon, rejoint la caisse 3 par `via` (la 4 est fermée), fait la queue (`slots`), paie, sort par `leave` côté client, jamais derrière les comptoirs ; il n'est pas interactif : aucune erreur possible. Un voleur (`role: thief`) empoche un camembert (`loot`, bien visible sous son manteau) puis file vers `to` sans passer en caisse : arrivé, c'est un « passage » (`max_leaks`). Il n'y a plus d'alerte à la main : l'étape porte `flair` {range, cone, time, label} ; on **vise** un voleur qui a empoché (à moins de 6 m, devant la caméra, cap du joueur `Player._last_yaw` connu du serveur via `net_body.gd`), sa jauge de flair se remplit en 1,6 s et la gendarmerie l'arrête (`_tick_flair`, fonctions pures `aims_at` et `flair_step`). `prefill` met une foule en place dès le début. Les coordonnées sont écrites en repère du magasin par `shop(lx, lz)` dans `tools/gen_bonus_missions.py`. Tests : `qa/integration/m24_flow.gd` ; captures : `qa/screenshots/capture_m24.gd`.
