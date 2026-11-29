# Frouch City — dossier de doublage complet

Ce fichier regroupe **tout le texte parlé et écrit du jeu** (cinématiques, dialogues en jeu, radio, journal, consignes, textes de mission) pour un doublage par IA vocale, avec les consignes de jeu et de production.
Il est généré automatiquement par `tools/export_dialogues.py` (ne pas l'éditer à la main : modifier les sources `narrative/` et `missions/`, puis relancer le script). Les mêmes données sont en CSV : `dialogues.csv`, `textes_jeu.csv`.

## 1. Consignes pour l'IA vocale

### Le projet
- **Frouch City** : jeu d'action-aventure en cel-shading dans un village normand (Eure) fictif. Humour « Normandie profonde » : **tendre, jamais méprisant**. Tout est fictif (personnages, commerces, marques).
- L'histoire se joue **uniquement en solo**. Fil rouge : l'inspectrice Hautefeuille évalue le village pour le Label « Village Enchanté » ; chaque mission est une épreuve involontaire.
- Langue : **français de France**, avec une couleur normande légère (pas de patois caricatural, pas d'accent forcé sauf indication). Les Bretons ont un accent breton léger et taquin.

### Interprétation
- Jouer **vivant et comique** : le texte est écrit pour l'oral, les phrases courtes sont des chutes. Ne pas lire à plat.
- Les personnages sont des **caricatures affectueuses** : exagérer l'intention (colère, panique, gourmandise), jamais la moquerie.
- Garder **la même voix** pour un personnage dans toutes les missions (voir les fiches, section 2). Les noms multiples d'un même personnage (« Gégé » / « Tonton Gégé », « Parisien » / « Un Parisien »…) = **la même voix**.
- Le joueur (« **Vous** ») prend la **voix du héros de la mission** (indiqué dans l'en-tête de chaque mission, ex. « Héros : Tonton Gégé »).
- Les répliques `Paulo` sont des **annonces de radio locale** : ton d'animateur, énergie constante, légère compression radio possible en post-production.
- Les cris, rires et bruitages écrits (« HONK ! », « CLAC ! », « Meuh. ») sont des **effets** : ne pas les dire sauf si la réplique les contient dans le texte parlé. Les onomatopées notées entre crochets `[ ]` après une réplique sont des **effets sonores séparés** (affichés à l'écran), à ne pas inclure dans l'enregistrement.

### Ce qu'il faut doubler (priorités)
1. **Cinématiques** et **dialogues en jeu** : toutes les répliques, une par fichier audio.
2. **Messages radio** (type « message radio ») : voix de Paulo.
3. **Répliques dans le texte** (phrases entre « » précédées d'un nom) : voix du personnage nommé.
4. Le **journal de mission**, les **consignes** et les **champs de mission** sont du texte d'interface : à ne doubler **que** pour un narrateur (optionnel, voix neutre et chaleureuse). Ils sont fournis en annexe pour référence.

### Règles de texte
- Les `%d`, `%s`, `%.1f` sont des valeurs insérées par le jeu (nombres, noms) : **ne pas les lire telles quelles**. Pour un doublage, soit ne pas doubler la ligne, soit la réécrire avec un exemple (ex. « douze bouteilles »).
- Le texte est déjà en orthographe finale : le lire tel quel. Garder les points de suspension et les points d'exclamation comme indications d'intonation.
- Un `/` dans un texte de l'annexe marque un saut de ligne.

### Production et nommage des fichiers
- Un fichier audio **par réplique**, nommé par l'**identifiant** fourni (colonne « id ») : ex. `m01_intro_01.wav`, `m01_barrage_bluff_ok_plan2.wav`, `m01_radio_03.wav`.
- Format conseillé : WAV 48 kHz mono 16 bits (ou 24 bits), sans musique ni bruit ; **niveau homogène** entre personnages ; 0,2 s de silence au début et 0,4 s à la fin.
- Durée : les cinématiques durent 3 à 8 s par plan : une réplique ne doit pas dépasser la durée du plan (voir le débit conseillé : 3 à 4 mots par seconde).
- Fournir une **seconde prise** pour les répliques de plus de 20 mots ou de ton très marqué.

## 2. Personnages et voix

| Personnage | Répliques | Voix |
| --- | ---: | --- |
| Paulo | 166 | Paulo : speaker de Radio Pommiers, voix de radio, nerveux et pétillant, ton d'animateur. |
| Gégé | 159 | Tonton Gégé : homme âgé (~70 ans), accent normand, exubérant, gouailleur, grand cœur ; parle fort. |
| Ginette | 92 | Ginette : femme mûre (~60 ans), précise, autoritaire et rieuse, négociatrice ; débit net. |
| Kévin | 77 | Kévin : jeune homme (~25 ans), nerveux, enthousiaste, un peu maladroit. |
| Mémé Odette | 40 | Mémé Odette : très vieille dame, fermière, précise, pince-sans-rire, voix cassée mais ferme. |
| Jingle | 30 | voix secondaire, à définir selon le rôle |
| Inspectrice Hautefeuille | 27 | Inspectrice Hautefeuille : fonctionnaire du Label, voix posée, précise, sèche mais pas froide. |
| Dylan | 24 | Dylan : rival, jeune, fanfaron, exubérant, ricaneur. |
| Josette | 23 | Josette : commerçante, femme mûre, exubérante, bavarde. |
| Vous | 20 | Le joueur : prend la voix du HÉROS de la mission (indiquée dans l'en-tête de chaque mission). |
| La Cindy | 20 | La Cindy : jeune femme (~25 ans), exubérante, séductrice et espiègle. |
| Gendarme | 13 | Gendarme : moustache, autorité bonhomme, un peu lent. |
| Le speaker du stade | 13 | Speaker du stade : voix de stade, emphatique, micro un peu saturé. |
| Judith | 13 | Judith : caissière, femme jeune ou mûre, vive, ironique, blasée avec tendresse. |
| Le maire | 11 | Le maire : homme mûr, solennel et dépassé, ton d'élu de village. |
| Un Parisien | 9 | Même voix que Parisien. |
| L'Inspectrice | 9 | voix secondaire, à définir selon le rôle |
| Un Breton | 8 | Breton : exubérant, accent breton léger (taquin). |
| Tonton Gégé | 7 | Même voix que Gégé. |
| Parisien | 4 | Parisien : nerveux, citadin, un peu condescendant malgré lui. |
| Marguerite | 4 | Marguerite : une vache. Pas de parole : seulement « Meuh. » (effet sonore ou voix très sobre). |
| Mémé Josette | 4 | Mémé Josette : vieille dame, voix tremblante, enthousiaste. |
| Un vendeur de quinoa | 4 | Vendeur de quinoa : citadin bio, ton calme et un peu snob, qui perd ses certitudes. |
| Mme Hubert | 4 | Mme Hubert : dame bavarde, voix aiguë, intarissable sur sa hanche. |
| Breton | 3 | Même voix que Un Breton. |
| Le gendarme | 3 | Même voix que Gendarme. |
| Une Parisienne | 3 | Même voix que Parisienne. |
| Le maître-nageur | 3 | Maître-nageur : jeune homme sportif, sifflet, ton de surveillant poli mais ferme. |
| Parisienne | 2 | Parisienne : citadine, nerveuse, polie. |
| Client pressé | 2 | Client pressé : adulte stressé, voix agacée qui monte. |
| Client | 2 | Client : voix de l'autre côté d'une porte, étouffée. |
| Garde-barrière | 2 | Garde-barrière : homme moustachu, voix qui crie pour chasser les oies. |
| L'arbitre | 2 | Arbitre : voix autoritaire et sifflet, mais dépassée. |
| Père Bernard | 1 | Père Bernard : paysan âgé, bourru, vendeur madré. |
| Lemoine | 1 | Adjudant Lemoine : gendarme de la gendarmerie du village, autoritaire et excédé. |
| Lebrun | 1 | Lebrun : commerçant ou employé du Panier de Frouch, poli, conciliant. |
| Joueur du Picogny | 1 | Joueur du Picogny FC : sportif, voix lancée, ton de vestiaire. |
| Le soigneur | 1 | Soigneur : voix paisible, un peu perdue. |

## 3. Prononciation (à valider)

| Mot | Prononciation |
| --- | --- |
| Frouch | Village fictif de l'Eure : prononcer « frouch » (ou comme écrit), le « ou » long, « ch » de « chat ». |
| Frouch City | À dire à la française : « Frouch Cité » est une blague, « Frouch Citi » à l'anglaise ; choisir UNE prononciation et la garder. |
| Calva | Calvados, eau-de-vie de pomme : « calva ». |
| Chouchen | Hydromel breton : « chou-chenn ». |
| Bosc-Tenney | Avenue du Bosc-Tenney : « Bosc » comme « bosque », « Tenney » à la française (« Tè-né »). |
| Pommiers | Radio Pommiers : « pomm-iers » (comme des pommiers). |
| Hautefeuille | Inspectrice Hautefeuille : « Ote-feuille », le h est muet. |
| Clos Fleuri | Quartier rival : « Clo Fleuri » (le s est muet). |
| Picogny | Picogny FC (club de foot) : « Pi-co-gni ». |
| Odette | Mémé Odette : « O-dette ». |
| Kévin | Kévin : à la française, accent sur la dernière syllabe. |
| Dylan | Dylan : à la française (« Di-lan »). |

## 4. Sommaire

- [M01 — Le Calva de Tonton Gégé](#m01--le-calva-de-tonton-g-g)
- [M02 — Tuning du samedi soir](#m02--tuning-du-samedi-soir)
- [M03 — Battle de sono](#m03--battle-de-sono)
- [M04 — Le méchoui de la Saint-Jean](#m04--le-m-choui-de-la-saint-jean)
- [M05 — Les vaches sont de sortie](#m05--les-vaches-sont-de-sortie)
- [M06 — Les courses de 8 h](#m06--les-courses-de-8-h)
- [M07 — Le jus de pomme de Tonton Gégé](#m07--le-jus-de-pomme-de-tonton-g-g)
- [M08 — Les oies font grève](#m08--les-oies-font-gr-ve)
- [M09 — Le siège des Bretons](#m09--le-si-ge-des-bretons)
- [M10 — La foire aux fromages](#m10--la-foire-aux-fromages)
- [M11 — Course de tracteurs](#m11--course-de-tracteurs)
- [M12 — L'Inspectrice débarque](#m12--l-inspectrice-d-barque)
- [M13 — La nuit des lanternes](#m13--la-nuit-des-lanternes)
- [M14 — Le tir de slip](#m14--le-tir-de-slip)
- [M15 — Splinter Tuning](#m15--splinter-tuning)
- [M16 — Dylan veut ses pièces](#m16--dylan-veut-ses-pi-ces)
- [M17 — Le Picogny FC](#m17--le-picogny-fc)
- [M18 — Miss Patelin 2027](#m18--miss-patelin-2027)
- [M19 — Top à la vachette](#m19--top-la-vachette)
- [M20 — C'est pas mon soutif !](#m20--c-est-pas-mon-soutif)
- [M21 — Kenavo again !](#m21--kenavo-again)
- [M22 — Pastèque en piqué](#m22--past-que-en-piqu)
- [M23 — Les sangliers contre-attaquent](#m23--les-sangliers-contre-attaquent)
- [M24 — Ta mère la caissière](#m24--ta-m-re-la-caissi-re)
- [M25 — Savonnette les Bains](#m25--savonnette-les-bains)
- [M26 — Frouch Beach](#m26--frouch-beach)
- [M27 — DJ Musette](#m27--dj-musette)
- [M28 — Kikinoa Clash](#m28--kikinoa-clash)
- [M29 — La cave de la carrière](#m29--la-cave-de-la-carri-re)
- [M30 — Assaut Poul(allié)](#m30--assaut-poul-alli)

## 5. Répliques par mission

### M01 — Le Calva de Tonton Gégé

Héros (voix de « Vous ») : **Tonton Gégé**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m01_barrage_bluff_fail_plan1` | opening | **Gendarme** | Halte-là ! Papiers, cargaison, et ce sourire un peu trop large. |
| `m01_barrage_bluff_fail_plan2` | opening | **Tonton Gégé** | C'est… du jus de pomme, monsieur l'agent. Très pétillant. |
| `m01_barrage_bluff_fail_plan3` | opening | **Gendarme** | Je goûte pour vérifier… Hmm. Trois bouteilles saisies. Pour l'enquête. _[GLOU !]_ |
| `m01_barrage_bluff_ok_plan1` | opening | **Gendarme** | Halte ! Contrôle de gendarmerie. Qu'est-ce qu'il y a, là-dedans ? |
| `m01_barrage_bluff_ok_plan2` | opening | **Ginette** | Bonjour mon p'tit gars ! C'est le calva de la foire, pour la bonne cause : l'orphelinat des canards. |
| `m01_barrage_bluff_ok_plan3` | opening | **Gendarme** | Hum… pour les canards, hein. Allez, passez. Et le bonjour à Gégé ! _[CLAC !]_ |
| `m01_barrage_detour_plan1` | opening | **Tonton Gégé** | Un barrage ? Pas question de s'expliquer. On passe par les chemins de terre ! |
| `m01_barrage_detour_plan2` | opening | **Paulo** | Détour par les champs : quarante-cinq secondes de cahots garanties. Bouteilles à vos risques. |
| `m01_barrage_detour_plan3` | opening | **Ginette** | Doucement dans les ornières ! Et la barrière, on la laisse aux gendarmes. |
| `m01_barrage_diversion_plan1` | opening | **Kévin** | Au feu ! Au feu ! Tout le monde au feu ! _[AU FEU !]_ |
| `m01_barrage_diversion_plan2` | opening | **Gendarme** | Où ça ? Où ça ?! Tous avec moi, on y va ! |
| `m01_barrage_diversion_plan3` | opening | **Ginette** | La voie est libre : avancez, avancez, avant qu'ils reviennent ! |
| `m01_bridge_plan1` | bridge | **Paulo** | Flash spécial sur Radio Pommiers : l'inspectrice Hautefeuille, du Label Village Enchanté, visitera Frouch City vendredi, par le Train des Vacances. |
| `m01_bridge_plan2` | bridge | **Gégé** | Six jours, mes p'tits ! Le calva a fait la foire. Maintenant il faut du sport, de la musique, de la table, de la campagne… |
| `m01_bridge_plan3` | bridge | **Kévin** | Et moi, la Fusée est en pièces, et Dylan se frotte les mains. Il me faut des jantes, un pot… et un miracle. |
| `m01_done_plan1` | done | **Gégé** | Livraison faite, sans une bouteille de trop. Le Comité des fêtes va nous porter en triomphe. |
| `m01_done_plan2` | done | **Paulo** | Et sur Radio Pommiers : merci Gégé. Enfin, merci le calva. |
| `m01_failed_plan1` | failed | **Gégé** | Ben… on dira que c'était pour la science. |
| `m01_intro_plan1` | intro | **Paulo** | Ici Radio Pommiers : samedi, dix-sept heures, Frouch. Il fait beau, ça sent la pomme. |
| `m01_intro_plan2` | intro | **Inspectrice Hautefeuille** | À Frouch : je viendrai vendredi, par le train de 17 h 42, juger si votre village mérite le Label « Village Enchanté ». Surprenez-moi. |
| `m01_intro_plan3` | intro | **Ginette** | Le Label, c'est des touristes, des subventions et peut-être un rond-point. Sans lui, c'est la poste qui ferme. Et l'épicerie. |
| `m01_intro_plan4` | intro | **Gégé** | Six jours pour lui prouver que Frouch est vivant. Épreuve numéro un : vingt-quatre bouteilles de calva au Comité des fêtes. Discrètement. |
| `m01_intro_plan5` | intro | **Ginette** | Et les gendarmes ont mis un barrage pile sur la route. Évidemment. |
| `m01_label_plan1` | label | **Inspectrice Hautefeuille** | Repérage discret, avant la visite de vendredi. Douze bouteilles livrées sans une fêlure : la tradition tient debout. |
| `m01_label_plan2` | label | **Inspectrice Hautefeuille** | Épreuve « Tradition » : tamponnée. Première case de mon carnet. _[CHTAK !]_ |
| `m01_radio_plan1` | radio | **Paulo** | Radio Pommiers, 98.3, c'est Paulo aux platines ! Le calva de Tonton Gégé est arrivé entier à la foire. Pas une goutte de perdue. |
| `m01_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… la radio qui a du jus ! » |
| `m01_radio_plan3` | radio | **Paulo** | Samedi soir, tuning sur la place ! La Fusée de Kévin est en pièces et Dylan rigole déjà. Faut pas vendre la jante avant de l'avoir montée. |
| `m01_radio_plan4` | radio | **Paulo** | Restez sur la fréquence qui sent la pomme. On se retrouve après le disque ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m01_intro_01` | m01_intro | **Gégé** | Mon p'tit, vingt-quatre bouteilles de calva de dix-huit ans d'âge, et la foire ouvre à six heures ! |
| `m01_intro_02` | m01_intro | **Ginette** | Et pas une de cassée, hein ! Ma cousine Odette l'a dit : « le calva, ça se transporte comme un nouveau-né. » |
| `m01_intro_03` | m01_intro | **Kévin** | Moi je fais diversion si les gendarmes s'en mêlent. J'ai un fanion. |
| `m01_intro_04` | m01_intro | **Gégé** | Un fanion ? Mais qu'est-ce que tu veux faire avec un fanion ? |
| `m01_intro_05` | m01_intro | **Kévin** | Je ne sais pas encore. Mais il est très grand. |
| `m01_crates_01` | m01_crates | **Gégé** | Les caisses sont dans la cave, la grange, le poulailler et… oui, le fumier. Ne me regarde pas comme ça. |
| `m01_crates_02` | m01_crates | **Paulo** | Ici Radio Pommiers, il est dix-sept heures. Le fumier, c'est très bon pour le bouquet. _[KSSSH…]_ |
| `m01_road_01` | m01_road | **Gégé** | Doucement dans les nids-de-poule, mon gars. Un cahot, et c'est une bouteille qui se meurt. |
| `m01_road_02` | m01_road | **Ginette** | Il roule comme ma belle-mère en solex ! |
| `m01_checkpoint_01` | m01_checkpoint | **Ginette** | Un barrage ! De l'avenue du Bosc-Tenney ! On est cuits. |
| `m01_checkpoint_02` | m01_checkpoint | **Kévin** | Ou alors on fait diversion. Je sors mon fanion. |
| `m01_checkpoint_03` | m01_checkpoint | **Gégé** | Surtout pas le fanion. |
| `m01_fair_01` | m01_fair | **Gégé** | Voilà la foire ! Plus que le stand du Comité, et qu'on ne nous voie pas. |
| `m01_done_01` | m01_done | **Gégé** | Alors, ça c'est de la livraison ! Le Comité des fêtes va nous porter en triomphe. ! _[TADAAAA !]_ |
| `m01_done_02` | m01_done | **Ginette** | Du calme, Gégé, c'est le calva qui parle. |
| `m01_failed_01` | m01_failed | **Gégé** | Ben… on dira que c'était pour la science. _[OUPS…]_ |
| `m01_pothole_hit_01` | m01_pothole_hit | **Gégé** | Aïe ! Une bouteille de moins. Ça fait mal comme une dent. ! _[CLING !]_ |
| `m01_pothole_hit_02` | m01_pothole_hit | **Ginette** | Ralentis, mon garçon ! |
| `m01_tractor_01` | m01_tractor | **Gégé** | Un tracteur. À cette vitesse-là, on est à la foire pour la Toussaint. |
| `m01_tractor_02` | m01_tractor | **Kévin** | On le double ? |
| `m01_tractor_03` | m01_tractor | **Gégé** | Avec un chargement fragile ? Patience, mon gars, patience. |
| `m01_cows_01` | m01_cows | **Ginette** | Des vaches ! Normandes, en plus. Elles ont le droit de passer, c'est leur route. ! _[MEUUUH !]_ |
| `m01_cows_02` | m01_cows | **Kévin** | Je klaxonne ? |
| `m01_horn_01` | m01_horn | **Kévin** | Pouet pouet ! Ça marche, elles filent ! |
| `m01_bluff_ok_01` | m01_bluff_ok | **Ginette** | Bonjour, monsieur l'agent ! C'est pour la bonne cause ! |
| `m01_bluff_ok_02` | m01_bluff_ok | **Gendarme** | Allez, circulez, et bonne foire à tous. |
| `m01_bluff_fail_01` | m01_bluff_fail | **Gendarme** | Je goûte pour vérifier. Pour la science, vous comprenez. GLOU _[GLOU GLOU]_ |
| `m01_bluff_fail_02` | m01_bluff_fail | **Gégé** | Mon calva… |
| `m01_diversion_01` | m01_diversion | **Kévin** | AU FEU ! AU FEU ! Je ne sais pas où, mais au feu ! ! _[FIIIIIT !]_ |
| `m01_diversion_02` | m01_diversion | **Gendarme** | Où ça ?! Où ça ?! |
| `m01_bottles_broken_01` | m01_bottles_broken | **Gégé** | Ça sent le calva jusqu'à Lisieux. ! _[CRAAAC !]_ |
| `m01_crate_pickup_01` | m01_crate_pickup | **Gégé** | Ça pèse comme un nouveau-né, mais ça se transporte mieux. |
| `m01_guide_01` | m01_guide | **Gégé** | Suis la balise, mon p'tit : on y va ensemble, mais c'est toi qui portes ! |

#### Radio et répliques dans les textes de mission

| id | Type | Locuteur | Texte |
| --- | --- | --- | --- |
| `m01_radio_01` | message radio | **Paulo** | Barrage en vue plus loin : un gendarme et sa moustache. Ginette est en position, Kévin aussi. |
| `m01_radio_02` | message radio | **Paulo** | Dernier checkpoint ! Le barrage est devant vous, doucement. |
| `m01_radio_03` | message radio | **Paulo** | La voie est libre ! Le stand du Comité est juste après le barrage, sur la même avenue : je vous vois d'ici. |
| `m01_radio_04` | message radio | **Paulo** | Le barrage est devant vous ! Moi je dis : laissez parler Ginette. |
| `m01_radio_05` | message radio | **Paulo** | Les vaches ! Elles sont trois, elles broutent le bitume. Un coup de klaxon et elles décampent. |
| `m01_radio_06` | message radio | **Paulo** | Plus que trois minutes avant la fin de la foire ! |
| `m01_radio_07` | message radio | **Paulo** | Sur la route : des nids-de-poule, un tracteur et, paraît-il, des vaches. Klaxonnez [H] ! |
| `m01_radio_08` | message radio | **Paulo** | Tout est à bord ? Alors roulez doux : chaque cahot coûte une bouteille. |
| `m01_radio_09` | message radio | **Paulo** | Tracteur devant ! Il fait du 11 à l'heure, c'est Lepommier, il ne s'arrête jamais. |
| `m01_radio_10` | message radio | **Paulo** | Vous arrivez au barrage sans passer les checkpoints : retournez au checkpoint %d. |
| `m01_radio_11` | message radio | **Paulo** | Vous passez à contresens : refaites le checkpoint %d dans le bon sens ! |
| `m01_replique_01` | réplique dans le texte | **Ginette** | Bonjour mon p'tit gars, c'est pour la bonne cause ! |

### M02 — Tuning du samedi soir

Héros (voix de « Vous ») : **Kévin**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m02_bridge_plan1` | bridge | **Dylan** | Bravo, vous avez gagné la course. Ça arrive. Mais demain, le Clos Fleuri vous coupe le son. On verra qui fait danser l'inspectrice. |
| `m02_bridge_plan2` | bridge | **Ginette** | Le Clos Fleuri a loué un camion de baffles. Chez nous, on a une rallonge de vingt mètres et mon tablier de combat. |
| `m02_bridge_plan3` | bridge | **Kévin** | Et le caisson de la Fusée. Il fait vibrer les verres. Surtout ceux des gendarmes. |
| `m02_done_plan1` | done | **Paulo** | Verdict du jury : la Fusée est officiellement la plus bruyante du canton. |
| `m02_done_plan2` | done | **Kévin** | Dylan a promis sa revanche. Dimanche, après la messe. |
| `m02_failed_plan1` | failed | **Paulo** | La Fusée cale au feu vert. Dylan applaudit poliment. |
| `m02_intro_plan1` | intro | **Paulo** | Samedi, dix-neuf heures. Dylan a défié tout le quartier : drag à vingt et une heures, sur la route de campagne. |
| `m02_intro_plan2` | intro | **Kévin** | La Fusée a besoin de jantes, d'un pot et de néons. Beaucoup de néons. |
| `m02_intro_plan3` | intro | **Gégé** | Chez Dugenou, on trouve de tout. Surtout ce qu'on ne cherchait pas. |
| `m02_label_plan1` | label | **Inspectrice Hautefeuille** | Une voiture orange qui fait un bruit d'avion, et toute la jeunesse du canton autour. Frouch a une jeunesse. |
| `m02_label_plan2` | label | **Inspectrice Hautefeuille** | « Jeunesse » : tamponnée. Et je ne dirai à personne que j'ai tapé du pied. _[CHTAK !]_ |
| `m02_radio_plan1` | radio | **Paulo** | Résultat du tuning : la Fusée de Kévin est officiellement la voiture la plus bruyante du canton. Les vitraux de l'église confirment. |
| `m02_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! » |
| `m02_radio_plan3` | radio | **Paulo** | Prochain rendez-vous : battle de sono contre le Clos Fleuri. Et là, mes amis, c'est votre serviteur qui pousse les potards. |
| `m02_radio_plan4` | radio | **Paulo** | Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m02_intro_01` | m02_intro | **Kévin** | La Fusée, c'est ma bête, mais là elle est pas prête pour le samedi soir. |
| `m02_intro_02` | m02_intro | **Gégé** | Dylan t'a défié ? Dylan, le fils du garagiste, avec sa Sapristi GT ? |
| `m02_intro_03` | m02_intro | **Kévin** | Quatre cents mètres. À vingt et une heures sur la piste. Il me faut des jantes, un pot, des néons… |
| `m02_intro_04` | m02_intro | **Ginette** | Et du bon goût, surtout. Je te marchande ça en deux coups de cuillère à pot. |
| `m02_parts_01` | m02_parts | **Ginette** | La casse Dugenou, le père Bernard, le magasin Auto Bling. Et la cour de Dylan, mais ça, c'est entre nous. |
| `m02_assembly_01` | m02_assembly | **Kévin** | Pas de panique, j'ai le cric. Et un bout de ficelle, au cas où. ! _[CLAC !]_ |
| `m02_test_drive_01` | m02_test_drive | **Kévin** | Doucement devant le radar, c'est un coin à retraités. Soixante, pas un de plus ! |
| `m02_drag_01` | m02_drag | **Dylan** | Alors, Kévin, ta tondeuse démarre ? ! _[VROUM !]_ |
| `m02_drag_02` | m02_drag | **Kévin** | Elle ronronne, Dylan. Elle ronronne. |
| `m02_done_win_01` | m02_done_win | **Kévin** | On a gagné ! On a gagné contre Dylan ! ! _[TADAAAA !]_ |
| `m02_done_win_02` | m02_done_win | **Gégé** | Quel bel engin. Et dire que c'était une tondeuse. |
| `m02_done_lose_01` | m02_done_lose | **Dylan** | Retourne à la ferme, Kévin ! |
| `m02_done_lose_02` | m02_done_lose | **Kévin** | La prochaine fois, c'est moi qui ris. |
| `m02_failed_01` | m02_failed | **Kévin** | Vingt et une heures, et la Fusée dort au garage. Ça m'apprendra à fouiller dans les casses. _[OUPS…]_ |
| `m02_haggle_ok_01` | m02_haggle_ok | **Ginette** | Tope là, père Bernard ! Et un pot pour la route ! ! _[CLING !]_ |
| `m02_haggle_no_01` | m02_haggle_no | **Père Bernard** | Pour ce prix-là, je le garde, mon pot. _[HMPF]_ |
| `m02_steal_01` | m02_steal | **Kévin** | Les néons de Dylan ! Ils vont lui manquer, hein. |
| `m02_steal_02` | m02_steal | **Ginette** | Kévin, on ne vole pas, on emprunte. |
| `m02_casse_bingo_01` | m02_casse_bingo | **Kévin** | Des jantes quasi neuves ! Personne dans la casse, personne ne saura. ! _[CHUT !]_ |
| `m02_assembly_fail_01` | m02_assembly_fail | **Kévin** | Elle est de travers. Un peu. Elle a un petit côté artisanal. ! _[BOING !]_ |
| `m02_flash_01` | m02_flash | **Gégé** | Flash ! Un radar ! Ben mon vieux, c'est la Fusée ou le TGV ? ! _[FLASH !]_ |
| `m02_jury_01` | m02_jury | **Ginette** | Le jury délibère. Je me tiens bien droite, au cas où. |
| `m02_turbo_early_01` | m02_turbo_early | **Kévin** | Mon moteur ! Il a fait « pfffffff » ! _[PFFFFF…]_ |
| `m02_guide_01` | m02_guide | **Ginette** | Par ici, mon grand ! La balise te montre le chemin, moi je te suis. |

#### Radio et répliques dans les textes de mission

| id | Type | Locuteur | Texte |
| --- | --- | --- | --- |
| `m02_replique_01` | réplique dans le texte | **Le père Bernard** | Tu t'approches… mais pas assez. |
| `m02_replique_02` | réplique dans le texte | **Le père Bernard** | Pour ce prix-là, je le garde ! |

### M03 — Battle de sono

Héros (voix de « Vous ») : **Paulo**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m03_bridge_plan1` | bridge | **Paulo** | Résultat de la battle : les Pommiers l'emportent. Le Clos Fleuri promet de ne plus jamais prêter ses baffles. |
| `m03_bridge_plan2` | bridge | **Gégé** | L'inspectrice aime la bonne table, paraît-il. Le Comité des fêtes organise un méchoui pour la Saint-Jean ! |
| `m03_bridge_plan3` | bridge | **Ginette** | Un agneau entier, une broche, du charbon. Le village va sentir bon jusqu'à Paris. |
| `m03_done_plan1` | done | **Paulo** | Les Pommiers l'emportent. Les poules du Clos Fleuri applaudissent, par politesse. |
| `m03_failed_plan1` | failed | **Ginette** | La sono est saisie. Elle sera rendue lundi, après la sieste du gendarme. |
| `m03_intro_plan1` | intro | **Paulo** | Battle de sono entre les Pommiers et le Clos Fleuri : trois manches, tapage nocturne tout juste toléré. |
| `m03_intro_plan2` | intro | **Kévin** | Les enceintes sont prêtes. Les voisins, un peu moins. |
| `m03_intro_plan3` | intro | **Ginette** | Ils osent venir avec cette musique ? Dans notre lotissement ? |
| `m03_label_plan1` | label | **Inspectrice Hautefeuille** | J'ai encore les oreilles qui vibrent. Mais c'était juste. Presque juste. Frouch a de la musique. |
| `m03_label_plan2` | label | **Inspectrice Hautefeuille** | « Musique » : tamponnée. Fort, le tampon, pour qu'ils l'entendent. _[CHTAK !]_ |
| `m03_radio_plan1` | radio | **Paulo** | Battle de sono gagnée ! Les poules du Clos Fleuri ont applaudi. Bon, elles applaudissent tout, mais ça compte. |
| `m03_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… même les vaches nous écoutent ! » |
| `m03_radio_plan3` | radio | **Paulo** | Ce soir, c'est la Saint-Jean : méchoui pour huit, grand feu, et les chiens du quartier ont déjà réservé leur place. |
| `m03_radio_plan4` | radio | **Paulo** | Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m03_intro_01` | m03_intro | **Gégé** | Le Clos Fleuri veut nous couper le son ! Cette année, on gagne la battle de sono. |
| `m03_intro_02` | m03_intro | **Ginette** | J'ai ma rallonge de vingt mètres, et mon tablier de combat. |
| `m03_intro_03` | m03_intro | **Kévin** | Moi j'ai le caisson de la Fusée. Il fait vibrer les verres, c'est dire. |
| `m03_setup_01` | m03_setup | **Gégé** | Un caisson, une rallonge, un groupe électrogène. Rien d'autre, pas de baguette magique. |
| `m03_round_01` | m03_round | **Gégé** | Allez les jeunes, on balance la musette ! Les anciens suivent, les jeunes aussi, si on est bons. BOUM BOUM _[BOUM BOUM BOUM]_ |
| `m03_round_02` | m03_round | **Gégé** | Écoute bien : tu montes sur la scène, puis tu tapes la flèche pile quand elle touche la ligne. |
| `m03_round_03` | m03_round | **Ginette** | Et tu restes près de la sono, sinon personne n'entend ! |
| `m03_done_win_01` | m03_done_win | **Gégé** | Le Clos Fleuri range ses enceintes ! Victoire pour le lotissement des Pommiers ! ! _[TADAAAA !]_ |
| `m03_done_lose_01` | m03_done_lose | **Ginette** | Ils nous ont eus. Mais on a bien rigolé. |
| `m03_failed_seized_01` | m03_failed_seized | **Gendarme** | Je saisis la sono. Au nom de la tranquillité, de la loi et de la sieste. ! _[KLAC !]_ |
| `m03_failed_late_01` | m03_failed_late | **Gégé** | Trop tard. La nuit est tombée, pas la sono. |
| `m03_sabotage_blocked_01` | m03_sabotage_blocked | **Ginette** | Pas touche à ma rallonge ! ! _[PAF !]_ |
| `m03_sabotage_hit_01` | m03_sabotage_hit | **Kévin** | C'est quoi, cette fausse note ? On dirait un accordéon qui se rhume. ! _[POUÏÏÏK !]_ |
| `m03_lemoine_01` | m03_lemoine | **Lemoine** | Il est dix heures du soir ! Les gens normaux dorment ! ! _[BLAM !]_ |
| `m03_police_01` | m03_police | **Gendarme** | On nous a signalé du bruit. Beaucoup de bruit. Une sono très… musette. |
| `m03_police_02` | m03_police | **Gégé** | Un barbecue, monsieur le gendarme ? Les merguez sont bien chaudes. _[TSSSSS]_ |
| `m03_guide_01` | m03_guide | **Kévin** | La balise, là-bas ! Je te montre, mais c'est toi le DJ. |

#### Radio et répliques dans les textes de mission

| id | Type | Locuteur | Texte |
| --- | --- | --- | --- |
| `m03_replique_01` | réplique dans le texte | **Personne** | C'est bien chez vous que ça fait du bruit ! |

### M04 — Le méchoui de la Saint-Jean

Héros (voix de « Vous ») : **Ginette**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m04_bridge_plan1` | bridge | **Mémé Odette** | Votre méchoui sentait si bon que mes vaches ont voulu goûter. J'ai laissé la barrière ouverte une minute, mon p'tit. Une minute. |
| `m04_bridge_plan2` | bridge | **Ginette** | Huit vaches dans le pré avant l'aube. L'inspectrice adore la campagne, tant que la campagne reste de l'autre côté de la barrière. |
| `m04_bridge_plan3` | bridge | **Kévin** | Je les garde en rêve. Vous, rabattez-les en vrai. |
| `m04_done_plan1` | done | **Gégé** | Quatre tables servies et pas un gigot volé. Un record cantonal. |
| `m04_done_plan2` | done | **Paulo** | Les flammes montent, les chiens dorment enfin. |
| `m04_failed_plan1` | failed | **Gégé** | Le méchoui est… très croustillant. On dira que c'est voulu. |
| `m04_intro_plan1` | intro | **Paulo** | Saint-Jean : méchoui géant sur la place. L'agneau est à la ferme, le charbon chez Lebrun-Dupré. |
| `m04_intro_plan2` | intro | **Gégé** | Ça sent déjà bon. Surtout, ne rien laisser brûler. |
| `m04_intro_plan3` | intro | **Ginette** | Et le bûcher, on l'allume à la fin. À la fin, Gégé. |
| `m04_label_plan1` | label | **Inspectrice Hautefeuille** | Huit assiettes servies, et même les chiens sont repartis contents. On mange bien, ici. |
| `m04_label_plan2` | label | **Inspectrice Hautefeuille** | « Table » : tamponnée. Il y a un peu de sauce sur la case, tant pis. _[CHTAK !]_ |
| `m04_radio_plan1` | radio | **Paulo** | Méchoui servi, feu allumé, pas un gigot volé. Les chiens du quartier dorment, le ventre plein de déception. |
| `m04_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… la radio qui a du jus ! » |
| `m04_radio_plan3` | radio | **Paulo** | Demain à l'aube, alerte : la barrière de Mémé Odette est restée ouverte. Huit vaches normandes visitent le village. |
| `m04_radio_plan4` | radio | **Paulo** | Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m04_intro_01` | m04_intro | **Gégé** | Le Comité des fêtes veut un méchoui pour la Saint-Jean. Huit convives, un agneau, pas un de raté. |
| `m04_intro_02` | m04_intro | **Ginette** | Moi je sers. Ma serviette sur le bras, et le sourire jusqu'aux oreilles. |
| `m04_intro_03` | m04_intro | **Kévin** | Moi je garde le feu des chiens. Enfin, les chiens du feu. Enfin, vous voyez. |
| `m04_gather_01` | m04_gather | **Gégé** | L'agneau à la ferme, la broche chez moi, le charbon chez Lebrun-Dupré. Rien que de très simple. |
| `m04_fire_01` | m04_fire | **Gégé** | Le secret, c'est la braise. Ni trop chaude, ni trop froide. Comme un bon café. _[TSSSSS]_ |
| `m04_serve_01` | m04_serve | **Ginette** | À table ! À table, mesdames et messieurs, c'est tout chaud ! ! _[MIAM !]_ |
| `m04_bonfire_01` | m04_bonfire | **Gégé** | Et maintenant, le bûcher ! Un grand feu pour saluer l'été ! |
| `m04_done_01` | m04_done | **Ginette** | Quel méchoui ! Même Mémé Odette a demandé du rab. ! PSCHIIIT _[BOUM ! PSCHIIIT]_ |
| `m04_failed_burnt_01` | m04_failed_burnt | **Gégé** | Il est… noir. Noir comme mon chapeau. _[COUIC…]_ |
| `m04_failed_late_01` | m04_failed_late | **Ginette** | Trop tard. Les invités ont pris des sandwichs. |
| `m04_dog_comes_01` | m04_dog_comes | **Kévin** | Un chien ! Il a flairé l'agneau ! OUAF ! _[OUAF OUAF !]_ |
| `m04_dog_shooed_01` | m04_dog_shooed | **Kévin** | Fous le camp, saucisson ! ! _[HOP !]_ |
| `m04_dog_stole_01` | m04_dog_stole | **Gégé** | Mon gigot ! Il s'est enfui avec mon gigot ! ! _[SCHLOUP !]_ |
| `m04_guide_01` | m04_guide | **Gégé** | Suis la balise, je marche devant. Le méchoui, c'est toi qui le fais ! |

### M05 — Les vaches sont de sortie

Héros (voix de « Vous ») : **Mémé Odette**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m05_bridge_plan1` | bridge | **Mémé Odette** | Merci, les enfants. En remerciement, voilà un camembert qui marche tout seul. Ne le laissez pas près de l'inspectrice. |
| `m05_bridge_plan2` | bridge | **Ginette** | Pour le banquet d'accueil, il faut des courses. Le Panier de Frouch ouvre à huit heures, avec Josette et sa file. |
| `m05_bridge_plan3` | bridge | **Gégé** | À deux à l'heure, sans courir. Comme Mme Hubert qui cause devant les yaourts. |
| `m05_done_plan1` | done | **Mémé Odette** | Les huit sont rentrées ! Tiens, un fromage. Il sent fort, mais il est bon. |
| `m05_failed_plan1` | failed | **Mémé Odette** | Elles ont préféré la liberté. On les reverra à la fête de la pomme. |
| `m05_intro_plan1` | intro | **Paulo** | Alerte à Frouch : huit vaches se sont fait la malle pendant la nuit. |
| `m05_intro_plan2` | intro | **Mémé Odette** | Ma barrière était ouverte ! Elles sont parties prendre l'air. |
| `m05_intro_plan3` | intro | **Kévin** | Huit vaches, un sifflet et du courage. On y va. |
| `m05_label_plan1` | label | **Inspectrice Hautefeuille** | Huit vaches rentrées avant le lever du jour. Même la grosse, Marguerite, qui avait l'air très décidée. |
| `m05_label_plan2` | label | **Inspectrice Hautefeuille** | « Campagne » : tamponnée. Un peu de bouse sur le carnet : ça fait authentique. _[CHTAK !]_ |
| `m05_radio_plan1` | radio | **Paulo** | Les huit vaches sont rentrées avant le laitier. Mémé Odette distribue du fromage. Il sent fort, mais il est bon. |
| `m05_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! » |
| `m05_radio_plan3` | radio | **Paulo** | Demain, huit heures, ouverture du Panier de Frouch. Six articles, un cabas à roulettes et des clients pressés. Courage. |
| `m05_radio_plan4` | radio | **Paulo** | La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m05_intro_01` | m05_intro | **Ginette** | Mémé Odette a laissé la barrière ouverte. Huit vaches se baladent dans le pré. |
| `m05_intro_02` | m05_intro | **Kévin** | Huit ! Elles sont au moins quarante dans mon rêve. |
| `m05_intro_03` | m05_intro | **Gégé** | Tu rêves toujours de vaches ? Allez, rabats-moi ça avant le laitier. |
| `m05_herd_01` | m05_herd | **Ginette** | Elles vous fuient si vous courez dessus. Placez-vous derrière elles, et sifflez ! ! _[FIIIIIT !]_ |
| `m05_herd_02` | m05_herd | **Marguerite** | Meuuuh. (Je ne rentre pas.) ! _[MEUUUH !]_ |
| `m05_gate_01` | m05_gate | **Gégé** | Fermez la barrière, que Mémé Odette ne nous cherche pas des noises. |
| `m05_done_01` | m05_done | **Ginette** | Toutes rentrées, jusqu'à Marguerite ! Quel troupeau, mes amis. ! _[MEUUUH !]_ |
| `m05_cow_in_01` | m05_cow_in | **Kévin** | Une de plus à l'abri. Et elle n'a même pas dit merci. |
| `m05_guide_01` | m05_guide | **Ginette** | Les vaches sont de ce côté ! Place-toi derrière elles et siffle. |

### M06 — Les courses de 8 h

Héros (voix de « Vous ») : **Tonton Gégé**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m06_bridge_plan1` | bridge | **Josette** | Courses faites, caddie plein. Dites à Gégé que la caisse dix reste ouverte pour les héros du banquet. |
| `m06_bridge_plan2` | bridge | **Gégé** | Pour fêter ça, ma cuvée spéciale de jus de pomme. Un petit verre, juste pour goûter, hein ! |
| `m06_bridge_plan3` | bridge | **Ginette** | Moi, je garde la clé de secours. On ne sait jamais. |
| `m06_done_plan1` | done | **Paulo** | Courses faites, caddie plein, il est presque midi. C'est la gloire. |
| `m06_failed_plan1` | failed | **Ginette** | Le magasin ferme. Le frigo attendra demain. |
| `m06_intro_plan1` | intro | **Paulo** | Huit heures pile : l'heure des courses… et des anciens qui ont tout leur temps. |
| `m06_intro_plan2` | intro | **Ginette** | Le caddie à deux à l'heure, la liste à rallonge, et la caisse un fermée. Comme d'habitude. |
| `m06_intro_plan3` | intro | **Gégé** | On ne double pas Mme Hubert. On l'attend, avec le sourire. |
| `m06_label_plan1` | label | **Inspectrice Hautefeuille** | Six articles à deux kilomètres-heure, et personne n'a klaxonné. Le troisième âge est vivant. |
| `m06_label_plan2` | label | **Inspectrice Hautefeuille** | « Troisième âge » : tamponnée. Plus que deux cases. _[CHTAK !]_ |
| `m06_radio_plan1` | radio | **Paulo** | Courses faites, cabas plein, il est presque midi. Au Panier de Frouch, on parle déjà d'une plaque commémorative. |
| `m06_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… même les vaches nous écoutent ! » |
| `m06_radio_plan3` | radio | **Paulo** | Mercredi, fête de la pomme, et le jus maison de Tonton Gégé est… vif. Je n'en dis pas plus. Les toilettes non plus. |
| `m06_radio_plan4` | radio | **Paulo** | C'était Paulo, sur Radio Pommiers. Ne touchez pas au bouton, il est collé de toute façon ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m06_intro_01` | m06_intro | **Josette** | Bonjour ! C'est ouvert, madame ! Prenez votre temps, on a toute la matinée. ! _[BZZZT !]_ |
| `m06_intro_02` | m06_intro | **Vous** | J'ai ma liste, mon cabas, et mes lunettes de près. Je ne me presse pas. |
| `m06_intro_03` | m06_intro | **Gégé** | Ginette papote déjà avec Mme Hubert, moi je prends le cidre et les palets. À deux à l'heure, c'est du sport ! |
| `m06_shop_01` | m06_shop | **Josette** | N'oubliez pas, c'est à droite pour le camembert, à gauche pour la litière. Ou l'inverse. |
| `m06_pay_01` | m06_pay | **Josette** | Alors, ça fait dix-sept euros quarante-trois. Vous avez la monnaie ? |
| `m06_pay_02` | m06_pay | **Vous** | Attendez, je dois avoir ça au fond du sac… ! _[CLING !]_ |
| `m06_exit_01` | m06_exit | **Josette** | Merci, à demain ! Et bonne journée, madame ! |
| `m06_done_01` | m06_done | **Vous** | Voilà, le cabas est plein. Quelle matinée ! ! _[TADAAAA !]_ |
| `m06_failed_evicted_01` | m06_failed_evicted | **Lebrun** | Madame, je vous raccompagne gentiment. Revenez à dix heures, il y aura moins de monde. |
| `m06_failed_late_01` | m06_failed_late | **Josette** | Nous fermons pour la pause de midi, madame. Revenez cet après-midi. |
| `m06_incident_01` | m06_incident | **Client pressé** | Dites donc, vous allez bouger ?! J'ai un train, moi ! ! _[GRRR !]_ |
| `m06_pass_01` | m06_pass | **Vous** | Après vous, je vous en prie. Moi, j'ai le temps. ! _[DING !]_ |
| `m06_pass_02` | m06_pass | **Client pressé** | Merci, madame. Vraiment. |
| `m06_coin_fail_01` | m06_coin_fail | **Vous** | Pas cette pièce-là… celle-là… ah, non. ? _[CLING ?]_ |
| `m06_coin_fail_02` | m06_coin_fail | **Josette** | Prenez votre temps, madame. |
| `m06_hubert_01` | m06_hubert | **Mme Hubert** | Ah, mais c'est vous ! Alors, ma hanche, figurez-vous qu'hier… _[BLABLABLA]_ |
| `m06_chat_cut_01` | m06_chat_cut | **Vous** | Bon, faut que j'y aille, Mme Hubert, mon camembert m'attend. |
| `m06_chat_cut_02` | m06_chat_cut | **Mme Hubert** | Elle est toujours pressée, celle-là… _[HMPF]_ |
| `m06_item_01` | m06_item | **Vous** | Sans conservateurs, sans colorants, sans prise de tête. |
| `m06_guide_01` | m06_guide | **Gégé** | Tout doux : la balise te dit où aller, et on y va à deux à l'heure ! |

#### Radio et répliques dans les textes de mission

| id | Type | Locuteur | Texte |
| --- | --- | --- | --- |
| `m06_replique_01` | réplique dans le texte | **Mme Hubert** | Ah, mais c'est vous ! Je vous raconte pour ma hanche… |
| `m06_replique_02` | réplique dans le texte | **Pièce** | Voilà, voilà. |
| `m06_replique_03` | réplique dans le texte | **Un** | Dites donc, vous allez bouger ?! |

### M07 — Le jus de pomme de Tonton Gégé

Héros (voix de « Vous ») : **Kévin**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m07_bridge_plan1` | bridge | **Vous** | Porte refermée, dignité sauve. Il paraît que la radio a une nouvelle. |
| `m07_bridge_plan2` | bridge | **Paulo** | Flash : le Train des Vacances de 17 h 42 est annoncé, Parisiens à bord… et l'inspectrice Hautefeuille. Les oies de Mémé Odette ont un projet. |
| `m07_bridge_plan3` | bridge | **Mémé Odette** | Elles ont décidé de faire grève. À la gare, mes p'tits, tout de suite. |
| `m07_done_plan1` | done | **Gégé** | Porte refermée, grand soupir. La dignité est sauve. |
| `m07_failed_plan1` | failed | **Paulo** | Et ce fut un grand « PRRRT ». On fera comme si de rien n'était. Le voisin a tout vu. |
| `m07_intro_plan1` | intro | **Paulo** | Fête de la pomme, seize heures. Le jus de Tonton Gégé est… un peu vif. |
| `m07_intro_plan2` | intro | **Gégé** | Goûte donc ! Il fermente doucement depuis mars. |
| `m07_intro_plan3` | intro | **Paulo** | Les toilettes publiques, là. Premier réflexe : y aller. Sauf que tout le village a goûté le même jus… |
| `m07_intro_plan4` | intro | **Paulo** | Et si c'est la queue, direction chez vous, là-bas, tout au bout. Bonne chance. |
| `m07_label_plan1` | label | **Inspectrice Hautefeuille** | Nous ne noterons pas les détails. Disons que la convivialité a été… pressante. |
| `m07_label_plan2` | label | **Inspectrice Hautefeuille** | « Convivialité » : tamponnée. Je me lave les mains d'abord. _[CHTAK !]_ |
| `m07_radio_plan1` | radio | **Paulo** | Tonton Gégé a atteint les toilettes à temps. La dignité du village est sauve. Le jus de pomme, lui, reste en observation. |
| `m07_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… la radio qui a du jus ! » |
| `m07_radio_plan3` | radio | **Paulo** | Vendredi, le Train des Vacances ramène les Parisiens. Et les oies de Mémé Odette ont préparé un comité d'accueil. |
| `m07_radio_plan4` | radio | **Paulo** | Restez sur la fréquence qui sent la pomme. On se retrouve après le disque ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m07_intro_01` | m07_intro | **Gégé** | Un petit verre de mon jus de pomme, mon p'tit ? Cuvée spéciale, un peu… vive. |
| `m07_intro_02` | m07_intro | **Vous** | Merci, c'est très bon. Ça pique un peu. Ça gargouille, aussi. ! _[GRRRBLOUP !]_ |
| `m07_intro_03` | m07_intro | **Gégé** | Ah ben ça, c'est qu'il travaille ! Cours aux toilettes publiques, tiens. Vite. Et sinon, chez toi. |
| `m07_intro_04` | m07_intro | **Ginette** | Je file ouvrir ta porte. J'ai la clé de secours, comme toujours. |
| `m07_run_01` | m07_run | **Vous** | Les toilettes publiques, tout de suite. Tenir, tenir, tenir. |
| `m07_run_02` | m07_run | **Gégé** | Serre, mon gars, serre ! Mais pas trop longtemps, les muscles, ça se fatigue ! |
| `m07_done_home_01` | m07_done_home | **Vous** | AAAAAH. Voilà. La vie est belle. ! _[AAAAH !]_ |
| `m07_done_home_02` | m07_done_home | **Ginette** | Eh ben dis donc, tu l'as échappé belle. |
| `m07_done_wc_01` | m07_done_wc | **Vous** | Les toilettes publiques… Pas très glorieux, mais je suis sauvé. ! _[AAAAH !]_ |
| `m07_done_wc_02` | m07_done_wc | **Ginette** | L'essentiel, c'est la dignité. |
| `m07_failed_accident_01` | m07_failed_accident | **Gégé** | Ben… je t'avais dit que mon jus était vif. ! _[PRRRRT !]_ |
| `m07_failed_accident_02` | m07_failed_accident | **Vous** | On ne parle plus jamais de cette journée. |
| `m07_failed_late_01` | m07_failed_late | **Gégé** | Trop tard, mon garçon. La nuit est tombée sur ton ventre. _[PRRRT…]_ |
| `m07_spasm_01` | m07_spasm | **Vous** | Aïe ! Une crampe ! Ne pas lâcher, ne pas lâcher… ! _[GLOUPS !]_ |
| `m07_clench_01` | m07_clench | **Vous** | Les fesses serrées, les genoux en dedans. Marche de crabe. |
| `m07_released_01` | m07_released | **Vous** | Mes muscles ! Ils lâchent ! Pas maintenant ! ! _[OUPS !]_ |
| `m07_hubert_01` | m07_hubert | **Mme Hubert** | Ah, mais c'est vous ! Alors, ma hanche, figurez-vous qu'hier… _[BLABLABLA]_ |
| `m07_hubert_02` | m07_hubert | **Vous** | Mme Hubert, c'est que… je suis un peu pressé. |
| `m07_hubert_diverted_01` | m07_hubert_diverted | **Kévin** | Ma tante, vous avez vu mon fanion ? Il est très grand ! |
| `m07_hubert_diverted_02` | m07_hubert_diverted | **Mme Hubert** | Ah, ça, mon garçon, le fanion… |
| `m07_dog_01` | m07_dog | **Vous** | Ouaf ?! Mon cœur ! Et le reste ! OUAF ! _[OUAF OUAF !]_ |
| `m07_queue_01` | m07_queue | **Client** | Occupé ! Il y en a pour un moment ! TOC ! _[TOC TOC !]_ |
| `m07_wc_full_01` | m07_wc_full | **Client** | Ma p'tite dame, y'a la queue depuis midi ! Tout le monde a goûté le jus de Gégé ! ! _[GRRRBLOUP !]_ |
| `m07_wc_full_02` | m07_wc_full | **Vous** | Ah non, non, non… Chez moi, alors. Courir. Serrer. |
| `m07_door_locked_01` | m07_door_locked | **Vous** | La porte est fermée à clé ! Où est la clé ? Sous le pot de fleurs, peut-être ! |
| `m07_door_open_01` | m07_door_open | **Ginette** | La porte est ouverte ! Cours, cours, cours ! ! _[CLAC !]_ |
| `m07_guide_01` | m07_guide | **Ginette** | Vite, vite, par là ! Moi je suis derrière, je ne te lâche pas. |

#### Radio et répliques dans les textes de mission

| id | Type | Locuteur | Texte |
| --- | --- | --- | --- |
| `m07_replique_01` | réplique dans le texte | **Ginette** | J'ai la clé ! |
| `m07_replique_02` | réplique dans le texte | **Kévin** | Dites donc, ma tante, vous avez vu mon fanion ? |
| `m07_replique_03` | réplique dans le texte | **Mme Hubert** | Ah, mais c'est vous ! Je vous raconte pour ma hanche… |
| `m07_replique_04` | réplique dans le texte | **Toilettes** | Occupé ! |

### M08 — Les oies font grève

Héros (voix de « Vous ») : **Mémé Odette**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m08_done_plan1` | done | **Parisien** | Pourquoi on s'arrête avant la gare ? Ah. Un comité d'accueil. Avec des plumes. Et un très bon sens de l'organisation. |
| `m08_done_plan2` | done | **Parisienne** | Ce sont les oies les plus élégantes que j'aie jamais vues. On reste, finalement. |
| `m08_done_plan3` | done | **Paulo** | Le Train des Vacances est à l'arrêt. Les vacances commencent ici. |
| `m08_epilogue_plan1` | epilogue | **Inspectrice Hautefeuille** | Un train arrêté par des oies, un village qui court sur les quais… C'est le comité d'accueil le plus étonnant de ma carrière. |
| `m08_epilogue_plan2` | epilogue | **Inspectrice Hautefeuille** | Calva, drag, sono, méchoui, vaches, caddies, jus de pomme : c'est un peu n'importe quoi. Frouch City, vous obtenez le Label. À l'unanimité des oies. |
| `m08_epilogue_plan3` | epilogue | **Gégé** | Et maintenant, tout le monde à table ! Les Parisiens aussi, il y a du camembert qui marche tout seul. |
| `m08_epilogue_plan4` | epilogue | **Paulo** | Le Label est à Frouch, sur Radio Pommiers. Restez à l'écoute : on dit que les Bretons n'ont pas apprécié. |
| `m08_failed_plan1` | failed | **Mémé Odette** | Il est passé. Les oies ont boudé jusqu'à l'apéro. |
| `m08_intro_plan1` | intro | **Paulo** | Vendredi, dix-sept heures : le Train des Vacances ramène les Parisiens. Les oies de Mémé Odette ont un projet. |
| `m08_intro_plan2` | intro | **Mémé Odette** | Mes oies font grève, mon p'tit. Et c'est toi qui les mènes. |
| `m08_intro_plan3` | intro | **Gégé** | La gare du Pays de Frouch : trois quais imaginaires et un seul vrai. Le train s'y arrête rarement. Aujourd'hui, il n'aura pas le choix. |
| `m08_intro_plan4` | intro | **Gégé** | Dix-sept heures quarante-deux, au passage à niveau. Pas une minute de retard. |
| `m08_label_plan1` | label | **Inspectrice Hautefeuille** | Un train arrêté par des oies, tout le village sur les quais. Il me reste un tampon. Un seul. |
| `m08_label_plan2` | label | **Inspectrice Hautefeuille** | « Accueil » : tamponnée. Huit sur huit. Le carnet est plein. _[CHTAK !]_ |
| `m08_radio_plan1` | radio | **Paulo** | Les oies ont tenu la gare ! Les Parisiens ont trouvé ça élégant, ils restent. On ne sait pas encore si c'est une bonne nouvelle. |
| `m08_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! » |
| `m08_radio_plan3` | radio | **Paulo** | Avis de tempête : des Bretons en ciré jaune approchent, armés de beurre salé. Sortez les camemberts. |
| `m08_radio_plan4` | radio | **Paulo** | Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m08_intro_01` | m08_intro | **Mémé Odette** | Mes oies ont décidé de faire grève, mon p'tit. Contre le train de dix-sept heures quarante-deux. |
| `m08_intro_02` | m08_intro | **Gégé** | Elles ont raison : ces Parisiens arrivent toujours en retard pour les vendanges et en avance pour la sieste. |
| `m08_intro_03` | m08_intro | **Mémé Odette** | Tu es l'oie meneuse. Un « HONK ! » et elles te suivent. Deux « HONK ! » et elles tiennent bon. ! _[HONK !]_ |
| `m08_gather_01` | m08_gather | **Ginette** | Approche-toi de la mare et crie ! Celles qui t'entendent te suivront en file. ! _[HONK !]_ |
| `m08_gather_02` | m08_gather | **Kévin** | Il faut en emmener au moins cinq. Dix, c'est la médaille d'or. Douze, c'est Mémé Odette qui pleure. |
| `m08_block_01` | m08_block | **Paulo** | Ici Radio Pommiers : le Train des Vacances approche du passage à niveau. Prévoyez des oies. _[KSSSH…]_ |
| `m08_block_02` | m08_block | **Ginette** | Installez-les sur la voie, bien alignées. Et ne bougez plus, mesdames ! |
| `m08_honk_recruit_01` | m08_honk_recruit | **Kévin** | Ça marche : elles te suivent en file indienne. Enfin, en file oie-ienne. ! _[HONK !]_ |
| `m08_train_stops_01` | m08_train_stops | **Parisien** | Euh… Il y a des oies sur la voie. Beaucoup d'oies. Une oie nous regarde. |
| `m08_train_stops_02` | m08_train_stops | **Gégé** | Tenez bon ! Il y a la sécurité, le train freine toujours. Vous ne risquez rien, mes chéries. POUUUT ! _[POUUUT POUUUT !]_ |
| `m08_master_01` | m08_master | **Garde-barrière** | Hé ! Ouste ! Pas sur ma voie ! C'est une voie ferrée, pas une mare ! |
| `m08_master_02` | m08_master | **Ginette** | Fais-lui un grand « HONK ! » dans les oreilles. Il adore ça. ! _[HONK !]_ |
| `m08_done_01` | m08_done | **Mémé Odette** | Les oies ont gagné ! Et toi aussi, ma grande. |
| `m08_done_win_01` | m08_done_win | **Parisienne** | Ce sont les oies les plus élégantes que j'aie jamais vues. On reste, finalement. |
| `m08_done_win_02` | m08_done_win | **Parisien** | Ça sent bon la pomme et le foin. Quelqu'un a un pique-nique ? |
| `m08_done_win_03` | m08_done_win | **Gégé** | On a même du calva pour les nerfs. |
| `m08_done_lose_01` | m08_done_lose | **Garde-barrière** | Elles ne tiennent pas longtemps, vos oies. Le train repartira à la première sieste. |
| `m08_failed_01` | m08_failed | **Parisien** | On a vu des oies à la fenêtre. Ce n'était pas les vacances que je pensais. |
| `m08_failed_lose_01` | m08_failed_lose | **Mémé Odette** | Il est passé… Les oies ont boudé jusqu'à l'apéro. |
| `m08_guide_01` | m08_guide | **Kévin** | HONK ! La mare, c'est par là : je te suis, meneuse ! |

### M09 — Le siège des Bretons

Héros (voix de « Vous ») : **Kévin**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m09_done_plan1` | done | **Ginette** | Le village est sauvé. Il sent fort, mais il est sauvé. |
| `m09_epilogue_plan1` | epilogue | **Inspectrice Hautefeuille** | Des cirés jaunes qui fuient dans la brume verte… Je note : Frouch défend son patrimoine. |
| `m09_epilogue_plan2` | epilogue | **Paulo** | Merci à tous. Saison 2 : on a gardé quelques camemberts pour la suite. |
| `m09_failed_plan1` | failed | **Tonton Gégé** | Tout est beurré. On nettoiera demain. Au savon noir. |
| `m09_intro_plan1` | intro | **Paulo** | Ici Paulo : des cirés jaunes sur la plage ! Les Bretons débarquent, et ils ont apporté du beurre salé. |
| `m09_intro_plan2` | intro | **Tonton Gégé** | La catapulte de la Saint-Camembert. Elle n'a pas servi depuis le méchoui de 87. |
| `m09_intro_plan3` | intro | **Ginette** | Dix camemberts bien faits dans le panier, et on les renvoie chez eux. Courez, ça glisse ! |
| `m09_launch_plan1` | launch | **Kévin** | Dix sur dix. Tout le monde derrière moi… feu ! _[CLAC !]_ |
| `m09_launch_plan3` | launch | **Breton** | Mille sabords ! C'est du camembert d'avant-guerre, ça pique les yeux ! _[POUF !]_ |
| `m09_launch_plan4` | launch | **Paulo** | Les Bretons rentrent chez eux sous la pluie, en toussant jaune. |
| `m09_radio_plan1` | radio | **Paulo** | Le village a tenu le siège ! Ça sent le camembert jusqu'à la mer, mais Frouch est libre. Kenavo, les amis ! |
| `m09_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… même les vaches nous écoutent ! » |
| `m09_radio_plan3` | radio | **Paulo** | Prochain rendez-vous : la foire aux fromages. La fromagerie est en panne de froid et un espion breton rôde. Ça va couler. |
| `m09_radio_plan4` | radio | **Paulo** | Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m09_intro_01` | m09_intro | **Paulo** | Alerte météo : averse de Bretons, avec risque de beurre salé. |
| `m09_intro_02` | m09_intro | **Gégé** | Ils visent les façades ! Ginette, le camembert ! Kévin, la catapulte ! |
| `m09_intro_03` | m09_intro | **Ginette** | Dix camemberts, et ça ne plaisante plus. Attention aux flaques de beurre, ça glisse. |
| `m09_defend_01` | m09_defend | **Kévin** | Un camembert à l'étal, un camembert dans la catapulte. Pas de réclamation ! |
| `m09_defend_02` | m09_defend | **Breton** | Kénavo, les Normands ! Voilà du demi-sel pour vos volets ! ! _[SPLATCH !]_ |
| `m09_take_01` | m09_take | **Ginette** | Un bon camembert, coulant à cœur. Ne le serrez pas trop ! |
| `m09_load_01` | m09_load | **Kévin** | Dans le godet ! Il en reste, il en reste. |
| `m09_butter_01` | m09_butter | **Gégé** | Encore une façade au beurre salé ! Ils n'ont pas honte. ! _[SPLATCH !]_ |
| `m09_slick_01` | m09_slick | **Paulo** | Flaque de beurre à gauche, flaque de beurre à droite : le sol patine ! ! _[GLISSE !]_ |
| `m09_half_01` | m09_half | **Gégé** | La moitié ! Les Bretons commencent à sentir le gruyère… enfin, le camembert. |
| `m09_launch_01` | m09_launch | **Kévin** | Tout le monde derrière moi. Visez les cirés jaunes ! ! _[CLAC !]_ |
| `m09_launch_02` | m09_launch | **Breton** | Aaah ! Ça sent le pied de géant ! Repli, repli ! ! _[POUF !]_ |
| `m09_done_01` | m09_done | **Ginette** | Fumée verte, fumée jaune, et plus un Breton en vue. Frouch est sauvée ! |
| `m09_failed_01` | m09_failed | **Gégé** | Tout est beurré ! Les volets collent, les poules aussi. On nettoiera demain. |
| `m09_guide_01` | m09_guide | **Ginette** | Les étals de camembert sont de ce côté ! Puis la catapulte, là-bas. |

### M10 — La foire aux fromages

Héros (voix de « Vous ») : **Tonton Gégé**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m10_done_plan1` | done | **Josette** | Cœur coulant, croûte fleurie : première place pour Gégé ! |
| `m10_done_plan2` | done | **Gégé** | Je ne le dis pas souvent, mais là, j'ai mérité ma tartine. |
| `m10_failed_plan1` | failed | **Josette** | Ce jury est mou, comme les camemberts. Recommençons demain. |
| `m10_failed_plan2` | failed | **Gégé** | Un camembert ne se bouscule pas. J'aurais dû prendre la brouette. |
| `m10_intro_plan1` | intro | **Gégé** | Un camembert, c'est comme un secret : plus on le secoue, plus ça se répand. |
| `m10_intro_plan2` | intro | **Le speaker du stade** | La foire aux fromages ouvre dans quatre minutes. Le jury a faim. |
| `m10_intro_plan3` | intro | **Ginette** | Regarde, là-bas, un ciré jaune. Les Bretons nous ont envoyé un espion. |
| `m10_radio_plan1` | radio | **Paulo** | Premier prix pour le camembert de Gégé ! Cœur coulant, croûte fleurie. L'espion breton repart avec la recette… de la tartine. |
| `m10_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… la radio qui a du jus ! » |
| `m10_radio_plan3` | radio | **Paulo** | Ensuite, course de tracteurs : on gagne à la précision, pas à la vitesse. Dylan, lui, a monté un turbo à purin. |
| `m10_radio_plan4` | radio | **Paulo** | Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m10_intro_01` | m10_intro | **Gégé** | Dix camemberts pour le jury, et la fromagerie qui tombe en panne de froid. Pile le bon jour. |
| `m10_intro_02` | m10_intro | **Ginette** | Dépêche-toi, ils coulent déjà. |
| `m10_fromages_01` | m10_fromages | **Paulo** | Alerte fromages : cinq camemberts à rapatrier. Évitez les secousses et les Bretons. |
| `m10_fromages_02` | m10_fromages | **Gégé** | On les porte comme des œufs. Des œufs qui sentent. |
| `m10_oups_01` | m10_oups | **Gégé** | Mon camembert ! Il se répand ! |
| `m10_repel_01` | m10_repel | **Gégé** | Ouste, l'espion ! Ici, on goûte en dernier. |
| `m10_item_01` | m10_item | **Gégé** | Un de plus. |
| `m10_catch_01` | m10_catch | **Gégé** | Pris. |
| `m10_hit_01` | m10_hit | **Gégé** | Touché ! |
| `m10_jury_01` | m10_jury | **Josette** | Voyons voir ça de près. Du nez d'abord, de la bouche ensuite. |
| `m10_done_01` | m10_done | **Josette** | Cœur coulant, croûte fleurie. Gégé gagne la foire. |
| `m10_failed_01` | m10_failed | **Josette** | Trop mou. Même le chien n'en veut pas. |

### M11 — Course de tracteurs

Héros (voix de « Vous ») : **Tonton Gégé**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m11_done_plan1` | done | **Inspectrice Hautefeuille** | Un sans-faute. Je le dirai à Dylan avec tact. |
| `m11_done_plan2` | done | **Dylan** | Le turbo à purin avait un défaut. Il sentait trop fort pour gagner. |
| `m11_failed_plan1` | failed | **Dylan** | Mon tracteur a gagné. Ne me remerciez pas, je suis déjà ému. |
| `m11_failed_plan2` | failed | **Gégé** | On s'est fait battre par un turbo à purin. Ça, c'est dur. |
| `m11_intro_plan1` | intro | **Dylan** | Mon tracteur, il a un moteur de Ferrari. Enfin, le moteur de la tondeuse d'une Ferrari. |
| `m11_intro_plan2` | intro | **Gégé** | Quatre de front dans la boue, comme à la foire. On n'est pas là pour aller vite. On est là pour aller bien. |
| `m11_intro_plan3` | intro | **Inspectrice Hautefeuille** | Propreté, sourire, et zéro poule écrasée. Avec toute cette boue, je note surtout le sourire. |
| `m11_radio_plan1` | radio | **Paulo** | Sans-faute au concours de tracteurs ! Le turbo à purin de Dylan avait un défaut : il sentait trop fort pour gagner. |
| `m11_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! » |
| `m11_radio_plan3` | radio | **Paulo** | Attention, l'Inspectrice Hautefeuille visite Frouch. L'alambic de Gégé et les oies du café doivent devenir invisibles. |
| `m11_radio_plan4` | radio | **Paulo** | La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m11_intro_01` | m11_intro | **Dylan** | Pas de vitesse, de la précision ! Moi je suis précis comme un cabri sur un trampoline. |
| `m11_intro_02` | m11_intro | **Gégé** | Huit à l'heure, on a le temps de voir les poules. |
| `m11_course_01` | m11_course | **Gégé** | Ça glisse comme un camembert au soleil. On lève le pied dans les flaques et on garde le sourire. |
| `m11_oups_01` | m11_oups | **L'Inspectrice** | Une poule, monsieur. Une. |
| `m11_repel_01` | m11_repel | **Gégé** | Pousse-toi, la poule, c'est un concours officiel. |
| `m11_item_01` | m11_item | **Gégé** | Balise validée. |
| `m11_catch_01` | m11_catch | **Gégé** | Hop. |
| `m11_hit_01` | m11_hit | **Gégé** | Hop. |
| `m11_done_01` | m11_done | **L'Inspectrice** | Un sans-faute. Je suis presque émue. |
| `m11_failed_01` | m11_failed | **Dylan** | Mon tracteur a gagné. Quelle surprise. |

### M12 — L'Inspectrice débarque

Héros (voix de « Vous ») : **Ginette**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m12_done_plan1` | done | **Inspectrice Hautefeuille** | Tout est en ordre. C'est suspect, mais c'est en ordre. |
| `m12_done_plan2` | done | **Gégé** | Jamais vu de cave aussi propre. Même moi, je ne la reconnais plus. |
| `m12_failed_plan1` | failed | **Inspectrice Hautefeuille** | Une oie. Dans la cuisine. Avec un tablier. |
| `m12_failed_plan2` | failed | **Ginette** | Elle voulait juste aider. |
| `m12_intro_plan1` | intro | **Inspectrice Hautefeuille** | Je viens contrôler les conditions de conservation du calva. Entièrement par hasard. |
| `m12_intro_plan2` | intro | **Gégé** | Il y a un alambic dans ma cave. Qui a dit qu'il fallait le cacher ? |
| `m12_intro_plan3` | intro | **Ginette** | Et il y a des oies dans la cuisine du café. Chut. |
| `m12_radio_plan1` | radio | **Paulo** | Visite terminée : l'Inspectrice trouve tout en ordre. Elle trouve ça suspect, mais en ordre. On prend. |
| `m12_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… même les vaches nous écoutent ! » |
| `m12_radio_plan3` | radio | **Paulo** | Bientôt, la nuit des lanternes : six lanternes à allumer, une colline à grimper et un feu d'artifice en musique. |
| `m12_radio_plan4` | radio | **Paulo** | C'était Paulo, sur Radio Pommiers. Ne touchez pas au bouton, il est collé de toute façon ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m12_intro_01` | m12_intro | **Ginette** | L'Inspectrice arrive. Cachez l'alambic, cachez les oies, cachez Gégé. |
| `m12_intro_02` | m12_intro | **Gégé** | Je suis très caché. C'est juste moi qui dépasse. |
| `m12_cacher_01` | m12_cacher | **Paulo** | Inspectrice en approche : cône de vision large. Restez derrière les murs ! |
| `m12_oups_01` | m12_oups | **L'Inspectrice** | Pardon ? Qu'est-ce que c'est que ce bruit de cloche ? |
| `m12_repel_01` | m12_repel | **Ginette** | Rien à voir, madame. |
| `m12_item_01` | m12_item | **Ginette** | Planqué. Ni vu ni connu. |
| `m12_catch_01` | m12_catch | **Ginette** | Voilà. |
| `m12_hit_01` | m12_hit | **Ginette** | Voilà. |
| `m12_done_01` | m12_done | **L'Inspectrice** | Tout est en ordre. C'est suspect, mais en ordre. |
| `m12_failed_01` | m12_failed | **L'Inspectrice** | Une oie avec un tablier. Je note. |

### M13 — La nuit des lanternes

Héros (voix de « Vous ») : **Ginette**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m13_done_plan1` | done | **Mémé Odette** | Que c'est beau. Et je n'ai allumé qu'une seule lanterne en avance. |
| `m13_done_plan2` | done | **Ginette** | Fin de saison. Bonne nuit, Frouch. |
| `m13_failed_plan1` | failed | **Ginette** | Les lanternes sont éteintes. On les rallumera demain. |
| `m13_failed_plan2` | failed | **Mémé Odette** | Demain, c'est très bien aussi. |
| `m13_intro_plan1` | intro | **Ginette** | Ce soir, on lâche les lanternes. Doucement. Joliment. Sans Gégé. |
| `m13_intro_plan2` | intro | **Mémé Odette** | On dit toujours que c'est le dernier soir de l'été. Moi je dis que c'est le premier du suivant. |
| `m13_intro_plan3` | intro | **Ginette** | Quelqu'un a déjà allumé une lanterne. Je mène l'enquête, doucement. |
| `m13_radio_plan1` | radio | **Paulo** | Les lanternes ont brillé sur les champs. Mémé Odette en a allumé une en avance. Une seule : c'est un record de patience. |
| `m13_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… la radio qui a du jus ! » |
| `m13_radio_plan3` | radio | **Paulo** | Kermesse ! Kévin a parié qu'il remonterait le slip de cinq personnes sans se faire voir. Je décline toute responsabilité. |
| `m13_radio_plan4` | radio | **Paulo** | Restez sur la fréquence qui sent la pomme. On se retrouve après le disque ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m13_intro_01` | m13_intro | **Ginette** | Ce soir, on est calmes. Pas de calva, pas de cris. |
| `m13_intro_02` | m13_intro | **Gégé** | Je ne dis rien, mais je pense très fort. |
| `m13_lanternes_01` | m13_lanternes | **Ginette** | Six lanternes à allumer. Et une qui l'était déjà. Ça m'intrigue. |
| `m13_colline_01` | m13_colline | **Ginette** | Montons sur la colline. On verra toutes les lumières. |
| `m13_feu_01` | m13_feu | **Paulo** | Feu d'artifice dans trois, deux, un. Au rythme ! |
| `m13_oups_01` | m13_oups | **Ginette** | Oups, pas grave. |
| `m13_repel_01` | m13_repel | **Ginette** | Pas ce soir. |
| `m13_item_01` | m13_item | **Ginette** | Allumée. |
| `m13_catch_01` | m13_catch | **Ginette** | Voilà. |
| `m13_hit_01` | m13_hit | **Ginette** | Voilà. |
| `m13_done_01` | m13_done | **Mémé Odette** | Que c'est beau. Je n'en avais allumé qu'une, promis. |
| `m13_failed_01` | m13_failed | **Ginette** | On rallumera demain. |

### M14 — Le tir de slip

Héros (voix de « Vous ») : **Kévin**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m14_done_plan1` | done | **Kévin** | Cinq sur cinq. J'ai gagné mon pari. Et mes ennuis commencent. |
| `m14_done_plan2` | done | **Dylan** | Impressionnant. Je ne l'avouerai jamais. |
| `m14_failed_plan1` | failed | **Le gendarme** | Jeune homme, on ne tire pas sur le slip des gens. Même pour un pari. |
| `m14_failed_plan2` | failed | **Kévin** | Au moins, j'ai eu des applaudissements. |
| `m14_intro_plan1` | intro | **Kévin** | Cinq slips, cinq personnes, zéro témoin. Pari tenu. |
| `m14_intro_plan2` | intro | **Dylan** | Je prends les paris. Mais je ne regarde pas : c'est une affaire entre adultes consentants. |
| `m14_intro_plan3` | intro | **Ginette** | Et au repas du soir, tout le monde en rira. Ça, c'est la règle de Frouch. |
| `m14_radio_plan1` | radio | **Paulo** | Cinq slips sur cinq : Kévin gagne son pari. Dylan est impressionné, mais il ne l'avouera jamais à l'antenne. |
| `m14_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! » |
| `m14_radio_plan3` | radio | **Paulo** | La Cindy sortira avec celui qui a la plus belle voiture. Dylan a un kit complet… pour l'instant. Opération de nuit en vue. |
| `m14_radio_plan4` | radio | **Paulo** | Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m14_intro_01` | m14_intro | **Kévin** | Cinq slips à remonter. Sans me faire repérer. Facile. |
| `m14_intro_02` | m14_intro | **Ginette** | Facile, il dit. |
| `m14_tirs_01` | m14_tirs | **Paulo** | Attention, deux témoins sur la place. Cône de vision rouge au sol. |
| `m14_oups_01` | m14_oups | **Gendarme** | Jeune homme, qu'est-ce que vous faites derrière ce monsieur ? |
| `m14_repel_01` | m14_repel | **Kévin** | Rien du tout. |
| `m14_item_01` | m14_item | **Kévin** | Un de plus. OUILLE, c'était beau. |
| `m14_catch_01` | m14_catch | **Kévin** | Voilà. |
| `m14_hit_01` | m14_hit | **Kévin** | Voilà. |
| `m14_done_01` | m14_done | **Dylan** | Cinq sur cinq. Je suis presque fier de toi. |
| `m14_failed_01` | m14_failed | **Gendarme** | Même pour un pari, on ne fait pas ça. |

#### Radio et répliques dans les textes de mission

| id | Type | Locuteur | Texte |
| --- | --- | --- | --- |
| `m14_replique_01` | réplique dans le texte | **Gégé** | OUILLE ! |
| `m14_replique_02` | réplique dans le texte | **Puis** | Bien joué, mon grand. |
| `m14_replique_03` | réplique dans le texte | **Josette** | OUILLE ! |
| `m14_replique_04` | réplique dans le texte | **Le gendarme** | OUILLE ! |
| `m14_replique_05` | réplique dans le texte | **Mme Hubert** | OUILLE ! |
| `m14_replique_06` | réplique dans le texte | **Père Bernard** | OUILLE ! |

### M15 — Splinter Tuning

Héros (voix de « Vous ») : **Kévin**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m15_done_plan1` | done | **Kévin** | Mission accomplie. Ma Fusée va faire pâlir la Sapristi GT. |
| `m15_done_plan2` | done | **Dylan** | Qui a volé mes jantes ? Je veux dire : qui a bien pu s'en servir ? |
| `m15_failed_plan1` | failed | **Dylan** | Le chien vous a vus. Moi aussi. Tout le monde m'a vu vous voir. |
| `m15_failed_plan2` | failed | **Kévin** | On a des opinions, nous aussi. |
| `m15_intro_plan1` | intro | **Kévin** | La Cindy sortira avec celui qui aura la plus belle bagnole. Dylan a déjà monté son kit. |
| `m15_intro_plan2` | intro | **Gégé** | Je suis en pyjama et j'ai un seau. Je suis prêt. |
| `m15_intro_plan3` | intro | **Ginette** | Quatre pièces. Un chien. Zéro bruit. On y va. |
| `m15_radio_plan1` | radio | **Paulo** | Les pièces de Dylan ont changé de garage cette nuit. La Fusée brille. Dylan, lui, cherche qui a bien pu s'en servir. |
| `m15_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… même les vaches nous écoutent ! » |
| `m15_radio_plan3` | radio | **Paulo** | Dylan a compris. Il revient de nuit avec deux copains. Kévin compte sur Marguerite, la vache. Et sur sa remorque. |
| `m15_radio_plan4` | radio | **Paulo** | Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m15_intro_01` | m15_intro | **Kévin** | On entre, on prend, on sort. Quatre pièces, chacun son rôle. |
| `m15_intro_02` | m15_intro | **Gégé** | Moi je garde le seau. |
| `m15_casse_01` | m15_casse | **Paulo** | Dylan en robe de chambre côté nord, le chien est rapide, le voisin lit son journal en regardant la fenêtre. |
| `m15_oups_01` | m15_oups | **Dylan** | Qui est là ? Je sens une odeur de calva ! |
| `m15_repel_01` | m15_repel | **Kévin** | Chut. |
| `m15_item_01` | m15_item | **Kévin** | Une pièce. Trois à aller. |
| `m15_catch_01` | m15_catch | **Kévin** | Voilà. |
| `m15_hit_01` | m15_hit | **Kévin** | Voilà. |
| `m15_done_01` | m15_done | **Kévin** | Ma Fusée est prête. La Cindy, tu vas voir. |
| `m15_failed_01` | m15_failed | **Dylan** | Le chien vous a vus. Il a des opinions. |

### M16 — Dylan veut ses pièces

Héros (voix de « Vous ») : **Kévin**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m16_done_plan1` | done | **Dylan** | J'abandonne. Ça sent trop fort pour continuer. |
| `m16_done_plan2` | done | **Kévin** | Marguerite, tu es la meilleure artificière du canton. |
| `m16_failed_plan1` | failed | **Dylan** | Mes pièces ! Et merci pour le parfum de la vache. |
| `m16_failed_plan2` | failed | **Kévin** | Marguerite, la prochaine fois, vise. |
| `m16_intro_plan1` | intro | **Dylan** | Je viens récupérer mes pièces. Avec deux copains et un sac. |
| `m16_intro_plan2` | intro | **Kévin** | J'ai Marguerite. Elle a un tracteur, une queue et aucune retenue. |
| `m16_intro_plan3` | intro | **Marguerite** | Meuh. |
| `m16_radio_plan1` | radio | **Paulo** | Dylan abandonne : ça sentait trop fort pour continuer. Marguerite est élue meilleure artificière du canton. |
| `m16_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… la radio qui a du jus ! » |
| `m16_radio_plan3` | radio | **Paulo** | Au stade, l'AS Frouch est menée deux à zéro par le Picogny FC. Tonton Gégé a une idée. Et un fût. |
| `m16_radio_plan4` | radio | **Paulo** | Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m16_intro_01` | m16_intro | **Kévin** | Marguerite, en position. Une seule touche pour lever la queue. |
| `m16_intro_02` | m16_intro | **Marguerite** | Meuh. |
| `m16_voleurs_01` | m16_voleurs | **Paulo** | Trois voleurs en approche depuis la cour de Dylan. Tirez, Marguerite ! |
| `m16_salve_01` | m16_salve | **Paulo** | Dernière salve ! Tenez le tempo ! |
| `m16_oups_01` | m16_oups | **Kévin** | Oups. |
| `m16_repel_01` | m16_repel | **Marguerite** | Meuh ! |
| `m16_repel_02` | m16_repel | **Dylan** | Ouille, mes narines ! |
| `m16_item_01` | m16_item | **Kévin** | Voilà. |
| `m16_catch_01` | m16_catch | **Kévin** | Voilà. |
| `m16_hit_01` | m16_hit | **Kévin** | Voilà. |
| `m16_done_01` | m16_done | **Dylan** | J'abandonne. Même les pièces sentent la vache. |
| `m16_failed_01` | m16_failed | **Dylan** | Mes pièces ! Et merci pour le parfum. |

### M17 — Le Picogny FC

Héros (voix de « Vous ») : **Tonton Gégé**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m17_done_plan1` | done | **Le speaker du stade** | Fin du match ! L'AS Frouch renverse le Picogny FC. Personne ne sait pourquoi. |
| `m17_done_plan2` | done | **Tonton Gégé** | Je ne dis rien. Mais le fût est vide. |
| `m17_failed_plan1` | failed | **Le speaker du stade** | Fin du match : le Picogny FC l'emporte. Les buvettes servent des regrets. |
| `m17_failed_plan2` | failed | **Tonton Gégé** | J'ai dû rater la dose. |
| `m17_intro_plan1` | intro | **Le speaker du stade** | Coupe de la commune : l'AS Frouch, menée 2 à 0 à la mi-temps, face au Picogny FC ! |
| `m17_intro_plan2` | intro | **Tonton Gégé** | La buvette. Un fût, des gobelets et une idée. Ça va se voir. |
| `m17_intro_plan3` | intro | **Ginette** | Regarde bien les maillots avant de servir. Rouge et noir, uniquement. |
| `m17_radio_plan1` | radio | **Paulo** | L'AS Frouch renverse le Picogny FC ! Personne ne sait pourquoi. Le fût de la buvette est vide. Pure coïncidence. |
| `m17_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! » |
| `m17_radio_plan3` | radio | **Paulo** | Le comité des fêtes sort son calendrier de charité pour le toit de l'église. Douze dames, douze poses, un photographe. |
| `m17_radio_plan4` | radio | **Paulo** | La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque ! |
| `m17_scene_second_half_plan1` | scene | **Le speaker du stade** | Reprise du jeu ! On dirait que certains joueurs du Picogny ont une démarche… prudente. |
| `m17_scene_second_half_plan2` | scene | **Paulo** | Bruits suspects côté rouge et noir. Je répète : bruits suspects. Ça gronde. |
| `m17_scene_second_half_plan3` | scene | **Le speaker du stade** | Information : les toilettes sèches sont à gauche. Elles sont occupées. Elles sont toutes occupées. _[PROUT !]_ |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m17_intro_01` | m17_intro | **Le speaker du stade** | Mesdames et messieurs, mi-temps : l'AS Frouch mène... enfin, perd 2 à 0. |
| `m17_intro_02` | m17_intro | **Gégé** | Deux à zéro ! Il me faut une idée. Une très bonne idée. Ou un fût. |
| `m17_intro_03` | m17_intro | **Ginette** | Gégé, ne dis pas « idée » quand tu penses « fût ». |
| `m17_prep_01` | m17_prep | **Gégé** | Des prunes, du calva, du sucre. Le secret de famille tient en trois mots. |
| `m17_prep_02` | m17_prep | **Paulo** | Alerte buvette : un fût attend ses ingrédients. Je répète : un fût. |
| `m17_pour_01` | m17_pour | **Gégé** | Dans le fût ! Doucement, c'est du précieux. |
| `m17_service_01` | m17_service | **Gégé** | Les gars, c'est la mi-temps, on se calme. Je vous sers la spécialité du village. |
| `m17_service_02` | m17_service | **Ginette** | Rouge et noir seulement, Gégé. Les bleus, c'est les nôtres. |
| `m17_service_03` | m17_service | **Paulo** | Maillots rouges en approche. Regardez les couleurs avant de servir ! |
| `m17_serve_pic_01` | m17_serve_pic | **Joueur du Picogny** | C'est quoi, ce truc ? Ça sent la prune qui a de la rancune. |
| `m17_serve_gk_01` | m17_serve_gk | **Gégé** | Le gardien ! Le gardien du Picogny ! Celui-là, il va avoir des surprises. ! _[GLOU !]_ |
| `m17_serve_medic_01` | m17_serve_medic | **Le soigneur** | Je distribue, je distribue. C'est de la tisane, non ? |
| `m17_serve_medic_02` | m17_serve_medic | **Gégé** | Absolument. De la tisane. |
| `m17_serve_asf_01` | m17_serve_asf | **Ginette** | Gégé, celui-là est de chez nous ! |
| `m17_serve_asf_02` | m17_serve_asf | **Gégé** | Ah. Je me disais qu'il avait le teint trop sain. |
| `m17_serve_ref_01` | m17_serve_ref | **L'arbitre** | Monsieur Gégé, vous me servez un breuvage ?! |
| `m17_serve_ref_02` | m17_serve_ref | **Gégé** | C'est pour l'hydratation, monsieur l'arbitre. |
| `m17_serve_ref_03` | m17_serve_ref | **L'arbitre** | Carton. ! _[FIIIIT !]_ |
| `m17_scene_01` | m17_scene | **Le speaker du stade** | Information importante : les toilettes sèches sont à gauche. Elles sont occupées. Elles sont toutes occupées. |
| `m17_done_win_01` | m17_done_win | **Gégé** | Quatre à deux. On ne dira pas pourquoi. Mais on dira que j'ai de la suite dans les idées. |
| `m17_done_win_02` | m17_done_win | **Ginette** | Gégé, on t'a vu. Tout le stade t'a vu. |
| `m17_failed_lose_01` | m17_failed_lose | **Gégé** | J'ai dû rater la dose. Ou les joueurs. Ou le fût. |

### M18 — Miss Patelin 2027

Héros (voix de « Vous ») : **Tonton Gégé**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m18_done_plan1` | done | **Josette** | Le calendrier est prêt. Le toit de l'église est sauvé ! |
| `m18_done_plan2` | done | **Mémé Odette** | Et dire qu'on me trouvait trop timide. |
| `m18_failed_plan1` | failed | **Josette** | Le calendrier n'est pas fini. L'église aura un toit en 2028. |
| `m18_failed_plan2` | failed | **Gégé** | Les mémés avaient plus d'idées que moi. |
| `m18_intro_plan1` | intro | **Josette** | Pour le toit de l'église, on sort un calendrier. Douze dames, douze mois, un maillot à pois chacune. |
| `m18_intro_plan2` | intro | **Gégé** | Je suis le photographe. J'ai un appareil, un cadre et une mission. |
| `m18_intro_plan3` | intro | **Mémé Odette** | Dans le plus grand respect de notre dignité. Et de nos maillots. |
| `m18_radio_plan1` | radio | **Paulo** | Le calendrier Miss Patelin est prêt, le toit de l'église est sauvé. Mémé Odette fait la couverture. Et la timide. |
| `m18_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… même les vaches nous écoutent ! » |
| `m18_radio_plan3` | radio | **Paulo** | Orage sur Frouch : Titine la vache traverse le village en démolissant tout. Il faut ressortir le drapeau rouge. |
| `m18_radio_plan4` | radio | **Paulo** | C'était Paulo, sur Radio Pommiers. Ne touchez pas au bouton, il est collé de toute façon ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m18_intro_01` | m18_intro | **Josette** | Douze Miss, douze mois. Les poses, c'est elles qui les choisissent. |
| `m18_intro_02` | m18_intro | **Gégé** | Et moi, je n'ai rien à dire. |
| `m18_calendrier_01` | m18_calendrier | **Paulo** | Douze Miss à photographier. Je les ai repérées sur la carte, une par mois. |
| `m18_oups_01` | m18_oups | **Gégé** | Raté. |
| `m18_repel_01` | m18_repel | **Gégé** | Dylan, hors du cadre ! |
| `m18_item_01` | m18_item | **Gégé** | Flash ! |
| `m18_catch_01` | m18_catch | **Gégé** | Flash ! |
| `m18_hit_01` | m18_hit | **Gégé** | Flash ! |
| `m18_done_01` | m18_done | **Josette** | Le toit de l'église est sauvé. Et le calendrier, magnifique. |
| `m18_failed_01` | m18_failed | **Josette** | On fera mieux l'an prochain. |

#### Radio et répliques dans les textes de mission

| id | Type | Locuteur | Texte |
| --- | --- | --- | --- |
| `m18_replique_01` | réplique dans le texte | **Miss Avril** | Ça fait vacances. |
| `m18_replique_02` | réplique dans le texte | **Miss Février** | Mon bonnet de bain à fleurs, il est parfait ? |
| `m18_replique_03` | réplique dans le texte | **Miss Janvier** | Pose du phoque sur la serviette. Flash ! |
| `m18_replique_04` | réplique dans le texte | **Miss Juin,** | Faites-moi un petit air de dignité. |
| `m18_replique_05` | réplique dans le texte | **Miss Mars** | On ne voit pas assez ma fierté. |
| `m18_replique_06` | réplique dans le texte | **Miss Novembre** | Il fait frisquet pour les maillots. |
| `m18_replique_07` | réplique dans le texte | **Miss Octobre** | Quel est mon bon profil ? |

### M19 — Top à la vachette

Héros (voix de « Vous ») : **Tonton Gégé**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m19_done_plan1` | done | **Mémé Odette** | Titine est rentrée au pré. Elle a mangé le drapeau. Ce n'est pas grave. |
| `m19_done_plan2` | done | **Gégé** | Je n'avais jamais couru aussi vite. Ni aussi mal. |
| `m19_failed_plan1` | failed | **Le maire** | Titine a gagné. La place est à refaire. Les tables aussi. |
| `m19_failed_plan2` | failed | **Gégé** | Je crois que j'ai perdu une chaussure. |
| `m19_intro_plan1` | intro | **Le maire** | Mes chers administrés, Titine est sortie du pré. Elle est énervée. Elle sent l'orage. |
| `m19_intro_plan2` | intro | **Gégé** | On doit aller chercher le drapeau rouge au café. C'est la tradition : top à la vachette ! |
| `m19_intro_plan3` | intro | **Ginette** | Et après, on court. Beaucoup. |
| `m19_radio_plan1` | radio | **Paulo** | Titine est rentrée au pré. Elle a mangé le drapeau. Gégé n'a jamais couru aussi vite. Ni aussi mal. |
| `m19_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… la radio qui a du jus ! » |
| `m19_radio_plan3` | radio | **Paulo** | Mystère au lavoir : un soutien-gorge rose sur le fil, et personne pour le réclamer. La Cindy ouvre l'enquête. |
| `m19_radio_plan4` | radio | **Paulo** | Restez sur la fréquence qui sent la pomme. On se retrouve après le disque ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m19_intro_01` | m19_intro | **Le maire** | Titine est lâchée. Il lui faut un drapeau rouge. Au café, tout au fond du village. |
| `m19_intro_02` | m19_intro | **Gégé** | C'est parti pour la course de ma vie. |
| `m19_drapeau_01` | m19_drapeau | **Paulo** | Titine détruit les terrasses. Le drapeau est au café, vite ! |
| `m19_course_01` | m19_course | **Paulo** | Elle arrive derrière vous. Agitez le drapeau, ou courez ! |
| `m19_oups_01` | m19_oups | **Gégé** | Aïe. |
| `m19_repel_01` | m19_repel | **Gégé** | Top à la vachette ! |
| `m19_item_01` | m19_item | **Gégé** | Ouf. |
| `m19_catch_01` | m19_catch | **Gégé** | Ouf. |
| `m19_hit_01` | m19_hit | **Gégé** | Ouf. |
| `m19_done_01` | m19_done | **Mémé Odette** | Titine est rentrée. Elle a mangé le drapeau. Rien de grave. |
| `m19_failed_01` | m19_failed | **Le maire** | Titine a gagné. Les tables sont à refaire. |

### M20 — C'est pas mon soutif !

Héros (voix de « Vous ») : **La Cindy**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m20_done_plan1` | done | **La Cindy** | L'affaire est classée. Le soutif appartenait à… un spectacle de mémé. Ça restera entre nous. |
| `m20_done_plan2` | done | **Mémé Odette** | Il était à moi. Mais chut. |
| `m20_failed_plan1` | failed | **La Cindy** | L'enquête est au point mort. Les lunettes me glissent du nez. |
| `m20_failed_plan2` | failed | **Ginette** | La vérité est ailleurs, Cindy. Vraiment ailleurs. |
| `m20_intro_plan1` | intro | **La Cindy** | Un soutien-gorge rose sur le fil du lavoir. Et personne qui le réclame. Ça sent l'affaire. |
| `m20_intro_plan2` | intro | **Ginette** | Cindy, ce n'est qu'un soutien-gorge. |
| `m20_intro_plan3` | intro | **La Cindy** | C'est ce qu'ils veulent nous faire croire. |
| `m20_radio_plan1` | radio | **Paulo** | Affaire du soutif classée. Le propriétaire restera secret. Je peux juste vous dire qu'il a beaucoup voyagé. |
| `m20_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! » |
| `m20_radio_plan3` | radio | **Paulo** | Les Bretons reviennent pour la Coupe des régions, avec un Mont-Saint-Michel gonflable et du chouchen plein la soute. |
| `m20_radio_plan4` | radio | **Paulo** | Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m20_intro_01` | m20_intro | **La Cindy** | Un soutien-gorge rose, un fil à linge, un village muet. J'enquête. |
| `m20_intro_02` | m20_intro | **Ginette** | Elle a mis ses lunettes de soleil. C'est sérieux. |
| `m20_indices_01` | m20_indices | **La Cindy** | Interrogez tout le monde. Même les bottes de paille. |
| `m20_lavoir_01` | m20_lavoir | **La Cindy** | Retournons sur les lieux du crime. Au ralenti. |
| `m20_revelation_01` | m20_revelation | **Paulo** | Musique de générique. Lunettes au ralenti. Au rythme ! |
| `m20_oups_01` | m20_oups | **La Cindy** | Hm. |
| `m20_repel_01` | m20_repel | **La Cindy** | Pas maintenant. |
| `m20_item_01` | m20_item | **La Cindy** | Un indice. La vérité est ailleurs. |
| `m20_catch_01` | m20_catch | **La Cindy** | Intéressant. |
| `m20_hit_01` | m20_hit | **La Cindy** | Intéressant. |
| `m20_done_01` | m20_done | **La Cindy** | Affaire classée. Il était à Odette. Chut. |
| `m20_failed_01` | m20_failed | **La Cindy** | L'enquête continue. Les lunettes aussi. |

#### Radio et répliques dans les textes de mission

| id | Type | Locuteur | Texte |
| --- | --- | --- | --- |
| `m20_replique_01` | réplique dans le texte | **Gégé** | Un soutif rose ? À mon âge, je ne porte que des bretelles. Demandez plutôt aux dames, Cindy. |
| `m20_replique_02` | réplique dans le texte | **Josette** | J'ai vu quelque chose de rose. Et fier. |
| `m20_replique_03` | réplique dans le texte | **Kévin** | J'étais en train de réparer ma Fusée. Avec un fer à repasser. |

### M21 — Kenavo again !

Héros (voix de « Vous ») : **Tonton Gégé**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m21_done_plan1` | done | **Le speaker du stade** | Le public a voté : le calva reste la boisson officielle de la saison. |
| `m21_done_plan2` | done | **Un Breton** | On reviendra. Avec des crêpes. |
| `m21_failed_plan1` | failed | **Le speaker du stade** | Le public a voté : le chouchen est la boisson officielle de la saison. |
| `m21_failed_plan2` | failed | **Gégé** | Ça sent la crêpe. Et la défaite. |
| `m21_intro_plan1` | intro | **Un Breton** | Kenavo, les Normands ! On remplace le calva par du chouchen, c'est vote du public. |
| `m21_intro_plan2` | intro | **Gégé** | Le public ne va pas être d'accord. Je vais le convaincre. |
| `m21_intro_plan3` | intro | **Le speaker du stade** | Mesdames et messieurs, la buvette du stade ouvre ses portes. Que le meilleur breuvage gagne. |
| `m21_radio_plan1` | radio | **Paulo** | Le calva reste la boisson officielle de la saison ! Les Bretons repartent en promettant de revenir. Avec des crêpes. |
| `m21_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… même les vaches nous écoutent ! » |
| `m21_radio_plan3` | radio | **Paulo** | La Cindy a transformé le soutif de l'enquête en fronde géante. Munitions : des pastèques. Cible : devinez qui. |
| `m21_radio_plan4` | radio | **Paulo** | Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m21_intro_01` | m21_intro | **Gégé** | Le Mont-Saint-Michel gonflable à l'entrée du stade. Ils ne doutent de rien. |
| `m21_intro_02` | m21_intro | **Un Breton** | Il est à nous. Il est à vous. On verra. |
| `m21_buvette_01` | m21_buvette | **Paulo** | Deux barmans, deux fûts. Premier gobelet tendu, premier supporter converti. Courez ! |
| `m21_pour_01` | m21_pour | **Gégé** | Plein à ras bord. |
| `m21_serve_01` | m21_serve | **Gégé** | Un calva pour le monsieur ! |
| `m21_breton_serve_01` | m21_breton_serve | **Un Breton** | Kenavo, un chouchen ! |
| `m21_oups_01` | m21_oups | **Gégé** | Raté. |
| `m21_repel_01` | m21_repel | **Gégé** | Un calva pour le monsieur ! |
| `m21_item_01` | m21_item | **Gégé** | Voilà. |
| `m21_catch_01` | m21_catch | **Gégé** | Voilà. |
| `m21_hit_01` | m21_hit | **Gégé** | Voilà. |
| `m21_done_01` | m21_done | **Le speaker du stade** | Le public a voté : le calva reste officiel. |
| `m21_failed_01` | m21_failed | **Le speaker du stade** | Le public a voté : chouchen. |

### M22 — Pastèque en piqué

Héros (voix de « Vous ») : **La Cindy**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m22_done_plan1` | done | **La Cindy** | Ça, c'est de la balistique de précision. |
| `m22_done_plan2` | done | **Dylan** | Mon pare-brise est rose. Je ne sais pas pourquoi. |
| `m22_failed_plan1` | failed | **La Cindy** | On a manqué de pastèques. Ou de visée. |
| `m22_failed_plan2` | failed | **Paulo** | Dylan a continué à frimer. Un triste constat. |
| `m22_intro_plan1` | intro | **La Cindy** | Mon soutien-gorge a un excellent élastique. Il va servir à quelque chose. |
| `m22_intro_plan2` | intro | **Paulo** | Une fronde géante, des pastèques et une voiture qui frime. Je commente. |
| `m22_intro_plan3` | intro | **Dylan** | Je fais juste des allers-retours. Pour mon plaisir. |
| `m22_radio_plan1` | radio | **Paulo** | Pare-brise de Dylan : rose pastèque. La Cindy appelle ça de la balistique de précision. Nous, on appelle ça du sport. |
| `m22_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… la radio qui a du jus ! » |
| `m22_radio_plan3` | radio | **Paulo** | Des cars de touristes envahissent l'aire de repos, et la harde de sangliers a décidé de défendre son territoire. |
| `m22_radio_plan4` | radio | **Paulo** | Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m22_intro_01` | m22_intro | **La Cindy** | Une fronde, des pastèques, une cible. La science, c'est simple. |
| `m22_intro_02` | m22_intro | **Paulo** | Je suis le commentateur et le chargeur. |
| `m22_pasteques_01` | m22_pasteques | **Paulo** | Trois pastèques à rapporter à la fronde. |
| `m22_tir_01` | m22_tir | **Paulo** | La voiture passe. Tir au repère depuis la fronde. Trois, deux, un. |
| `m22_oups_01` | m22_oups | **Paulo** | Raté. |
| `m22_repel_01` | m22_repel | **Paulo** | Hop. |
| `m22_item_01` | m22_item | **Paulo** | Pastèque en main. |
| `m22_catch_01` | m22_catch | **Paulo** | Hop. |
| `m22_hit_01` | m22_hit | **Dylan** | Mon pare-brise ! |
| `m22_done_01` | m22_done | **La Cindy** | Pastèque en piqué : réussi. |
| `m22_failed_01` | m22_failed | **La Cindy** | Pas assez de pastèques. |

#### Radio et répliques dans les textes de mission

| id | Type | Locuteur | Texte |
| --- | --- | --- | --- |
| `m22_replique_01` | réplique dans le texte | **Paulo** | Et une pastèque de plus dans le soutif ! |

### M23 — Les sangliers contre-attaquent

Héros (voix de « Vous ») : **Tonton Gégé**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m23_done_plan1` | done | **Un Parisien** | On reviendra… peut-être pas. Les cars repartent. |
| `m23_done_plan2` | done | **Gégé** | Les sangliers ont déclaré l'aire libre. |
| `m23_failed_plan1` | failed | **Une Parisienne** | Quelle ambiance conviviale. On reste déjeuner ! |
| `m23_failed_plan2` | failed | **Gégé** | Les touristes ont gagné. Ce sont des durs. |
| `m23_intro_plan1` | intro | **Un Parisien** | Quelle jolie aire de repos ! On déjeune sur l'herbe, avec nos cols roulés. |
| `m23_intro_plan2` | intro | **Gégé** | Ici, c'est chez les sangliers. Et ils vont le faire savoir. |
| `m23_intro_plan3` | intro | **Une Parisienne** | Oh, un petit cochon, c'est mignon… il est gros, non ? |
| `m23_radio_plan1` | radio | **Paulo** | L'aire de repos est libérée. Les sangliers ont gardé le pique-nique. Les cars sont repartis plus vite qu'ils sont venus. |
| `m23_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! » |
| `m23_radio_plan3` | radio | **Paulo** | Samedi de rush au supermarché : Judith tient la caisse et la sécurité. Deux casquettes, un seul gilet. |
| `m23_radio_plan4` | radio | **Paulo** | La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m23_intro_01` | m23_intro | **Gégé** | Les sangliers contre-attaquent. Vous êtes le meneur de harde. |
| `m23_intro_02` | m23_intro | **Un Parisien** | Oh, la jolie nature. Prenez une photo. |
| `m23_pique_nique_01` | m23_pique_nique | **Paulo** | Six touristes sur l'aire. Chargez-les un par un, ils partiront seuls. |
| `m23_oups_01` | m23_oups | **Gégé** | Raté. |
| `m23_repel_01` | m23_repel | **Gégé** | Hop. |
| `m23_item_01` | m23_item | **Gégé** | Hop. |
| `m23_catch_01` | m23_catch | **Un Parisien** | Au secours ! Mon sandwich ! |
| `m23_hit_01` | m23_hit | **Gégé** | Hop. |
| `m23_done_01` | m23_done | **Un Parisien** | Les cars repartent. On a oublié les chaises. |
| `m23_failed_01` | m23_failed | **Une Parisienne** | On reste déjeuner. L'ambiance est conviviale. |

### M24 — Ta mère la caissière

Héros (voix de « Vous ») : **Ginette**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m24_done_plan1` | done | **Judith** | Caisse 3 fermée. Rien volé, tout le monde a ri. |
| `m24_done_plan2` | done | **Le gendarme** | Judith, vous nous faites gagner un temps fou. |
| `m24_failed_plan1` | failed | **Judith** | Trop de voleurs. Pas assez de mains. |
| `m24_failed_plan2` | failed | **Le gendarme** | On fera une enquête. Sans lunettes. |
| `m24_intro_plan1` | intro | **Judith** | Caisse 3, samedi de rush, une casquette de caissière et une de sécurité. |
| `m24_intro_plan2` | intro | **Paulo** | Une file interminable, un voleur par allée. Judith voit tout. |
| `m24_intro_plan3` | intro | **Judith** | Je scanne, j'ensache, j'encaisse, j'alerte. Ça me fait quatre mains. |
| `m24_radio_plan1` | radio | **Paulo** | Caisse 3 fermée, rien volé, tout le monde a ri. Les gendarmes veulent décorer Judith. Elle préfère une prime. |
| `m24_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… même les vaches nous écoutent ! » |
| `m24_radio_plan3` | radio | **Paulo** | Descente de caisses à savon : la rampe du comité, la rue des Fontaines… et l'arrivée dans l'étang. Prévoyez une serviette. |
| `m24_radio_plan4` | radio | **Paulo** | C'était Paulo, sur Radio Pommiers. Ne touchez pas au bouton, il est collé de toute façon ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m24_intro_01` | m24_intro | **Judith** | Un samedi de rush. J'aime ça comme on aime un orage. |
| `m24_intro_02` | m24_intro | **Paulo** | Judith, vous avez trois files et quatre voleurs. |
| `m24_caisse_01` | m24_caisse | **Judith** | Scanner, ensacher, encaisser. Tout est dans le rythme. |
| `m24_vol_01` | m24_vol | **Judith** | Un voleur ! Un autre ! Ils sont tous mal cachés ! |
| `m24_oups_01` | m24_oups | **Judith** | Raté. |
| `m24_repel_01` | m24_repel | **Gendarme** | Rangez ça, jeune homme. |
| `m24_item_01` | m24_item | **Judith** | Voilà. |
| `m24_catch_01` | m24_catch | **Judith** | Voilà. |
| `m24_hit_01` | m24_hit | **Judith** | Voilà. |
| `m24_done_01` | m24_done | **Judith** | Rien volé. Tout le monde a ri. |
| `m24_failed_01` | m24_failed | **Judith** | Trop de voleurs, pas assez de mains. |

#### Radio et répliques dans les textes de mission

| id | Type | Locuteur | Texte |
| --- | --- | --- | --- |
| `m24_replique_01` | réplique dans le texte | **Alerte** | Rangez ça, jeune homme. |

### M25 — Savonnette les Bains

Héros (voix de « Vous ») : **Kévin**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m25_done_plan1` | done | **Josette** | Quelle éclaboussure ! Dix sur dix pour le style. |
| `m25_done_plan2` | done | **Kévin** | Plouf. Je n'ai jamais été aussi propre. |
| `m25_failed_plan1` | failed | **Josette** | La caisse s'est arrêtée. À mi-pente. |
| `m25_failed_plan2` | failed | **Kévin** | Au moins, j'ai séché sur place. |
| `m25_intro_plan1` | intro | **Josette** | Descente de caisses à savon : départ à la rampe du comité, arrivée à l'étang des Bains. |
| `m25_intro_plan2` | intro | **Kévin** | Ma caisse a des roues de brouette et un volant de tracteur. Je me sens prêt. |
| `m25_intro_plan3` | intro | **Mémé Odette** | On note la vitesse, le style et l'éclaboussure. |
| `m25_radio_plan1` | radio | **Paulo** | Savonnette les Bains : dix sur dix pour l'éclaboussure ! Kévin n'a jamais été aussi propre. |
| `m25_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… la radio qui a du jus ! » |
| `m25_radio_plan3` | radio | **Paulo** | L'été arrive, et les Parisiens envahissent la plage du lac. Tonton Gégé a son avis sur la question. Et sur leurs serviettes. |
| `m25_radio_plan4` | radio | **Paulo** | Restez sur la fréquence qui sent la pomme. On se retrouve après le disque ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m25_intro_01` | m25_intro | **Kévin** | Caisse à savon. Je pousse, je descends, je plonge. |
| `m25_intro_02` | m25_intro | **Mémé Odette** | Style, vitesse, éclaboussure. Dans cet ordre. |
| `m25_poussee_01` | m25_poussee | **Paulo** | Poussée de départ ! Au tempo, les amis ! |
| `m25_descente_01` | m25_descente | **Paulo** | Vous dévalez la rue des Fontaines. Virage à gauche, puis à droite. |
| `m25_oups_01` | m25_oups | **Kévin** | Aïe. |
| `m25_repel_01` | m25_repel | **Kévin** | Pas le temps. |
| `m25_item_01` | m25_item | **Kévin** | Voilà. |
| `m25_catch_01` | m25_catch | **Kévin** | Voilà. |
| `m25_hit_01` | m25_hit | **Kévin** | Voilà. |
| `m25_done_01` | m25_done | **Josette** | Quelle éclaboussure. Dix sur dix. |
| `m25_failed_01` | m25_failed | **Josette** | La caisse s'est arrêtée à mi-pente. |

### M26 — Frouch Beach

Héros (voix de « Vous ») : **Tonton Gégé**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m26_done_plan1` | done | **Un Parisien** | Où est ma serviette ? Bon, tant pis, je rentre. |
| `m26_done_plan2` | done | **Gégé** | Plage vide. Tout le monde est poli. |
| `m26_failed_plan1` | failed | **Le maître-nageur** | Monsieur, on ne vole pas les serviettes. Même poliment. |
| `m26_failed_plan2` | failed | **Gégé** | Je reviens avec une meilleure méthode. |
| `m26_intro_plan1` | intro | **Gégé** | La plage, c'est comme la cave : ça ne se partage pas. |
| `m26_intro_plan2` | intro | **Un Parisien** | Chérie, mets de la crème, le soleil est fort. |
| `m26_intro_plan3` | intro | **Gégé** | Quand ils vont à l'eau, on vide la plage. |
| `m26_radio_plan1` | radio | **Paulo** | La plage du lac est redevenue calme. Les serviettes ont toutes disparu. Personne ne sait où, et Gégé sifflote. |
| `m26_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! » |
| `m26_radio_plan3` | radio | **Paulo** | Fête régionale ! Trois cents personnes sur la place, et le DJ officiel, c'est… moi. Les mamies ont déjà des demandes. |
| `m26_radio_plan4` | radio | **Paulo** | Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m26_intro_01` | m26_intro | **Gégé** | La plage, c'est une cave sans toit. Je défends mon territoire. |
| `m26_intro_02` | m26_intro | **Un Parisien** | Je vais piquer une tête. Mes affaires ne risquent rien. |
| `m26_serviettes_01` | m26_serviettes | **Paulo** | Cinq serviettes, trois surveillants. Cônes de vision rouges au sol. |
| `m26_oups_01` | m26_oups | **Le maître-nageur** | Hé, monsieur ! |
| `m26_repel_01` | m26_repel | **Gégé** | Je range. |
| `m26_item_01` | m26_item | **Gégé** | Une de moins. |
| `m26_catch_01` | m26_catch | **Gégé** | Voilà. |
| `m26_hit_01` | m26_hit | **Gégé** | Voilà. |
| `m26_done_01` | m26_done | **Un Parisien** | Où est ma serviette ? Tant pis, je rentre. |
| `m26_failed_01` | m26_failed | **Le maître-nageur** | Monsieur, on ne vole pas les serviettes. |

### M27 — DJ Musette

Héros (voix de « Vous ») : **Paulo**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m27_done_plan1` | done | **Paulo** | Feu d'artifice parfait. La foule applaudit. Les mamies aussi. |
| `m27_done_plan2` | done | **Mémé Odette** | Un peu fort, mais bien. |
| `m27_failed_plan1` | failed | **Paulo** | Panne de tempo. Les fusées ont été tirées dans le désordre. |
| `m27_failed_plan2` | failed | **Mémé Josette** | C'était trop fort, mon petit. |
| `m27_intro_plan1` | intro | **Paulo** | Trois cents personnes, une scène, un DJ. Et vingt mamies qui ont des choses à me dire. |
| `m27_intro_plan2` | intro | **Mémé Odette** | Mets Dalida, mon petit. |
| `m27_intro_plan3` | intro | **Mémé Josette** | Mon petit-fils veut du rap. Et où sont mes lunettes ? |
| `m27_radio_plan1` | radio | **Paulo** | Quelle soirée ! Feu d'artifice parfait, les mamies ont dansé, et Mémé Odette trouve que c'était un peu fort. Donc parfait. |
| `m27_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… même les vaches nous écoutent ! » |
| `m27_radio_plan3` | radio | **Paulo** | Alerte quinoa ! Des food-trucks parisiens débarquent place du marché. Et les Bretons viennent nous prêter main-forte. |
| `m27_radio_plan4` | radio | **Paulo** | Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m27_intro_01` | m27_intro | **Paulo** | Je suis le DJ, l'artificier et la cible des mamies. |
| `m27_intro_02` | m27_intro | **Mémé Odette** | Mets Dalida. |
| `m27_mix_01` | m27_mix | **Paulo** | Il faut mixer au tempo et esquiver les mamies. Facile. |
| `m27_feu_01` | m27_feu | **Paulo** | Feu d'artifice dans dix temps. Prêt ? |
| `m27_oups_01` | m27_oups | **Mémé Josette** | Mon petit, où sont mes lunettes ? |
| `m27_repel_01` | m27_repel | **Paulo** | Voilà. |
| `m27_item_01` | m27_item | **Paulo** | Voilà. |
| `m27_catch_01` | m27_catch | **Paulo** | Voilà. |
| `m27_hit_01` | m27_hit | **Paulo** | Voilà. |
| `m27_done_01` | m27_done | **Mémé Odette** | Un peu fort, mais bien. |
| `m27_failed_01` | m27_failed | **Mémé Josette** | C'était trop fort, mon petit. |

#### Radio et répliques dans les textes de mission

| id | Type | Locuteur | Texte |
| --- | --- | --- | --- |
| `m27_replique_01` | réplique dans le texte | **Les** | c'est trop fort |

### M28 — Kikinoa Clash

Héros (voix de « Vous ») : **Tonton Gégé**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m28_done_plan1` | done | **Un vendeur de quinoa** | J'ai goûté la galette. Je change de métier. |
| `m28_done_plan2` | done | **Un Breton** | Kenavo, Frouch ! Et merci pour le calva. |
| `m28_failed_plan1` | failed | **Un vendeur de quinoa** | Dégustation de quinoa pour tout le monde ! |
| `m28_failed_plan2` | failed | **Gégé** | On se rattrapera. Avec une bonne galette. |
| `m28_intro_plan1` | intro | **Un vendeur de quinoa** | Mangez conscient ! Sans gluten, sans calva, sans âme ! |
| `m28_intro_plan2` | intro | **Un Breton** | Kenavo, l'oppresseur ! Bretons et Normands, même combat ! |
| `m28_intro_plan3` | intro | **Gégé** | On les convertit à la galette. Avec le sourire. |
| `m28_radio_plan1` | radio | **Paulo** | Le quinoa a battu en retraite. Un vendeur a goûté la galette et change de métier. Merci les Bretons, kenavo ! |
| `m28_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… la radio qui a du jus ! » |
| `m28_radio_plan3` | radio | **Paulo** | L'Inspectrice contrôle la distillerie à l'aube. Le vieux fût de 1987 de Gégé doit déménager. Discrètement. |
| `m28_radio_plan4` | radio | **Paulo** | Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m28_intro_01` | m28_intro | **Gégé** | Un convoi de food-trucks. Du quinoa. Place du marché. |
| `m28_intro_02` | m28_intro | **Un Breton** | Kenavo, l'oppresseur ! |
| `m28_vague1_01` | m28_vague1 | **Paulo** | Trois food-trucks en approche. Galettes prêtes ! |
| `m28_vague2_01` | m28_vague2 | **Paulo** | Seconde vague, plus rapide. Tenez bon. |
| `m28_oups_01` | m28_oups | **Gégé** | Raté. |
| `m28_repel_01` | m28_repel | **Gégé** | Galette ! |
| `m28_item_01` | m28_item | **Gégé** | Voilà. |
| `m28_catch_01` | m28_catch | **Gégé** | Voilà. |
| `m28_hit_01` | m28_hit | **Gégé** | Voilà. |
| `m28_done_01` | m28_done | **Un Breton** | Kenavo, Frouch. Merci pour le calva. |
| `m28_failed_01` | m28_failed | **Un vendeur de quinoa** | Dégustation pour tout le monde ! |

### M29 — La cave de la carrière

Héros (voix de « Vous ») : **Tonton Gégé**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m29_done_plan1` | done | **Inspectrice Hautefeuille** | Rien dans la distillerie, rien dans la carrière. Je n'ai pourtant jamais été aussi suspicieuse. |
| `m29_done_plan2` | done | **Gégé** | Trente-sept ans de patience. Et une bonne cave. |
| `m29_failed_plan1` | failed | **Inspectrice Hautefeuille** | Un fût de 1987, sans déclaration. Je vais devoir noter ça. |
| `m29_failed_plan2` | failed | **Gégé** | Je n'étais pas là. Le fût non plus. |
| `m29_intro_plan1` | intro | **Gégé** | Mon fût de 1987 ne doit pas dormir ici cette nuit. Il a besoin d'air frais. Et d'obscurité. |
| `m29_intro_plan2` | intro | **Ginette** | Deux contrôleurs dans la cour. Et un troisième, plus loin, qui renifle. |
| `m29_intro_plan3` | intro | **Paulo** | Cave d'affinage au fond de la carrière. Sept cent quatre-vingts mètres à pied. Bonne promenade. |
| `m29_radio_plan1` | radio | **Paulo** | Rien dans la distillerie, rien dans la carrière. Le fût de 1987 vieillit tranquille. Trente-sept ans de patience. |
| `m29_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! » |
| `m29_radio_plan3` | radio | **Paulo** | Dernière nouvelle : le maire veut bâtir une usine de fringues sur le pré de Mémé Odette. Les oies ont un plan. |
| `m29_radio_plan4` | radio | **Paulo** | La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque ! |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m29_intro_01` | m29_intro | **Gégé** | Demain à l'aube, l'Inspectrice contrôle la distillerie. Mon fût de 1987 prend l'air. |
| `m29_intro_02` | m29_intro | **Ginette** | À pied. Sur sept cents mètres. En roulant un fût. |
| `m29_fut_01` | m29_fut | **Paulo** | Contrôleurs en patrouille dans la cour. Un fût, une brouette, et du sang-froid. |
| `m29_inspection_01` | m29_inspection | **Paulo** | Ils ont suivi le parfum jusqu'à la carrière. Jus de pomme en réserve ? |
| `m29_trinquer_01` | m29_trinquer | **L'Inspectrice** | Un petit verre ? Strictement pour le contrôle. |
| `m29_oups_01` | m29_oups | **L'Inspectrice** | Ça sent la pomme, ici. Beaucoup. |
| `m29_repel_01` | m29_repel | **Gégé** | Un jus de pomme ? C'est la maison qui offre. |
| `m29_item_01` | m29_item | **Gégé** | Il est lourd, mais il est vieux, il a le droit. |
| `m29_catch_01` | m29_catch | **Gégé** | Voilà. |
| `m29_hit_01` | m29_hit | **Gégé** | Voilà. |
| `m29_done_01` | m29_done | **L'Inspectrice** | Rien à signaler. Strictement rien. Vraiment rien. |
| `m29_failed_01` | m29_failed | **L'Inspectrice** | Un fût sans déclaration. Je note. |

#### Radio et répliques dans les textes de mission

| id | Type | Locuteur | Texte |
| --- | --- | --- | --- |
| `m29_replique_01` | réplique dans le texte | **Le contrôleur renifle le fût** | Ça sent la pomme, monsieur. |

### M30 — Assaut Poul(allié)

Héros (voix de « Vous ») : **Mémé Odette**

#### Cinématiques

| id | Moment | Locuteur | Texte |
| --- | --- | --- | --- |
| `m30_done_plan1` | done | **Le maire** | Le ruban a fondu. L'usine aussi. Je ne sais plus s'il faut démissionner ou goûter. |
| `m30_done_plan2` | done | **Mémé Odette** | Un pré, ça ne se bétonne pas. Ça se broute. |
| `m30_failed_plan1` | failed | **Le maire** | Cérémonie réussie ! Merci à nos amies les oies pour l'ambiance. |
| `m30_failed_plan2` | failed | **Mémé Odette** | On recommence demain. Avec plus de camembert. |
| `m30_intro_plan1` | intro | **Mémé Odette** | Mes petites ! Le nouveau maire inaugure demain une usine de fripes à deux euros, sur mon pré. C'est la guerre. |
| `m30_intro_plan2` | intro | **Le maire** | Chers administrés ! Une usine, c'est des emplois, des vêtements qui durent une semaine et un parking ! |
| `m30_intro_plan3` | intro | **Ginette** | D'abord, le camembert. Ça donne du caractère. Et du volume. |
| `m30_radio_plan1` | radio | **Paulo** | Le pré de Mémé Odette est sauvé ! L'usine a fondu sous les fientes. Le maire hésite entre démissionner et goûter. |
| `m30_radio_plan2` | radio | **Jingle** | ♪ « Radio Pommiers… même les vaches nous écoutent ! » |
| `m30_radio_plan3` | radio | **Paulo** | Voilà, Frouch, c'était la dernière de la saison. Merci d'avoir écouté Radio Pommiers. Gardez le calva au frais. |
| `m30_radio_plan4` | radio | **Paulo** | Bonne nuit, Frouch. Ici Paulo, je rends l'antenne. Et je garde les disques. |

#### Dialogues en jeu

| id | Scène | Locuteur | Texte |
| --- | --- | --- | --- |
| `m30_intro_01` | m30_intro | **Mémé Odette** | Mes petites ! Une usine de fripes à deux euros sur mon pré : on riposte par les airs. |
| `m30_intro_02` | m30_intro | **Ginette** | Je prends les poules. Elles ont des comptes à régler avec le ruban. |
| `m30_camembert_01` | m30_camembert | **Mémé Odette** | Une oie qui n'a pas mangé de camembert ne largue que du blanc de poule. |
| `m30_piste_01` | m30_piste | **Mémé Odette** | À la piste d'envol, tout le monde ! Formation en V, le bec dans le vent. |
| `m30_decollage_01` | m30_decollage | **Mémé Odette** | Décollage ! Honk honk, mes aviatrices ! |
| `m30_bombe_01` | m30_bombe | **Paulo** | Cap sur l'usine. Les fientes sont à volonté, le vent est de face. |
| `m30_largage_01` | m30_largage | **Mémé Odette** | Larguez ! Qu'il pleuve du solide ! |
| `m30_fonte_01` | m30_fonte | **Le maire** | Mon usine ! Elle coule ? Mais c'est du béton écologique, garanti trois jours ! |
| `m30_oups_01` | m30_oups | **Le maire** | Mes vigiles ! À moi ! |
| `m30_repel_01` | m30_repel | **Mémé Odette** | Un honk bien placé, ma fille. |
| `m30_item_01` | m30_item | **Mémé Odette** | Miam. Un de plus. |
| `m30_catch_01` | m30_catch | **Mémé Odette** | Voilà. |
| `m30_hit_01` | m30_hit | **Mémé Odette** | Voilà. |
| `m30_done_01` | m30_done | **Le maire** | Le ruban a fondu. L'usine aussi. |
| `m30_done_02` | m30_done | **Mémé Odette** | Un pré, ça ne se bétonne pas. Ça se broute. |
| `m30_failed_01` | m30_failed | **Le maire** | Cérémonie réussie ! Merci aux oies pour l'ambiance. |

## 6. Annexe — textes d'interface (référence, non doublés par défaut)

Journal de mission, consignes, résumés, actions des PNJ et cartons. `%d` / `%s` = valeurs insérées par le jeu.

### Commun — 

- _journal de mission_ : %s a franchi la ligne !
- _journal de mission_ : %s livré (%d/%d).
- _journal de mission_ : %s monte dans le tracteur.
- _journal de mission_ : Décollage en formation de guerre aérienne !
- _journal de mission_ : L'usine se met à couler… %d %%
- _journal de mission_ : Le temps est écoulé.
- _journal de mission_ : Mission accomplie : %d erreur(s).
- _journal de mission_ : Pas assez au rythme.
- _journal de mission_ : Plus de fientes : l'usine tient encore debout.
- _journal de mission_ : Plus de munitions.
- _journal de mission_ : Raté…
- _journal de mission_ : Retournez à la fronde : c'est le soutien-gorge rose qui lance les pastèques !
- _journal de mission_ : Trop d'erreurs : la mission est ratée.
- _journal de mission_ : Trop de passages : la mission est ratée.
- _journal de mission_ : Vous franchissez la ligne en %s position sur %d !

### M01 — Le Calva de Tonton Gégé

- _carton de cinématique (subtitle)_ : Chapitre 2 · Tuning du samedi soir
- _carton de cinématique (subtitle)_ : Samedi · 17 h 00 · Frouch
- _carton de cinématique (title)_ : À suivre…
- _carton de cinématique (title)_ : Le Calva de Tonton Gégé
- _consigne (objectif)_ : Barrage de gendarmes ! %s. Décision dans %d s, sinon Ginette s'en charge.
- _consigne (objectif)_ : Conduisez avec douceur : nids-de-poule, tracteur et vaches font casser ! Klaxon [H]. Suivez les chevrons jaunes : les checkpoints dans l'ordre (%d/%d passés), puis le barrage du Bosc-Tenney ; le stand du Comité est juste derrière.
- _consigne (objectif)_ : Dernier checkpoint passé : le barrage de l'avenue du Bosc-Tenney est droit devant. Doucement !
- _consigne (objectif)_ : Le barrage : on discute avec le gendarme…
- _consigne (objectif)_ : Le barrage est ouvert. Le stand du Comité des fêtes est juste après, sur la même avenue : déchargez les bouteilles.
- _consigne (objectif)_ : Mission accomplie.
- _consigne (objectif)_ : Mission échouée.
- _consigne (objectif)_ : Récupérez les %d caisses (cave, grange, poulailler, fumier) et chargez-les dans la camionnette. Reste : %d.
- _journal de mission_ : %s prend une caisse (%s).
- _journal de mission_ : Aïe ! %d bouteille%s cassée%s (choc à %d km/h).
- _journal de mission_ : Barrage ! [1] Bluffer · [2] Contourner (+%d s) · [3] Diversion de Kévin. Décidez vite.
- _journal de mission_ : C'est parti : %d bouteilles de calva à livrer à la foire !
- _journal de mission_ : Caisse chargée : %d bouteilles à bord.
- _journal de mission_ : Checkpoint %d/%d franchi.
- _journal de mission_ : Dernier checkpoint passé : le barrage est droit devant.
- _journal de mission_ : Des vaches traversent la route ! Freinez, ou klaxonnez [H] pour les presser.
- _journal de mission_ : Détour par les chemins de terre : +%d s au compteur.
- _journal de mission_ : Ginette s'avance : « Bonjour mon p'tit gars, c'est pour la bonne cause ! »
- _journal de mission_ : Kévin hurle « Au feu ! » en agitant un fanion : tous les gendarmes courent. La voie est libre !
- _journal de mission_ : Le tracteur tourne dans un champ : la route est libre.
- _journal de mission_ : Les vaches ont dégagé la route. Bonne continuation !
- _journal de mission_ : Livré ! %d bouteilles au stand du Comité des fêtes. Médaille : %s. +%d €.
- _journal de mission_ : Nid-de-poule : vous passez doucement, rien de cassé.
- _journal de mission_ : Nid-de-poule à %d km/h : %d bouteille%s de moins !
- _journal de mission_ : Pas de Kévin à portée : la diversion tombe à plat (+%d s). Choisissez autre chose.
- _journal de mission_ : Paulo : 
- _journal de mission_ : Personne ne dit rien : Ginette prend la parole.
- _journal de mission_ : Personne ne dit rien : on contourne par les chemins.
- _journal de mission_ : Pouet pouet !
- _journal de mission_ : Raté ! Le gendarme « goûte pour vérifier » : %d bouteilles saisies.
- _journal de mission_ : Tout est chargé. Cap sur le barrage de l'avenue du Bosc-Tenney !
- _journal de mission_ : Un tracteur s'engage sur la route, devant vous. Doublez prudemment… ou prenez votre mal en patience.
- _journal de mission_ : Vous tentez le bluff, sans Ginette pour amadouer le gendarme…
- _journal de mission_ : Ça passe : le gendarme lève la barrière en souriant.

### M02 — Tuning du samedi soir

- _carton de cinématique (subtitle)_ : Chapitre 3 · Battle de sono
- _carton de cinématique (subtitle)_ : Samedi · 19 h 00 · le garage de Kévin
- _carton de cinématique (title)_ : À suivre…
- _carton de cinématique (title)_ : Tuning du samedi soir
- _consigne (objectif)_ : 400 m ! Turbo [Maj] quand le moteur est lancé (%s).
- _consigne (objectif)_ : Essai routier : montez dans la Fusée, passez les %d contrôles jusqu'au parking du rendez-vous. Radar : 30 km/h !
- _consigne (objectif)_ : Jury passé (%d/%d). Rendez-vous sur la ligne de départ du drag : E pour lancer. Turbo : Maj (une seule fois, moteur lancé !).
- _consigne (objectif)_ : Montage : appuyez sur E quand le curseur est dans la zone verte (pièce %d/%d).
- _consigne (objectif)_ : Prêt ? %d…
- _consigne (objectif)_ : Samedi soir raté.
- _consigne (objectif)_ : Samedi soir terminé.
- _consigne (objectif)_ : Trouvez %d pièces avant 22 h : la casse (furtif, gratuit), l'annonce (marchandage), Auto Bling 27 (cher) ou la cour de Dylan (volé). Puis direction le garage de Kévin.
- _journal de mission_ : %d…
- _journal de mission_ : %s : « Tope là ! » Pot d'échappement acheté %d €.
- _journal de mission_ : %s embarque les néons de Dylan ! Recherché niveau 1 : la gendarmerie rôde. Dylan reconnaîtra ses pièces.
- _journal de mission_ : %s fouille la casse en silence…
- _journal de mission_ : %s monté%s : %s.
- _journal de mission_ : %s n'a pas de quoi offrir %d €.
- _journal de mission_ : Achat chez Auto Bling 27 : %s pour %d €.
- _journal de mission_ : Bingo : un jeu de jantes presque neuves dans la casse ! Personne ne vous a vu.
- _journal de mission_ : FLASH ! %d km/h au radar : amende de %d €.
- _journal de mission_ : Il est 22 h : le samedi soir est fini, la Fusée reste au garage.
- _journal de mission_ : Kévin déroule le cric : %d pièces à monter. Appuyez quand le curseur est dans la zone verte !
- _journal de mission_ : La Fusée est prête ! Essai routier : passez tous les points de contrôle, et levez le pied devant le radar.
- _journal de mission_ : La casse ne contient rien d'autre d'intéressant : vous avez déjà des jantes.
- _journal de mission_ : La gendarmerie vous a oublié (recherché : 0).
- _journal de mission_ : Le jury délibère : look %d, son %d, présence %d. Note finale : %d/%d%s
- _journal de mission_ : Le père Bernard hésite : « Tu t'approches… mais pas assez. » (réessayez dans %d s : proposez un peu plus)
- _journal de mission_ : Le père Bernard refuse : « Pour ce prix-là, je le garde ! » (réessayez dans %d s : bien plus haut)
- _journal de mission_ : Les moteurs rugissent ! Départ dans 3…
- _journal de mission_ : PARTEZ !
- _journal de mission_ : Perdu : Dylan passe en premier. Mais la Fusée a été présentée !
- _journal de mission_ : Place au drag : rendez-vous sur la ligne de départ, 400 m contre Dylan. Un seul turbo, à lancer quand le moteur est lancé !
- _journal de mission_ : Point de contrôle %d/%d franchi.
- _journal de mission_ : Raté ! %s monté de travers (−%d point au jury).
- _journal de mission_ : Samedi, 18 h 30. Budget : %d € (400 € + vos gains précédents). Trouvez %d pièces avant 22 h !
- _journal de mission_ : TURBO ! Accrochez-vous !
- _journal de mission_ : TURBO TROP TÔT ! Le moteur a surchauffé : plus que %d km/h.
- _journal de mission_ : Trop cher : %s coûte %d €, il vous reste %d €.
- _journal de mission_ : VICTOIRE ! Vous passez la ligne en %.1f s, Dylan est derrière.
- _journal de mission_ : Vous avez déjà : %s.

### M03 — Battle de sono

- _carton de cinématique (subtitle)_ : Chapitre 4 · Le méchoui de la Saint-Jean
- _carton de cinématique (subtitle)_ : Dimanche · 14 h 00 · lotissement des Pommiers
- _carton de cinématique (title)_ : À suivre…
- _carton de cinématique (title)_ : Battle de sono
- _consigne (objectif)_ : Battle gagnée ! Prochaine mission : le méchoui, place des fêtes (suivez le rendez-vous sur la carte).
- _consigne (objectif)_ : Battle perdue.
- _consigne (objectif)_ : Les gendarmes sont là : répondez (touches 1 à 3), %d s !
- _consigne (objectif)_ : Manche %d terminée. Prochaine manche dans %d s.
- _consigne (objectif)_ : Manche %d — allez à la sono (marqueur « Votre sono ») et préparez-vous : appuyez sur la flèche qui arrive (← ↓ ↑ →) quand elle touche la ligne. Début dans %d…
- _consigne (objectif)_ : Manche %d — montez sur la scène (marqueur « Votre sono ») : le rythme démarre dès que vous y êtes. Flèches ← ↓ ↑ → pour jouer.
- _consigne (objectif)_ : Rassemblez le matériel avant la nuit (%s) : %s.
- _consigne (objectif)_ : Restez près de la sono et appuyez sur la flèche du clavier (← ↓ ↑ →) qui touche la ligne, à chaque coup de grosse caisse.%s
- _journal de mission_ : %s déjoue le sabotage !
- _journal de mission_ : %s prend %s.
- _journal de mission_ : Barbecue : les gendarmes se resservent de merguez, la nuisance retombe.
- _journal de mission_ : Ginette tient les portes : +%d points d'ambiance.
- _journal de mission_ : Le Clos Fleuri est accusé à tort : les gendarmes filent chez eux.
- _journal de mission_ : Le Clos Fleuri l'emporte : demain, il faudra faire plus fort.
- _journal de mission_ : Le son est coupé : rebranchez la rallonge !
- _journal de mission_ : Lemoine, le voisin, débarque : Ginette le retient à la porte.
- _journal de mission_ : Lemoine, le voisin, débarque en robe de chambre (+8 % de nuisance).
- _journal de mission_ : Les gendarmes arrivent (nuisance %d %%) !
- _journal de mission_ : Les gendarmes n'ont pas eu de réponse : ils notent le tapage (+10 %).
- _journal de mission_ : Manche %d : %s (%d à %d).
- _journal de mission_ : Manche %d/%d.
- _journal de mission_ : Merguez pour tout le monde : la foule applaudit (+3 points).
- _journal de mission_ : Montez sur la scène (repère « Votre sono ») : le rythme démarre dès que vous y êtes.
- _journal de mission_ : Personne ne vous croit : « C'est bien chez vous que ça fait du bruit ! »
- _journal de mission_ : Sabotage réussi : %s
- _journal de mission_ : Samedi soir. Rassemblez le caisson, la rallonge et le groupe électrogène : 5 minutes !
- _journal de mission_ : Sur scène : le rythme démarre !
- _journal de mission_ : Tout le matériel est là : la sono des Pommiers est montée. À vous la première manche !
- _journal de mission_ : VICTOIRE ! Le Clos Fleuri range ses enceintes. %s

### M04 — Le méchoui de la Saint-Jean

- _carton de cinématique (subtitle)_ : Chapitre 5 · Les vaches sont de sortie
- _carton de cinématique (subtitle)_ : Lundi · 18 h 00 · la place de la fête
- _carton de cinématique (title)_ : À suivre…
- _carton de cinématique (title)_ : Le méchoui de la Saint-Jean
- _consigne (objectif)_ : Allumez le bûcher de la Saint-Jean (près de la lueur rouge).
- _consigne (objectif)_ : Fête ratée.
- _consigne (objectif)_ : Fête terminée.
- _consigne (objectif)_ : Rapportez le matériel du méchoui (%s) : %s.
- _consigne (objectif)_ : Servez les huit assiettes (%s) : prenez-les au foyer, portez-les aux tables.
- _consigne (objectif)_ : Tenez le feu dans la zone ▒ en attisant (E répété) : trop froid, ça ne cuit pas ; trop chaud, ça brûle. Chassez les chiens !
- _journal de mission_ : %s allume le bûcher : le feu d'artifice éclate !
- _journal de mission_ : %s chasse le chien !
- _journal de mission_ : %s prend %s.
- _journal de mission_ : %s prend une assiette de méchoui.
- _journal de mission_ : %s sert la table %d.
- _journal de mission_ : Kévin chasse le chien !
- _journal de mission_ : L'agneau est doré ! Huit assiettes à servir aux quatre tables, vite !
- _journal de mission_ : Satisfaction du village : %d %%. Le Comité des fêtes fera mieux l'an prochain.
- _journal de mission_ : Satisfaction du village : %d %%. Médaille : %s.
- _journal de mission_ : Tout est là : la broche est montée, le charbon rougeoie. Attisez, il faut tenir le feu !
- _journal de mission_ : Un chien errant flaire le méchoui !
- _journal de mission_ : Un chien file avec un gigot ! (%d/%d perdus)
- _journal de mission_ : Veille de la Saint-Jean. Rapportez l'agneau, la broche et le charbon : 4 minutes !
- _mission (summary)_ : Le Comité des fêtes compte sur vous : un agneau à la broche pour huit convives, le feu de la Saint-Jean à allumer, et des chiens du quartier qui ont flairé la bonne affaire.

### M05 — Les vaches sont de sortie

- _carton de cinématique (subtitle)_ : Chapitre 6 · Les courses de 8 h
- _carton de cinématique (subtitle)_ : Mardi · 4 h 00 · la ferme de Mémé Odette
- _carton de cinématique (title)_ : À suivre…
- _carton de cinématique (title)_ : Les vaches sont de sortie
- _consigne (objectif)_ : Les vaches courent toujours.
- _consigne (objectif)_ : Les vaches sont rentrées.
- _consigne (objectif)_ : Rabattez les vaches dans l'enclos : elles fuient les gens, placez-vous derrière elles. Sifflez (E) pour les pousser de loin.
- _consigne (objectif)_ : Toutes les vaches sont dedans : fermez la barrière de l'enclos !
- _journal de mission_ : %d vache(s) sur %d à l'abri : %s.
- _journal de mission_ : %s est dans l'enclos ! (%d/%d)
- _journal de mission_ : %s ferme la barrière.
- _journal de mission_ : Le laitier arrive : le temps est écoulé.
- _journal de mission_ : Les huit vaches sont rentrées ! Fermez la barrière avant qu'elles ne changent d'avis.
- _journal de mission_ : Quatre heures du matin : la barrière de Mémé Odette est restée ouverte ! Rabattez les huit vaches dans l'enclos.
- _journal de mission_ : Seulement %d vache(s) sur %d : Mémé Odette ira chercher les autres en pantoufles.
- _mission (summary)_ : Au petit matin, la barrière de Mémé Odette est restée ouverte : huit vaches normandes se promènent dans le pré. Il faut les rabattre dans l'enclos avant que le laitier ne passe.

### M06 — Les courses de 8 h

- _carton de cinématique (subtitle)_ : Chapitre 7 · Le jus de pomme de Tonton Gégé
- _carton de cinématique (subtitle)_ : Mardi · 8 h 00 · Le Panier de Frouch
- _carton de cinématique (title)_ : À suivre…
- _carton de cinématique (title)_ : Les courses de 8 h
- _consigne (objectif)_ : Comptez la monnaie : E quand le curseur est dans la zone ▒. Prenez votre temps (la file, un peu moins).
- _consigne (objectif)_ : Courses ratées.
- _consigne (objectif)_ : Courses terminées.
- _consigne (objectif)_ : Le cabas est plein : passez en caisse (à droite, caisse 2).
- _consigne (objectif)_ : Liste de courses : %s.
- _consigne (objectif)_ : Sortez du magasin : la porte automatique vous attend.
- _journal de mission_ : %s : « Après vous, je vous en prie ! » La file s'écoule.
- _journal de mission_ : %s lit l'étiquette : « Sans conservateurs… »
- _journal de mission_ : Caisse 2 : Josette vous sourit. Il vous faut 17,43 € en petite monnaie.
- _journal de mission_ : Dans le cabas : %s (%d/%d).
- _journal de mission_ : Huit heures. Le Panier de Frouch ouvre ses portes. Six articles sur la liste, deux kilomètres à l'heure : prenez votre temps.
- _journal de mission_ : Il est %s quand vous sortez : le magasin a fermé pour la pause de midi.
- _journal de mission_ : Mme Hubert : « Ah, mais c'est vous ! Je vous raconte pour ma hanche… »
- _journal de mission_ : Payé ! Josette tamponne le ticket. Dirigez-vous vers la sortie.
- _journal de mission_ : Pièce %d/%d : « Voilà, voilà. »
- _journal de mission_ : Sortie du magasin à %s : %s. %d incident(s), %d « Après vous ».
- _journal de mission_ : Un client : « Dites donc, vous allez bouger ?! » (incident %d/%d, +%d s)
- _journal de mission_ : « Ah non, pas cette pièce-là… » Elle fouille encore dans son porte-monnaie (+%d s).
- _journal de mission_ : « Bon, faut que j'y aille ! » Mme Hubert est vexée pour trois minutes.
- _mission (summary)_ : Huit heures, ouverture du Panier de Frouch. Vous avez six articles sur votre liste, un cabas à roulettes et toute la patience du monde. Les autres clients, eux, ont un train à prendre. Vous avancez à 2 à l'heure : la file derrière vous aussi.

### M07 — Le jus de pomme de Tonton Gégé

- _carton de cinématique (subtitle)_ : Chapitre 8 · Les oies font grève
- _carton de cinématique (subtitle)_ : Mercredi · 16 h 00 · la fête de la pomme
- _carton de cinématique (title)_ : À suivre…
- _carton de cinématique (title)_ : Le jus de pomme de Tonton Gégé
- _consigne (objectif)_ : Accident.
- _consigne (objectif)_ : Courez aux toilettes publiques (flèche) avant l'accident ! Serrez (E) si ça devient trop dur.
- _consigne (objectif)_ : Soulagement.
- _consigne (objectif)_ : Trop de monde aux toilettes publiques : rentrez chez vous (flèche : la maison, là-bas) avant l'accident. Courez, serrez (E).
- _journal de mission_ : %s n'a pas tenu. PRRRRRT ! On fera comme si de rien n'était (le voisin a tout vu).
- _journal de mission_ : %s ouvre la porte, fonce, et… AAAAAH. Sauvé !
- _journal de mission_ : Chez vous avec %d %% de pression : %s.
- _journal de mission_ : Fête de la pomme, seize heures. Le jus de Gégé était « un peu vif » : ça gargouille. Vite, aux toilettes publiques, juste là-bas !
- _journal de mission_ : Ginette : « J'ai la clé ! » Elle ouvre la porte à la volée.
- _journal de mission_ : Kévin occupe Mme Hubert : « Dites donc, ma tante, vous avez vu mon fanion ? » Vous passez.
- _journal de mission_ : La clé était sous le pot de fleurs, évidemment. La porte s'ouvre !
- _journal de mission_ : Le chien du portail aboie : sursaut ! (+%d %%)
- _journal de mission_ : Le temps est écoulé : la nuit tombe sur la fête de la pomme, et sur vos bonnes résolutions. PRRRT.
- _journal de mission_ : Les muscles lâchent ! Impossible de serrer pendant %d s.
- _journal de mission_ : Mme Hubert : « Ah, mais c'est vous ! Je vous raconte pour ma hanche… »
- _journal de mission_ : Soulagé aux toilettes publiques : médaille de bronze, mais la dignité est sauve.
- _journal de mission_ : Toilettes publiques : « Occupé ! » Il y a encore la queue, tout le village a bu le même jus…
- _journal de mission_ : Toujours trop de monde, la queue n'avance pas : il va falloir rentrer chez vous, vite !
- _journal de mission_ : « Bon, faut que j'y aille ! » Mme Hubert est vexée.
- _mission (summary)_ : Fête de la pomme, seize heures. Le jus « maison » de Tonton Gégé était un peu vif : ça gargouille, ça se tord. D'abord, courez aux toilettes publiques… où il y a trop de monde et encore la queue. Alors, seulement alors, il faut rentrer chez vous, tout là-bas, au bout de la rue. Courez, serrez, négociez avec Mme Hubert, et ne vous faites surtout pas dessus.

### M08 — Les oies font grève

- _carton de cinématique (subtitle)_ : Le Label est à Frouch · merci à tout le village
- _carton de cinématique (subtitle)_ : Vendredi · 17 h 00 · la mare de Mémé Odette
- _carton de cinématique (title)_ : Frouch City
- _carton de cinématique (title)_ : Les oies font grève
- _consigne (objectif)_ : Le train arrive : installez les oies sur la voie, devant lui !
- _consigne (objectif)_ : Le train est arrêté : gardez au moins %d oies sur la voie pendant %d s. Criez pour les rassurer et pour faire reculer le garde-barrière !
- _consigne (objectif)_ : Le train est arrêté : les Parisiens descendent.
- _consigne (objectif)_ : Le train est passé.
- _consigne (objectif)_ : Vous êtes l'oie meneuse : criez « HONK ! » (E) près des oies de la mare pour qu'elles vous suivent, puis menez-les sur la voie ferrée.
- _journal de mission_ : Le Train des Vacances de 17 h 42 approche ! Les oies sur la voie, vite !
- _journal de mission_ : Le train est bloqué ! %s Les Parisiens descendent, sortent leurs téléphones et… se laissent attendrir.
- _journal de mission_ : Le train s'arrête devant les oies ! Tenez la voie pendant %d secondes.
- _journal de mission_ : Trop peu d'oies pour impressionner le train : il repartira dès qu'on aura le dos tourné.
- _journal de mission_ : Trop peu d'oies sur la voie : le train redémarre !
- _journal de mission_ : Vendredi, 17 h : le Train des Vacances ramène les Parisiens à 17 h 42. Rassemblez la basse-cour d'un « HONK ! » et barrez la voie !
- _journal de mission_ : « HONK ! » : le garde-barrière a sursauté, il bat en retraite.
- _mission (summary)_ : Vendredi, 17 h : le Train des Vacances ramène les Parisiens à 17 h 42. Les oies de Mémé Odette ont décidé de leur réserver un accueil… bloquant. Vous êtes l'oie meneuse : un « HONK ! » rassemble la basse-cour, un autre la rassure, et un troisième fait reculer le garde-barrière. Le train s'arrête toujours : personne n'est blessé, tout le monde finit par prendre des photos.

### M09 — Le siège des Bretons

- _carton de cinématique (subtitle)_ : Fin de la saison 1 · le village tient bon
- _carton de cinématique (subtitle)_ : Pluie · beurre salé · camembert
- _carton de cinématique (title)_ : Frouch City
- _carton de cinématique (title)_ : Le siège des Bretons
- _consigne (objectif)_ : Feu ! Regardez la fumée verte faire fuir les Bretons.
- _consigne (objectif)_ : Le village est englouti sous le beurre salé.
- _consigne (objectif)_ : Les Bretons sont repartis sous la pluie. Frouch est sauvée.
- _consigne (objectif)_ : Portez votre camembert à la catapulte (marqueur) et chargez-le (E) : %d sur %d.
- _consigne (objectif)_ : Prenez un camembert à un étal (E), portez-le à la catapulte, chargez-le : %d sur %d. Fuyez les flaques de beurre !
- _journal de mission_ : %s prend un bloc de beurre salé de plein fouet : ça glisse !
- _journal de mission_ : %s prend un camembert.
- _journal de mission_ : Camembert chargé : %d sur %d.
- _journal de mission_ : Dix camemberts à bord : FEU !
- _journal de mission_ : Il pleut des Bretons en ciré jaune, et du beurre salé sur les façades ! Dix camemberts dans la catapulte, vite.
- _journal de mission_ : Le village est englouti sous le beurre salé : il faudra tout nettoyer au savon noir.
- _journal de mission_ : Les Bretons s'enfuient sous la pluie, dans la fumée verte : %s.
- _mission (summary)_ : Sous la pluie, des Bretons en ciré jaune débarquent et lancent du beurre salé sur les façades du village. Il faut remplir la catapulte de la Saint-Camembert avec dix camemberts avant que le village ne soit englouti, puis tirer : la fumée verte fera le reste.

### M10 — La foire aux fromages

- _carton de cinématique (subtitle)_ : coulants, mais pas trop
- _carton de cinématique (title)_ : La foire aux fromages
- _mission (deliver/label)_ : Plateau du jury
- _mission (done_text)_ : Mission accomplie : La foire aux fromages.
- _mission (failed_text)_ : Mission ratée : La foire aux fromages.
- _mission (intro_log)_ : Le jury ouvre dans quatre minutes. Gare à l'espion en ciré jaune.
- _mission (items/label)_ : Camembert n°1
- _mission (items/label)_ : Camembert n°2
- _mission (items/label)_ : Camembert n°3
- _mission (items/label)_ : Camembert n°4
- _mission (items/label)_ : Camembert n°5
- _mission (pests/hit_text)_ : L'espion goûte un camembert « pour vérifier » !
- _mission (pests/label)_ : Espion breton
- _mission (pests/repel_text)_ : L'espion repart, vexé, avec un peu de croûte.
- _mission (points/at/label)_ : Jury de la foire
- _mission (summary)_ : La foire ouvre à 14 h et la fromagerie est en panne de froid : rapatrier cinq camemberts jusqu'au stand du jury sans les laisser couler, pendant qu'un espion breton veut les « goûter pour vérifier ».
- _mission (text)_ : Présentez-vous devant le jury, assis sous l'auvent
- _mission (text)_ : Rapportez les camemberts au stand du jury avant qu'ils ne coulent

### M11 — Course de tracteurs

- _carton de cinématique (subtitle)_ : à 8 à l'heure
- _carton de cinématique (title)_ : Course de tracteurs
- _mission (done_text)_ : Mission accomplie : Course de tracteurs.
- _mission (failed_text)_ : Mission ratée : Course de tracteurs.
- _mission (intro_log)_ : Quatre tracteurs de front sur la ligne, un circuit de boue devant : montez dans le vôtre (E), deux tours, portes dans l'ordre. Ça glisse, les flaques freinent, et Dylan a son turbo à purin.
- _mission (pests/hit_text)_ : Une poule écrasée ! L'Inspectrice grimace.
- _mission (pests/label)_ : Poule de Ginette
- _mission (pests/repel_text)_ : La poule s'écarte, outrée.
- _mission (points/at/label)_ : Ligne (tour 1)
- _mission (points/at/label)_ : Tour 1 · porte n°1
- _mission (points/at/label)_ : Tour 1 · porte n°2
- _mission (points/at/label)_ : Tour 1 · porte n°3
- _mission (points/at/label)_ : Tour 2 · porte n°1
- _mission (points/at/label)_ : Tour 2 · porte n°2
- _mission (points/at/label)_ : Tour 2 · porte n°3
- _mission (race/rivals/label)_ : Dylan (turbo à purin)
- _mission (race/rivals/label)_ : M. Lepommier
- _mission (summary)_ : Le concours de tracteurs de la foire récompense la précision, pas la vitesse. Dylan a truqué le sien (turbo à purin) : il faut gagner, sur un circuit de motocross plein de boue, la course contre trois rivaux, sans écraser de poule.
- _mission (text)_ : Motocross de tracteurs dans la boue : deux tours de circuit, les portes dans l'ordre, et la ligne avant les autres
- _mission (vehicle/label)_ : Tracteur de la foire

### M12 — L'Inspectrice débarque

- _carton de cinématique (subtitle)_ : chut
- _carton de cinématique (title)_ : L'Inspectrice débarque
- _mission (done_text)_ : Mission accomplie : L'Inspectrice débarque.
- _mission (failed_text)_ : Mission ratée : L'Inspectrice débarque.
- _mission (guards/label)_ : Adjoint de l'Inspectrice
- _mission (guards/label)_ : Inspectrice Hautefeuille
- _mission (intro_log)_ : Elle arrive par la rue. Cachez tout ce qui sent le calva ou la plume.
- _mission (items/act)_ : Alambic planqué sous une bâche.
- _mission (items/act)_ : Fût déplacé « pour le nettoyage ».
- _mission (items/act)_ : L'oie est partie bouder dans le jardin.
- _mission (items/act)_ : Oie rangée derrière le comptoir.
- _mission (items/label)_ : Alambic de Gégé
- _mission (items/label)_ : Fût de calva
- _mission (items/label)_ : Oie dans la cuisine
- _mission (items/label)_ : Oie dans le café
- _mission (summary)_ : L'Inspectrice Hautefeuille visite Frouch. Il faut lui faire visiter le village sans qu'elle voie l'alambic clandestin de Gégé ni les oies dans la cuisine du café : on cache tout, puis on la conduit à la mairie.
- _mission (text)_ : Cachez l'alambic et les oies sans que l'Inspectrice vous voie

### M13 — La nuit des lanternes

- _carton de cinématique (subtitle)_ : douce et lumineuse
- _carton de cinématique (title)_ : La nuit des lanternes
- _mission (done_text)_ : Mission accomplie : La nuit des lanternes.
- _mission (failed_text)_ : Mission ratée : La nuit des lanternes.
- _mission (intro_log)_ : La nuit tombe. Allumez chaque lanterne et gardez l'oreille ouverte : l'une d'elles était déjà tiède.
- _mission (items/act)_ : Lanterne allumée. Du jus de pomme sur la mèche : Gégé est passé par là.
- _mission (items/act)_ : Lanterne allumée. Elle était déjà tiède. Étrange.
- _mission (items/act)_ : Lanterne allumée. La coupable : Mémé Odette, qui voulait « vérifier ».
- _mission (items/act)_ : Lanterne allumée. Une empreinte de bottes de mémé, très loin du village.
- _mission (items/act)_ : Lanterne allumée. Une trace de graisse de cuisine sur le verre : quelqu'un a mangé ici.
- _mission (items/act)_ : Lanterne allumée. Ça sent le calva. Évidemment.
- _mission (items/label)_ : Lanterne de la haie
- _mission (items/label)_ : Lanterne du champ de blé
- _mission (items/label)_ : Lanterne du flanc de colline
- _mission (items/label)_ : Lanterne du pré
- _mission (items/label)_ : Lanterne du sentier
- _mission (items/label)_ : Lanterne du verger
- _mission (points/at/label)_ : Sommet de la colline
- _mission (summary)_ : Soirée de clôture : allumer six lanternes dans les champs, loin des maisons, monter sur la vraie colline au bout du sentier, puis lancer le feu d'artifice au rythme de la musique. Une mission calme, avec un petit mystère : qui a allumé une lanterne avant l'heure ?
- _mission (text)_ : Allumez les six lanternes des champs
- _mission (text)_ : Feu d'artifice : lancez les fusées au tempo (E)
- _mission (text)_ : Montez au sommet de la colline

### M14 — Le tir de slip

- _carton de cinématique (subtitle)_ : discrètement
- _carton de cinématique (title)_ : Le tir de slip
- _mission (done_text)_ : Mission accomplie : Le tir de slip.
- _mission (failed_text)_ : Mission ratée : Le tir de slip.
- _mission (guards/label)_ : Témoin n°1
- _mission (guards/label)_ : Témoin n°2
- _mission (intro_log)_ : Chaque victime surveille devant elle (cône jaune au sol) : on ne remonte un slip que par derrière.
- _mission (items/act)_ : Gégé : « OUILLE ! » Puis : « Bien joué, mon grand. »
- _mission (items/act)_ : Josette : « OUILLE ! » Petit bond, grand sourire.
- _mission (items/act)_ : Le gendarme : « OUILLE ! » Il fait semblant de n'avoir rien senti.
- _mission (items/act)_ : Mme Hubert : « OUILLE ! » Elle a reconnu Kévin, elle rira plus tard.
- _mission (items/act)_ : Père Bernard : « OUILLE ! » (il en rira ce soir).
- _mission (items/label)_ : Le gendarme
- _mission (items/label)_ : Mme Hubert
- _mission (items/label)_ : Père Bernard
- _mission (items/label)_ : Tonton Gégé
- _mission (summary)_ : La kermesse bat son plein. Kévin a parié avec Dylan qu'il pouvait « remonter » le slip de cinq personnes sans se faire repérer. Slapstick pur : un « OUILLE ! », un petit bond, et tout le monde finit par en rire au repas du soir.
- _mission (text)_ : Remontez le slip de cinq personnes : approchez-les par derrière, hors de leur cône de vision (touche E)

### M15 — Splinter Tuning

- _carton de cinématique (subtitle)_ : discrétion garantie
- _carton de cinématique (title)_ : Splinter Tuning
- _mission (deliver/label)_ : Garage de Kévin
- _mission (done_text)_ : Mission accomplie : Splinter Tuning.
- _mission (failed_text)_ : Mission ratée : Splinter Tuning.
- _mission (guards/label)_ : Dylan (en robe de chambre)
- _mission (guards/label)_ : Le chien (a des opinions)
- _mission (guards/label)_ : Voisin insomniaque
- _mission (intro_log)_ : Quatre pièces dans la cour de Dylan. Le chien a des opinions, le voisin ne dort pas.
- _mission (items/label)_ : Jantes chromées
- _mission (items/label)_ : Néons de caisse
- _mission (items/label)_ : Pot d'échappement
- _mission (summary)_ : La Cindy sortira avec celui qui aura la plus belle voiture. Dylan vient de monter un kit complet : l'équipe prépare un casse de nuit, quatre pièces à récupérer dans sa cour surveillée, puis à planquer au garage de Kévin.
- _mission (text)_ : Récupérez les quatre pièces dans la cour de Dylan et planquez-les au garage de Kévin

### M16 — Dylan veut ses pièces

- _carton de cinématique (subtitle)_ : la vache de Kévin
- _carton de cinématique (title)_ : Dylan veut ses pièces
- _mission (done_text)_ : Mission accomplie : Dylan veut ses pièces.
- _mission (failed_text)_ : Mission ratée : Dylan veut ses pièces.
- _mission (intro_log)_ : Marguerite est en position sur le tracteur-remorque. Une seule touche pour lever la queue : E.
- _mission (pests/label)_ : Voleur de Dylan
- _mission (pests/repel_text)_ : Marguerite a parlé : le voleur fuit en se bouchant le nez !
- _mission (summary)_ : Dylan a compris qui a vidé sa cour. Avec deux copains, il vient de nuit reprendre ses pièces. Kévin n'a qu'une défense : Marguerite, la vache de la ferme voisine, sur son tracteur-remorque. Vise les voleurs, lève la queue et laisse parler la nature, en rythme.
- _mission (target/label)_ : Garage de Kévin
- _mission (text)_ : Repoussez les voleurs de Dylan avant qu'ils n'atteignent le garage
- _mission (text)_ : Salve finale de Marguerite : levez la queue au tempo (E)

### M17 — Le Picogny FC

- _carton de cinématique (subtitle)_ : Mi-temps explosive
- _carton de cinématique (title)_ : Le Picogny FC
- _consigne (objectif)_ : Le Picogny a gagné.
- _consigne (objectif)_ : Le match est renversé.
- _consigne (objectif)_ : Mi-temps : faites des allers-retours entre les trois fûts et le comptoir. Servez le breuvage commandé aux joueurs rouge et noir, pas à l'AS Frouch ni à l'arbitre !
- _consigne (objectif)_ : Seconde mi-temps…
- _journal de mission_ : %s : « Moi, c'est du %s ! »
- _journal de mission_ : %s a bu. Il a l'air content… pour l'instant.
- _journal de mission_ : %s repart sans avoir bu.
- _journal de mission_ : AS Frouch %d, Picogny FC %d : le Picogny tient bon.
- _journal de mission_ : AS Frouch %d, Picogny FC %d : le match est renversé !
- _journal de mission_ : Carton %s pour Gégé !
- _journal de mission_ : Gobelet rempli au fût de %s.
- _journal de mission_ : Il vous faut un gobelet : courez au fût de %s !
- _journal de mission_ : Le soigneur du Picogny distribue les gobelets : le breuvage monte de 15 %.
- _journal de mission_ : Mi-temps ! Vous êtes au comptoir : chaque client commande un breuvage, courez le chercher au bon fût. Seulement les rouge et noir !
- _journal de mission_ : Oups : %s est de chez nous !
- _journal de mission_ : Reprise ! Le breuvage fait son effet…
- _mission (summary)_ : L'AS Frouch est menée 2-0 à la mi-temps. Tonton Gégé a une idée : servir son fameux breuvage aux joueurs du Picogny FC. Vous tenez le comptoir de la buvette et faites des allers-retours jusqu'aux trois fûts (prunes, calva, sucre) pour servir à chaque client le breuvage qu'il commande. Rouge et noir seulement ! Plus les trois breuvages sont servis, plus la seconde mi-temps change.

### M18 — Miss Patelin 2027

- _carton de cinématique (subtitle)_ : douze mois, douze mémés
- _carton de cinématique (title)_ : Miss Patelin 2027
- _mission (done_text)_ : Mission accomplie : Miss Patelin 2027.
- _mission (failed_text)_ : Mission ratée : Miss Patelin 2027.
- _mission (intro_log)_ : Douze dames, douze mois, un seul photographe. Chacune a ses exigences.
- _mission (items/act)_ : Miss Août pose avec une poule. La poule a l'air consentante.
- _mission (items/act)_ : Miss Avril pose devant les surgelés : « Ça fait vacances. »
- _mission (items/act)_ : Miss Décembre en bonnet de Noël et maillot à pois. Flash !
- _mission (items/act)_ : Miss Février : « Mon bonnet de bain à fleurs, il est parfait ? »
- _mission (items/act)_ : Miss Janvier : « Pose du phoque sur la serviette. Flash ! »
- _mission (items/act)_ : Miss Juillet saute sous les fanions. Photo floue, mais joyeuse.
- _mission (items/act)_ : Miss Juin, au bord de l'étang : « Faites-moi un petit air de dignité. » Les oies, elles, refusent.
- _mission (items/act)_ : Miss Mai a apporté son propre transat. Et sa piscine. Flash !
- _mission (items/act)_ : Miss Mars exige une retouche : « On ne voit pas assez ma fierté. »
- _mission (items/act)_ : Miss Novembre apporte un thermos : « Il fait frisquet pour les maillots. »
- _mission (items/act)_ : Miss Octobre : « Quel est mon bon profil ? » Les deux.
- _mission (items/act)_ : Miss Septembre, en maillot vache, pose contre le tracteur : « Pas de commentaire. »
- _mission (items/label)_ : Miss Août
- _mission (items/label)_ : Miss Avril
- _mission (items/label)_ : Miss Décembre
- _mission (items/label)_ : Miss Février
- _mission (items/label)_ : Miss Janvier
- _mission (items/label)_ : Miss Juillet
- _mission (items/label)_ : Miss Juin
- _mission (items/label)_ : Miss Mai
- _mission (items/label)_ : Miss Mars
- _mission (items/label)_ : Miss Novembre
- _mission (items/label)_ : Miss Octobre
- _mission (items/label)_ : Miss Septembre
- _mission (pests/hit_text)_ : Dylan s'est mis dans le cadre en faisant les cornes !
- _mission (pests/label)_ : Photobomb de Dylan
- _mission (pests/repel_text)_ : Dylan est sorti du cadre.
- _mission (summary)_ : Pour financer le toit de l'église, le comité des fêtes sort son calendrier de charité : douze dames du village, une par mois, dans des poses de plage rétro. Le joueur est le photographe : il retrouve les douze Miss et prend la photo du mois. Elles mènent la danse, et l'équipe est dépassée.
- _mission (text)_ : Retrouvez les douze Miss du village et prenez la photo du mois

### M19 — Top à la vachette

- _carton de cinématique (subtitle)_ : sauve qui peut
- _carton de cinématique (title)_ : Top à la vachette
- _mission (done_text)_ : Mission accomplie : Top à la vachette.
- _mission (failed_text)_ : Mission ratée : Top à la vachette.
- _mission (intro_log)_ : Titine est lâchée ! Le drapeau rouge est au café.
- _mission (pests/hit_text)_ : Titine vous a bousculé : tables et chaises volent !
- _mission (pests/repel_text)_ : Le drapeau rouge a détourné Titine, qui renâcle.
- _mission (points/at/label)_ : Café de la place
- _mission (points/at/label)_ : Enclos d'Odette
- _mission (points/at/label)_ : Rue du pré
- _mission (summary)_ : Titine, énervée par l'orage, traverse le village en détruisant tout. Le maire a une idée : la ramener au pré avec le drapeau rouge de la tradition locale. Il faut aller le chercher au café de la place, puis courir pour sauver sa peau jusqu'à l'enclos d'Odette.
- _mission (text)_ : Courez jusqu'à l'enclos d'Odette ! Agitez le drapeau (E) quand Titine approche
- _mission (text)_ : Récupérez le drapeau rouge au café de la place

### M20 — C'est pas mon soutif !

- _carton de cinématique (subtitle)_ : Les Experts de Frouch
- _carton de cinématique (title)_ : C'est pas mon soutif !
- _mission (done_text)_ : Mission accomplie : C'est pas mon soutif !.
- _mission (failed_text)_ : Mission ratée : C'est pas mon soutif !.
- _mission (intro_log)_ : Zoom sur les indices, lunettes de soleil. La vérité est ailleurs.
- _mission (items/act)_ : Gégé : « Un soutif rose ? À mon âge, je ne porte que des bretelles. Demandez plutôt aux dames, Cindy. »
- _mission (items/act)_ : Josette : « J'ai vu quelque chose de rose. Et fier. »
- _mission (items/act)_ : Kévin : « J'étais en train de réparer ma Fusée. Avec un fer à repasser. »
- _mission (items/act)_ : Le fil à linge du lavoir : un soutien-gorge rose, et une pince à linge qui manque. La vérité est ailleurs.
- _mission (items/act)_ : Un ticket de caisse : trois pinces à linge. Acheté par… une inconnue.
- _mission (items/act)_ : Une botte de paille. « La vérité est ailleurs. » La Cindy enlève ses lunettes au ralenti.
- _mission (items/label)_ : Gégé (suspect n°1)
- _mission (items/label)_ : Kévin (suspect n°2)
- _mission (items/label)_ : Le fil à linge du lavoir
- _mission (items/label)_ : Mémé Josette
- _mission (items/label)_ : Ticket de caisse
- _mission (items/label)_ : Une botte de paille
- _mission (points/at/label)_ : La révélation
- _mission (summary)_ : Un soutien-gorge rose flotte sur le fil à linge du lavoir. Personne ne le réclame. La Cindy décide de mener l'enquête, lunettes de soleil sur le nez, parodie assumée des séries policières. Le joueur la dirige ; tout le village joue la comédie, et personne n'est touché ni humilié.
- _mission (text)_ : Interrogez les habitants et examinez les indices (six au total)
- _mission (text)_ : Rendez-vous à la mairie pour la révélation
- _mission (text)_ : Révélation : lunettes au ralenti, tempo dramatique (E)

### M21 — Kenavo again !

- _carton de cinématique (subtitle)_ : le chouchen contre-attaque
- _carton de cinématique (title)_ : Kenavo again !
- _consigne (objectif)_ : Le calva reste la boisson officielle.
- _consigne (objectif)_ : Le chouchen l'emporte.
- _consigne (objectif)_ : Servez plus de supporters que le barman breton : gobelet de calva au fût, puis au comptoir. Premier servi, premier converti !
- _journal de mission_ : Calva %d, chouchen %d : %s
- _journal de mission_ : Calva servi ! (%d – %d)
- _journal de mission_ : Deux barmans, deux fûts : calva pour vous, chouchen pour le Breton. Les supporters boivent ce qu'on leur tend : soyez plus rapide que lui !
- _journal de mission_ : Gobelet de calva rempli.
- _journal de mission_ : Il vous faut un gobelet : courez au fût de calva !
- _journal de mission_ : Le Breton sert un supporter : chouchen ! (%d – %d)
- _journal de mission_ : Un supporter repart sans avoir bu (trop lents tous les deux).
- _mission (done_text)_ : Mission accomplie : Kenavo again !.
- _mission (failed_text)_ : Mission ratée : Kenavo again !.
- _mission (intro_log)_ : Le chouchen est en face, le calva est chez vous. Servez les supporters un par un.
- _mission (pests/repel_text)_ : Un supporter converti au calva !
- _mission (summary)_ : Les Bretons reviennent avec une maquette gonflable du Mont-Saint-Michel. Pendant la Coupe des régions, ils veulent remplacer le calva des buvettes par du chouchen. La buvette du stade a désormais deux barmans : Gégé sert du calva, un Breton sert du chouchen. Les supporters ne choisissent pas : ils boivent ce qu'on leur tend en premier. Celui qui en sert le plus gagne la saison.
- _mission (target/label)_ : Buvette de Gégé
- _mission (text)_ : Servez les supporters avant qu'ils n'aillent chez les Bretons

### M22 — Pastèque en piqué

- _carton de cinématique (subtitle)_ : la Cindy contre-attaque
- _carton de cinématique (title)_ : Pastèque en piqué
- _consigne (objectif)_ : %s (%d/%d) · pastèques : %d à la fronde, %d à l'étal
- _journal de mission_ : La poche revient en place : reculez avec elle pour tendre le soutif avant de lâcher.
- _journal de mission_ : La poche vous échappe des mains et revient en claquant. La pastèque est toujours dedans.
- _journal de mission_ : Pastèque chargée (%d à la fronde).
- _journal de mission_ : Paulo : « Et une pastèque de plus dans le soutif ! »
- _journal de mission_ : Plus une seule pastèque, ni à la fronde ni à l'étal. Dylan repart en klaxonnant.
- _journal de mission_ : SPLAAASH ! Dylan cale au milieu de la rue, le pare-brise tout rose. Il sort son chiffon.
- _journal de mission_ : SPLASH ! Pare-brise rose. Dylan met les essuie-glaces à fond… et accélère pour faire le malin.
- _journal de mission_ : SPLOTCH ! Dylan panique : coups de frein, demi-tours, il ne sait plus où aller.
- _mission (deliver/at/label)_ : La fronde géante
- _mission (done_text)_ : Mission accomplie : Pastèque en piqué.
- _mission (etal/label)_ : L'étal du primeur
- _mission (failed_text)_ : Mission ratée : Pastèque en piqué.
- _mission (intro_log)_ : Dylan frime en bas, rue des Fontaines. Reculez avec la poche pour tendre le soutif, décalez-vous pour viser, et prévoyez de l'avance : la pastèque met trois secondes à descendre.
- _mission (items/label)_ : Pastèque n°1
- _mission (items/label)_ : Pastèque n°2
- _mission (items/label)_ : Pastèque n°3
- _mission (label)_ : Voiture de Dylan
- _mission (summary)_ : La Cindy transforme le soutien-gorge de l'enquête en poche d'une fronde géante tendue entre deux tilleuls, sur la terrasse du jardin de la mairie. Munitions : des pastèques. Cible : la voiture de Dylan, qui frime en allers-retours sur la rue des Fontaines, trente mètres plus bas, devant le barnum de son rassemblement tuning. Aucun blessé : seul son pare-brise prend un coup de jus.
- _mission (targets/label)_ : La pyramide de packs
- _mission (targets/label)_ : Le barbecue de Dylan
- _mission (targets/label)_ : Le flamant gonflable
- _mission (text)_ : Chargez la fronde : trois pastèques de l'étal du primeur
- _mission (text)_ : Saisissez la poche (E), reculez pour tendre, visez, lâchez (E) : trois pastèques sur la voiture de Dylan

### M23 — Les sangliers contre-attaquent

- _carton de cinématique (subtitle)_ : aire de pique-nique, aire de panique
- _carton de cinématique (title)_ : Les sangliers contre-attaquent
- _mission (catch_text)_ : Un Parigot hurle et lâche son sandwich !
- _mission (done_text)_ : Mission accomplie : Les sangliers contre-attaquent.
- _mission (failed_text)_ : Mission ratée : Les sangliers contre-attaquent.
- _mission (intro_log)_ : Vous êtes le sanglier meneur. Foncez sur les touristes : ils crient, ils courent, ils repartent.
- _mission (runners/label)_ : Parigot au col roulé
- _mission (runners/label)_ : Parigot au sandwich
- _mission (runners/label)_ : Parigot aux chaussures de ville
- _mission (runners/label)_ : Parisienne au chapeau
- _mission (runners/label)_ : Parisienne au thermos
- _mission (runners/label)_ : Touriste photographe
- _mission (summary)_ : Trois cars de touristes parisiens déferlent sur l'aire de repos, qui est à la harde de sangliers. Cette fois, c'est elle qui passe à l'offensive : effrayer les touristes et abîmer leur pique-nique. Mission en inversion : le joueur est le sanglier meneur. Personne n'est blessé, on les fait hurler et perdre leur déjeuner.
- _mission (text)_ : Chargez les Parigots pour les faire fuir (six au total)

### M24 — Ta mère la caissière

- _carton de cinématique (subtitle)_ : Judith est à la caisse, Judith voit tout
- _carton de cinématique (title)_ : Ta mère la caissière
- _mission (done_text)_ : Mission accomplie : Ta mère la caissière.
- _mission (failed_text)_ : Mission ratée : Ta mère la caissière.
- _mission (intro_log)_ : Samedi de rush. Un article toutes les huit secondes… non, toutes les 0,8.
- _mission (pests/label)_ : Voleur maladroit
- _mission (pests/repel_text)_ : Alerte ! Le gendarme arrive : « Rangez ça, jeune homme. »
- _mission (summary)_ : Judith est caissière et agent de sécurité du supermarché : deux casquettes, un seul gilet. Un samedi de rush, elle doit scanner, ensacher, encaisser, et alerter la gendarmerie dès qu'elle voit un vol. Les voleurs sont maladroits, mal cachés, et presque tous des habitués du village. Personne n'est blessé.
- _mission (target/label)_ : Sortie du magasin
- _mission (text)_ : Caisse 3 : scannez les articles au rythme (E)
- _mission (text)_ : Repérez les voleurs et alertez la gendarmerie avant qu'ils ne sortent

### M25 — Savonnette les Bains

- _carton de cinématique (subtitle)_ : plouf garanti
- _carton de cinématique (title)_ : Savonnette les Bains
- _mission (done_text)_ : Mission accomplie : Savonnette les Bains.
- _mission (failed_text)_ : Mission ratée : Savonnette les Bains.
- _mission (points/at/label)_ : Dernier virage
- _mission (points/at/label)_ : Virage 1
- _mission (points/at/label)_ : Virage 2
- _mission (points/at/label)_ : Étang des Bains
- _mission (summary)_ : La descente de caisses à savon de la fête du village : on pousse depuis la rampe du comité, on dévale la rue des Fontaines, et l'arrivée se fait dans l'eau de l'étang. Course d'arcade, drôle et sans danger : on tombe, on rit, on sèche.
- _mission (text)_ : Dévalez la rue des Fontaines jusqu'à l'étang
- _mission (text)_ : Poussez la caisse au départ, en rythme (E)

### M26 — Frouch Beach

- _carton de cinématique (subtitle)_ : serviettes en danger
- _carton de cinématique (title)_ : Frouch Beach
- _mission (deliver/label)_ : La poubelle
- _mission (done_text)_ : Mission accomplie : Frouch Beach.
- _mission (failed_text)_ : Mission ratée : Frouch Beach.
- _mission (guards/label)_ : Baigneur qui revient
- _mission (guards/label)_ : Parisienne à lunettes
- _mission (intro_log)_ : Dès qu'un baigneur file à l'eau, la serviette est à vous. Évitez ceux qui reviennent.
- _mission (items/label)_ : Serviette bleue
- _mission (items/label)_ : Serviette en peluche
- _mission (items/label)_ : Serviette rayée
- _mission (items/label)_ : Serviette à fleurs
- _mission (items/label)_ : Serviette à rayures
- _mission (summary)_ : L'été, des cars de Parisiens envahissent la plage du lac. Tonton Gégé estime que la plage, c'est comme la cave : ça ne se partage pas. Dès qu'un Parigot va se baigner, on pique sa serviette et on la jette à la poubelle. Tout le monde est poli, personne n'est blessé, et la plage se vide.
- _mission (text)_ : Jetez cinq serviettes à la poubelle sans vous faire voir des baigneurs

### M27 — DJ Musette

- _carton de cinématique (subtitle)_ : on mixe, on esquive
- _carton de cinématique (title)_ : DJ Musette
- _mission (done_text)_ : Mission accomplie : DJ Musette.
- _mission (failed_text)_ : Mission ratée : DJ Musette.
- _mission (intro_log)_ : Les mamies arrivent : « c'est trop fort », « mets Dalida », « où sont mes lunettes ? ».
- _mission (pests/hit_text)_ : Une mamie vous parle de ses lunettes pendant le mix !
- _mission (pests/label)_ : Mamie aux doléances
- _mission (summary)_ : C'est la fête régionale : trois cents personnes sur la place, une scène, des guirlandes, et Paulo aux platines. Il est DJ officiel et artificier. Toutes les mamies ont des doléances et le suivent dans la foule : il doit passer sa musique en rythme tout en les évitant, avant de lancer le feu d'artifice.
- _mission (text)_ : Feu d'artifice : lancez les fusées sur le temps fort (E)
- _mission (text)_ : Mixez au tempo (E) et évitez les mamies qui vous suivent

### M28 — Kikinoa Clash

- _carton de cinématique (subtitle)_ : le quinoa, c'est pas la vie
- _carton de cinématique (title)_ : Kikinoa Clash
- _mission (done_text)_ : Mission accomplie : Kikinoa Clash.
- _mission (failed_text)_ : Mission ratée : Kikinoa Clash.
- _mission (intro_log)_ : Quinoa Power, Graines & Co, Bol Éthique : trois food-trucks. Kenavo, l'oppresseur !
- _mission (pests/label)_ : Food-truck Bol Éthique
- _mission (pests/label)_ : Food-truck Quinoa Power
- _mission (pests/repel_text)_ : Galette ! Le food-truck repart converti au sarrasin.
- _mission (pests/repel_text)_ : Galette ! Un bol éthique devient une crêpe.
- _mission (summary)_ : Un convoi de food-trucks parisiens se pose sur la place du marché pour initier le village au quinoa. Alerte générale ! Les Bretons, remontés depuis la mission 21, viennent prêter main-forte : Bretons et Normands font front commun. On gêne, on dévie, on convertit à la galette. Aucune violence.
- _mission (target/label)_ : Place du marché
- _mission (text)_ : Première vague : repoussez les food-trucks à la galette avant qu'ils n'atteignent le marché
- _mission (text)_ : Seconde vague : Bretons et Normands font front commun

### M29 — La cave de la carrière

- _carton de cinématique (subtitle)_ : vieilli en profondeur
- _carton de cinématique (title)_ : La cave de la carrière
- _mission (deliver/label)_ : Cave d'affinage
- _mission (done_text)_ : Mission accomplie : La cave de la carrière.
- _mission (failed_text)_ : Mission ratée : La cave de la carrière.
- _mission (guards/label)_ : Contrôleur Dupont
- _mission (guards/label)_ : Contrôleuse Martin
- _mission (intro_log)_ : Deux contrôleurs patrouillent dans la cour. Le fût est au fond, près des alambics : cône rouge au sol, évitez-le.
- _mission (intro_log)_ : Ils ont suivi le parfum jusqu'à la carrière. Un jus de pomme chacun, et ils repartent.
- _mission (items/act)_ : Le fût de 1987 sur l'épaule : trente litres de patience.
- _mission (items/label)_ : Fût de 1987
- _mission (pests/hit_text)_ : Le contrôleur renifle le fût : « Ça sent la pomme, monsieur. »
- _mission (pests/label)_ : Contrôleur curieux
- _mission (pests/label)_ : Contrôleur flaireur
- _mission (pests/repel_text)_ : Un verre de jus de pomme : le contrôleur repart, rassuré.
- _mission (pests/repel_text)_ : Une tournée de jus de pomme : le contrôleur fait demi-tour.
- _mission (summary)_ : L'Inspectrice contrôle la distillerie Pommier & Fils demain à l'aube. Le plus vieux fût de calva (1987) ne doit pas s'y trouver : Gégé le sort de la cour sous le nez des contrôleurs, le convoie à pied à travers le village jusqu'à la carrière de pierres du Bocage, et le cache dans la cave d'affinage, au fond. Les contrôleurs suivent le parfum.
- _mission (text)_ : L'Inspectrice goûte : trinquez au tempo pour la rassurer (E)
- _mission (text)_ : L'Inspectrice monte à la carrière : arrêtez ses contrôleurs avant la cave
- _mission (text)_ : Sortez le fût de 1987 de la distillerie sans croiser les contrôleurs, puis roulez-le jusqu'à la cave de la carrière

### M30 — Assaut Poul(allié)

- _carton de cinématique (subtitle)_ : le siège des oies
- _carton de cinématique (title)_ : Assaut Poul(allié)
- _mission (allies/label)_ : Poule alliée
- _mission (at/label)_ : Piste d'envol
- _mission (decor/label)_ : Mémé Odette
- _mission (done_text)_ : Mission accomplie : Assaut Poul(allié).
- _mission (failed_text)_ : Mission ratée : Assaut Poul(allié).
- _mission (intro_log)_ : Les camemberts sont autour du stand. Un vigile rôde : un HONK (E) le fait reculer.
- _mission (intro_log)_ : Six salves de fientes. Quatre poules alliées montent à l'assaut du ruban : chacune compte pour deux impacts.
- _mission (intro_log)_ : Toute l'escadrille derrière vous : à la piste, puis E pour décoller. Ensuite, gauche et droite pour virer, avant et arrière pour la vitesse.
- _mission (items/label)_ : Camembert n°1
- _mission (items/label)_ : Camembert n°2
- _mission (items/label)_ : Camembert n°3
- _mission (items/label)_ : Camembert n°4
- _mission (items/label)_ : Camembert n°5
- _mission (items/label)_ : Camembert n°6
- _mission (items/label)_ : Camembert n°7
- _mission (items/label)_ : Camembert n°8
- _mission (pests/hit_text)_ : Un vigile vous chasse du pré à coups de sac plastique !
- _mission (pests/label)_ : Vigile de VITEFRINGUE
- _mission (pests/repel_text)_ : HONK ! Le vigile s'enfuit, son badge de travers.
- _mission (points/at/label)_ : Admirer l'usine fondre
- _mission (summary)_ : Le nouveau maire inaugure VITEFRINGUE, une usine de fast fashion, sur le pré de Mémé Odette. Les oies avalent du camembert, décollent en formation de guerre aérienne et larguent une pluie de fientes qui fait fondre l'usine, pendant que des poules alliées donnent l'assaut au sol.
- _mission (target/label)_ : Usine VITEFRINGUE
- _mission (text)_ : Mangez du camembert : les fientes en seront plus corrosives
- _mission (text)_ : Posez-vous devant le maire et admirez l'usine qui fond
- _mission (text)_ : Rejoignez la piste d'envol et décollez en formation de guerre aérienne
- _mission (text)_ : Survolez l'usine et larguez les fientes (E) : une pluie de fientes la fera fondre

