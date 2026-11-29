# Frouch City — dialogues pour le doublage

Export automatique (`tools/export_dialogues.py`) de toutes les répliques : légendes des **cinématiques** et dialogues **en jeu** (Yarn), par mission, avec le locuteur.
Le fichier `dialogues.csv` contient les mêmes répliques une par ligne (colonnes : mission, source, référence, locuteur, texte, onomatopée).
« Vous » = le joueur (héros de la mission). Les onomatopées (`#onoma`) sont des effets sonores/affichés, pas à doubler sauf mention.

## Personnages et voix (indicatif)

| Personnage | Répliques | Voix |
| --- | ---: | --- |
| Paulo | 166 | Paulo : speaker de Radio Pommiers, voix de radio, nerveux et pétillant, ton d'animateur. |
| Gégé | 159 | Tonton Gégé : homme âgé (~70 ans), accent normand, exubérant, gouailleur, grand cœur ; parle fort. |
| Ginette | 92 | Ginette : femme mûre (~60 ans), précise, autoritaire et rieuse, négociatrice ; débit net. |
| Kévin | 77 | Kévin : jeune homme (~25 ans), nerveux, enthousiaste, un peu maladroit. |
| Mémé Odette | 40 | Mémé Odette : très vieille dame, fermière, précise, pince-sans-rire, voix cassée mais ferme. |
| Jingle | 30 |  |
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
| L'Inspectrice | 9 |  |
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

## M01 — Le Calva de Tonton Gégé

### Cinématiques

**m01_barrage_bluff_fail** (opening)

1. **Gendarme** : Halte-là ! Papiers, cargaison, et ce sourire un peu trop large.
2. **Tonton Gégé** : C'est… du jus de pomme, monsieur l'agent. Très pétillant.
3. **Gendarme** : Je goûte pour vérifier… Hmm. Trois bouteilles saisies. Pour l'enquête.  _[GLOU !]_

**m01_barrage_bluff_ok** (opening)

1. **Gendarme** : Halte ! Contrôle de gendarmerie. Qu'est-ce qu'il y a, là-dedans ?
2. **Ginette** : Bonjour mon p'tit gars ! C'est le calva de la foire, pour la bonne cause : l'orphelinat des canards.
3. **Gendarme** : Hum… pour les canards, hein. Allez, passez. Et le bonjour à Gégé !  _[CLAC !]_

**m01_barrage_detour** (opening)

1. **Tonton Gégé** : Un barrage ? Pas question de s'expliquer. On passe par les chemins de terre !
2. **Paulo** : Détour par les champs : quarante-cinq secondes de cahots garanties. Bouteilles à vos risques.
3. **Ginette** : Doucement dans les ornières ! Et la barrière, on la laisse aux gendarmes.

**m01_barrage_diversion** (opening)

1. **Kévin** : Au feu ! Au feu ! Tout le monde au feu !  _[AU FEU !]_
2. **Gendarme** : Où ça ? Où ça ?! Tous avec moi, on y va !
3. **Ginette** : La voie est libre : avancez, avancez, avant qu'ils reviennent !

**m01_bridge** (bridge)

1. **Paulo** : Flash spécial sur Radio Pommiers : l'inspectrice Hautefeuille, du Label Village Enchanté, visitera Frouch City vendredi, par le Train des Vacances.
2. **Gégé** : Six jours, mes p'tits ! Le calva a fait la foire. Maintenant il faut du sport, de la musique, de la table, de la campagne…
3. **Kévin** : Et moi, la Fusée est en pièces, et Dylan se frotte les mains. Il me faut des jantes, un pot… et un miracle.

**m01_done** (done)

1. **Gégé** : Livraison faite, sans une bouteille de trop. Le Comité des fêtes va nous porter en triomphe.
2. **Paulo** : Et sur Radio Pommiers : merci Gégé. Enfin, merci le calva.

**m01_failed** (failed)

1. **Gégé** : Ben… on dira que c'était pour la science.

**m01_intro** (intro)

1. **Paulo** : Ici Radio Pommiers : samedi, dix-sept heures, Frouch. Il fait beau, ça sent la pomme.
2. **Inspectrice Hautefeuille** : À Frouch : je viendrai vendredi, par le train de 17 h 42, juger si votre village mérite le Label « Village Enchanté ». Surprenez-moi.
3. **Ginette** : Le Label, c'est des touristes, des subventions et peut-être un rond-point. Sans lui, c'est la poste qui ferme. Et l'épicerie.
4. **Gégé** : Six jours pour lui prouver que Frouch est vivant. Épreuve numéro un : vingt-quatre bouteilles de calva au Comité des fêtes. Discrètement.
5. **Ginette** : Et les gendarmes ont mis un barrage pile sur la route. Évidemment.

**m01_label** (label)

1. **Inspectrice Hautefeuille** : Repérage discret, avant la visite de vendredi. Douze bouteilles livrées sans une fêlure : la tradition tient debout.
2. **Inspectrice Hautefeuille** : Épreuve « Tradition » : tamponnée. Première case de mon carnet.  _[CHTAK !]_

**m01_radio** (radio)

1. **Paulo** : Radio Pommiers, 98.3, c'est Paulo aux platines ! Le calva de Tonton Gégé est arrivé entier à la foire. Pas une goutte de perdue.
2. **Jingle** : ♪ « Radio Pommiers… la radio qui a du jus ! »
3. **Paulo** : Samedi soir, tuning sur la place ! La Fusée de Kévin est en pièces et Dylan rigole déjà. Faut pas vendre la jante avant de l'avoir montée.
4. **Paulo** : Restez sur la fréquence qui sent la pomme. On se retrouve après le disque !

### Dialogues en jeu

**m01_intro**

- **Gégé** : Mon p'tit, vingt-quatre bouteilles de calva de dix-huit ans d'âge, et la foire ouvre à six heures !  `m01_intro_01`
- **Ginette** : Et pas une de cassée, hein ! Ma cousine Odette l'a dit : « le calva, ça se transporte comme un nouveau-né. »  `m01_intro_02`
- **Kévin** : Moi je fais diversion si les gendarmes s'en mêlent. J'ai un fanion.  `m01_intro_03`
- **Gégé** : Un fanion ? Mais qu'est-ce que tu veux faire avec un fanion ?  `m01_intro_04`
- **Kévin** : Je ne sais pas encore. Mais il est très grand.  `m01_intro_05`

**m01_crates**

- **Gégé** : Les caisses sont dans la cave, la grange, le poulailler et… oui, le fumier. Ne me regarde pas comme ça.  `m01_crates_01`
- **Paulo** : Ici Radio Pommiers, il est dix-sept heures. Le fumier, c'est très bon pour le bouquet.  _[KSSSH…]_  `m01_crates_02`

**m01_road**

- **Gégé** : Doucement dans les nids-de-poule, mon gars. Un cahot, et c'est une bouteille qui se meurt.  `m01_road_01`
- **Ginette** : Il roule comme ma belle-mère en solex !  `m01_road_02`

**m01_checkpoint**

- **Ginette** : Un barrage ! De l'avenue du Bosc-Tenney ! On est cuits.  `m01_checkpoint_01`
- **Kévin** : Ou alors on fait diversion. Je sors mon fanion.  `m01_checkpoint_02`
- **Gégé** : Surtout pas le fanion.  `m01_checkpoint_03`

**m01_fair**

- **Gégé** : Voilà la foire ! Plus que le stand du Comité, et qu'on ne nous voie pas.  `m01_fair_01`

**m01_done**

- **Gégé** : Alors, ça c'est de la livraison ! Le Comité des fêtes va nous porter en triomphe. !  _[TADAAAA !]_  `m01_done_01`
- **Ginette** : Du calme, Gégé, c'est le calva qui parle.  `m01_done_02`

**m01_failed**

- **Gégé** : Ben… on dira que c'était pour la science.  _[OUPS…]_  `m01_failed_01`

**m01_pothole_hit**

- **Gégé** : Aïe ! Une bouteille de moins. Ça fait mal comme une dent. !  _[CLING !]_  `m01_pothole_hit_01`
- **Ginette** : Ralentis, mon garçon !  `m01_pothole_hit_02`

**m01_tractor**

- **Gégé** : Un tracteur. À cette vitesse-là, on est à la foire pour la Toussaint.  `m01_tractor_01`
- **Kévin** : On le double ?  `m01_tractor_02`
- **Gégé** : Avec un chargement fragile ? Patience, mon gars, patience.  `m01_tractor_03`

**m01_cows**

- **Ginette** : Des vaches ! Normandes, en plus. Elles ont le droit de passer, c'est leur route. !  _[MEUUUH !]_  `m01_cows_01`
- **Kévin** : Je klaxonne ?  `m01_cows_02`

**m01_horn**

- **Kévin** : Pouet pouet ! Ça marche, elles filent !  `m01_horn_01`

**m01_bluff_ok**

- **Ginette** : Bonjour, monsieur l'agent ! C'est pour la bonne cause !  `m01_bluff_ok_01`
- **Gendarme** : Allez, circulez, et bonne foire à tous.  `m01_bluff_ok_02`

**m01_bluff_fail**

- **Gendarme** : Je goûte pour vérifier. Pour la science, vous comprenez. GLOU  _[GLOU GLOU]_  `m01_bluff_fail_01`
- **Gégé** : Mon calva…  `m01_bluff_fail_02`

**m01_diversion**

- **Kévin** : AU FEU ! AU FEU ! Je ne sais pas où, mais au feu ! !  _[FIIIIIT !]_  `m01_diversion_01`
- **Gendarme** : Où ça ?! Où ça ?!  `m01_diversion_02`

**m01_bottles_broken**

- **Gégé** : Ça sent le calva jusqu'à Lisieux. !  _[CRAAAC !]_  `m01_bottles_broken_01`

**m01_crate_pickup**

- **Gégé** : Ça pèse comme un nouveau-né, mais ça se transporte mieux.  `m01_crate_pickup_01`

**m01_guide**

- **Gégé** : Suis la balise, mon p'tit : on y va ensemble, mais c'est toi qui portes !  `m01_guide_01`

## M02 — Tuning du samedi soir

### Cinématiques

**m02_bridge** (bridge)

1. **Dylan** : Bravo, vous avez gagné la course. Ça arrive. Mais demain, le Clos Fleuri vous coupe le son. On verra qui fait danser l'inspectrice.
2. **Ginette** : Le Clos Fleuri a loué un camion de baffles. Chez nous, on a une rallonge de vingt mètres et mon tablier de combat.
3. **Kévin** : Et le caisson de la Fusée. Il fait vibrer les verres. Surtout ceux des gendarmes.

**m02_done** (done)

1. **Paulo** : Verdict du jury : la Fusée est officiellement la plus bruyante du canton.
2. **Kévin** : Dylan a promis sa revanche. Dimanche, après la messe.

**m02_failed** (failed)

1. **Paulo** : La Fusée cale au feu vert. Dylan applaudit poliment.

**m02_intro** (intro)

1. **Paulo** : Samedi, dix-neuf heures. Dylan a défié tout le quartier : drag à vingt et une heures, sur la route de campagne.
2. **Kévin** : La Fusée a besoin de jantes, d'un pot et de néons. Beaucoup de néons.
3. **Gégé** : Chez Dugenou, on trouve de tout. Surtout ce qu'on ne cherchait pas.

**m02_label** (label)

1. **Inspectrice Hautefeuille** : Une voiture orange qui fait un bruit d'avion, et toute la jeunesse du canton autour. Frouch a une jeunesse.
2. **Inspectrice Hautefeuille** : « Jeunesse » : tamponnée. Et je ne dirai à personne que j'ai tapé du pied.  _[CHTAK !]_

**m02_radio** (radio)

1. **Paulo** : Résultat du tuning : la Fusée de Kévin est officiellement la voiture la plus bruyante du canton. Les vitraux de l'église confirment.
2. **Jingle** : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
3. **Paulo** : Prochain rendez-vous : battle de sono contre le Clos Fleuri. Et là, mes amis, c'est votre serviteur qui pousse les potards.
4. **Paulo** : Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite !

### Dialogues en jeu

**m02_intro**

- **Kévin** : La Fusée, c'est ma bête, mais là elle est pas prête pour le samedi soir.  `m02_intro_01`
- **Gégé** : Dylan t'a défié ? Dylan, le fils du garagiste, avec sa Sapristi GT ?  `m02_intro_02`
- **Kévin** : Quatre cents mètres. À vingt et une heures sur la piste. Il me faut des jantes, un pot, des néons…  `m02_intro_03`
- **Ginette** : Et du bon goût, surtout. Je te marchande ça en deux coups de cuillère à pot.  `m02_intro_04`

**m02_parts**

- **Ginette** : La casse Dugenou, le père Bernard, le magasin Auto Bling. Et la cour de Dylan, mais ça, c'est entre nous.  `m02_parts_01`

**m02_assembly**

- **Kévin** : Pas de panique, j'ai le cric. Et un bout de ficelle, au cas où. !  _[CLAC !]_  `m02_assembly_01`

**m02_test_drive**

- **Kévin** : Doucement devant le radar, c'est un coin à retraités. Soixante, pas un de plus !  `m02_test_drive_01`

**m02_drag**

- **Dylan** : Alors, Kévin, ta tondeuse démarre ? !  _[VROUM !]_  `m02_drag_01`
- **Kévin** : Elle ronronne, Dylan. Elle ronronne.  `m02_drag_02`

**m02_done_win**

- **Kévin** : On a gagné ! On a gagné contre Dylan ! !  _[TADAAAA !]_  `m02_done_win_01`
- **Gégé** : Quel bel engin. Et dire que c'était une tondeuse.  `m02_done_win_02`

**m02_done_lose**

- **Dylan** : Retourne à la ferme, Kévin !  `m02_done_lose_01`
- **Kévin** : La prochaine fois, c'est moi qui ris.  `m02_done_lose_02`

**m02_failed**

- **Kévin** : Vingt et une heures, et la Fusée dort au garage. Ça m'apprendra à fouiller dans les casses.  _[OUPS…]_  `m02_failed_01`

**m02_haggle_ok**

- **Ginette** : Tope là, père Bernard ! Et un pot pour la route ! !  _[CLING !]_  `m02_haggle_ok_01`

**m02_haggle_no**

- **Père Bernard** : Pour ce prix-là, je le garde, mon pot.  _[HMPF]_  `m02_haggle_no_01`

**m02_steal**

- **Kévin** : Les néons de Dylan ! Ils vont lui manquer, hein.  `m02_steal_01`
- **Ginette** : Kévin, on ne vole pas, on emprunte.  `m02_steal_02`

**m02_casse_bingo**

- **Kévin** : Des jantes quasi neuves ! Personne dans la casse, personne ne saura. !  _[CHUT !]_  `m02_casse_bingo_01`

**m02_assembly_fail**

- **Kévin** : Elle est de travers. Un peu. Elle a un petit côté artisanal. !  _[BOING !]_  `m02_assembly_fail_01`

**m02_flash**

- **Gégé** : Flash ! Un radar ! Ben mon vieux, c'est la Fusée ou le TGV ? !  _[FLASH !]_  `m02_flash_01`

**m02_jury**

- **Ginette** : Le jury délibère. Je me tiens bien droite, au cas où.  `m02_jury_01`

**m02_turbo_early**

- **Kévin** : Mon moteur ! Il a fait « pfffffff » !  _[PFFFFF…]_  `m02_turbo_early_01`

**m02_guide**

- **Ginette** : Par ici, mon grand ! La balise te montre le chemin, moi je te suis.  `m02_guide_01`

## M03 — Battle de sono

### Cinématiques

**m03_bridge** (bridge)

1. **Paulo** : Résultat de la battle : les Pommiers l'emportent. Le Clos Fleuri promet de ne plus jamais prêter ses baffles.
2. **Gégé** : L'inspectrice aime la bonne table, paraît-il. Le Comité des fêtes organise un méchoui pour la Saint-Jean !
3. **Ginette** : Un agneau entier, une broche, du charbon. Le village va sentir bon jusqu'à Paris.

**m03_done** (done)

1. **Paulo** : Les Pommiers l'emportent. Les poules du Clos Fleuri applaudissent, par politesse.

**m03_failed** (failed)

1. **Ginette** : La sono est saisie. Elle sera rendue lundi, après la sieste du gendarme.

**m03_intro** (intro)

1. **Paulo** : Battle de sono entre les Pommiers et le Clos Fleuri : trois manches, tapage nocturne tout juste toléré.
2. **Kévin** : Les enceintes sont prêtes. Les voisins, un peu moins.
3. **Ginette** : Ils osent venir avec cette musique ? Dans notre lotissement ?

**m03_label** (label)

1. **Inspectrice Hautefeuille** : J'ai encore les oreilles qui vibrent. Mais c'était juste. Presque juste. Frouch a de la musique.
2. **Inspectrice Hautefeuille** : « Musique » : tamponnée. Fort, le tampon, pour qu'ils l'entendent.  _[CHTAK !]_

**m03_radio** (radio)

1. **Paulo** : Battle de sono gagnée ! Les poules du Clos Fleuri ont applaudi. Bon, elles applaudissent tout, mais ça compte.
2. **Jingle** : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
3. **Paulo** : Ce soir, c'est la Saint-Jean : méchoui pour huit, grand feu, et les chiens du quartier ont déjà réservé leur place.
4. **Paulo** : Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique !

### Dialogues en jeu

**m03_intro**

- **Gégé** : Le Clos Fleuri veut nous couper le son ! Cette année, on gagne la battle de sono.  `m03_intro_01`
- **Ginette** : J'ai ma rallonge de vingt mètres, et mon tablier de combat.  `m03_intro_02`
- **Kévin** : Moi j'ai le caisson de la Fusée. Il fait vibrer les verres, c'est dire.  `m03_intro_03`

**m03_setup**

- **Gégé** : Un caisson, une rallonge, un groupe électrogène. Rien d'autre, pas de baguette magique.  `m03_setup_01`

**m03_round**

- **Gégé** : Allez les jeunes, on balance la musette ! Les anciens suivent, les jeunes aussi, si on est bons. BOUM BOUM  _[BOUM BOUM BOUM]_  `m03_round_01`
- **Gégé** : Écoute bien : tu montes sur la scène, puis tu tapes la flèche pile quand elle touche la ligne.  `m03_round_02`
- **Ginette** : Et tu restes près de la sono, sinon personne n'entend !  `m03_round_03`

**m03_done_win**

- **Gégé** : Le Clos Fleuri range ses enceintes ! Victoire pour le lotissement des Pommiers ! !  _[TADAAAA !]_  `m03_done_win_01`

**m03_done_lose**

- **Ginette** : Ils nous ont eus. Mais on a bien rigolé.  `m03_done_lose_01`

**m03_failed_seized**

- **Gendarme** : Je saisis la sono. Au nom de la tranquillité, de la loi et de la sieste. !  _[KLAC !]_  `m03_failed_seized_01`

**m03_failed_late**

- **Gégé** : Trop tard. La nuit est tombée, pas la sono.  `m03_failed_late_01`

**m03_sabotage_blocked**

- **Ginette** : Pas touche à ma rallonge ! !  _[PAF !]_  `m03_sabotage_blocked_01`

**m03_sabotage_hit**

- **Kévin** : C'est quoi, cette fausse note ? On dirait un accordéon qui se rhume. !  _[POUÏÏÏK !]_  `m03_sabotage_hit_01`

**m03_lemoine**

- **Lemoine** : Il est dix heures du soir ! Les gens normaux dorment ! !  _[BLAM !]_  `m03_lemoine_01`

**m03_police**

- **Gendarme** : On nous a signalé du bruit. Beaucoup de bruit. Une sono très… musette.  `m03_police_01`
- **Gégé** : Un barbecue, monsieur le gendarme ? Les merguez sont bien chaudes.  _[TSSSSS]_  `m03_police_02`

**m03_guide**

- **Kévin** : La balise, là-bas ! Je te montre, mais c'est toi le DJ.  `m03_guide_01`

## M04 — Le méchoui de la Saint-Jean

### Cinématiques

**m04_bridge** (bridge)

1. **Mémé Odette** : Votre méchoui sentait si bon que mes vaches ont voulu goûter. J'ai laissé la barrière ouverte une minute, mon p'tit. Une minute.
2. **Ginette** : Huit vaches dans le pré avant l'aube. L'inspectrice adore la campagne, tant que la campagne reste de l'autre côté de la barrière.
3. **Kévin** : Je les garde en rêve. Vous, rabattez-les en vrai.

**m04_done** (done)

1. **Gégé** : Quatre tables servies et pas un gigot volé. Un record cantonal.
2. **Paulo** : Les flammes montent, les chiens dorment enfin.

**m04_failed** (failed)

1. **Gégé** : Le méchoui est… très croustillant. On dira que c'est voulu.

**m04_intro** (intro)

1. **Paulo** : Saint-Jean : méchoui géant sur la place. L'agneau est à la ferme, le charbon chez Lebrun-Dupré.
2. **Gégé** : Ça sent déjà bon. Surtout, ne rien laisser brûler.
3. **Ginette** : Et le bûcher, on l'allume à la fin. À la fin, Gégé.

**m04_label** (label)

1. **Inspectrice Hautefeuille** : Huit assiettes servies, et même les chiens sont repartis contents. On mange bien, ici.
2. **Inspectrice Hautefeuille** : « Table » : tamponnée. Il y a un peu de sauce sur la case, tant pis.  _[CHTAK !]_

**m04_radio** (radio)

1. **Paulo** : Méchoui servi, feu allumé, pas un gigot volé. Les chiens du quartier dorment, le ventre plein de déception.
2. **Jingle** : ♪ « Radio Pommiers… la radio qui a du jus ! »
3. **Paulo** : Demain à l'aube, alerte : la barrière de Mémé Odette est restée ouverte. Huit vaches normandes visitent le village.
4. **Paulo** : Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique !

### Dialogues en jeu

**m04_intro**

- **Gégé** : Le Comité des fêtes veut un méchoui pour la Saint-Jean. Huit convives, un agneau, pas un de raté.  `m04_intro_01`
- **Ginette** : Moi je sers. Ma serviette sur le bras, et le sourire jusqu'aux oreilles.  `m04_intro_02`
- **Kévin** : Moi je garde le feu des chiens. Enfin, les chiens du feu. Enfin, vous voyez.  `m04_intro_03`

**m04_gather**

- **Gégé** : L'agneau à la ferme, la broche chez moi, le charbon chez Lebrun-Dupré. Rien que de très simple.  `m04_gather_01`

**m04_fire**

- **Gégé** : Le secret, c'est la braise. Ni trop chaude, ni trop froide. Comme un bon café.  _[TSSSSS]_  `m04_fire_01`

**m04_serve**

- **Ginette** : À table ! À table, mesdames et messieurs, c'est tout chaud ! !  _[MIAM !]_  `m04_serve_01`

**m04_bonfire**

- **Gégé** : Et maintenant, le bûcher ! Un grand feu pour saluer l'été !  `m04_bonfire_01`

**m04_done**

- **Ginette** : Quel méchoui ! Même Mémé Odette a demandé du rab. ! PSCHIIIT  _[BOUM ! PSCHIIIT]_  `m04_done_01`

**m04_failed_burnt**

- **Gégé** : Il est… noir. Noir comme mon chapeau.  _[COUIC…]_  `m04_failed_burnt_01`

**m04_failed_late**

- **Ginette** : Trop tard. Les invités ont pris des sandwichs.  `m04_failed_late_01`

**m04_dog_comes**

- **Kévin** : Un chien ! Il a flairé l'agneau ! OUAF !  _[OUAF OUAF !]_  `m04_dog_comes_01`

**m04_dog_shooed**

- **Kévin** : Fous le camp, saucisson ! !  _[HOP !]_  `m04_dog_shooed_01`

**m04_dog_stole**

- **Gégé** : Mon gigot ! Il s'est enfui avec mon gigot ! !  _[SCHLOUP !]_  `m04_dog_stole_01`

**m04_guide**

- **Gégé** : Suis la balise, je marche devant. Le méchoui, c'est toi qui le fais !  `m04_guide_01`

## M05 — Les vaches sont de sortie

### Cinématiques

**m05_bridge** (bridge)

1. **Mémé Odette** : Merci, les enfants. En remerciement, voilà un camembert qui marche tout seul. Ne le laissez pas près de l'inspectrice.
2. **Ginette** : Pour le banquet d'accueil, il faut des courses. Le Panier de Frouch ouvre à huit heures, avec Josette et sa file.
3. **Gégé** : À deux à l'heure, sans courir. Comme Mme Hubert qui cause devant les yaourts.

**m05_done** (done)

1. **Mémé Odette** : Les huit sont rentrées ! Tiens, un fromage. Il sent fort, mais il est bon.

**m05_failed** (failed)

1. **Mémé Odette** : Elles ont préféré la liberté. On les reverra à la fête de la pomme.

**m05_intro** (intro)

1. **Paulo** : Alerte à Frouch : huit vaches se sont fait la malle pendant la nuit.
2. **Mémé Odette** : Ma barrière était ouverte ! Elles sont parties prendre l'air.
3. **Kévin** : Huit vaches, un sifflet et du courage. On y va.

**m05_label** (label)

1. **Inspectrice Hautefeuille** : Huit vaches rentrées avant le lever du jour. Même la grosse, Marguerite, qui avait l'air très décidée.
2. **Inspectrice Hautefeuille** : « Campagne » : tamponnée. Un peu de bouse sur le carnet : ça fait authentique.  _[CHTAK !]_

**m05_radio** (radio)

1. **Paulo** : Les huit vaches sont rentrées avant le laitier. Mémé Odette distribue du fromage. Il sent fort, mais il est bon.
2. **Jingle** : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
3. **Paulo** : Demain, huit heures, ouverture du Panier de Frouch. Six articles, un cabas à roulettes et des clients pressés. Courage.
4. **Paulo** : La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque !

### Dialogues en jeu

**m05_intro**

- **Ginette** : Mémé Odette a laissé la barrière ouverte. Huit vaches se baladent dans le pré.  `m05_intro_01`
- **Kévin** : Huit ! Elles sont au moins quarante dans mon rêve.  `m05_intro_02`
- **Gégé** : Tu rêves toujours de vaches ? Allez, rabats-moi ça avant le laitier.  `m05_intro_03`

**m05_herd**

- **Ginette** : Elles vous fuient si vous courez dessus. Placez-vous derrière elles, et sifflez ! !  _[FIIIIIT !]_  `m05_herd_01`
- **Marguerite** : Meuuuh. (Je ne rentre pas.) !  _[MEUUUH !]_  `m05_herd_02`

**m05_gate**

- **Gégé** : Fermez la barrière, que Mémé Odette ne nous cherche pas des noises.  `m05_gate_01`

**m05_done**

- **Ginette** : Toutes rentrées, jusqu'à Marguerite ! Quel troupeau, mes amis. !  _[MEUUUH !]_  `m05_done_01`

**m05_cow_in**

- **Kévin** : Une de plus à l'abri. Et elle n'a même pas dit merci.  `m05_cow_in_01`

**m05_guide**

- **Ginette** : Les vaches sont de ce côté ! Place-toi derrière elles et siffle.  `m05_guide_01`

## M06 — Les courses de 8 h

### Cinématiques

**m06_bridge** (bridge)

1. **Josette** : Courses faites, caddie plein. Dites à Gégé que la caisse dix reste ouverte pour les héros du banquet.
2. **Gégé** : Pour fêter ça, ma cuvée spéciale de jus de pomme. Un petit verre, juste pour goûter, hein !
3. **Ginette** : Moi, je garde la clé de secours. On ne sait jamais.

**m06_done** (done)

1. **Paulo** : Courses faites, caddie plein, il est presque midi. C'est la gloire.

**m06_failed** (failed)

1. **Ginette** : Le magasin ferme. Le frigo attendra demain.

**m06_intro** (intro)

1. **Paulo** : Huit heures pile : l'heure des courses… et des anciens qui ont tout leur temps.
2. **Ginette** : Le caddie à deux à l'heure, la liste à rallonge, et la caisse un fermée. Comme d'habitude.
3. **Gégé** : On ne double pas Mme Hubert. On l'attend, avec le sourire.

**m06_label** (label)

1. **Inspectrice Hautefeuille** : Six articles à deux kilomètres-heure, et personne n'a klaxonné. Le troisième âge est vivant.
2. **Inspectrice Hautefeuille** : « Troisième âge » : tamponnée. Plus que deux cases.  _[CHTAK !]_

**m06_radio** (radio)

1. **Paulo** : Courses faites, cabas plein, il est presque midi. Au Panier de Frouch, on parle déjà d'une plaque commémorative.
2. **Jingle** : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
3. **Paulo** : Mercredi, fête de la pomme, et le jus maison de Tonton Gégé est… vif. Je n'en dis pas plus. Les toilettes non plus.
4. **Paulo** : C'était Paulo, sur Radio Pommiers. Ne touchez pas au bouton, il est collé de toute façon !

### Dialogues en jeu

**m06_intro**

- **Josette** : Bonjour ! C'est ouvert, madame ! Prenez votre temps, on a toute la matinée. !  _[BZZZT !]_  `m06_intro_01`
- **Vous** : J'ai ma liste, mon cabas, et mes lunettes de près. Je ne me presse pas.  `m06_intro_02`
- **Gégé** : Ginette papote déjà avec Mme Hubert, moi je prends le cidre et les palets. À deux à l'heure, c'est du sport !  `m06_intro_03`

**m06_shop**

- **Josette** : N'oubliez pas, c'est à droite pour le camembert, à gauche pour la litière. Ou l'inverse.  `m06_shop_01`

**m06_pay**

- **Josette** : Alors, ça fait dix-sept euros quarante-trois. Vous avez la monnaie ?  `m06_pay_01`
- **Vous** : Attendez, je dois avoir ça au fond du sac… !  _[CLING !]_  `m06_pay_02`

**m06_exit**

- **Josette** : Merci, à demain ! Et bonne journée, madame !  `m06_exit_01`

**m06_done**

- **Vous** : Voilà, le cabas est plein. Quelle matinée ! !  _[TADAAAA !]_  `m06_done_01`

**m06_failed_evicted**

- **Lebrun** : Madame, je vous raccompagne gentiment. Revenez à dix heures, il y aura moins de monde.  `m06_failed_evicted_01`

**m06_failed_late**

- **Josette** : Nous fermons pour la pause de midi, madame. Revenez cet après-midi.  `m06_failed_late_01`

**m06_incident**

- **Client pressé** : Dites donc, vous allez bouger ?! J'ai un train, moi ! !  _[GRRR !]_  `m06_incident_01`

**m06_pass**

- **Vous** : Après vous, je vous en prie. Moi, j'ai le temps. !  _[DING !]_  `m06_pass_01`
- **Client pressé** : Merci, madame. Vraiment.  `m06_pass_02`

**m06_coin_fail**

- **Vous** : Pas cette pièce-là… celle-là… ah, non. ?  _[CLING ?]_  `m06_coin_fail_01`
- **Josette** : Prenez votre temps, madame.  `m06_coin_fail_02`

**m06_hubert**

- **Mme Hubert** : Ah, mais c'est vous ! Alors, ma hanche, figurez-vous qu'hier…  _[BLABLABLA]_  `m06_hubert_01`

**m06_chat_cut**

- **Vous** : Bon, faut que j'y aille, Mme Hubert, mon camembert m'attend.  `m06_chat_cut_01`
- **Mme Hubert** : Elle est toujours pressée, celle-là…  _[HMPF]_  `m06_chat_cut_02`

**m06_item**

- **Vous** : Sans conservateurs, sans colorants, sans prise de tête.  `m06_item_01`

**m06_guide**

- **Gégé** : Tout doux : la balise te dit où aller, et on y va à deux à l'heure !  `m06_guide_01`

## M07 — Le jus de pomme de Tonton Gégé

### Cinématiques

**m07_bridge** (bridge)

1. **Vous** : Porte refermée, dignité sauve. Il paraît que la radio a une nouvelle.
2. **Paulo** : Flash : le Train des Vacances de 17 h 42 est annoncé, Parisiens à bord… et l'inspectrice Hautefeuille. Les oies de Mémé Odette ont un projet.
3. **Mémé Odette** : Elles ont décidé de faire grève. À la gare, mes p'tits, tout de suite.

**m07_done** (done)

1. **Gégé** : Porte refermée, grand soupir. La dignité est sauve.

**m07_failed** (failed)

1. **Paulo** : Et ce fut un grand « PRRRT ». On fera comme si de rien n'était. Le voisin a tout vu.

**m07_intro** (intro)

1. **Paulo** : Fête de la pomme, seize heures. Le jus de Tonton Gégé est… un peu vif.
2. **Gégé** : Goûte donc ! Il fermente doucement depuis mars.
3. **Paulo** : Les toilettes publiques, là. Premier réflexe : y aller. Sauf que tout le village a goûté le même jus…
4. **Paulo** : Et si c'est la queue, direction chez vous, là-bas, tout au bout. Bonne chance.

**m07_label** (label)

1. **Inspectrice Hautefeuille** : Nous ne noterons pas les détails. Disons que la convivialité a été… pressante.
2. **Inspectrice Hautefeuille** : « Convivialité » : tamponnée. Je me lave les mains d'abord.  _[CHTAK !]_

**m07_radio** (radio)

1. **Paulo** : Tonton Gégé a atteint les toilettes à temps. La dignité du village est sauve. Le jus de pomme, lui, reste en observation.
2. **Jingle** : ♪ « Radio Pommiers… la radio qui a du jus ! »
3. **Paulo** : Vendredi, le Train des Vacances ramène les Parisiens. Et les oies de Mémé Odette ont préparé un comité d'accueil.
4. **Paulo** : Restez sur la fréquence qui sent la pomme. On se retrouve après le disque !

### Dialogues en jeu

**m07_intro**

- **Gégé** : Un petit verre de mon jus de pomme, mon p'tit ? Cuvée spéciale, un peu… vive.  `m07_intro_01`
- **Vous** : Merci, c'est très bon. Ça pique un peu. Ça gargouille, aussi. !  _[GRRRBLOUP !]_  `m07_intro_02`
- **Gégé** : Ah ben ça, c'est qu'il travaille ! Cours aux toilettes publiques, tiens. Vite. Et sinon, chez toi.  `m07_intro_03`
- **Ginette** : Je file ouvrir ta porte. J'ai la clé de secours, comme toujours.  `m07_intro_04`

**m07_run**

- **Vous** : Les toilettes publiques, tout de suite. Tenir, tenir, tenir.  `m07_run_01`
- **Gégé** : Serre, mon gars, serre ! Mais pas trop longtemps, les muscles, ça se fatigue !  `m07_run_02`

**m07_done_home**

- **Vous** : AAAAAH. Voilà. La vie est belle. !  _[AAAAH !]_  `m07_done_home_01`
- **Ginette** : Eh ben dis donc, tu l'as échappé belle.  `m07_done_home_02`

**m07_done_wc**

- **Vous** : Les toilettes publiques… Pas très glorieux, mais je suis sauvé. !  _[AAAAH !]_  `m07_done_wc_01`
- **Ginette** : L'essentiel, c'est la dignité.  `m07_done_wc_02`

**m07_failed_accident**

- **Gégé** : Ben… je t'avais dit que mon jus était vif. !  _[PRRRRT !]_  `m07_failed_accident_01`
- **Vous** : On ne parle plus jamais de cette journée.  `m07_failed_accident_02`

**m07_failed_late**

- **Gégé** : Trop tard, mon garçon. La nuit est tombée sur ton ventre.  _[PRRRT…]_  `m07_failed_late_01`

**m07_spasm**

- **Vous** : Aïe ! Une crampe ! Ne pas lâcher, ne pas lâcher… !  _[GLOUPS !]_  `m07_spasm_01`

**m07_clench**

- **Vous** : Les fesses serrées, les genoux en dedans. Marche de crabe.  `m07_clench_01`

**m07_released**

- **Vous** : Mes muscles ! Ils lâchent ! Pas maintenant ! !  _[OUPS !]_  `m07_released_01`

**m07_hubert**

- **Mme Hubert** : Ah, mais c'est vous ! Alors, ma hanche, figurez-vous qu'hier…  _[BLABLABLA]_  `m07_hubert_01`
- **Vous** : Mme Hubert, c'est que… je suis un peu pressé.  `m07_hubert_02`

**m07_hubert_diverted**

- **Kévin** : Ma tante, vous avez vu mon fanion ? Il est très grand !  `m07_hubert_diverted_01`
- **Mme Hubert** : Ah, ça, mon garçon, le fanion…  `m07_hubert_diverted_02`

**m07_dog**

- **Vous** : Ouaf ?! Mon cœur ! Et le reste ! OUAF !  _[OUAF OUAF !]_  `m07_dog_01`

**m07_queue**

- **Client** : Occupé ! Il y en a pour un moment ! TOC !  _[TOC TOC !]_  `m07_queue_01`

**m07_wc_full**

- **Client** : Ma p'tite dame, y'a la queue depuis midi ! Tout le monde a goûté le jus de Gégé ! !  _[GRRRBLOUP !]_  `m07_wc_full_01`
- **Vous** : Ah non, non, non… Chez moi, alors. Courir. Serrer.  `m07_wc_full_02`

**m07_door_locked**

- **Vous** : La porte est fermée à clé ! Où est la clé ? Sous le pot de fleurs, peut-être !  `m07_door_locked_01`

**m07_door_open**

- **Ginette** : La porte est ouverte ! Cours, cours, cours ! !  _[CLAC !]_  `m07_door_open_01`

**m07_guide**

- **Ginette** : Vite, vite, par là ! Moi je suis derrière, je ne te lâche pas.  `m07_guide_01`

## M08 — Les oies font grève

### Cinématiques

**m08_done** (done)

1. **Parisien** : Pourquoi on s'arrête avant la gare ? Ah. Un comité d'accueil. Avec des plumes. Et un très bon sens de l'organisation.
2. **Parisienne** : Ce sont les oies les plus élégantes que j'aie jamais vues. On reste, finalement.
3. **Paulo** : Le Train des Vacances est à l'arrêt. Les vacances commencent ici.

**m08_epilogue** (epilogue)

1. **Inspectrice Hautefeuille** : Un train arrêté par des oies, un village qui court sur les quais… C'est le comité d'accueil le plus étonnant de ma carrière.
2. **Inspectrice Hautefeuille** : Calva, drag, sono, méchoui, vaches, caddies, jus de pomme : c'est un peu n'importe quoi. Frouch City, vous obtenez le Label. À l'unanimité des oies.
3. **Gégé** : Et maintenant, tout le monde à table ! Les Parisiens aussi, il y a du camembert qui marche tout seul.
4. **Paulo** : Fin de la première saison sur Radio Pommiers. Restez à l'écoute : l'hiver arrive, et le calva n'attend pas.

**m08_failed** (failed)

1. **Mémé Odette** : Il est passé. Les oies ont boudé jusqu'à l'apéro.

**m08_intro** (intro)

1. **Paulo** : Vendredi, dix-sept heures : le Train des Vacances ramène les Parisiens. Les oies de Mémé Odette ont un projet.
2. **Mémé Odette** : Mes oies font grève, mon p'tit. Et c'est toi qui les mènes.
3. **Gégé** : La gare du Pays de Frouch : trois quais imaginaires et un seul vrai. Le train s'y arrête rarement. Aujourd'hui, il n'aura pas le choix.
4. **Gégé** : Dix-sept heures quarante-deux, au passage à niveau. Pas une minute de retard.

**m08_label** (label)

1. **Inspectrice Hautefeuille** : Un train arrêté par des oies, tout le village sur les quais. Il me reste un tampon. Un seul.
2. **Inspectrice Hautefeuille** : « Accueil » : tamponnée. Huit sur huit. Le carnet est plein.  _[CHTAK !]_

**m08_radio** (radio)

1. **Paulo** : Les oies ont tenu la gare ! Les Parisiens ont trouvé ça élégant, ils restent. On ne sait pas encore si c'est une bonne nouvelle.
2. **Jingle** : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
3. **Paulo** : Avis de tempête : des Bretons en ciré jaune approchent, armés de beurre salé. Sortez les camemberts.
4. **Paulo** : Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite !

### Dialogues en jeu

**m08_intro**

- **Mémé Odette** : Mes oies ont décidé de faire grève, mon p'tit. Contre le train de dix-sept heures quarante-deux.  `m08_intro_01`
- **Gégé** : Elles ont raison : ces Parisiens arrivent toujours en retard pour les vendanges et en avance pour la sieste.  `m08_intro_02`
- **Mémé Odette** : Tu es l'oie meneuse. Un « HONK ! » et elles te suivent. Deux « HONK ! » et elles tiennent bon. !  _[HONK !]_  `m08_intro_03`

**m08_gather**

- **Ginette** : Approche-toi de la mare et crie ! Celles qui t'entendent te suivront en file. !  _[HONK !]_  `m08_gather_01`
- **Kévin** : Il faut en emmener au moins cinq. Dix, c'est la médaille d'or. Douze, c'est Mémé Odette qui pleure.  `m08_gather_02`

**m08_block**

- **Paulo** : Ici Radio Pommiers : le Train des Vacances approche du passage à niveau. Prévoyez des oies.  _[KSSSH…]_  `m08_block_01`
- **Ginette** : Installez-les sur la voie, bien alignées. Et ne bougez plus, mesdames !  `m08_block_02`

**m08_honk_recruit**

- **Kévin** : Ça marche : elles te suivent en file indienne. Enfin, en file oie-ienne. !  _[HONK !]_  `m08_honk_recruit_01`

**m08_train_stops**

- **Parisien** : Euh… Il y a des oies sur la voie. Beaucoup d'oies. Une oie nous regarde.  `m08_train_stops_01`
- **Gégé** : Tenez bon ! Il y a la sécurité, le train freine toujours. Vous ne risquez rien, mes chéries. POUUUT !  _[POUUUT POUUUT !]_  `m08_train_stops_02`

**m08_master**

- **Garde-barrière** : Hé ! Ouste ! Pas sur ma voie ! C'est une voie ferrée, pas une mare !  `m08_master_01`
- **Ginette** : Fais-lui un grand « HONK ! » dans les oreilles. Il adore ça. !  _[HONK !]_  `m08_master_02`

**m08_done**

- **Mémé Odette** : Les oies ont gagné ! Et toi aussi, ma grande.  `m08_done_01`

**m08_done_win**

- **Parisienne** : Ce sont les oies les plus élégantes que j'aie jamais vues. On reste, finalement.  `m08_done_win_01`
- **Parisien** : Ça sent bon la pomme et le foin. Quelqu'un a un pique-nique ?  `m08_done_win_02`
- **Gégé** : On a même du calva pour les nerfs.  `m08_done_win_03`

**m08_done_lose**

- **Garde-barrière** : Elles ne tiennent pas longtemps, vos oies. Le train repartira à la première sieste.  `m08_done_lose_01`

**m08_failed**

- **Parisien** : On a vu des oies à la fenêtre. Ce n'était pas les vacances que je pensais.  `m08_failed_01`

**m08_failed_lose**

- **Mémé Odette** : Il est passé… Les oies ont boudé jusqu'à l'apéro.  `m08_failed_lose_01`

**m08_guide**

- **Kévin** : HONK ! La mare, c'est par là : je te suis, meneuse !  `m08_guide_01`

## M09 — Le siège des Bretons

### Cinématiques

**m09_done** (done)

1. **Ginette** : Le village est sauvé. Il sent fort, mais il est sauvé.

**m09_epilogue** (epilogue)

1. **Inspectrice Hautefeuille** : Des cirés jaunes qui fuient dans la brume verte… Je note : Frouch défend son patrimoine.
2. **Paulo** : Merci à tous. Saison 2 : on a gardé quelques camemberts pour la suite.

**m09_failed** (failed)

1. **Tonton Gégé** : Tout est beurré. On nettoiera demain. Au savon noir.

**m09_intro** (intro)

1. **Paulo** : Ici Paulo : des cirés jaunes sur la plage ! Les Bretons débarquent, et ils ont apporté du beurre salé.
2. **Tonton Gégé** : La catapulte de la Saint-Camembert. Elle n'a pas servi depuis le méchoui de 87.
3. **Ginette** : Dix camemberts bien faits dans le panier, et on les renvoie chez eux. Courez, ça glisse !

**m09_launch** (launch)

1. **Kévin** : Dix sur dix. Tout le monde derrière moi… feu !  _[CLAC !]_
3. **Breton** : Mille sabords ! C'est du camembert d'avant-guerre, ça pique les yeux !  _[POUF !]_
4. **Paulo** : Les Bretons rentrent chez eux sous la pluie, en toussant jaune.

**m09_radio** (radio)

1. **Paulo** : Le village a tenu le siège ! Ça sent le camembert jusqu'à la mer, mais Frouch est libre. Kenavo, les amis !
2. **Jingle** : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
3. **Paulo** : Prochain rendez-vous : la foire aux fromages. La fromagerie est en panne de froid et un espion breton rôde. Ça va couler.
4. **Paulo** : Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique !

### Dialogues en jeu

**m09_intro**

- **Paulo** : Alerte météo : averse de Bretons, avec risque de beurre salé.  `m09_intro_01`
- **Gégé** : Ils visent les façades ! Ginette, le camembert ! Kévin, la catapulte !  `m09_intro_02`
- **Ginette** : Dix camemberts, et ça ne plaisante plus. Attention aux flaques de beurre, ça glisse.  `m09_intro_03`

**m09_defend**

- **Kévin** : Un camembert à l'étal, un camembert dans la catapulte. Pas de réclamation !  `m09_defend_01`
- **Breton** : Kénavo, les Normands ! Voilà du demi-sel pour vos volets ! !  _[SPLATCH !]_  `m09_defend_02`

**m09_take**

- **Ginette** : Un bon camembert, coulant à cœur. Ne le serrez pas trop !  `m09_take_01`

**m09_load**

- **Kévin** : Dans le godet ! Il en reste, il en reste.  `m09_load_01`

**m09_butter**

- **Gégé** : Encore une façade au beurre salé ! Ils n'ont pas honte. !  _[SPLATCH !]_  `m09_butter_01`

**m09_slick**

- **Paulo** : Flaque de beurre à gauche, flaque de beurre à droite : le sol patine ! !  _[GLISSE !]_  `m09_slick_01`

**m09_half**

- **Gégé** : La moitié ! Les Bretons commencent à sentir le gruyère… enfin, le camembert.  `m09_half_01`

**m09_launch**

- **Kévin** : Tout le monde derrière moi. Visez les cirés jaunes ! !  _[CLAC !]_  `m09_launch_01`
- **Breton** : Aaah ! Ça sent le pied de géant ! Repli, repli ! !  _[POUF !]_  `m09_launch_02`

**m09_done**

- **Ginette** : Fumée verte, fumée jaune, et plus un Breton en vue. Frouch est sauvée !  `m09_done_01`

**m09_failed**

- **Gégé** : Tout est beurré ! Les volets collent, les poules aussi. On nettoiera demain.  `m09_failed_01`

**m09_guide**

- **Ginette** : Les étals de camembert sont de ce côté ! Puis la catapulte, là-bas.  `m09_guide_01`

## M10 — La foire aux fromages

### Cinématiques

**m10_done** (done)

1. **Josette** : Cœur coulant, croûte fleurie : première place pour Gégé !
2. **Gégé** : Je ne le dis pas souvent, mais là, j'ai mérité ma tartine.

**m10_failed** (failed)

1. **Josette** : Ce jury est mou, comme les camemberts. Recommençons demain.
2. **Gégé** : Un camembert ne se bouscule pas. J'aurais dû prendre la brouette.

**m10_intro** (intro)

1. **Gégé** : Un camembert, c'est comme un secret : plus on le secoue, plus ça se répand.
2. **Le speaker du stade** : La foire aux fromages ouvre dans quatre minutes. Le jury a faim.
3. **Ginette** : Regarde, là-bas, un ciré jaune. Les Bretons nous ont envoyé un espion.

**m10_radio** (radio)

1. **Paulo** : Premier prix pour le camembert de Gégé ! Cœur coulant, croûte fleurie. L'espion breton repart avec la recette… de la tartine.
2. **Jingle** : ♪ « Radio Pommiers… la radio qui a du jus ! »
3. **Paulo** : Ensuite, course de tracteurs : on gagne à la précision, pas à la vitesse. Dylan, lui, a monté un turbo à purin.
4. **Paulo** : Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique !

### Dialogues en jeu

**m10_intro**

- **Gégé** : Dix camemberts pour le jury, et la fromagerie qui tombe en panne de froid. Pile le bon jour.  `m10_intro_01`
- **Ginette** : Dépêche-toi, ils coulent déjà.  `m10_intro_02`

**m10_fromages**

- **Paulo** : Alerte fromages : cinq camemberts à rapatrier. Évitez les secousses et les Bretons.  `m10_fromages_01`
- **Gégé** : On les porte comme des œufs. Des œufs qui sentent.  `m10_fromages_02`

**m10_oups**

- **Gégé** : Mon camembert ! Il se répand !  `m10_oups_01`

**m10_repel**

- **Gégé** : Ouste, l'espion ! Ici, on goûte en dernier.  `m10_repel_01`

**m10_item**

- **Gégé** : Un de plus.  `m10_item_01`

**m10_catch**

- **Gégé** : Pris.  `m10_catch_01`

**m10_hit**

- **Gégé** : Touché !  `m10_hit_01`

**m10_jury**

- **Josette** : Voyons voir ça de près. Du nez d'abord, de la bouche ensuite.  `m10_jury_01`

**m10_done**

- **Josette** : Cœur coulant, croûte fleurie. Gégé gagne la foire.  `m10_done_01`

**m10_failed**

- **Josette** : Trop mou. Même le chien n'en veut pas.  `m10_failed_01`

## M11 — Course de tracteurs

### Cinématiques

**m11_done** (done)

1. **Inspectrice Hautefeuille** : Un sans-faute. Je le dirai à Dylan avec tact.
2. **Dylan** : Le turbo à purin avait un défaut. Il sentait trop fort pour gagner.

**m11_failed** (failed)

1. **Dylan** : Mon tracteur a gagné. Ne me remerciez pas, je suis déjà ému.
2. **Gégé** : On s'est fait battre par un turbo à purin. Ça, c'est dur.

**m11_intro** (intro)

1. **Dylan** : Mon tracteur, il a un moteur de Ferrari. Enfin, le moteur de la tondeuse d'une Ferrari.
2. **Gégé** : Quatre de front dans la boue, comme à la foire. On n'est pas là pour aller vite. On est là pour aller bien.
3. **Inspectrice Hautefeuille** : Propreté, sourire, et zéro poule écrasée. Avec toute cette boue, je note surtout le sourire.

**m11_radio** (radio)

1. **Paulo** : Sans-faute au concours de tracteurs ! Le turbo à purin de Dylan avait un défaut : il sentait trop fort pour gagner.
2. **Jingle** : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
3. **Paulo** : Attention, l'Inspectrice Hautefeuille visite Frouch. L'alambic de Gégé et les oies du café doivent devenir invisibles.
4. **Paulo** : La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque !

### Dialogues en jeu

**m11_intro**

- **Dylan** : Pas de vitesse, de la précision ! Moi je suis précis comme un cabri sur un trampoline.  `m11_intro_01`
- **Gégé** : Huit à l'heure, on a le temps de voir les poules.  `m11_intro_02`

**m11_course**

- **Gégé** : Ça glisse comme un camembert au soleil. On lève le pied dans les flaques et on garde le sourire.  `m11_course_01`

**m11_oups**

- **L'Inspectrice** : Une poule, monsieur. Une.  `m11_oups_01`

**m11_repel**

- **Gégé** : Pousse-toi, la poule, c'est un concours officiel.  `m11_repel_01`

**m11_item**

- **Gégé** : Balise validée.  `m11_item_01`

**m11_catch**

- **Gégé** : Hop.  `m11_catch_01`

**m11_hit**

- **Gégé** : Hop.  `m11_hit_01`

**m11_done**

- **L'Inspectrice** : Un sans-faute. Je suis presque émue.  `m11_done_01`

**m11_failed**

- **Dylan** : Mon tracteur a gagné. Quelle surprise.  `m11_failed_01`

## M12 — L'Inspectrice débarque

### Cinématiques

**m12_done** (done)

1. **Inspectrice Hautefeuille** : Tout est en ordre. C'est suspect, mais c'est en ordre.
2. **Gégé** : Jamais vu de cave aussi propre. Même moi, je ne la reconnais plus.

**m12_failed** (failed)

1. **Inspectrice Hautefeuille** : Une oie. Dans la cuisine. Avec un tablier.
2. **Ginette** : Elle voulait juste aider.

**m12_intro** (intro)

1. **Inspectrice Hautefeuille** : Je viens contrôler les conditions de conservation du calva. Entièrement par hasard.
2. **Gégé** : Il y a un alambic dans ma cave. Qui a dit qu'il fallait le cacher ?
3. **Ginette** : Et il y a des oies dans la cuisine du café. Chut.

**m12_radio** (radio)

1. **Paulo** : Visite terminée : l'Inspectrice trouve tout en ordre. Elle trouve ça suspect, mais en ordre. On prend.
2. **Jingle** : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
3. **Paulo** : Bientôt, la nuit des lanternes : six lanternes à allumer, une colline à grimper et un feu d'artifice en musique.
4. **Paulo** : C'était Paulo, sur Radio Pommiers. Ne touchez pas au bouton, il est collé de toute façon !

### Dialogues en jeu

**m12_intro**

- **Ginette** : L'Inspectrice arrive. Cachez l'alambic, cachez les oies, cachez Gégé.  `m12_intro_01`
- **Gégé** : Je suis très caché. C'est juste moi qui dépasse.  `m12_intro_02`

**m12_cacher**

- **Paulo** : Inspectrice en approche : cône de vision large. Restez derrière les murs !  `m12_cacher_01`

**m12_oups**

- **L'Inspectrice** : Pardon ? Qu'est-ce que c'est que ce bruit de cloche ?  `m12_oups_01`

**m12_repel**

- **Ginette** : Rien à voir, madame.  `m12_repel_01`

**m12_item**

- **Ginette** : Planqué. Ni vu ni connu.  `m12_item_01`

**m12_catch**

- **Ginette** : Voilà.  `m12_catch_01`

**m12_hit**

- **Ginette** : Voilà.  `m12_hit_01`

**m12_done**

- **L'Inspectrice** : Tout est en ordre. C'est suspect, mais en ordre.  `m12_done_01`

**m12_failed**

- **L'Inspectrice** : Une oie avec un tablier. Je note.  `m12_failed_01`

## M13 — La nuit des lanternes

### Cinématiques

**m13_done** (done)

1. **Mémé Odette** : Que c'est beau. Et je n'ai allumé qu'une seule lanterne en avance.
2. **Ginette** : Fin de saison. Bonne nuit, Frouch.

**m13_failed** (failed)

1. **Ginette** : Les lanternes sont éteintes. On les rallumera demain.
2. **Mémé Odette** : Demain, c'est très bien aussi.

**m13_intro** (intro)

1. **Ginette** : Ce soir, on lâche les lanternes. Doucement. Joliment. Sans Gégé.
2. **Mémé Odette** : On dit toujours que c'est le dernier soir de l'été. Moi je dis que c'est le premier du suivant.
3. **Ginette** : Quelqu'un a déjà allumé une lanterne. Je mène l'enquête, doucement.

**m13_radio** (radio)

1. **Paulo** : Les lanternes ont brillé sur les champs. Mémé Odette en a allumé une en avance. Une seule : c'est un record de patience.
2. **Jingle** : ♪ « Radio Pommiers… la radio qui a du jus ! »
3. **Paulo** : Kermesse ! Kévin a parié qu'il remonterait le slip de cinq personnes sans se faire voir. Je décline toute responsabilité.
4. **Paulo** : Restez sur la fréquence qui sent la pomme. On se retrouve après le disque !

### Dialogues en jeu

**m13_intro**

- **Ginette** : Ce soir, on est calmes. Pas de calva, pas de cris.  `m13_intro_01`
- **Gégé** : Je ne dis rien, mais je pense très fort.  `m13_intro_02`

**m13_lanternes**

- **Ginette** : Six lanternes à allumer. Et une qui l'était déjà. Ça m'intrigue.  `m13_lanternes_01`

**m13_colline**

- **Ginette** : Montons sur la colline. On verra toutes les lumières.  `m13_colline_01`

**m13_feu**

- **Paulo** : Feu d'artifice dans trois, deux, un. Au rythme !  `m13_feu_01`

**m13_oups**

- **Ginette** : Oups, pas grave.  `m13_oups_01`

**m13_repel**

- **Ginette** : Pas ce soir.  `m13_repel_01`

**m13_item**

- **Ginette** : Allumée.  `m13_item_01`

**m13_catch**

- **Ginette** : Voilà.  `m13_catch_01`

**m13_hit**

- **Ginette** : Voilà.  `m13_hit_01`

**m13_done**

- **Mémé Odette** : Que c'est beau. Je n'en avais allumé qu'une, promis.  `m13_done_01`

**m13_failed**

- **Ginette** : On rallumera demain.  `m13_failed_01`

## M14 — Le tir de slip

### Cinématiques

**m14_done** (done)

1. **Kévin** : Cinq sur cinq. J'ai gagné mon pari. Et mes ennuis commencent.
2. **Dylan** : Impressionnant. Je ne l'avouerai jamais.

**m14_failed** (failed)

1. **Le gendarme** : Jeune homme, on ne tire pas sur le slip des gens. Même pour un pari.
2. **Kévin** : Au moins, j'ai eu des applaudissements.

**m14_intro** (intro)

1. **Kévin** : Cinq slips, cinq personnes, zéro témoin. Pari tenu.
2. **Dylan** : Je prends les paris. Mais je ne regarde pas : c'est une affaire entre adultes consentants.
3. **Ginette** : Et au repas du soir, tout le monde en rira. Ça, c'est la règle de Frouch.

**m14_radio** (radio)

1. **Paulo** : Cinq slips sur cinq : Kévin gagne son pari. Dylan est impressionné, mais il ne l'avouera jamais à l'antenne.
2. **Jingle** : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
3. **Paulo** : La Cindy sortira avec celui qui a la plus belle voiture. Dylan a un kit complet… pour l'instant. Opération de nuit en vue.
4. **Paulo** : Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite !

### Dialogues en jeu

**m14_intro**

- **Kévin** : Cinq slips à remonter. Sans me faire repérer. Facile.  `m14_intro_01`
- **Ginette** : Facile, il dit.  `m14_intro_02`

**m14_tirs**

- **Paulo** : Attention, deux témoins sur la place. Cône de vision rouge au sol.  `m14_tirs_01`

**m14_oups**

- **Gendarme** : Jeune homme, qu'est-ce que vous faites derrière ce monsieur ?  `m14_oups_01`

**m14_repel**

- **Kévin** : Rien du tout.  `m14_repel_01`

**m14_item**

- **Kévin** : Un de plus. OUILLE, c'était beau.  `m14_item_01`

**m14_catch**

- **Kévin** : Voilà.  `m14_catch_01`

**m14_hit**

- **Kévin** : Voilà.  `m14_hit_01`

**m14_done**

- **Dylan** : Cinq sur cinq. Je suis presque fier de toi.  `m14_done_01`

**m14_failed**

- **Gendarme** : Même pour un pari, on ne fait pas ça.  `m14_failed_01`

## M15 — Splinter Tuning

### Cinématiques

**m15_done** (done)

1. **Kévin** : Mission accomplie. Ma Fusée va faire pâlir la Sapristi GT.
2. **Dylan** : Qui a volé mes jantes ? Je veux dire : qui a bien pu s'en servir ?

**m15_failed** (failed)

1. **Dylan** : Le chien vous a vus. Moi aussi. Tout le monde m'a vu vous voir.
2. **Kévin** : On a des opinions, nous aussi.

**m15_intro** (intro)

1. **Kévin** : La Cindy sortira avec celui qui aura la plus belle bagnole. Dylan a déjà monté son kit.
2. **Gégé** : Je suis en pyjama et j'ai un seau. Je suis prêt.
3. **Ginette** : Quatre pièces. Un chien. Zéro bruit. On y va.

**m15_radio** (radio)

1. **Paulo** : Les pièces de Dylan ont changé de garage cette nuit. La Fusée brille. Dylan, lui, cherche qui a bien pu s'en servir.
2. **Jingle** : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
3. **Paulo** : Dylan a compris. Il revient de nuit avec deux copains. Kévin compte sur Marguerite, la vache. Et sur sa remorque.
4. **Paulo** : Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique !

### Dialogues en jeu

**m15_intro**

- **Kévin** : On entre, on prend, on sort. Quatre pièces, chacun son rôle.  `m15_intro_01`
- **Gégé** : Moi je garde le seau.  `m15_intro_02`

**m15_casse**

- **Paulo** : Dylan en robe de chambre côté nord, le chien est rapide, le voisin lit son journal en regardant la fenêtre.  `m15_casse_01`

**m15_oups**

- **Dylan** : Qui est là ? Je sens une odeur de calva !  `m15_oups_01`

**m15_repel**

- **Kévin** : Chut.  `m15_repel_01`

**m15_item**

- **Kévin** : Une pièce. Trois à aller.  `m15_item_01`

**m15_catch**

- **Kévin** : Voilà.  `m15_catch_01`

**m15_hit**

- **Kévin** : Voilà.  `m15_hit_01`

**m15_done**

- **Kévin** : Ma Fusée est prête. La Cindy, tu vas voir.  `m15_done_01`

**m15_failed**

- **Dylan** : Le chien vous a vus. Il a des opinions.  `m15_failed_01`

## M16 — Dylan veut ses pièces

### Cinématiques

**m16_done** (done)

1. **Dylan** : J'abandonne. Ça sent trop fort pour continuer.
2. **Kévin** : Marguerite, tu es la meilleure artificière du canton.

**m16_failed** (failed)

1. **Dylan** : Mes pièces ! Et merci pour le parfum de la vache.
2. **Kévin** : Marguerite, la prochaine fois, vise.

**m16_intro** (intro)

1. **Dylan** : Je viens récupérer mes pièces. Avec deux copains et un sac.
2. **Kévin** : J'ai Marguerite. Elle a un tracteur, une queue et aucune retenue.
3. **Marguerite** : Meuh.

**m16_radio** (radio)

1. **Paulo** : Dylan abandonne : ça sentait trop fort pour continuer. Marguerite est élue meilleure artificière du canton.
2. **Jingle** : ♪ « Radio Pommiers… la radio qui a du jus ! »
3. **Paulo** : Au stade, l'AS Frouch est menée deux à zéro par le Picogny FC. Tonton Gégé a une idée. Et un fût.
4. **Paulo** : Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique !

### Dialogues en jeu

**m16_intro**

- **Kévin** : Marguerite, en position. Une seule touche pour lever la queue.  `m16_intro_01`
- **Marguerite** : Meuh.  `m16_intro_02`

**m16_voleurs**

- **Paulo** : Trois voleurs en approche depuis la cour de Dylan. Tirez, Marguerite !  `m16_voleurs_01`

**m16_salve**

- **Paulo** : Dernière salve ! Tenez le tempo !  `m16_salve_01`

**m16_oups**

- **Kévin** : Oups.  `m16_oups_01`

**m16_repel**

- **Marguerite** : Meuh !  `m16_repel_01`
- **Dylan** : Ouille, mes narines !  `m16_repel_02`

**m16_item**

- **Kévin** : Voilà.  `m16_item_01`

**m16_catch**

- **Kévin** : Voilà.  `m16_catch_01`

**m16_hit**

- **Kévin** : Voilà.  `m16_hit_01`

**m16_done**

- **Dylan** : J'abandonne. Même les pièces sentent la vache.  `m16_done_01`

**m16_failed**

- **Dylan** : Mes pièces ! Et merci pour le parfum.  `m16_failed_01`

## M17 — Le Picogny FC

### Cinématiques

**m17_done** (done)

1. **Le speaker du stade** : Fin du match ! L'AS Frouch renverse le Picogny FC. Personne ne sait pourquoi.
2. **Tonton Gégé** : Je ne dis rien. Mais le fût est vide.

**m17_failed** (failed)

1. **Le speaker du stade** : Fin du match : le Picogny FC l'emporte. Les buvettes servent des regrets.
2. **Tonton Gégé** : J'ai dû rater la dose.

**m17_intro** (intro)

1. **Le speaker du stade** : Coupe de la commune : l'AS Frouch, menée 2 à 0 à la mi-temps, face au Picogny FC !
2. **Tonton Gégé** : La buvette. Un fût, des gobelets et une idée. Ça va se voir.
3. **Ginette** : Regarde bien les maillots avant de servir. Rouge et noir, uniquement.

**m17_radio** (radio)

1. **Paulo** : L'AS Frouch renverse le Picogny FC ! Personne ne sait pourquoi. Le fût de la buvette est vide. Pure coïncidence.
2. **Jingle** : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
3. **Paulo** : Le comité des fêtes sort son calendrier de charité pour le toit de l'église. Douze dames, douze poses, un photographe.
4. **Paulo** : La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque !

**m17_scene_second_half** (scene)

1. **Le speaker du stade** : Reprise du jeu ! On dirait que certains joueurs du Picogny ont une démarche… prudente.
2. **Paulo** : Bruits suspects côté rouge et noir. Je répète : bruits suspects. Ça gronde.
3. **Le speaker du stade** : Information : les toilettes sèches sont à gauche. Elles sont occupées. Elles sont toutes occupées.  _[PROUT !]_

### Dialogues en jeu

**m17_intro**

- **Le speaker du stade** : Mesdames et messieurs, mi-temps : l'AS Frouch mène... enfin, perd 2 à 0.  `m17_intro_01`
- **Gégé** : Deux à zéro ! Il me faut une idée. Une très bonne idée. Ou un fût.  `m17_intro_02`
- **Ginette** : Gégé, ne dis pas « idée » quand tu penses « fût ».  `m17_intro_03`

**m17_prep**

- **Gégé** : Des prunes, du calva, du sucre. Le secret de famille tient en trois mots.  `m17_prep_01`
- **Paulo** : Alerte buvette : un fût attend ses ingrédients. Je répète : un fût.  `m17_prep_02`

**m17_pour**

- **Gégé** : Dans le fût ! Doucement, c'est du précieux.  `m17_pour_01`

**m17_service**

- **Gégé** : Les gars, c'est la mi-temps, on se calme. Je vous sers la spécialité du village.  `m17_service_01`
- **Ginette** : Rouge et noir seulement, Gégé. Les bleus, c'est les nôtres.  `m17_service_02`
- **Paulo** : Maillots rouges en approche. Regardez les couleurs avant de servir !  `m17_service_03`

**m17_serve_pic**

- **Joueur du Picogny** : C'est quoi, ce truc ? Ça sent la prune qui a de la rancune.  `m17_serve_pic_01`

**m17_serve_gk**

- **Gégé** : Le gardien ! Le gardien du Picogny ! Celui-là, il va avoir des surprises. !  _[GLOU !]_  `m17_serve_gk_01`

**m17_serve_medic**

- **Le soigneur** : Je distribue, je distribue. C'est de la tisane, non ?  `m17_serve_medic_01`
- **Gégé** : Absolument. De la tisane.  `m17_serve_medic_02`

**m17_serve_asf**

- **Ginette** : Gégé, celui-là est de chez nous !  `m17_serve_asf_01`
- **Gégé** : Ah. Je me disais qu'il avait le teint trop sain.  `m17_serve_asf_02`

**m17_serve_ref**

- **L'arbitre** : Monsieur Gégé, vous me servez un breuvage ?!  `m17_serve_ref_01`
- **Gégé** : C'est pour l'hydratation, monsieur l'arbitre.  `m17_serve_ref_02`
- **L'arbitre** : Carton. !  _[FIIIIT !]_  `m17_serve_ref_03`

**m17_scene**

- **Le speaker du stade** : Information importante : les toilettes sèches sont à gauche. Elles sont occupées. Elles sont toutes occupées.  `m17_scene_01`

**m17_done_win**

- **Gégé** : Quatre à deux. On ne dira pas pourquoi. Mais on dira que j'ai de la suite dans les idées.  `m17_done_win_01`
- **Ginette** : Gégé, on t'a vu. Tout le stade t'a vu.  `m17_done_win_02`

**m17_failed_lose**

- **Gégé** : J'ai dû rater la dose. Ou les joueurs. Ou le fût.  `m17_failed_lose_01`

## M18 — Miss Patelin 2027

### Cinématiques

**m18_done** (done)

1. **Josette** : Le calendrier est prêt. Le toit de l'église est sauvé !
2. **Mémé Odette** : Et dire qu'on me trouvait trop timide.

**m18_failed** (failed)

1. **Josette** : Le calendrier n'est pas fini. L'église aura un toit en 2028.
2. **Gégé** : Les mémés avaient plus d'idées que moi.

**m18_intro** (intro)

1. **Josette** : Pour le toit de l'église, on sort un calendrier. Douze dames, douze mois, un maillot à pois chacune.
2. **Gégé** : Je suis le photographe. J'ai un appareil, un cadre et une mission.
3. **Mémé Odette** : Dans le plus grand respect de notre dignité. Et de nos maillots.

**m18_radio** (radio)

1. **Paulo** : Le calendrier Miss Patelin est prêt, le toit de l'église est sauvé. Mémé Odette fait la couverture. Et la timide.
2. **Jingle** : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
3. **Paulo** : Orage sur Frouch : Titine la vache traverse le village en démolissant tout. Il faut ressortir le drapeau rouge.
4. **Paulo** : C'était Paulo, sur Radio Pommiers. Ne touchez pas au bouton, il est collé de toute façon !

### Dialogues en jeu

**m18_intro**

- **Josette** : Douze Miss, douze mois. Les poses, c'est elles qui les choisissent.  `m18_intro_01`
- **Gégé** : Et moi, je n'ai rien à dire.  `m18_intro_02`

**m18_calendrier**

- **Paulo** : Douze Miss à photographier. Je les ai repérées sur la carte, une par mois.  `m18_calendrier_01`

**m18_oups**

- **Gégé** : Raté.  `m18_oups_01`

**m18_repel**

- **Gégé** : Dylan, hors du cadre !  `m18_repel_01`

**m18_item**

- **Gégé** : Flash !  `m18_item_01`

**m18_catch**

- **Gégé** : Flash !  `m18_catch_01`

**m18_hit**

- **Gégé** : Flash !  `m18_hit_01`

**m18_done**

- **Josette** : Le toit de l'église est sauvé. Et le calendrier, magnifique.  `m18_done_01`

**m18_failed**

- **Josette** : On fera mieux l'an prochain.  `m18_failed_01`

## M19 — Top à la vachette

### Cinématiques

**m19_done** (done)

1. **Mémé Odette** : Titine est rentrée au pré. Elle a mangé le drapeau. Ce n'est pas grave.
2. **Gégé** : Je n'avais jamais couru aussi vite. Ni aussi mal.

**m19_failed** (failed)

1. **Le maire** : Titine a gagné. La place est à refaire. Les tables aussi.
2. **Gégé** : Je crois que j'ai perdu une chaussure.

**m19_intro** (intro)

1. **Le maire** : Mes chers administrés, Titine est sortie du pré. Elle est énervée. Elle sent l'orage.
2. **Gégé** : On doit aller chercher le drapeau rouge au café. C'est la tradition : top à la vachette !
3. **Ginette** : Et après, on court. Beaucoup.

**m19_radio** (radio)

1. **Paulo** : Titine est rentrée au pré. Elle a mangé le drapeau. Gégé n'a jamais couru aussi vite. Ni aussi mal.
2. **Jingle** : ♪ « Radio Pommiers… la radio qui a du jus ! »
3. **Paulo** : Mystère au lavoir : un soutien-gorge rose sur le fil, et personne pour le réclamer. La Cindy ouvre l'enquête.
4. **Paulo** : Restez sur la fréquence qui sent la pomme. On se retrouve après le disque !

### Dialogues en jeu

**m19_intro**

- **Le maire** : Titine est lâchée. Il lui faut un drapeau rouge. Au café, tout au fond du village.  `m19_intro_01`
- **Gégé** : C'est parti pour la course de ma vie.  `m19_intro_02`

**m19_drapeau**

- **Paulo** : Titine détruit les terrasses. Le drapeau est au café, vite !  `m19_drapeau_01`

**m19_course**

- **Paulo** : Elle arrive derrière vous. Agitez le drapeau, ou courez !  `m19_course_01`

**m19_oups**

- **Gégé** : Aïe.  `m19_oups_01`

**m19_repel**

- **Gégé** : Top à la vachette !  `m19_repel_01`

**m19_item**

- **Gégé** : Ouf.  `m19_item_01`

**m19_catch**

- **Gégé** : Ouf.  `m19_catch_01`

**m19_hit**

- **Gégé** : Ouf.  `m19_hit_01`

**m19_done**

- **Mémé Odette** : Titine est rentrée. Elle a mangé le drapeau. Rien de grave.  `m19_done_01`

**m19_failed**

- **Le maire** : Titine a gagné. Les tables sont à refaire.  `m19_failed_01`

## M20 — C'est pas mon soutif !

### Cinématiques

**m20_done** (done)

1. **La Cindy** : L'affaire est classée. Le soutif appartenait à… un spectacle de mémé. Ça restera entre nous.
2. **Mémé Odette** : Il était à moi. Mais chut.

**m20_failed** (failed)

1. **La Cindy** : L'enquête est au point mort. Les lunettes me glissent du nez.
2. **Ginette** : La vérité est ailleurs, Cindy. Vraiment ailleurs.

**m20_intro** (intro)

1. **La Cindy** : Un soutien-gorge rose sur le fil du lavoir. Et personne qui le réclame. Ça sent l'affaire.
2. **Ginette** : Cindy, ce n'est qu'un soutien-gorge.
3. **La Cindy** : C'est ce qu'ils veulent nous faire croire.

**m20_radio** (radio)

1. **Paulo** : Affaire du soutif classée. Le propriétaire restera secret. Je peux juste vous dire qu'il a beaucoup voyagé.
2. **Jingle** : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
3. **Paulo** : Les Bretons reviennent pour la Coupe des régions, avec un Mont-Saint-Michel gonflable et du chouchen plein la soute.
4. **Paulo** : Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite !

### Dialogues en jeu

**m20_intro**

- **La Cindy** : Un soutien-gorge rose, un fil à linge, un village muet. J'enquête.  `m20_intro_01`
- **Ginette** : Elle a mis ses lunettes de soleil. C'est sérieux.  `m20_intro_02`

**m20_indices**

- **La Cindy** : Interrogez tout le monde. Même les bottes de paille.  `m20_indices_01`

**m20_lavoir**

- **La Cindy** : Retournons sur les lieux du crime. Au ralenti.  `m20_lavoir_01`

**m20_revelation**

- **Paulo** : Musique de générique. Lunettes au ralenti. Au rythme !  `m20_revelation_01`

**m20_oups**

- **La Cindy** : Hm.  `m20_oups_01`

**m20_repel**

- **La Cindy** : Pas maintenant.  `m20_repel_01`

**m20_item**

- **La Cindy** : Un indice. La vérité est ailleurs.  `m20_item_01`

**m20_catch**

- **La Cindy** : Intéressant.  `m20_catch_01`

**m20_hit**

- **La Cindy** : Intéressant.  `m20_hit_01`

**m20_done**

- **La Cindy** : Affaire classée. Il était à Odette. Chut.  `m20_done_01`

**m20_failed**

- **La Cindy** : L'enquête continue. Les lunettes aussi.  `m20_failed_01`

## M21 — Kenavo again !

### Cinématiques

**m21_done** (done)

1. **Le speaker du stade** : Le public a voté : le calva reste la boisson officielle de la saison.
2. **Un Breton** : On reviendra. Avec des crêpes.

**m21_failed** (failed)

1. **Le speaker du stade** : Le public a voté : le chouchen est la boisson officielle de la saison.
2. **Gégé** : Ça sent la crêpe. Et la défaite.

**m21_intro** (intro)

1. **Un Breton** : Kenavo, les Normands ! On remplace le calva par du chouchen, c'est vote du public.
2. **Gégé** : Le public ne va pas être d'accord. Je vais le convaincre.
3. **Le speaker du stade** : Mesdames et messieurs, la buvette du stade ouvre ses portes. Que le meilleur breuvage gagne.

**m21_radio** (radio)

1. **Paulo** : Le calva reste la boisson officielle de la saison ! Les Bretons repartent en promettant de revenir. Avec des crêpes.
2. **Jingle** : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
3. **Paulo** : La Cindy a transformé le soutif de l'enquête en fronde géante. Munitions : des pastèques. Cible : devinez qui.
4. **Paulo** : Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique !

### Dialogues en jeu

**m21_intro**

- **Gégé** : Le Mont-Saint-Michel gonflable à l'entrée du stade. Ils ne doutent de rien.  `m21_intro_01`
- **Un Breton** : Il est à nous. Il est à vous. On verra.  `m21_intro_02`

**m21_buvette**

- **Paulo** : Deux barmans, deux fûts. Premier gobelet tendu, premier supporter converti. Courez !  `m21_buvette_01`

**m21_pour**

- **Gégé** : Plein à ras bord.  `m21_pour_01`

**m21_serve**

- **Gégé** : Un calva pour le monsieur !  `m21_serve_01`

**m21_breton_serve**

- **Un Breton** : Kenavo, un chouchen !  `m21_breton_serve_01`

**m21_oups**

- **Gégé** : Raté.  `m21_oups_01`

**m21_repel**

- **Gégé** : Un calva pour le monsieur !  `m21_repel_01`

**m21_item**

- **Gégé** : Voilà.  `m21_item_01`

**m21_catch**

- **Gégé** : Voilà.  `m21_catch_01`

**m21_hit**

- **Gégé** : Voilà.  `m21_hit_01`

**m21_done**

- **Le speaker du stade** : Le public a voté : le calva reste officiel.  `m21_done_01`

**m21_failed**

- **Le speaker du stade** : Le public a voté : chouchen.  `m21_failed_01`

## M22 — Pastèque en piqué

### Cinématiques

**m22_done** (done)

1. **La Cindy** : Ça, c'est de la balistique de précision.
2. **Dylan** : Mon pare-brise est rose. Je ne sais pas pourquoi.

**m22_failed** (failed)

1. **La Cindy** : On a manqué de pastèques. Ou de visée.
2. **Paulo** : Dylan a continué à frimer. Un triste constat.

**m22_intro** (intro)

1. **La Cindy** : Mon soutien-gorge a un excellent élastique. Il va servir à quelque chose.
2. **Paulo** : Une fronde géante, des pastèques et une voiture qui frime. Je commente.
3. **Dylan** : Je fais juste des allers-retours. Pour mon plaisir.

**m22_radio** (radio)

1. **Paulo** : Pare-brise de Dylan : rose pastèque. La Cindy appelle ça de la balistique de précision. Nous, on appelle ça du sport.
2. **Jingle** : ♪ « Radio Pommiers… la radio qui a du jus ! »
3. **Paulo** : Des cars de touristes envahissent l'aire de repos, et la harde de sangliers a décidé de défendre son territoire.
4. **Paulo** : Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique !

### Dialogues en jeu

**m22_intro**

- **La Cindy** : Une fronde, des pastèques, une cible. La science, c'est simple.  `m22_intro_01`
- **Paulo** : Je suis le commentateur et le chargeur.  `m22_intro_02`

**m22_pasteques**

- **Paulo** : Trois pastèques à rapporter à la fronde.  `m22_pasteques_01`

**m22_tir**

- **Paulo** : La voiture passe. Tir au repère depuis la fronde. Trois, deux, un.  `m22_tir_01`

**m22_oups**

- **Paulo** : Raté.  `m22_oups_01`

**m22_repel**

- **Paulo** : Hop.  `m22_repel_01`

**m22_item**

- **Paulo** : Pastèque en main.  `m22_item_01`

**m22_catch**

- **Paulo** : Hop.  `m22_catch_01`

**m22_hit**

- **Dylan** : Mon pare-brise !  `m22_hit_01`

**m22_done**

- **La Cindy** : Pastèque en piqué : réussi.  `m22_done_01`

**m22_failed**

- **La Cindy** : Pas assez de pastèques.  `m22_failed_01`

## M23 — Les sangliers contre-attaquent

### Cinématiques

**m23_done** (done)

1. **Un Parisien** : On reviendra… peut-être pas. Les cars repartent.
2. **Gégé** : Les sangliers ont déclaré l'aire libre.

**m23_failed** (failed)

1. **Une Parisienne** : Quelle ambiance conviviale. On reste déjeuner !
2. **Gégé** : Les touristes ont gagné. Ce sont des durs.

**m23_intro** (intro)

1. **Un Parisien** : Quelle jolie aire de repos ! On déjeune sur l'herbe, avec nos cols roulés.
2. **Gégé** : Ici, c'est chez les sangliers. Et ils vont le faire savoir.
3. **Une Parisienne** : Oh, un petit cochon, c'est mignon… il est gros, non ?

**m23_radio** (radio)

1. **Paulo** : L'aire de repos est libérée. Les sangliers ont gardé le pique-nique. Les cars sont repartis plus vite qu'ils sont venus.
2. **Jingle** : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
3. **Paulo** : Samedi de rush au supermarché : Judith tient la caisse et la sécurité. Deux casquettes, un seul gilet.
4. **Paulo** : La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque !

### Dialogues en jeu

**m23_intro**

- **Gégé** : Les sangliers contre-attaquent. Vous êtes le meneur de harde.  `m23_intro_01`
- **Un Parisien** : Oh, la jolie nature. Prenez une photo.  `m23_intro_02`

**m23_pique_nique**

- **Paulo** : Six touristes sur l'aire. Chargez-les un par un, ils partiront seuls.  `m23_pique_nique_01`

**m23_oups**

- **Gégé** : Raté.  `m23_oups_01`

**m23_repel**

- **Gégé** : Hop.  `m23_repel_01`

**m23_item**

- **Gégé** : Hop.  `m23_item_01`

**m23_catch**

- **Un Parisien** : Au secours ! Mon sandwich !  `m23_catch_01`

**m23_hit**

- **Gégé** : Hop.  `m23_hit_01`

**m23_done**

- **Un Parisien** : Les cars repartent. On a oublié les chaises.  `m23_done_01`

**m23_failed**

- **Une Parisienne** : On reste déjeuner. L'ambiance est conviviale.  `m23_failed_01`

## M24 — Ta mère la caissière

### Cinématiques

**m24_done** (done)

1. **Judith** : Caisse 3 fermée. Rien volé, tout le monde a ri.
2. **Le gendarme** : Judith, vous nous faites gagner un temps fou.

**m24_failed** (failed)

1. **Judith** : Trop de voleurs. Pas assez de mains.
2. **Le gendarme** : On fera une enquête. Sans lunettes.

**m24_intro** (intro)

1. **Judith** : Caisse 3, samedi de rush, une casquette de caissière et une de sécurité.
2. **Paulo** : Une file interminable, un voleur par allée. Judith voit tout.
3. **Judith** : Je scanne, j'ensache, j'encaisse, j'alerte. Ça me fait quatre mains.

**m24_radio** (radio)

1. **Paulo** : Caisse 3 fermée, rien volé, tout le monde a ri. Les gendarmes veulent décorer Judith. Elle préfère une prime.
2. **Jingle** : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
3. **Paulo** : Descente de caisses à savon : la rampe du comité, la rue des Fontaines… et l'arrivée dans l'étang. Prévoyez une serviette.
4. **Paulo** : C'était Paulo, sur Radio Pommiers. Ne touchez pas au bouton, il est collé de toute façon !

### Dialogues en jeu

**m24_intro**

- **Judith** : Un samedi de rush. J'aime ça comme on aime un orage.  `m24_intro_01`
- **Paulo** : Judith, vous avez trois files et quatre voleurs.  `m24_intro_02`

**m24_caisse**

- **Judith** : Scanner, ensacher, encaisser. Tout est dans le rythme.  `m24_caisse_01`

**m24_vol**

- **Judith** : Un voleur ! Un autre ! Ils sont tous mal cachés !  `m24_vol_01`

**m24_oups**

- **Judith** : Raté.  `m24_oups_01`

**m24_repel**

- **Gendarme** : Rangez ça, jeune homme.  `m24_repel_01`

**m24_item**

- **Judith** : Voilà.  `m24_item_01`

**m24_catch**

- **Judith** : Voilà.  `m24_catch_01`

**m24_hit**

- **Judith** : Voilà.  `m24_hit_01`

**m24_done**

- **Judith** : Rien volé. Tout le monde a ri.  `m24_done_01`

**m24_failed**

- **Judith** : Trop de voleurs, pas assez de mains.  `m24_failed_01`

## M25 — Savonnette les Bains

### Cinématiques

**m25_done** (done)

1. **Josette** : Quelle éclaboussure ! Dix sur dix pour le style.
2. **Kévin** : Plouf. Je n'ai jamais été aussi propre.

**m25_failed** (failed)

1. **Josette** : La caisse s'est arrêtée. À mi-pente.
2. **Kévin** : Au moins, j'ai séché sur place.

**m25_intro** (intro)

1. **Josette** : Descente de caisses à savon : départ à la rampe du comité, arrivée à l'étang des Bains.
2. **Kévin** : Ma caisse a des roues de brouette et un volant de tracteur. Je me sens prêt.
3. **Mémé Odette** : On note la vitesse, le style et l'éclaboussure.

**m25_radio** (radio)

1. **Paulo** : Savonnette les Bains : dix sur dix pour l'éclaboussure ! Kévin n'a jamais été aussi propre.
2. **Jingle** : ♪ « Radio Pommiers… la radio qui a du jus ! »
3. **Paulo** : L'été arrive, et les Parisiens envahissent la plage du lac. Tonton Gégé a son avis sur la question. Et sur leurs serviettes.
4. **Paulo** : Restez sur la fréquence qui sent la pomme. On se retrouve après le disque !

### Dialogues en jeu

**m25_intro**

- **Kévin** : Caisse à savon. Je pousse, je descends, je plonge.  `m25_intro_01`
- **Mémé Odette** : Style, vitesse, éclaboussure. Dans cet ordre.  `m25_intro_02`

**m25_poussee**

- **Paulo** : Poussée de départ ! Au tempo, les amis !  `m25_poussee_01`

**m25_descente**

- **Paulo** : Vous dévalez la rue des Fontaines. Virage à gauche, puis à droite.  `m25_descente_01`

**m25_oups**

- **Kévin** : Aïe.  `m25_oups_01`

**m25_repel**

- **Kévin** : Pas le temps.  `m25_repel_01`

**m25_item**

- **Kévin** : Voilà.  `m25_item_01`

**m25_catch**

- **Kévin** : Voilà.  `m25_catch_01`

**m25_hit**

- **Kévin** : Voilà.  `m25_hit_01`

**m25_done**

- **Josette** : Quelle éclaboussure. Dix sur dix.  `m25_done_01`

**m25_failed**

- **Josette** : La caisse s'est arrêtée à mi-pente.  `m25_failed_01`

## M26 — Frouch Beach

### Cinématiques

**m26_done** (done)

1. **Un Parisien** : Où est ma serviette ? Bon, tant pis, je rentre.
2. **Gégé** : Plage vide. Tout le monde est poli.

**m26_failed** (failed)

1. **Le maître-nageur** : Monsieur, on ne vole pas les serviettes. Même poliment.
2. **Gégé** : Je reviens avec une meilleure méthode.

**m26_intro** (intro)

1. **Gégé** : La plage, c'est comme la cave : ça ne se partage pas.
2. **Un Parisien** : Chérie, mets de la crème, le soleil est fort.
3. **Gégé** : Quand ils vont à l'eau, on vide la plage.

**m26_radio** (radio)

1. **Paulo** : La plage du lac est redevenue calme. Les serviettes ont toutes disparu. Personne ne sait où, et Gégé sifflote.
2. **Jingle** : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
3. **Paulo** : Fête régionale ! Trois cents personnes sur la place, et le DJ officiel, c'est… moi. Les mamies ont déjà des demandes.
4. **Paulo** : Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite !

### Dialogues en jeu

**m26_intro**

- **Gégé** : La plage, c'est une cave sans toit. Je défends mon territoire.  `m26_intro_01`
- **Un Parisien** : Je vais piquer une tête. Mes affaires ne risquent rien.  `m26_intro_02`

**m26_serviettes**

- **Paulo** : Cinq serviettes, trois surveillants. Cônes de vision rouges au sol.  `m26_serviettes_01`

**m26_oups**

- **Le maître-nageur** : Hé, monsieur !  `m26_oups_01`

**m26_repel**

- **Gégé** : Je range.  `m26_repel_01`

**m26_item**

- **Gégé** : Une de moins.  `m26_item_01`

**m26_catch**

- **Gégé** : Voilà.  `m26_catch_01`

**m26_hit**

- **Gégé** : Voilà.  `m26_hit_01`

**m26_done**

- **Un Parisien** : Où est ma serviette ? Tant pis, je rentre.  `m26_done_01`

**m26_failed**

- **Le maître-nageur** : Monsieur, on ne vole pas les serviettes.  `m26_failed_01`

## M27 — DJ Musette

### Cinématiques

**m27_done** (done)

1. **Paulo** : Feu d'artifice parfait. La foule applaudit. Les mamies aussi.
2. **Mémé Odette** : Un peu fort, mais bien.

**m27_failed** (failed)

1. **Paulo** : Panne de tempo. Les fusées ont été tirées dans le désordre.
2. **Mémé Josette** : C'était trop fort, mon petit.

**m27_intro** (intro)

1. **Paulo** : Trois cents personnes, une scène, un DJ. Et vingt mamies qui ont des choses à me dire.
2. **Mémé Odette** : Mets Dalida, mon petit.
3. **Mémé Josette** : Mon petit-fils veut du rap. Et où sont mes lunettes ?

**m27_radio** (radio)

1. **Paulo** : Quelle soirée ! Feu d'artifice parfait, les mamies ont dansé, et Mémé Odette trouve que c'était un peu fort. Donc parfait.
2. **Jingle** : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
3. **Paulo** : Alerte quinoa ! Des food-trucks parisiens débarquent place du marché. Et les Bretons viennent nous prêter main-forte.
4. **Paulo** : Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique !

### Dialogues en jeu

**m27_intro**

- **Paulo** : Je suis le DJ, l'artificier et la cible des mamies.  `m27_intro_01`
- **Mémé Odette** : Mets Dalida.  `m27_intro_02`

**m27_mix**

- **Paulo** : Il faut mixer au tempo et esquiver les mamies. Facile.  `m27_mix_01`

**m27_feu**

- **Paulo** : Feu d'artifice dans dix temps. Prêt ?  `m27_feu_01`

**m27_oups**

- **Mémé Josette** : Mon petit, où sont mes lunettes ?  `m27_oups_01`

**m27_repel**

- **Paulo** : Voilà.  `m27_repel_01`

**m27_item**

- **Paulo** : Voilà.  `m27_item_01`

**m27_catch**

- **Paulo** : Voilà.  `m27_catch_01`

**m27_hit**

- **Paulo** : Voilà.  `m27_hit_01`

**m27_done**

- **Mémé Odette** : Un peu fort, mais bien.  `m27_done_01`

**m27_failed**

- **Mémé Josette** : C'était trop fort, mon petit.  `m27_failed_01`

## M28 — Kikinoa Clash

### Cinématiques

**m28_done** (done)

1. **Un vendeur de quinoa** : J'ai goûté la galette. Je change de métier.
2. **Un Breton** : Kenavo, Frouch ! Et merci pour le calva.

**m28_failed** (failed)

1. **Un vendeur de quinoa** : Dégustation de quinoa pour tout le monde !
2. **Gégé** : On se rattrapera. Avec une bonne galette.

**m28_intro** (intro)

1. **Un vendeur de quinoa** : Mangez conscient ! Sans gluten, sans calva, sans âme !
2. **Un Breton** : Kenavo, l'oppresseur ! Bretons et Normands, même combat !
3. **Gégé** : On les convertit à la galette. Avec le sourire.

**m28_radio** (radio)

1. **Paulo** : Le quinoa a battu en retraite. Un vendeur a goûté la galette et change de métier. Merci les Bretons, kenavo !
2. **Jingle** : ♪ « Radio Pommiers… la radio qui a du jus ! »
3. **Paulo** : L'Inspectrice contrôle la distillerie à l'aube. Le vieux fût de 1987 de Gégé doit déménager. Discrètement.
4. **Paulo** : Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique !

### Dialogues en jeu

**m28_intro**

- **Gégé** : Un convoi de food-trucks. Du quinoa. Place du marché.  `m28_intro_01`
- **Un Breton** : Kenavo, l'oppresseur !  `m28_intro_02`

**m28_vague1**

- **Paulo** : Trois food-trucks en approche. Galettes prêtes !  `m28_vague1_01`

**m28_vague2**

- **Paulo** : Seconde vague, plus rapide. Tenez bon.  `m28_vague2_01`

**m28_oups**

- **Gégé** : Raté.  `m28_oups_01`

**m28_repel**

- **Gégé** : Galette !  `m28_repel_01`

**m28_item**

- **Gégé** : Voilà.  `m28_item_01`

**m28_catch**

- **Gégé** : Voilà.  `m28_catch_01`

**m28_hit**

- **Gégé** : Voilà.  `m28_hit_01`

**m28_done**

- **Un Breton** : Kenavo, Frouch. Merci pour le calva.  `m28_done_01`

**m28_failed**

- **Un vendeur de quinoa** : Dégustation pour tout le monde !  `m28_failed_01`

## M29 — La cave de la carrière

### Cinématiques

**m29_done** (done)

1. **Inspectrice Hautefeuille** : Rien dans la distillerie, rien dans la carrière. Je n'ai pourtant jamais été aussi suspicieuse.
2. **Gégé** : Trente-sept ans de patience. Et une bonne cave.

**m29_failed** (failed)

1. **Inspectrice Hautefeuille** : Un fût de 1987, sans déclaration. Je vais devoir noter ça.
2. **Gégé** : Je n'étais pas là. Le fût non plus.

**m29_intro** (intro)

1. **Gégé** : Mon fût de 1987 ne doit pas dormir ici cette nuit. Il a besoin d'air frais. Et d'obscurité.
2. **Ginette** : Deux contrôleurs dans la cour. Et un troisième, plus loin, qui renifle.
3. **Paulo** : Cave d'affinage au fond de la carrière. Sept cent quatre-vingts mètres à pied. Bonne promenade.

**m29_radio** (radio)

1. **Paulo** : Rien dans la distillerie, rien dans la carrière. Le fût de 1987 vieillit tranquille. Trente-sept ans de patience.
2. **Jingle** : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
3. **Paulo** : Dernière nouvelle : le maire veut bâtir une usine de fringues sur le pré de Mémé Odette. Les oies ont un plan.
4. **Paulo** : La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque !

### Dialogues en jeu

**m29_intro**

- **Gégé** : Demain à l'aube, l'Inspectrice contrôle la distillerie. Mon fût de 1987 prend l'air.  `m29_intro_01`
- **Ginette** : À pied. Sur sept cents mètres. En roulant un fût.  `m29_intro_02`

**m29_fut**

- **Paulo** : Contrôleurs en patrouille dans la cour. Un fût, une brouette, et du sang-froid.  `m29_fut_01`

**m29_inspection**

- **Paulo** : Ils ont suivi le parfum jusqu'à la carrière. Jus de pomme en réserve ?  `m29_inspection_01`

**m29_trinquer**

- **L'Inspectrice** : Un petit verre ? Strictement pour le contrôle.  `m29_trinquer_01`

**m29_oups**

- **L'Inspectrice** : Ça sent la pomme, ici. Beaucoup.  `m29_oups_01`

**m29_repel**

- **Gégé** : Un jus de pomme ? C'est la maison qui offre.  `m29_repel_01`

**m29_item**

- **Gégé** : Il est lourd, mais il est vieux, il a le droit.  `m29_item_01`

**m29_catch**

- **Gégé** : Voilà.  `m29_catch_01`

**m29_hit**

- **Gégé** : Voilà.  `m29_hit_01`

**m29_done**

- **L'Inspectrice** : Rien à signaler. Strictement rien. Vraiment rien.  `m29_done_01`

**m29_failed**

- **L'Inspectrice** : Un fût sans déclaration. Je note.  `m29_failed_01`

## M30 — Assaut Poul(allié)

### Cinématiques

**m30_done** (done)

1. **Le maire** : Le ruban a fondu. L'usine aussi. Je ne sais plus s'il faut démissionner ou goûter.
2. **Mémé Odette** : Un pré, ça ne se bétonne pas. Ça se broute.

**m30_failed** (failed)

1. **Le maire** : Cérémonie réussie ! Merci à nos amies les oies pour l'ambiance.
2. **Mémé Odette** : On recommence demain. Avec plus de camembert.

**m30_intro** (intro)

1. **Mémé Odette** : Mes petites ! Le nouveau maire inaugure demain une usine de fripes à deux euros, sur mon pré. C'est la guerre.
2. **Le maire** : Chers administrés ! Une usine, c'est des emplois, des vêtements qui durent une semaine et un parking !
3. **Ginette** : D'abord, le camembert. Ça donne du caractère. Et du volume.

**m30_radio** (radio)

1. **Paulo** : Le pré de Mémé Odette est sauvé ! L'usine a fondu sous les fientes. Le maire hésite entre démissionner et goûter.
2. **Jingle** : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
3. **Paulo** : Voilà, Frouch, c'était la dernière de la saison. Merci d'avoir écouté Radio Pommiers. Gardez le calva au frais.
4. **Paulo** : Bonne nuit, Frouch. Ici Paulo, je rends l'antenne. Et je garde les disques.

### Dialogues en jeu

**m30_intro**

- **Mémé Odette** : Mes petites ! Une usine de fripes à deux euros sur mon pré : on riposte par les airs.  `m30_intro_01`
- **Ginette** : Je prends les poules. Elles ont des comptes à régler avec le ruban.  `m30_intro_02`

**m30_camembert**

- **Mémé Odette** : Une oie qui n'a pas mangé de camembert ne largue que du blanc de poule.  `m30_camembert_01`

**m30_piste**

- **Mémé Odette** : À la piste d'envol, tout le monde ! Formation en V, le bec dans le vent.  `m30_piste_01`

**m30_decollage**

- **Mémé Odette** : Décollage ! Honk honk, mes aviatrices !  `m30_decollage_01`

**m30_bombe**

- **Paulo** : Cap sur l'usine. Les fientes sont à volonté, le vent est de face.  `m30_bombe_01`

**m30_largage**

- **Mémé Odette** : Larguez ! Qu'il pleuve du solide !  `m30_largage_01`

**m30_fonte**

- **Le maire** : Mon usine ! Elle coule ? Mais c'est du béton écologique, garanti trois jours !  `m30_fonte_01`

**m30_oups**

- **Le maire** : Mes vigiles ! À moi !  `m30_oups_01`

**m30_repel**

- **Mémé Odette** : Un honk bien placé, ma fille.  `m30_repel_01`

**m30_item**

- **Mémé Odette** : Miam. Un de plus.  `m30_item_01`

**m30_catch**

- **Mémé Odette** : Voilà.  `m30_catch_01`

**m30_hit**

- **Mémé Odette** : Voilà.  `m30_hit_01`

**m30_done**

- **Le maire** : Le ruban a fondu. L'usine aussi.  `m30_done_01`
- **Mémé Odette** : Un pré, ça ne se bétonne pas. Ça se broute.  `m30_done_02`

**m30_failed**

- **Le maire** : Cérémonie réussie ! Merci aux oies pour l'ambiance.  `m30_failed_01`

