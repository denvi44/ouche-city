# L'histoire de Frouch City — saison 1 : « Le Label »

> **Trois saisons, un jeu par saison** (décision du 29/11/2026, `docs/decisions/0024-trois-saisons.md`) : saison 1 = missions 1 à 9 (ce document), saison 2 = missions 10 à 19, saison 3 = missions 20 à 30. Chaque saison a sa sauvegarde et s'arrête à sa dernière mission.

Un seul fil rouge pour les huit missions : **l'inspectrice Hautefeuille**, du *Label Village Enchanté*, visite Frouch **vendredi à 17 h 42**, en descendant du Train des Vacances. Le village a **six jours** pour lui prouver qu'il est vivant. Chaque mission est une « épreuve » involontaire du Label, et chaque réussite fait gagner la réputation d'un quartier (`rewards.reputation`).

| Jour | Mission | Épreuve (réputation) | Ce qui se passe | Ce qui relance la suite (scène « à suivre ») |
| --- | --- | --- | --- | --- |
| Sam. 17 h | 1 · Le Calva de Tonton Gégé | Tradition (Comité des fêtes) | Livrer le calva à la foire sans en casser une bouteille. | Flash de Radio Pommiers : l'inspectrice vient vendredi. La Fusée de Kévin est en pièces, Dylan ricane. |
| Sam. 19 h | 2 · Tuning du samedi soir | Jeunesse | Retaper la Fusée et battre Dylan au drag de 400 m. | Dylan promet que le Clos Fleuri coupera le son demain. |
| Dim. 14 h | 3 · Battle de sono | Musique (Pommiers) | Gagner la battle de sono contre le Clos Fleuri (le caisson de la Fusée sert). | L'inspectrice aime la table : le Comité propose un méchoui. |
| Lun. 18 h | 4 · Le méchoui de la Saint-Jean | Table (Comité des fêtes) | Agneau, feu, chiens errants, huit assiettes. | L'odeur du méchoui attire les vaches de Mémé Odette. |
| Mar. 4 h | 5 · Les vaches sont de sortie | Campagne | Rabattre huit vaches (dont Marguerite) dans l'enclos. | Mémé Odette offre un camembert qui marche tout seul ; il faut des courses pour le banquet. |
| Mar. 8 h | 6 · Les courses de 8 h | Troisième âge | Faire les courses à 2 km/h au Panier de Frouch. | Pour fêter ça, la cuvée spéciale de Gégé. |
| Mer. 16 h | 7 · Le jus de pomme de Tonton Gégé | Convivialité (Comité des fêtes) | Rentrer aux toilettes à temps (humour hors champ). | Radio Pommiers : le train arrive, les oies ont un projet. |
| Ven. 17 h | 8 · Les oies font grève | Accueil (campagne) | Devenir l'oie meneuse et bloquer le train des Parisiens. | **Épilogue** : l'inspectrice décerne le Label « à l'unanimité des oies ». |
| Final de la saison 1 | 9 · Le siège des Bretons | Défense du patrimoine | Charger dix camemberts dans la catapulte avant que le village ne soit englouti de beurre salé. | **Épilogue** `m09_epilogue` : « Fin de la saison 1 · le village tient bon ». |

## Prologue (avant la mission 1)
L'introduction de la mission 1 (`m01_intro`) pose l'enjeu avant tout geste : une **lettre de l'inspectrice Hautefeuille**, lue par Ginette (l'inspectrice n'est pas en ville en mission 1 ; son tampon de la première épreuve est posé par Ginette, qui tient le carnet en attendant), annonce sa visite vendredi par le train de 17 h 42 pour décider du **Label « Village Enchanté »** ; Ginette dit ce que ça change (touristes, subventions, le rond-point… sinon la poste ferme) ; Gégé lance la première épreuve. Hautefeuille est une inspectrice du Label, tailleur bleu nuit, chignon gris, lunettes et foulard rouge ; elle ne fait rien d'autre en ville que **regarder si Frouch est vivant** : chaque mission est, à son insu, une pièce à conviction.

## Le carnet d'épreuves du Label (fil rouge visible)
Pour qu'on voie le village avancer vers son but, l'inspectrice Hautefeuille fait un **repérage discret** avant sa visite officielle ; elle est seule et tamponne elle-même son carnet. Après chaque réussite des missions 1 à 8 :
1. scène `mNN_label` (deux plans) : Hautefeuille commente ce qu'elle vient de voir, puis tamponne (« « … » : tamponnée. ») ;
2. le **carnet d'épreuves** s'ouvre (`game/ui/label_carnet.gd`) : huit cases, une par épreuve (Tradition, Jeunesse, Musique, Table, Campagne, Troisième âge, Convivialité, Accueil), le tampon tombe sur la case de la mission (« CHTAK ! ») et le compteur avance (« 6 / 8 tampons · encore 2 épreuves avant le Label ») ; au huitième, « Label « Village Enchanté » ! » puis l'épilogue ;
3. la scène « à suivre » (`mNN_bridge`).
Le carnet se consulte aussi depuis le menu pause. Les missions bonus (9 et plus) n'ajoutent pas de tampon. Les tampons se déduisent de la sauvegarde (missions terminées) : rien de plus n'est stocké.

## Les personnages
- **Le héros change selon la mission** (champ `hero` de `missions/*.json`, contrat v2 ; `Heroes`, `game/scripts/core/heroes.gd`). Le joueur prend le nom et la tenue du personnage, et son compagnon IA disparaît (c'est lui) :
  m01 Tonton Gégé · m02 Kévin · m03 Paulo · m04 Ginette · m05 Mémé Odette · m06 Tonton Gégé · m07 Kévin · m08 Mémé Odette (sous la forme d'une oie) · m09 Kévin.
  En ligne, le premier joueur (hôte) incarne le héros ; les autres gardent leur nom et un personnage ordinaire (rôles de mission). Absent en headless (tests, serveur dédié). Test : `qa/integration/hero_audit.gd`.
- Avant : « Vous » était la nouvelle recrue (le nom choisi sur l'écran titre) ; ce nom ne sert plus qu'aux joueurs en ligne autres que l'hôte.
- **Tonton Gégé** (calva, arrimeur, cuisinier, ferme-file), **Ginette** (négociatrice, chineuse, videuse, guetteuse), **Kévin** (mécano, diversion, rabatteur), **Paulo** (speaker de Radio Pommiers, guetteur) : les quatre « héros » du village. En solo ils tiennent les rôles que les joueurs ne prennent pas (compagnons IA) ; en ligne, les joueurs humains prennent ces rôles à tour de rôle (1 à 4 par mission, `roles` des JSON de mission).
- **Seconds rôles** : Dylan (rival), Mémé Odette (fermière, les oies), Mme Hubert, Josette (Panier de Frouch), l'adjudant Lemoine (gendarmerie), Marguerite (la vache), **l'inspectrice Hautefeuille** (fil rouge : passe après chaque mission 1 à 8 et dans l'épilogue).

## Comment les scènes s'enchaînent (`contracts/cinematic.schema.json` v2)
1. `mNN_intro` : carton de titre (jour et lieu) puis plans de présentation, au démarrage.
2. `mNN_done` / `mNN_failed` : conclusion immédiate de la mission.
3. **`mNN_label`** (missions 1 à 8, après une réussite) : l'inspectrice passe, puis le carnet d'épreuves reçoit son tampon (voir plus haut).
4. **`mNN_bridge`** (missions 1 à 7, après une réussite) : trois plans de liaison et un carton « À suivre… · Chapitre N+1 · titre », qui pose la suite. Peut ancrer ses plans sur les lieux de la mission suivante.
5. **`m08_epilogue`** (après la réussite de la mission 8) : le Label est obtenu, quatre plans, carton « Frouch City · Le Label est à Frouch » ; Radio Pommiers annonce que les Bretons n'ont pas apprécié (lance la mission 9).
6. **`m09_epilogue`** (après la réussite de la mission 9) : fin de la saison 1. Le jeu affiche ensuite « Fin de la saison 1 » au lieu d'un rendez-vous.
Chaque joueur voit chaque scène une fois par partie ; X (ou Retour) la passe ; elles sont désactivables (option « Cinématiques »).

## Règles pour prolonger l'histoire
- Garder le fil : toute nouvelle mission est une épreuve du Label (ou une conséquence de l'une d'elles) et commence par une scène `bridge` de la précédente.
- Une mission ratée ne fait pas avancer l'histoire : la scène « à suivre » ne se joue qu'après une réussite.
- Humour tendre, jamais méprisant ; aucun nom réel ; « Hautefeuille », « Frouch », « Pommiers », « Clos Fleuri » sont fictifs.
