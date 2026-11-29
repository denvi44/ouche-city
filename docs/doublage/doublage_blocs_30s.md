# Frouch City — doublage en blocs de 30 secondes maximum

848 répliques découpées en **168 blocs** de 30 s au plus (durée estimée : 2.6 mots/s + 0.4 s entre répliques ; vérifier à l'écoute). Une réplique n'est jamais coupée en deux ; un bloc ne mélange jamais deux missions.
Chaque bloc donne le **texte à coller** dans l'IA (locuteur : texte) et la liste des **identifiants** de fichiers audio. Les mêmes blocs sont aussi en fichiers `.txt` séparés dans `docs/doublage/blocs/` (un fichier = un bloc).
Écartées (2) : les messages dont le texte contient une valeur insérée par le jeu (`%d`, `%s`). Voir `doublage_complet.md` pour les consignes de voix, la prononciation et les textes d'interface.

## M01 — Le Calva de Tonton Gégé

### Bloc M01-01 — ≈ 28 s, 78 mots

Scènes : m01_barrage_bluff_fail, m01_barrage_bluff_ok

```text
Gendarme : Halte-là ! Papiers, cargaison, et ce sourire un peu trop large.
Tonton Gégé : C'est… du jus de pomme, monsieur l'agent. Très pétillant.
Gendarme : Je goûte pour vérifier… Hmm. Trois bouteilles saisies. Pour l'enquête.
Gendarme : Halte ! Contrôle de gendarmerie. Qu'est-ce qu'il y a, là-dedans ?
Ginette : Bonjour mon p'tit gars ! C'est le calva de la foire, pour la bonne cause : l'orphelinat des canards.
Gendarme : Hum… pour les canards, hein. Allez, passez. Et le bonjour à Gégé !
```

Identifiants : `m01_barrage_bluff_fail_plan1` (Gendarme), `m01_barrage_bluff_fail_plan2` (Tonton Gégé), `m01_barrage_bluff_fail_plan3` (Gendarme), `m01_barrage_bluff_ok_plan1` (Gendarme), `m01_barrage_bluff_ok_plan2` (Ginette), `m01_barrage_bluff_ok_plan3` (Gendarme)

### Bloc M01-02 — ≈ 28 s, 69 mots

Scènes : m01_barrage_detour, m01_barrage_diversion

```text
Tonton Gégé : Un barrage ? Pas question de s'expliquer. On passe par les chemins de terre !
Paulo : Détour par les champs : quarante-cinq secondes de cahots garanties. Bouteilles à vos risques.
Ginette : Doucement dans les ornières ! Et la barrière, on la laisse aux gendarmes.
Kévin : Au feu ! Au feu ! Tout le monde au feu !
Gendarme : Où ça ? Où ça ?! Tous avec moi, on y va !
Ginette : La voie est libre : avancez, avancez, avant qu'ils reviennent !
```

Identifiants : `m01_barrage_detour_plan1` (Tonton Gégé), `m01_barrage_detour_plan2` (Paulo), `m01_barrage_detour_plan3` (Ginette), `m01_barrage_diversion_plan1` (Kévin), `m01_barrage_diversion_plan2` (Gendarme), `m01_barrage_diversion_plan3` (Ginette)

### Bloc M01-03 — ≈ 27 s, 69 mots

Scènes : m01_bridge

```text
Paulo : Flash spécial sur Radio Pommiers : l'inspectrice Hautefeuille, du Label Village Enchanté, visitera Frouch City vendredi, par le Train des Vacances.
Gégé : Six jours, mes p'tits ! Le calva a fait la foire. Maintenant il faut du sport, de la musique, de la table, de la campagne…
Kévin : Et moi, la Fusée est en pièces, et Dylan se frotte les mains. Il me faut des jantes, un pot… et un miracle.
```

Identifiants : `m01_bridge_plan1` (Paulo), `m01_bridge_plan2` (Gégé), `m01_bridge_plan3` (Kévin)

### Bloc M01-04 — ≈ 29 s, 73 mots

Scènes : m01_done, m01_failed, m01_intro

```text
Gégé : Livraison faite, sans une bouteille de trop. Le Comité des fêtes va nous porter en triomphe.
Paulo : Et sur Radio Pommiers : merci Gégé. Enfin, merci le calva.
Gégé : Ben… on dira que c'était pour la science.
Paulo : Ici Radio Pommiers : samedi, dix-sept heures, Frouch. Il fait beau, ça sent la pomme.
Inspectrice Hautefeuille : À Frouch : je viendrai vendredi, par le train de 17 h 42, juger si votre village mérite le Label « Village Enchanté ». Surprenez-moi.
```

Identifiants : `m01_done_plan1` (Gégé), `m01_done_plan2` (Paulo), `m01_failed_plan1` (Gégé), `m01_intro_plan1` (Paulo), `m01_intro_plan2` (Inspectrice Hautefeuille)

### Bloc M01-05 — ≈ 22 s, 59 mots

Scènes : m01_intro

```text
Ginette : Le Label, c'est des touristes, des subventions et peut-être un rond-point. Sans lui, c'est la poste qui ferme. Et l'épicerie.
Gégé : Six jours pour lui prouver que Frouch est vivant. Épreuve numéro un : vingt-quatre bouteilles de calva au Comité des fêtes. Discrètement.
Ginette : Et les gendarmes ont mis un barrage pile sur la route. Évidemment.
```

Identifiants : `m01_intro_plan3` (Ginette), `m01_intro_plan4` (Gégé), `m01_intro_plan5` (Ginette)

### Bloc M01-06 — ≈ 10 s, 25 mots

Scènes : m01_label

```text
Inspectrice Hautefeuille : Repérage discret, avant la visite de vendredi. Douze bouteilles livrées sans une fêlure : la tradition tient debout.
Inspectrice Hautefeuille : Épreuve « Tradition » : tamponnée. Première case de mon carnet.
```

Identifiants : `m01_label_plan1` (Inspectrice Hautefeuille), `m01_label_plan2` (Inspectrice Hautefeuille)

### Bloc M01-07 — ≈ 29 s, 74 mots

Scènes : m01_radio

```text
Paulo : Radio Pommiers, 98.3, c'est Paulo aux platines ! Le calva de Tonton Gégé est arrivé entier à la foire. Pas une goutte de perdue.
Jingle : ♪ « Radio Pommiers… la radio qui a du jus ! »
Paulo : Samedi soir, tuning sur la place ! La Fusée de Kévin est en pièces et Dylan rigole déjà. Faut pas vendre la jante avant de l'avoir montée.
Paulo : Restez sur la fréquence qui sent la pomme. On se retrouve après le disque !
```

Identifiants : `m01_radio_plan1` (Paulo), `m01_radio_plan2` (Jingle), `m01_radio_plan3` (Paulo), `m01_radio_plan4` (Paulo)

### Bloc M01-08 — ≈ 29 s, 79 mots

Scènes : m01_intro

```text
Gégé : Mon p'tit, vingt-quatre bouteilles de calva de dix-huit ans d'âge, et la foire ouvre à six heures !
Ginette : Et pas une de cassée, hein ! Ma cousine Odette l'a dit : « le calva, ça se transporte comme un nouveau-né. »
Kévin : Moi je fais diversion si les gendarmes s'en mêlent. J'ai un fanion.
Gégé : Un fanion ? Mais qu'est-ce que tu veux faire avec un fanion ?
Kévin : Je ne sais pas encore. Mais il est très grand.
```

Identifiants : `m01_intro_01` (Gégé), `m01_intro_02` (Ginette), `m01_intro_03` (Kévin), `m01_intro_04` (Gégé), `m01_intro_05` (Kévin)

### Bloc M01-09 — ≈ 24 s, 63 mots

Scènes : m01_crates, m01_road

```text
Gégé : Les caisses sont dans la cave, la grange, le poulailler et… oui, le fumier. Ne me regarde pas comme ça.
Paulo : Ici Radio Pommiers, il est dix-sept heures. Le fumier, c'est très bon pour le bouquet.
Gégé : Doucement dans les nids-de-poule, mon gars. Un cahot, et c'est une bouteille qui se meurt.
Ginette : Il roule comme ma belle-mère en solex !
```

Identifiants : `m01_crates_01` (Gégé), `m01_crates_02` (Paulo), `m01_road_01` (Gégé), `m01_road_02` (Ginette)

### Bloc M01-10 — ≈ 29 s, 74 mots

Scènes : m01_checkpoint, m01_fair, m01_done, m01_failed

```text
Ginette : Un barrage ! De l'avenue du Bosc-Tenney ! On est cuits.
Kévin : Ou alors on fait diversion. Je sors mon fanion.
Gégé : Surtout pas le fanion.
Gégé : Voilà la foire ! Plus que le stand du Comité, et qu'on ne nous voie pas.
Gégé : Alors, ça c'est de la livraison ! Le Comité des fêtes va nous porter en triomphe. !
Ginette : Du calme, Gégé, c'est le calva qui parle.
Gégé : Ben… on dira que c'était pour la science.
```

Identifiants : `m01_checkpoint_01` (Ginette), `m01_checkpoint_02` (Kévin), `m01_checkpoint_03` (Gégé), `m01_fair_01` (Gégé), `m01_done_01` (Gégé), `m01_done_02` (Ginette), `m01_failed_01` (Gégé)

### Bloc M01-11 — ≈ 26 s, 62 mots

Scènes : m01_pothole_hit, m01_tractor, m01_cows, m01_horn

```text
Gégé : Aïe ! Une bouteille de moins. Ça fait mal comme une dent. !
Ginette : Ralentis, mon garçon !
Gégé : Un tracteur. À cette vitesse-là, on est à la foire pour la Toussaint.
Kévin : On le double ?
Gégé : Avec un chargement fragile ? Patience, mon gars, patience.
Ginette : Des vaches ! Normandes, en plus. Elles ont le droit de passer, c'est leur route. !
Kévin : Je klaxonne ?
Kévin : Pouet pouet ! Ça marche, elles filent !
```

Identifiants : `m01_pothole_hit_01` (Gégé), `m01_pothole_hit_02` (Ginette), `m01_tractor_01` (Gégé), `m01_tractor_02` (Kévin), `m01_tractor_03` (Gégé), `m01_cows_01` (Ginette), `m01_cows_02` (Kévin), `m01_horn_01` (Kévin)

### Bloc M01-12 — ≈ 26 s, 63 mots

Scènes : m01_bluff_ok, m01_bluff_fail, m01_diversion, m01_bottles_broken, m01_crate_pickup

```text
Ginette : Bonjour, monsieur l'agent ! C'est pour la bonne cause !
Gendarme : Allez, circulez, et bonne foire à tous.
Gendarme : Je goûte pour vérifier. Pour la science, vous comprenez. GLOU
Gégé : Mon calva…
Kévin : AU FEU ! AU FEU ! Je ne sais pas où, mais au feu ! !
Gendarme : Où ça ?! Où ça ?!
Gégé : Ça sent le calva jusqu'à Lisieux. !
Gégé : Ça pèse comme un nouveau-né, mais ça se transporte mieux.
```

Identifiants : `m01_bluff_ok_01` (Ginette), `m01_bluff_ok_02` (Gendarme), `m01_bluff_fail_01` (Gendarme), `m01_bluff_fail_02` (Gégé), `m01_diversion_01` (Kévin), `m01_diversion_02` (Gendarme), `m01_bottles_broken_01` (Gégé), `m01_crate_pickup_01` (Gégé)

### Bloc M01-13 — ≈ 29 s, 73 mots

Scènes : m01_guide, radio

```text
Gégé : Suis la balise, mon p'tit : on y va ensemble, mais c'est toi qui portes !
Paulo : Barrage en vue plus loin : un gendarme et sa moustache. Ginette est en position, Kévin aussi.
Paulo : Dernier checkpoint ! Le barrage est devant vous, doucement.
Paulo : La voie est libre ! Le stand du Comité est juste après le barrage, sur la même avenue : je vous vois d'ici.
Paulo : Le barrage est devant vous ! Moi je dis : laissez parler Ginette.
```

Identifiants : `m01_guide_01` (Gégé), `m01_radio_01` (Paulo), `m01_radio_02` (Paulo), `m01_radio_03` (Paulo), `m01_radio_04` (Paulo)

### Bloc M01-14 — ≈ 27 s, 71 mots

Scènes : radio

```text
Paulo : Les vaches ! Elles sont trois, elles broutent le bitume. Un coup de klaxon et elles décampent.
Paulo : Plus que trois minutes avant la fin de la foire !
Paulo : Sur la route : des nids-de-poule, un tracteur et, paraît-il, des vaches. Klaxonnez [H] !
Paulo : Tout est à bord ? Alors roulez doux : chaque cahot coûte une bouteille.
Paulo : Tracteur devant ! Il fait du 11 à l'heure, c'est Lepommier, il ne s'arrête jamais.
```

Identifiants : `m01_radio_05` (Paulo), `m01_radio_06` (Paulo), `m01_radio_07` (Paulo), `m01_radio_08` (Paulo), `m01_radio_09` (Paulo)

### Bloc M01-15 — ≈ 4 s, 11 mots

Scènes : répliques

```text
Ginette : Bonjour mon p'tit gars, c'est pour la bonne cause !
```

Identifiants : `m01_replique_01` (Ginette)

## M02 — Tuning du samedi soir

### Bloc M02-01 — ≈ 25 s, 62 mots

Scènes : m02_bridge

```text
Dylan : Bravo, vous avez gagné la course. Ça arrive. Mais demain, le Clos Fleuri vous coupe le son. On verra qui fait danser l'inspectrice.
Ginette : Le Clos Fleuri a loué un camion de baffles. Chez nous, on a une rallonge de vingt mètres et mon tablier de combat.
Kévin : Et le caisson de la Fusée. Il fait vibrer les verres. Surtout ceux des gendarmes.
```

Identifiants : `m02_bridge_plan1` (Dylan), `m02_bridge_plan2` (Ginette), `m02_bridge_plan3` (Kévin)

### Bloc M02-02 — ≈ 13 s, 30 mots

Scènes : m02_done, m02_failed

```text
Paulo : Verdict du jury : la Fusée est officiellement la plus bruyante du canton.
Kévin : Dylan a promis sa revanche. Dimanche, après la messe.
Paulo : La Fusée cale au feu vert. Dylan applaudit poliment.
```

Identifiants : `m02_done_plan1` (Paulo), `m02_done_plan2` (Kévin), `m02_failed_plan1` (Paulo)

### Bloc M02-03 — ≈ 19 s, 49 mots

Scènes : m02_intro

```text
Paulo : Samedi, dix-neuf heures. Dylan a défié tout le quartier : drag à vingt et une heures, sur la route de campagne.
Kévin : La Fusée a besoin de jantes, d'un pot et de néons. Beaucoup de néons.
Gégé : Chez Dugenou, on trouve de tout. Surtout ce qu'on ne cherchait pas.
```

Identifiants : `m02_intro_plan1` (Paulo), `m02_intro_plan2` (Kévin), `m02_intro_plan3` (Gégé)

### Bloc M02-04 — ≈ 13 s, 34 mots

Scènes : m02_label

```text
Inspectrice Hautefeuille : Une voiture orange qui fait un bruit d'avion, et toute la jeunesse du canton autour. Frouch a une jeunesse.
Inspectrice Hautefeuille : « Jeunesse » : tamponnée. Et je ne dirai à personne que j'ai tapé du pied.
```

Identifiants : `m02_label_plan1` (Inspectrice Hautefeuille), `m02_label_plan2` (Inspectrice Hautefeuille)

### Bloc M02-05 — ≈ 28 s, 72 mots

Scènes : m02_radio

```text
Paulo : Résultat du tuning : la Fusée de Kévin est officiellement la voiture la plus bruyante du canton. Les vitraux de l'église confirment.
Jingle : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
Paulo : Prochain rendez-vous : battle de sono contre le Clos Fleuri. Et là, mes amis, c'est votre serviteur qui pousse les potards.
Paulo : Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite !
```

Identifiants : `m02_radio_plan1` (Paulo), `m02_radio_plan2` (Jingle), `m02_radio_plan3` (Paulo), `m02_radio_plan4` (Paulo)

### Bloc M02-06 — ≈ 26 s, 65 mots

Scènes : m02_intro

```text
Kévin : La Fusée, c'est ma bête, mais là elle est pas prête pour le samedi soir.
Gégé : Dylan t'a défié ? Dylan, le fils du garagiste, avec sa Sapristi GT ?
Kévin : Quatre cents mètres. À vingt et une heures sur la piste. Il me faut des jantes, un pot, des néons…
Ginette : Et du bon goût, surtout. Je te marchande ça en deux coups de cuillère à pot.
```

Identifiants : `m02_intro_01` (Kévin), `m02_intro_02` (Gégé), `m02_intro_03` (Kévin), `m02_intro_04` (Ginette)

### Bloc M02-07 — ≈ 24 s, 61 mots

Scènes : m02_parts, m02_assembly, m02_test_drive, m02_drag

```text
Ginette : La casse Dugenou, le père Bernard, le magasin Auto Bling. Et la cour de Dylan, mais ça, c'est entre nous.
Kévin : Pas de panique, j'ai le cric. Et un bout de ficelle, au cas où. !
Kévin : Doucement devant le radar, c'est un coin à retraités. Soixante, pas un de plus !
Dylan : Alors, Kévin, ta tondeuse démarre ? !
Kévin : Elle ronronne, Dylan. Elle ronronne.
```

Identifiants : `m02_parts_01` (Ginette), `m02_assembly_01` (Kévin), `m02_test_drive_01` (Kévin), `m02_drag_01` (Dylan), `m02_drag_02` (Kévin)

### Bloc M02-08 — ≈ 27 s, 68 mots

Scènes : m02_done_win, m02_done_lose, m02_failed, m02_haggle_ok, m02_haggle_no

```text
Kévin : On a gagné ! On a gagné contre Dylan ! !
Gégé : Quel bel engin. Et dire que c'était une tondeuse.
Dylan : Retourne à la ferme, Kévin !
Kévin : La prochaine fois, c'est moi qui ris.
Kévin : Vingt et une heures, et la Fusée dort au garage. Ça m'apprendra à fouiller dans les casses.
Ginette : Tope là, père Bernard ! Et un pot pour la route ! !
Père Bernard : Pour ce prix-là, je le garde, mon pot.
```

Identifiants : `m02_done_win_01` (Kévin), `m02_done_win_02` (Gégé), `m02_done_lose_01` (Dylan), `m02_done_lose_02` (Kévin), `m02_failed_01` (Kévin), `m02_haggle_ok_01` (Ginette), `m02_haggle_no_01` (Père Bernard)

### Bloc M02-09 — ≈ 29 s, 69 mots

Scènes : m02_steal, m02_casse_bingo, m02_assembly_fail, m02_flash, m02_jury, m02_turbo_early

```text
Kévin : Les néons de Dylan ! Ils vont lui manquer, hein.
Ginette : Kévin, on ne vole pas, on emprunte.
Kévin : Des jantes quasi neuves ! Personne dans la casse, personne ne saura. !
Kévin : Elle est de travers. Un peu. Elle a un petit côté artisanal. !
Gégé : Flash ! Un radar ! Ben mon vieux, c'est la Fusée ou le TGV ? !
Ginette : Le jury délibère. Je me tiens bien droite, au cas où.
Kévin : Mon moteur ! Il a fait « pfffffff » !
```

Identifiants : `m02_steal_01` (Kévin), `m02_steal_02` (Ginette), `m02_casse_bingo_01` (Kévin), `m02_assembly_fail_01` (Kévin), `m02_flash_01` (Gégé), `m02_jury_01` (Ginette), `m02_turbo_early_01` (Kévin)

### Bloc M02-10 — ≈ 11 s, 27 mots

Scènes : m02_guide, répliques

```text
Ginette : Par ici, mon grand ! La balise te montre le chemin, moi je te suis.
Le père Bernard : Tu t'approches… mais pas assez.
Le père Bernard : Pour ce prix-là, je le garde !
```

Identifiants : `m02_guide_01` (Ginette), `m02_replique_01` (Le père Bernard), `m02_replique_02` (Le père Bernard)

## M03 — Battle de sono

### Bloc M03-01 — ≈ 30 s, 78 mots

Scènes : m03_bridge, m03_done, m03_failed

```text
Paulo : Résultat de la battle : les Pommiers l'emportent. Le Clos Fleuri promet de ne plus jamais prêter ses baffles.
Gégé : L'inspectrice aime la bonne table, paraît-il. Le Comité des fêtes organise un méchoui pour la Saint-Jean !
Ginette : Un agneau entier, une broche, du charbon. Le village va sentir bon jusqu'à Paris.
Paulo : Les Pommiers l'emportent. Les poules du Clos Fleuri applaudissent, par politesse.
Ginette : La sono est saisie. Elle sera rendue lundi, après la sieste du gendarme.
```

Identifiants : `m03_bridge_plan1` (Paulo), `m03_bridge_plan2` (Gégé), `m03_bridge_plan3` (Ginette), `m03_done_plan1` (Paulo), `m03_failed_plan1` (Ginette)

### Bloc M03-02 — ≈ 25 s, 63 mots

Scènes : m03_intro, m03_label

```text
Paulo : Battle de sono entre les Pommiers et le Clos Fleuri : trois manches, tapage nocturne tout juste toléré.
Kévin : Les enceintes sont prêtes. Les voisins, un peu moins.
Ginette : Ils osent venir avec cette musique ? Dans notre lotissement ?
Inspectrice Hautefeuille : J'ai encore les oreilles qui vibrent. Mais c'était juste. Presque juste. Frouch a de la musique.
Inspectrice Hautefeuille : « Musique » : tamponnée. Fort, le tampon, pour qu'ils l'entendent.
```

Identifiants : `m03_intro_plan1` (Paulo), `m03_intro_plan2` (Kévin), `m03_intro_plan3` (Ginette), `m03_label_plan1` (Inspectrice Hautefeuille), `m03_label_plan2` (Inspectrice Hautefeuille)

### Bloc M03-03 — ≈ 24 s, 61 mots

Scènes : m03_radio

```text
Paulo : Battle de sono gagnée ! Les poules du Clos Fleuri ont applaudi. Bon, elles applaudissent tout, mais ça compte.
Jingle : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
Paulo : Ce soir, c'est la Saint-Jean : méchoui pour huit, grand feu, et les chiens du quartier ont déjà réservé leur place.
Paulo : Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique !
```

Identifiants : `m03_radio_plan1` (Paulo), `m03_radio_plan2` (Jingle), `m03_radio_plan3` (Paulo), `m03_radio_plan4` (Paulo)

### Bloc M03-04 — ≈ 22 s, 58 mots

Scènes : m03_intro, m03_setup

```text
Gégé : Le Clos Fleuri veut nous couper le son ! Cette année, on gagne la battle de sono.
Ginette : J'ai ma rallonge de vingt mètres, et mon tablier de combat.
Kévin : Moi j'ai le caisson de la Fusée. Il fait vibrer les verres, c'est dire.
Gégé : Un caisson, une rallonge, un groupe électrogène. Rien d'autre, pas de baguette magique.
```

Identifiants : `m03_intro_01` (Gégé), `m03_intro_02` (Ginette), `m03_intro_03` (Kévin), `m03_setup_01` (Gégé)

### Bloc M03-05 — ≈ 28 s, 69 mots

Scènes : m03_round, m03_done_win, m03_done_lose

```text
Gégé : Allez les jeunes, on balance la musette ! Les anciens suivent, les jeunes aussi, si on est bons. BOUM BOUM
Gégé : Écoute bien : tu montes sur la scène, puis tu tapes la flèche pile quand elle touche la ligne.
Ginette : Et tu restes près de la sono, sinon personne n'entend !
Gégé : Le Clos Fleuri range ses enceintes ! Victoire pour le lotissement des Pommiers ! !
Ginette : Ils nous ont eus. Mais on a bien rigolé.
```

Identifiants : `m03_round_01` (Gégé), `m03_round_02` (Gégé), `m03_round_03` (Ginette), `m03_done_win_01` (Gégé), `m03_done_lose_01` (Ginette)

### Bloc M03-06 — ≈ 22 s, 53 mots

Scènes : m03_failed_seized, m03_failed_late, m03_sabotage_blocked, m03_sabotage_hit, m03_lemoine

```text
Gendarme : Je saisis la sono. Au nom de la tranquillité, de la loi et de la sieste. !
Gégé : Trop tard. La nuit est tombée, pas la sono.
Ginette : Pas touche à ma rallonge ! !
Kévin : C'est quoi, cette fausse note ? On dirait un accordéon qui se rhume. !
Lemoine : Il est dix heures du soir ! Les gens normaux dorment ! !
```

Identifiants : `m03_failed_seized_01` (Gendarme), `m03_failed_late_01` (Gégé), `m03_sabotage_blocked_01` (Ginette), `m03_sabotage_hit_01` (Kévin), `m03_lemoine_01` (Lemoine)

### Bloc M03-07 — ≈ 18 s, 46 mots

Scènes : m03_police, m03_guide, répliques

```text
Gendarme : On nous a signalé du bruit. Beaucoup de bruit. Une sono très… musette.
Gégé : Un barbecue, monsieur le gendarme ? Les merguez sont bien chaudes.
Kévin : La balise, là-bas ! Je te montre, mais c'est toi le DJ.
Personne : C'est bien chez vous que ça fait du bruit !
```

Identifiants : `m03_police_01` (Gendarme), `m03_police_02` (Gégé), `m03_guide_01` (Kévin), `m03_replique_01` (Personne)

## M04 — Le méchoui de la Saint-Jean

### Bloc M04-01 — ≈ 29 s, 77 mots

Scènes : m04_bridge, m04_done

```text
Mémé Odette : Votre méchoui sentait si bon que mes vaches ont voulu goûter. J'ai laissé la barrière ouverte une minute, mon p'tit. Une minute.
Ginette : Huit vaches dans le pré avant l'aube. L'inspectrice adore la campagne, tant que la campagne reste de l'autre côté de la barrière.
Kévin : Je les garde en rêve. Vous, rabattez-les en vrai.
Gégé : Quatre tables servies et pas un gigot volé. Un record cantonal.
Paulo : Les flammes montent, les chiens dorment enfin.
```

Identifiants : `m04_bridge_plan1` (Mémé Odette), `m04_bridge_plan2` (Ginette), `m04_bridge_plan3` (Kévin), `m04_done_plan1` (Gégé), `m04_done_plan2` (Paulo)

### Bloc M04-02 — ≈ 19 s, 51 mots

Scènes : m04_failed, m04_intro

```text
Gégé : Le méchoui est… très croustillant. On dira que c'est voulu.
Paulo : Saint-Jean : méchoui géant sur la place. L'agneau est à la ferme, le charbon chez Lebrun-Dupré.
Gégé : Ça sent déjà bon. Surtout, ne rien laisser brûler.
Ginette : Et le bûcher, on l'allume à la fin. À la fin, Gégé.
```

Identifiants : `m04_failed_plan1` (Gégé), `m04_intro_plan1` (Paulo), `m04_intro_plan2` (Gégé), `m04_intro_plan3` (Ginette)

### Bloc M04-03 — ≈ 12 s, 28 mots

Scènes : m04_label

```text
Inspectrice Hautefeuille : Huit assiettes servies, et même les chiens sont repartis contents. On mange bien, ici.
Inspectrice Hautefeuille : « Table » : tamponnée. Il y a un peu de sauce sur la case, tant pis.
```

Identifiants : `m04_label_plan1` (Inspectrice Hautefeuille), `m04_label_plan2` (Inspectrice Hautefeuille)

### Bloc M04-04 — ≈ 24 s, 60 mots

Scènes : m04_radio

```text
Paulo : Méchoui servi, feu allumé, pas un gigot volé. Les chiens du quartier dorment, le ventre plein de déception.
Jingle : ♪ « Radio Pommiers… la radio qui a du jus ! »
Paulo : Demain à l'aube, alerte : la barrière de Mémé Odette est restée ouverte. Huit vaches normandes visitent le village.
Paulo : Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique !
```

Identifiants : `m04_radio_plan1` (Paulo), `m04_radio_plan2` (Jingle), `m04_radio_plan3` (Paulo), `m04_radio_plan4` (Paulo)

### Bloc M04-05 — ≈ 26 s, 67 mots

Scènes : m04_intro, m04_gather

```text
Gégé : Le Comité des fêtes veut un méchoui pour la Saint-Jean. Huit convives, un agneau, pas un de raté.
Ginette : Moi je sers. Ma serviette sur le bras, et le sourire jusqu'aux oreilles.
Kévin : Moi je garde le feu des chiens. Enfin, les chiens du feu. Enfin, vous voyez.
Gégé : L'agneau à la ferme, la broche chez moi, le charbon chez Lebrun-Dupré. Rien que de très simple.
```

Identifiants : `m04_intro_01` (Gégé), `m04_intro_02` (Ginette), `m04_intro_03` (Kévin), `m04_gather_01` (Gégé)

### Bloc M04-06 — ≈ 29 s, 71 mots

Scènes : m04_fire, m04_serve, m04_bonfire, m04_done, m04_failed_burnt, m04_failed_late, m04_dog_comes

```text
Gégé : Le secret, c'est la braise. Ni trop chaude, ni trop froide. Comme un bon café.
Ginette : À table ! À table, mesdames et messieurs, c'est tout chaud ! !
Gégé : Et maintenant, le bûcher ! Un grand feu pour saluer l'été !
Ginette : Quel méchoui ! Même Mémé Odette a demandé du rab. ! PSCHIIIT
Gégé : Il est… noir. Noir comme mon chapeau.
Ginette : Trop tard. Les invités ont pris des sandwichs.
Kévin : Un chien ! Il a flairé l'agneau ! OUAF !
```

Identifiants : `m04_fire_01` (Gégé), `m04_serve_01` (Ginette), `m04_bonfire_01` (Gégé), `m04_done_01` (Ginette), `m04_failed_burnt_01` (Gégé), `m04_failed_late_01` (Ginette), `m04_dog_comes_01` (Kévin)

### Bloc M04-07 — ≈ 11 s, 27 mots

Scènes : m04_dog_shooed, m04_dog_stole, m04_guide

```text
Kévin : Fous le camp, saucisson ! !
Gégé : Mon gigot ! Il s'est enfui avec mon gigot ! !
Gégé : Suis la balise, je marche devant. Le méchoui, c'est toi qui le fais !
```

Identifiants : `m04_dog_shooed_01` (Kévin), `m04_dog_stole_01` (Gégé), `m04_guide_01` (Gégé)

## M05 — Les vaches sont de sortie

### Bloc M05-01 — ≈ 28 s, 71 mots

Scènes : m05_bridge, m05_done

```text
Mémé Odette : Merci, les enfants. En remerciement, voilà un camembert qui marche tout seul. Ne le laissez pas près de l'inspectrice.
Ginette : Pour le banquet d'accueil, il faut des courses. Le Panier de Frouch ouvre à huit heures, avec Josette et sa file.
Gégé : À deux à l'heure, sans courir. Comme Mme Hubert qui cause devant les yaourts.
Mémé Odette : Les huit sont rentrées ! Tiens, un fromage. Il sent fort, mais il est bon.
```

Identifiants : `m05_bridge_plan1` (Mémé Odette), `m05_bridge_plan2` (Ginette), `m05_bridge_plan3` (Gégé), `m05_done_plan1` (Mémé Odette)

### Bloc M05-02 — ≈ 19 s, 47 mots

Scènes : m05_failed, m05_intro

```text
Mémé Odette : Elles ont préféré la liberté. On les reverra à la fête de la pomme.
Paulo : Alerte à Frouch : huit vaches se sont fait la malle pendant la nuit.
Mémé Odette : Ma barrière était ouverte ! Elles sont parties prendre l'air.
Kévin : Huit vaches, un sifflet et du courage. On y va.
```

Identifiants : `m05_failed_plan1` (Mémé Odette), `m05_intro_plan1` (Paulo), `m05_intro_plan2` (Mémé Odette), `m05_intro_plan3` (Kévin)

### Bloc M05-03 — ≈ 12 s, 30 mots

Scènes : m05_label

```text
Inspectrice Hautefeuille : Huit vaches rentrées avant le lever du jour. Même la grosse, Marguerite, qui avait l'air très décidée.
Inspectrice Hautefeuille : « Campagne » : tamponnée. Un peu de bouse sur le carnet : ça fait authentique.
```

Identifiants : `m05_label_plan1` (Inspectrice Hautefeuille), `m05_label_plan2` (Inspectrice Hautefeuille)

### Bloc M05-04 — ≈ 28 s, 69 mots

Scènes : m05_radio

```text
Paulo : Les huit vaches sont rentrées avant le laitier. Mémé Odette distribue du fromage. Il sent fort, mais il est bon.
Jingle : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
Paulo : Demain, huit heures, ouverture du Panier de Frouch. Six articles, un cabas à roulettes et des clients pressés. Courage.
Paulo : La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque !
```

Identifiants : `m05_radio_plan1` (Paulo), `m05_radio_plan2` (Jingle), `m05_radio_plan3` (Paulo), `m05_radio_plan4` (Paulo)

### Bloc M05-05 — ≈ 27 s, 65 mots

Scènes : m05_intro, m05_herd, m05_gate

```text
Ginette : Mémé Odette a laissé la barrière ouverte. Huit vaches se baladent dans le pré.
Kévin : Huit ! Elles sont au moins quarante dans mon rêve.
Gégé : Tu rêves toujours de vaches ? Allez, rabats-moi ça avant le laitier.
Ginette : Elles vous fuient si vous courez dessus. Placez-vous derrière elles, et sifflez ! !
Marguerite : Meuuuh. (Je ne rentre pas.) !
Gégé : Fermez la barrière, que Mémé Odette ne nous cherche pas des noises.
```

Identifiants : `m05_intro_01` (Ginette), `m05_intro_02` (Kévin), `m05_intro_03` (Gégé), `m05_herd_01` (Ginette), `m05_herd_02` (Marguerite), `m05_gate_01` (Gégé)

### Bloc M05-06 — ≈ 13 s, 35 mots

Scènes : m05_done, m05_cow_in, m05_guide

```text
Ginette : Toutes rentrées, jusqu'à Marguerite ! Quel troupeau, mes amis. !
Kévin : Une de plus à l'abri. Et elle n'a même pas dit merci.
Ginette : Les vaches sont de ce côté ! Place-toi derrière elles et siffle.
```

Identifiants : `m05_done_01` (Ginette), `m05_cow_in_01` (Kévin), `m05_guide_01` (Ginette)

## M06 — Les courses de 8 h

### Bloc M06-01 — ≈ 27 s, 65 mots

Scènes : m06_bridge, m06_done, m06_failed

```text
Josette : Courses faites, caddie plein. Dites à Gégé que la caisse dix reste ouverte pour les héros du banquet.
Gégé : Pour fêter ça, ma cuvée spéciale de jus de pomme. Un petit verre, juste pour goûter, hein !
Ginette : Moi, je garde la clé de secours. On ne sait jamais.
Paulo : Courses faites, caddie plein, il est presque midi. C'est la gloire.
Ginette : Le magasin ferme. Le frigo attendra demain.
```

Identifiants : `m06_bridge_plan1` (Josette), `m06_bridge_plan2` (Gégé), `m06_bridge_plan3` (Ginette), `m06_done_plan1` (Paulo), `m06_failed_plan1` (Ginette)

### Bloc M06-02 — ≈ 26 s, 69 mots

Scènes : m06_intro, m06_label

```text
Paulo : Huit heures pile : l'heure des courses… et des anciens qui ont tout leur temps.
Ginette : Le caddie à deux à l'heure, la liste à rallonge, et la caisse un fermée. Comme d'habitude.
Gégé : On ne double pas Mme Hubert. On l'attend, avec le sourire.
Inspectrice Hautefeuille : Six articles à deux kilomètres-heure, et personne n'a klaxonné. Le troisième âge est vivant.
Inspectrice Hautefeuille : « Troisième âge » : tamponnée. Plus que deux cases.
```

Identifiants : `m06_intro_plan1` (Paulo), `m06_intro_plan2` (Ginette), `m06_intro_plan3` (Gégé), `m06_label_plan1` (Inspectrice Hautefeuille), `m06_label_plan2` (Inspectrice Hautefeuille)

### Bloc M06-03 — ≈ 26 s, 67 mots

Scènes : m06_radio

```text
Paulo : Courses faites, cabas plein, il est presque midi. Au Panier de Frouch, on parle déjà d'une plaque commémorative.
Jingle : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
Paulo : Mercredi, fête de la pomme, et le jus maison de Tonton Gégé est… vif. Je n'en dis pas plus. Les toilettes non plus.
Paulo : C'était Paulo, sur Radio Pommiers. Ne touchez pas au bouton, il est collé de toute façon !
```

Identifiants : `m06_radio_plan1` (Paulo), `m06_radio_plan2` (Jingle), `m06_radio_plan3` (Paulo), `m06_radio_plan4` (Paulo)

### Bloc M06-04 — ≈ 26 s, 70 mots

Scènes : m06_intro, m06_shop

```text
Josette : Bonjour ! C'est ouvert, madame ! Prenez votre temps, on a toute la matinée. !
Vous : J'ai ma liste, mon cabas, et mes lunettes de près. Je ne me presse pas.
Gégé : Ginette papote déjà avec Mme Hubert, moi je prends le cidre et les palets. À deux à l'heure, c'est du sport !
Josette : N'oubliez pas, c'est à droite pour le camembert, à gauche pour la litière. Ou l'inverse.
```

Identifiants : `m06_intro_01` (Josette), `m06_intro_02` (Vous), `m06_intro_03` (Gégé), `m06_shop_01` (Josette)

### Bloc M06-05 — ≈ 29 s, 72 mots

Scènes : m06_pay, m06_exit, m06_done, m06_failed_evicted, m06_failed_late, m06_incident

```text
Josette : Alors, ça fait dix-sept euros quarante-trois. Vous avez la monnaie ?
Vous : Attendez, je dois avoir ça au fond du sac… !
Josette : Merci, à demain ! Et bonne journée, madame !
Vous : Voilà, le cabas est plein. Quelle matinée ! !
Lebrun : Madame, je vous raccompagne gentiment. Revenez à dix heures, il y aura moins de monde.
Josette : Nous fermons pour la pause de midi, madame. Revenez cet après-midi.
Client pressé : Dites donc, vous allez bouger ?! J'ai un train, moi ! !
```

Identifiants : `m06_pay_01` (Josette), `m06_pay_02` (Vous), `m06_exit_01` (Josette), `m06_done_01` (Vous), `m06_failed_evicted_01` (Lebrun), `m06_failed_late_01` (Josette), `m06_incident_01` (Client pressé)

### Bloc M06-06 — ≈ 24 s, 64 mots

Scènes : m06_pass, m06_coin_fail, m06_hubert, m06_chat_cut, m06_item

```text
Vous : Après vous, je vous en prie. Moi, j'ai le temps. !
Client pressé : Merci, madame. Vraiment.
Vous : Pas cette pièce-là… celle-là… ah, non. ?
Josette : Prenez votre temps, madame.
Mme Hubert : Ah, mais c'est vous ! Alors, ma hanche, figurez-vous qu'hier…
Vous : Bon, faut que j'y aille, Mme Hubert, mon camembert m'attend.
Mme Hubert : Elle est toujours pressée, celle-là…
Vous : Sans conservateurs, sans colorants, sans prise de tête.
```

Identifiants : `m06_pass_01` (Vous), `m06_pass_02` (Client pressé), `m06_coin_fail_01` (Vous), `m06_coin_fail_02` (Josette), `m06_hubert_01` (Mme Hubert), `m06_chat_cut_01` (Vous), `m06_chat_cut_02` (Mme Hubert), `m06_item_01` (Vous)

### Bloc M06-07 — ≈ 14 s, 35 mots

Scènes : m06_guide, répliques

```text
Gégé : Tout doux : la balise te dit où aller, et on y va à deux à l'heure !
Mme Hubert : Ah, mais c'est vous ! Je vous raconte pour ma hanche…
Pièce : Voilà, voilà.
Un : Dites donc, vous allez bouger ?!
```

Identifiants : `m06_guide_01` (Gégé), `m06_replique_01` (Mme Hubert), `m06_replique_02` (Pièce), `m06_replique_03` (Un)

## M07 — Le jus de pomme de Tonton Gégé

### Bloc M07-01 — ≈ 24 s, 61 mots

Scènes : m07_bridge, m07_done

```text
Vous : Porte refermée, dignité sauve. Il paraît que la radio a une nouvelle.
Paulo : Flash : le Train des Vacances de 17 h 42 est annoncé, Parisiens à bord… et l'inspectrice Hautefeuille. Les oies de Mémé Odette ont un projet.
Mémé Odette : Elles ont décidé de faire grève. À la gare, mes p'tits, tout de suite.
Gégé : Porte refermée, grand soupir. La dignité est sauve.
```

Identifiants : `m07_bridge_plan1` (Vous), `m07_bridge_plan2` (Paulo), `m07_bridge_plan3` (Mémé Odette), `m07_done_plan1` (Gégé)

### Bloc M07-02 — ≈ 30 s, 75 mots

Scènes : m07_failed, m07_intro

```text
Paulo : Et ce fut un grand « PRRRT ». On fera comme si de rien n'était. Le voisin a tout vu.
Paulo : Fête de la pomme, seize heures. Le jus de Tonton Gégé est… un peu vif.
Gégé : Goûte donc ! Il fermente doucement depuis mars.
Paulo : Les toilettes publiques, là. Premier réflexe : y aller. Sauf que tout le village a goûté le même jus…
Paulo : Et si c'est la queue, direction chez vous, là-bas, tout au bout. Bonne chance.
```

Identifiants : `m07_failed_plan1` (Paulo), `m07_intro_plan1` (Paulo), `m07_intro_plan2` (Gégé), `m07_intro_plan3` (Paulo), `m07_intro_plan4` (Paulo)

### Bloc M07-03 — ≈ 9 s, 22 mots

Scènes : m07_label

```text
Inspectrice Hautefeuille : Nous ne noterons pas les détails. Disons que la convivialité a été… pressante.
Inspectrice Hautefeuille : « Convivialité » : tamponnée. Je me lave les mains d'abord.
```

Identifiants : `m07_label_plan1` (Inspectrice Hautefeuille), `m07_label_plan2` (Inspectrice Hautefeuille)

### Bloc M07-04 — ≈ 26 s, 64 mots

Scènes : m07_radio

```text
Paulo : Tonton Gégé a atteint les toilettes à temps. La dignité du village est sauve. Le jus de pomme, lui, reste en observation.
Jingle : ♪ « Radio Pommiers… la radio qui a du jus ! »
Paulo : Vendredi, le Train des Vacances ramène les Parisiens. Et les oies de Mémé Odette ont préparé un comité d'accueil.
Paulo : Restez sur la fréquence qui sent la pomme. On se retrouve après le disque !
```

Identifiants : `m07_radio_plan1` (Paulo), `m07_radio_plan2` (Jingle), `m07_radio_plan3` (Paulo), `m07_radio_plan4` (Paulo)

### Bloc M07-05 — ≈ 22 s, 59 mots

Scènes : m07_intro

```text
Gégé : Un petit verre de mon jus de pomme, mon p'tit ? Cuvée spéciale, un peu… vive.
Vous : Merci, c'est très bon. Ça pique un peu. Ça gargouille, aussi. !
Gégé : Ah ben ça, c'est qu'il travaille ! Cours aux toilettes publiques, tiens. Vite. Et sinon, chez toi.
Ginette : Je file ouvrir ta porte. J'ai la clé de secours, comme toujours.
```

Identifiants : `m07_intro_01` (Gégé), `m07_intro_02` (Vous), `m07_intro_03` (Gégé), `m07_intro_04` (Ginette)

### Bloc M07-06 — ≈ 29 s, 71 mots

Scènes : m07_run, m07_done_home, m07_done_wc, m07_failed_accident

```text
Vous : Les toilettes publiques, tout de suite. Tenir, tenir, tenir.
Gégé : Serre, mon gars, serre ! Mais pas trop longtemps, les muscles, ça se fatigue !
Vous : AAAAAH. Voilà. La vie est belle. !
Ginette : Eh ben dis donc, tu l'as échappé belle.
Vous : Les toilettes publiques… Pas très glorieux, mais je suis sauvé. !
Ginette : L'essentiel, c'est la dignité.
Gégé : Ben… je t'avais dit que mon jus était vif. !
Vous : On ne parle plus jamais de cette journée.
```

Identifiants : `m07_run_01` (Vous), `m07_run_02` (Gégé), `m07_done_home_01` (Vous), `m07_done_home_02` (Ginette), `m07_done_wc_01` (Vous), `m07_done_wc_02` (Ginette), `m07_failed_accident_01` (Gégé), `m07_failed_accident_02` (Vous)

### Bloc M07-07 — ≈ 23 s, 58 mots

Scènes : m07_failed_late, m07_spasm, m07_clench, m07_released, m07_hubert

```text
Gégé : Trop tard, mon garçon. La nuit est tombée sur ton ventre.
Vous : Aïe ! Une crampe ! Ne pas lâcher, ne pas lâcher… !
Vous : Les fesses serrées, les genoux en dedans. Marche de crabe.
Vous : Mes muscles ! Ils lâchent ! Pas maintenant ! !
Mme Hubert : Ah, mais c'est vous ! Alors, ma hanche, figurez-vous qu'hier…
Vous : Mme Hubert, c'est que… je suis un peu pressé.
```

Identifiants : `m07_failed_late_01` (Gégé), `m07_spasm_01` (Vous), `m07_clench_01` (Vous), `m07_released_01` (Vous), `m07_hubert_01` (Mme Hubert), `m07_hubert_02` (Vous)

### Bloc M07-08 — ≈ 25 s, 61 mots

Scènes : m07_hubert_diverted, m07_dog, m07_queue, m07_wc_full

```text
Kévin : Ma tante, vous avez vu mon fanion ? Il est très grand !
Mme Hubert : Ah, ça, mon garçon, le fanion…
Vous : Ouaf ?! Mon cœur ! Et le reste ! OUAF !
Client : Occupé ! Il y en a pour un moment ! TOC !
Client : Ma p'tite dame, y'a la queue depuis midi ! Tout le monde a goûté le jus de Gégé ! !
Vous : Ah non, non, non… Chez moi, alors. Courir. Serrer.
```

Identifiants : `m07_hubert_diverted_01` (Kévin), `m07_hubert_diverted_02` (Mme Hubert), `m07_dog_01` (Vous), `m07_queue_01` (Client), `m07_wc_full_01` (Client), `m07_wc_full_02` (Vous)

### Bloc M07-09 — ≈ 25 s, 62 mots

Scènes : m07_door_locked, m07_door_open, m07_guide, répliques

```text
Vous : La porte est fermée à clé ! Où est la clé ? Sous le pot de fleurs, peut-être !
Ginette : La porte est ouverte ! Cours, cours, cours ! !
Ginette : Vite, vite, par là ! Moi je suis derrière, je ne te lâche pas.
Ginette : J'ai la clé !
Kévin : Dites donc, ma tante, vous avez vu mon fanion ?
Mme Hubert : Ah, mais c'est vous ! Je vous raconte pour ma hanche…
Toilettes : Occupé !
```

Identifiants : `m07_door_locked_01` (Vous), `m07_door_open_01` (Ginette), `m07_guide_01` (Ginette), `m07_replique_01` (Ginette), `m07_replique_02` (Kévin), `m07_replique_03` (Mme Hubert), `m07_replique_04` (Toilettes)

## M08 — Les oies font grève

### Bloc M08-01 — ≈ 28 s, 75 mots

Scènes : m08_done, m08_epilogue

```text
Parisien : Pourquoi on s'arrête avant la gare ? Ah. Un comité d'accueil. Avec des plumes. Et un très bon sens de l'organisation.
Parisienne : Ce sont les oies les plus élégantes que j'aie jamais vues. On reste, finalement.
Paulo : Le Train des Vacances est à l'arrêt. Les vacances commencent ici.
Inspectrice Hautefeuille : Un train arrêté par des oies, un village qui court sur les quais… C'est le comité d'accueil le plus étonnant de ma carrière.
```

Identifiants : `m08_done_plan1` (Parisien), `m08_done_plan2` (Parisienne), `m08_done_plan3` (Paulo), `m08_epilogue_plan1` (Inspectrice Hautefeuille)

### Bloc M08-02 — ≈ 29 s, 78 mots

Scènes : m08_epilogue, m08_failed

```text
Inspectrice Hautefeuille : Calva, drag, sono, méchoui, vaches, caddies, jus de pomme : c'est un peu n'importe quoi. Frouch City, vous obtenez le Label. À l'unanimité des oies.
Gégé : Et maintenant, tout le monde à table ! Les Parisiens aussi, il y a du camembert qui marche tout seul.
Paulo : Fin de la première saison sur Radio Pommiers. Restez à l'écoute : l'hiver arrive, et le calva n'attend pas.
Mémé Odette : Il est passé. Les oies ont boudé jusqu'à l'apéro.
```

Identifiants : `m08_epilogue_plan2` (Inspectrice Hautefeuille), `m08_epilogue_plan3` (Gégé), `m08_epilogue_plan4` (Paulo), `m08_failed_plan1` (Mémé Odette)

### Bloc M08-03 — ≈ 27 s, 74 mots

Scènes : m08_intro

```text
Paulo : Vendredi, dix-sept heures : le Train des Vacances ramène les Parisiens. Les oies de Mémé Odette ont un projet.
Mémé Odette : Mes oies font grève, mon p'tit. Et c'est toi qui les mènes.
Gégé : La gare du Pays de Frouch : trois quais imaginaires et un seul vrai. Le train s'y arrête rarement. Aujourd'hui, il n'aura pas le choix.
Gégé : Dix-sept heures quarante-deux, au passage à niveau. Pas une minute de retard.
```

Identifiants : `m08_intro_plan1` (Paulo), `m08_intro_plan2` (Mémé Odette), `m08_intro_plan3` (Gégé), `m08_intro_plan4` (Gégé)

### Bloc M08-04 — ≈ 12 s, 28 mots

Scènes : m08_label

```text
Inspectrice Hautefeuille : Un train arrêté par des oies, tout le village sur les quais. Il me reste un tampon. Un seul.
Inspectrice Hautefeuille : « Accueil » : tamponnée. Huit sur huit. Le carnet est plein.
```

Identifiants : `m08_label_plan1` (Inspectrice Hautefeuille), `m08_label_plan2` (Inspectrice Hautefeuille)

### Bloc M08-05 — ≈ 27 s, 69 mots

Scènes : m08_radio

```text
Paulo : Les oies ont tenu la gare ! Les Parisiens ont trouvé ça élégant, ils restent. On ne sait pas encore si c'est une bonne nouvelle.
Jingle : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
Paulo : Avis de tempête : des Bretons en ciré jaune approchent, armés de beurre salé. Sortez les camemberts.
Paulo : Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite !
```

Identifiants : `m08_radio_plan1` (Paulo), `m08_radio_plan2` (Jingle), `m08_radio_plan3` (Paulo), `m08_radio_plan4` (Paulo)

### Bloc M08-06 — ≈ 20 s, 54 mots

Scènes : m08_intro

```text
Mémé Odette : Mes oies ont décidé de faire grève, mon p'tit. Contre le train de dix-sept heures quarante-deux.
Gégé : Elles ont raison : ces Parisiens arrivent toujours en retard pour les vendanges et en avance pour la sieste.
Mémé Odette : Tu es l'oie meneuse. Un « HONK ! » et elles te suivent. Deux « HONK ! » et elles tiennent bon. !
```

Identifiants : `m08_intro_01` (Mémé Odette), `m08_intro_02` (Gégé), `m08_intro_03` (Mémé Odette)

### Bloc M08-07 — ≈ 29 s, 76 mots

Scènes : m08_gather, m08_block, m08_honk_recruit

```text
Ginette : Approche-toi de la mare et crie ! Celles qui t'entendent te suivront en file. !
Kévin : Il faut en emmener au moins cinq. Dix, c'est la médaille d'or. Douze, c'est Mémé Odette qui pleure.
Paulo : Ici Radio Pommiers : le Train des Vacances approche du passage à niveau. Prévoyez des oies.
Ginette : Installez-les sur la voie, bien alignées. Et ne bougez plus, mesdames !
Kévin : Ça marche : elles te suivent en file indienne. Enfin, en file oie-ienne. !
```

Identifiants : `m08_gather_01` (Ginette), `m08_gather_02` (Kévin), `m08_block_01` (Paulo), `m08_block_02` (Ginette), `m08_honk_recruit_01` (Kévin)

### Bloc M08-08 — ≈ 27 s, 68 mots

Scènes : m08_train_stops, m08_master, m08_done

```text
Parisien : Euh… Il y a des oies sur la voie. Beaucoup d'oies. Une oie nous regarde.
Gégé : Tenez bon ! Il y a la sécurité, le train freine toujours. Vous ne risquez rien, mes chéries. POUUUT !
Garde-barrière : Hé ! Ouste ! Pas sur ma voie ! C'est une voie ferrée, pas une mare !
Ginette : Fais-lui un grand « HONK ! » dans les oreilles. Il adore ça. !
Mémé Odette : Les oies ont gagné ! Et toi aussi, ma grande.
```

Identifiants : `m08_train_stops_01` (Parisien), `m08_train_stops_02` (Gégé), `m08_master_01` (Garde-barrière), `m08_master_02` (Ginette), `m08_done_01` (Mémé Odette)

### Bloc M08-09 — ≈ 27 s, 68 mots

Scènes : m08_done_win, m08_done_lose, m08_failed

```text
Parisienne : Ce sont les oies les plus élégantes que j'aie jamais vues. On reste, finalement.
Parisien : Ça sent bon la pomme et le foin. Quelqu'un a un pique-nique ?
Gégé : On a même du calva pour les nerfs.
Garde-barrière : Elles ne tiennent pas longtemps, vos oies. Le train repartira à la première sieste.
Parisien : On a vu des oies à la fenêtre. Ce n'était pas les vacances que je pensais.
```

Identifiants : `m08_done_win_01` (Parisienne), `m08_done_win_02` (Parisien), `m08_done_win_03` (Gégé), `m08_done_lose_01` (Garde-barrière), `m08_failed_01` (Parisien)

### Bloc M08-10 — ≈ 8 s, 22 mots

Scènes : m08_failed_lose, m08_guide

```text
Mémé Odette : Il est passé… Les oies ont boudé jusqu'à l'apéro.
Kévin : HONK ! La mare, c'est par là : je te suis, meneuse !
```

Identifiants : `m08_failed_lose_01` (Mémé Odette), `m08_guide_01` (Kévin)

## M09 — Le siège des Bretons

### Bloc M09-01 — ≈ 20 s, 48 mots

Scènes : m09_done, m09_epilogue, m09_failed

```text
Ginette : Le village est sauvé. Il sent fort, mais il est sauvé.
Inspectrice Hautefeuille : Des cirés jaunes qui fuient dans la brume verte… Je note : Frouch défend son patrimoine.
Paulo : Merci à tous. Saison 2 : on a gardé quelques camemberts pour la suite.
Tonton Gégé : Tout est beurré. On nettoiera demain. Au savon noir.
```

Identifiants : `m09_done_plan1` (Ginette), `m09_epilogue_plan1` (Inspectrice Hautefeuille), `m09_epilogue_plan2` (Paulo), `m09_failed_plan1` (Tonton Gégé)

### Bloc M09-02 — ≈ 20 s, 50 mots

Scènes : m09_intro

```text
Paulo : Ici Paulo : des cirés jaunes sur la plage ! Les Bretons débarquent, et ils ont apporté du beurre salé.
Tonton Gégé : La catapulte de la Saint-Camembert. Elle n'a pas servi depuis le méchoui de 87.
Ginette : Dix camemberts bien faits dans le panier, et on les renvoie chez eux. Courez, ça glisse !
```

Identifiants : `m09_intro_plan1` (Paulo), `m09_intro_plan2` (Tonton Gégé), `m09_intro_plan3` (Ginette)

### Bloc M09-03 — ≈ 13 s, 33 mots

Scènes : m09_launch

```text
Kévin : Dix sur dix. Tout le monde derrière moi… feu !
Breton : Mille sabords ! C'est du camembert d'avant-guerre, ça pique les yeux !
Paulo : Les Bretons rentrent chez eux sous la pluie, en toussant jaune.
```

Identifiants : `m09_launch_plan1` (Kévin), `m09_launch_plan3` (Breton), `m09_launch_plan4` (Paulo)

### Bloc M09-04 — ≈ 25 s, 64 mots

Scènes : m09_radio

```text
Paulo : Le village a tenu le siège ! Ça sent le camembert jusqu'à la mer, mais Frouch est libre. Kenavo, les amis !
Jingle : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
Paulo : Prochain rendez-vous : la foire aux fromages. La fromagerie est en panne de froid et un espion breton rôde. Ça va couler.
Paulo : Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique !
```

Identifiants : `m09_radio_plan1` (Paulo), `m09_radio_plan2` (Jingle), `m09_radio_plan3` (Paulo), `m09_radio_plan4` (Paulo)

### Bloc M09-05 — ≈ 28 s, 68 mots

Scènes : m09_intro, m09_defend, m09_take

```text
Paulo : Alerte météo : averse de Bretons, avec risque de beurre salé.
Gégé : Ils visent les façades ! Ginette, le camembert ! Kévin, la catapulte !
Ginette : Dix camemberts, et ça ne plaisante plus. Attention aux flaques de beurre, ça glisse.
Kévin : Un camembert à l'étal, un camembert dans la catapulte. Pas de réclamation !
Breton : Kénavo, les Normands ! Voilà du demi-sel pour vos volets ! !
Ginette : Un bon camembert, coulant à cœur. Ne le serrez pas trop !
```

Identifiants : `m09_intro_01` (Paulo), `m09_intro_02` (Gégé), `m09_intro_03` (Ginette), `m09_defend_01` (Kévin), `m09_defend_02` (Breton), `m09_take_01` (Ginette)

### Bloc M09-06 — ≈ 26 s, 63 mots

Scènes : m09_load, m09_butter, m09_slick, m09_half, m09_launch

```text
Kévin : Dans le godet ! Il en reste, il en reste.
Gégé : Encore une façade au beurre salé ! Ils n'ont pas honte. !
Paulo : Flaque de beurre à gauche, flaque de beurre à droite : le sol patine ! !
Gégé : La moitié ! Les Bretons commencent à sentir le gruyère… enfin, le camembert.
Kévin : Tout le monde derrière moi. Visez les cirés jaunes ! !
Breton : Aaah ! Ça sent le pied de géant ! Repli, repli ! !
```

Identifiants : `m09_load_01` (Kévin), `m09_butter_01` (Gégé), `m09_slick_01` (Paulo), `m09_half_01` (Gégé), `m09_launch_01` (Kévin), `m09_launch_02` (Breton)

### Bloc M09-07 — ≈ 15 s, 38 mots

Scènes : m09_done, m09_failed, m09_guide

```text
Ginette : Fumée verte, fumée jaune, et plus un Breton en vue. Frouch est sauvée !
Gégé : Tout est beurré ! Les volets collent, les poules aussi. On nettoiera demain.
Ginette : Les étals de camembert sont de ce côté ! Puis la catapulte, là-bas.
```

Identifiants : `m09_done_01` (Ginette), `m09_failed_01` (Gégé), `m09_guide_01` (Ginette)

## M10 — La foire aux fromages

### Bloc M10-01 — ≈ 17 s, 42 mots

Scènes : m10_done, m10_failed

```text
Josette : Cœur coulant, croûte fleurie : première place pour Gégé !
Gégé : Je ne le dis pas souvent, mais là, j'ai mérité ma tartine.
Josette : Ce jury est mou, comme les camemberts. Recommençons demain.
Gégé : Un camembert ne se bouscule pas. J'aurais dû prendre la brouette.
```

Identifiants : `m10_done_plan1` (Josette), `m10_done_plan2` (Gégé), `m10_failed_plan1` (Josette), `m10_failed_plan2` (Gégé)

### Bloc M10-02 — ≈ 16 s, 40 mots

Scènes : m10_intro

```text
Gégé : Un camembert, c'est comme un secret : plus on le secoue, plus ça se répand.
Le speaker du stade : La foire aux fromages ouvre dans quatre minutes. Le jury a faim.
Ginette : Regarde, là-bas, un ciré jaune. Les Bretons nous ont envoyé un espion.
```

Identifiants : `m10_intro_plan1` (Gégé), `m10_intro_plan2` (Le speaker du stade), `m10_intro_plan3` (Ginette)

### Bloc M10-03 — ≈ 26 s, 65 mots

Scènes : m10_radio

```text
Paulo : Premier prix pour le camembert de Gégé ! Cœur coulant, croûte fleurie. L'espion breton repart avec la recette… de la tartine.
Jingle : ♪ « Radio Pommiers… la radio qui a du jus ! »
Paulo : Ensuite, course de tracteurs : on gagne à la précision, pas à la vitesse. Dylan, lui, a monté un turbo à purin.
Paulo : Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique !
```

Identifiants : `m10_radio_plan1` (Paulo), `m10_radio_plan2` (Jingle), `m10_radio_plan3` (Paulo), `m10_radio_plan4` (Paulo)

### Bloc M10-04 — ≈ 27 s, 63 mots

Scènes : m10_intro, m10_fromages, m10_oups, m10_repel, m10_item, m10_catch, m10_hit

```text
Gégé : Dix camemberts pour le jury, et la fromagerie qui tombe en panne de froid. Pile le bon jour.
Ginette : Dépêche-toi, ils coulent déjà.
Paulo : Alerte fromages : cinq camemberts à rapatrier. Évitez les secousses et les Bretons.
Gégé : On les porte comme des œufs. Des œufs qui sentent.
Gégé : Mon camembert ! Il se répand !
Gégé : Ouste, l'espion ! Ici, on goûte en dernier.
Gégé : Un de plus.
Gégé : Pris.
Gégé : Touché !
```

Identifiants : `m10_intro_01` (Gégé), `m10_intro_02` (Ginette), `m10_fromages_01` (Paulo), `m10_fromages_02` (Gégé), `m10_oups_01` (Gégé), `m10_repel_01` (Gégé), `m10_item_01` (Gégé), `m10_catch_01` (Gégé), `m10_hit_01` (Gégé)

### Bloc M10-05 — ≈ 12 s, 30 mots

Scènes : m10_jury, m10_done, m10_failed

```text
Josette : Voyons voir ça de près. Du nez d'abord, de la bouche ensuite.
Josette : Cœur coulant, croûte fleurie. Gégé gagne la foire.
Josette : Trop mou. Même le chien n'en veut pas.
```

Identifiants : `m10_jury_01` (Josette), `m10_done_01` (Josette), `m10_failed_01` (Josette)

## M11 — Course de tracteurs

### Bloc M11-01 — ≈ 19 s, 49 mots

Scènes : m11_done, m11_failed

```text
Inspectrice Hautefeuille : Un sans-faute. Je le dirai à Dylan avec tact.
Dylan : Le turbo à purin avait un défaut. Il sentait trop fort pour gagner.
Dylan : Mon tracteur a gagné. Ne me remerciez pas, je suis déjà ému.
Gégé : On s'est fait battre par un turbo à purin. Ça, c'est dur.
```

Identifiants : `m11_done_plan1` (Inspectrice Hautefeuille), `m11_done_plan2` (Dylan), `m11_failed_plan1` (Dylan), `m11_failed_plan2` (Gégé)

### Bloc M11-02 — ≈ 22 s, 56 mots

Scènes : m11_intro

```text
Dylan : Mon tracteur, il a un moteur de Ferrari. Enfin, le moteur de la tondeuse d'une Ferrari.
Gégé : Quatre de front dans la boue, comme à la foire. On n'est pas là pour aller vite. On est là pour aller bien.
Inspectrice Hautefeuille : Propreté, sourire, et zéro poule écrasée. Avec toute cette boue, je note surtout le sourire.
```

Identifiants : `m11_intro_plan1` (Dylan), `m11_intro_plan2` (Gégé), `m11_intro_plan3` (Inspectrice Hautefeuille)

### Bloc M11-03 — ≈ 27 s, 69 mots

Scènes : m11_radio

```text
Paulo : Sans-faute au concours de tracteurs ! Le turbo à purin de Dylan avait un défaut : il sentait trop fort pour gagner.
Jingle : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
Paulo : Attention, l'Inspectrice Hautefeuille visite Frouch. L'alambic de Gégé et les oies du café doivent devenir invisibles.
Paulo : La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque !
```

Identifiants : `m11_radio_plan1` (Paulo), `m11_radio_plan2` (Jingle), `m11_radio_plan3` (Paulo), `m11_radio_plan4` (Paulo)

### Bloc M11-04 — ≈ 29 s, 71 mots

Scènes : m11_intro, m11_course, m11_oups, m11_repel, m11_item, m11_catch, m11_hit, m11_done

```text
Dylan : Pas de vitesse, de la précision ! Moi je suis précis comme un cabri sur un trampoline.
Gégé : Huit à l'heure, on a le temps de voir les poules.
Gégé : Ça glisse comme un camembert au soleil. On lève le pied dans les flaques et on garde le sourire.
L'Inspectrice : Une poule, monsieur. Une.
Gégé : Pousse-toi, la poule, c'est un concours officiel.
Gégé : Balise validée.
Gégé : Hop.
Gégé : Hop.
L'Inspectrice : Un sans-faute. Je suis presque émue.
```

Identifiants : `m11_intro_01` (Dylan), `m11_intro_02` (Gégé), `m11_course_01` (Gégé), `m11_oups_01` (L'Inspectrice), `m11_repel_01` (Gégé), `m11_item_01` (Gégé), `m11_catch_01` (Gégé), `m11_hit_01` (Gégé), `m11_done_01` (L'Inspectrice)

### Bloc M11-05 — ≈ 3 s, 6 mots

Scènes : m11_failed

```text
Dylan : Mon tracteur a gagné. Quelle surprise.
```

Identifiants : `m11_failed_01` (Dylan)

## M12 — L'Inspectrice débarque

### Bloc M12-01 — ≈ 15 s, 37 mots

Scènes : m12_done, m12_failed

```text
Inspectrice Hautefeuille : Tout est en ordre. C'est suspect, mais c'est en ordre.
Gégé : Jamais vu de cave aussi propre. Même moi, je ne la reconnais plus.
Inspectrice Hautefeuille : Une oie. Dans la cuisine. Avec un tablier.
Ginette : Elle voulait juste aider.
```

Identifiants : `m12_done_plan1` (Inspectrice Hautefeuille), `m12_done_plan2` (Gégé), `m12_failed_plan1` (Inspectrice Hautefeuille), `m12_failed_plan2` (Ginette)

### Bloc M12-02 — ≈ 16 s, 40 mots

Scènes : m12_intro

```text
Inspectrice Hautefeuille : Je viens contrôler les conditions de conservation du calva. Entièrement par hasard.
Gégé : Il y a un alambic dans ma cave. Qui a dit qu'il fallait le cacher ?
Ginette : Et il y a des oies dans la cuisine du café. Chut.
```

Identifiants : `m12_intro_plan1` (Inspectrice Hautefeuille), `m12_intro_plan2` (Gégé), `m12_intro_plan3` (Ginette)

### Bloc M12-03 — ≈ 24 s, 61 mots

Scènes : m12_radio

```text
Paulo : Visite terminée : l'Inspectrice trouve tout en ordre. Elle trouve ça suspect, mais en ordre. On prend.
Jingle : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
Paulo : Bientôt, la nuit des lanternes : six lanternes à allumer, une colline à grimper et un feu d'artifice en musique.
Paulo : C'était Paulo, sur Radio Pommiers. Ne touchez pas au bouton, il est collé de toute façon !
```

Identifiants : `m12_radio_plan1` (Paulo), `m12_radio_plan2` (Jingle), `m12_radio_plan3` (Paulo), `m12_radio_plan4` (Paulo)

### Bloc M12-04 — ≈ 29 s, 72 mots

Scènes : m12_intro, m12_cacher, m12_oups, m12_repel, m12_item, m12_catch, m12_hit, m12_done, m12_failed

```text
Ginette : L'Inspectrice arrive. Cachez l'alambic, cachez les oies, cachez Gégé.
Gégé : Je suis très caché. C'est juste moi qui dépasse.
Paulo : Inspectrice en approche : cône de vision large. Restez derrière les murs !
L'Inspectrice : Pardon ? Qu'est-ce que c'est que ce bruit de cloche ?
Ginette : Rien à voir, madame.
Ginette : Planqué. Ni vu ni connu.
Ginette : Voilà.
Ginette : Voilà.
L'Inspectrice : Tout est en ordre. C'est suspect, mais en ordre.
L'Inspectrice : Une oie avec un tablier. Je note.
```

Identifiants : `m12_intro_01` (Ginette), `m12_intro_02` (Gégé), `m12_cacher_01` (Paulo), `m12_oups_01` (L'Inspectrice), `m12_repel_01` (Ginette), `m12_item_01` (Ginette), `m12_catch_01` (Ginette), `m12_hit_01` (Ginette), `m12_done_01` (L'Inspectrice), `m12_failed_01` (L'Inspectrice)

## M13 — La nuit des lanternes

### Bloc M13-01 — ≈ 30 s, 79 mots

Scènes : m13_done, m13_failed, m13_intro

```text
Mémé Odette : Que c'est beau. Et je n'ai allumé qu'une seule lanterne en avance.
Ginette : Fin de saison. Bonne nuit, Frouch.
Ginette : Les lanternes sont éteintes. On les rallumera demain.
Mémé Odette : Demain, c'est très bien aussi.
Ginette : Ce soir, on lâche les lanternes. Doucement. Joliment. Sans Gégé.
Mémé Odette : On dit toujours que c'est le dernier soir de l'été. Moi je dis que c'est le premier du suivant.
Ginette : Quelqu'un a déjà allumé une lanterne. Je mène l'enquête, doucement.
```

Identifiants : `m13_done_plan1` (Mémé Odette), `m13_done_plan2` (Ginette), `m13_failed_plan1` (Ginette), `m13_failed_plan2` (Mémé Odette), `m13_intro_plan1` (Ginette), `m13_intro_plan2` (Mémé Odette), `m13_intro_plan3` (Ginette)

### Bloc M13-02 — ≈ 26 s, 65 mots

Scènes : m13_radio

```text
Paulo : Les lanternes ont brillé sur les champs. Mémé Odette en a allumé une en avance. Une seule : c'est un record de patience.
Jingle : ♪ « Radio Pommiers… la radio qui a du jus ! »
Paulo : Kermesse ! Kévin a parié qu'il remonterait le slip de cinq personnes sans se faire voir. Je décline toute responsabilité.
Paulo : Restez sur la fréquence qui sent la pomme. On se retrouve après le disque !
```

Identifiants : `m13_radio_plan1` (Paulo), `m13_radio_plan2` (Jingle), `m13_radio_plan3` (Paulo), `m13_radio_plan4` (Paulo)

### Bloc M13-03 — ≈ 30 s, 72 mots

Scènes : m13_intro, m13_lanternes, m13_colline, m13_feu, m13_oups, m13_repel, m13_item, m13_catch, m13_hit, m13_done

```text
Ginette : Ce soir, on est calmes. Pas de calva, pas de cris.
Gégé : Je ne dis rien, mais je pense très fort.
Ginette : Six lanternes à allumer. Et une qui l'était déjà. Ça m'intrigue.
Ginette : Montons sur la colline. On verra toutes les lumières.
Paulo : Feu d'artifice dans trois, deux, un. Au rythme !
Ginette : Oups, pas grave.
Ginette : Pas ce soir.
Ginette : Allumée.
Ginette : Voilà.
Ginette : Voilà.
Mémé Odette : Que c'est beau. Je n'en avais allumé qu'une, promis.
```

Identifiants : `m13_intro_01` (Ginette), `m13_intro_02` (Gégé), `m13_lanternes_01` (Ginette), `m13_colline_01` (Ginette), `m13_feu_01` (Paulo), `m13_oups_01` (Ginette), `m13_repel_01` (Ginette), `m13_item_01` (Ginette), `m13_catch_01` (Ginette), `m13_hit_01` (Ginette), `m13_done_01` (Mémé Odette)

### Bloc M13-04 — ≈ 2 s, 3 mots

Scènes : m13_failed

```text
Ginette : On rallumera demain.
```

Identifiants : `m13_failed_01` (Ginette)

## M14 — Le tir de slip

### Bloc M14-01 — ≈ 16 s, 40 mots

Scènes : m14_done, m14_failed

```text
Kévin : Cinq sur cinq. J'ai gagné mon pari. Et mes ennuis commencent.
Dylan : Impressionnant. Je ne l'avouerai jamais.
Le gendarme : Jeune homme, on ne tire pas sur le slip des gens. Même pour un pari.
Kévin : Au moins, j'ai eu des applaudissements.
```

Identifiants : `m14_done_plan1` (Kévin), `m14_done_plan2` (Dylan), `m14_failed_plan1` (Le gendarme), `m14_failed_plan2` (Kévin)

### Bloc M14-02 — ≈ 16 s, 41 mots

Scènes : m14_intro

```text
Kévin : Cinq slips, cinq personnes, zéro témoin. Pari tenu.
Dylan : Je prends les paris. Mais je ne regarde pas : c'est une affaire entre adultes consentants.
Ginette : Et au repas du soir, tout le monde en rira. Ça, c'est la règle de Frouch.
```

Identifiants : `m14_intro_plan1` (Kévin), `m14_intro_plan2` (Dylan), `m14_intro_plan3` (Ginette)

### Bloc M14-03 — ≈ 28 s, 72 mots

Scènes : m14_radio

```text
Paulo : Cinq slips sur cinq : Kévin gagne son pari. Dylan est impressionné, mais il ne l'avouera jamais à l'antenne.
Jingle : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
Paulo : La Cindy sortira avec celui qui a la plus belle voiture. Dylan a un kit complet… pour l'instant. Opération de nuit en vue.
Paulo : Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite !
```

Identifiants : `m14_radio_plan1` (Paulo), `m14_radio_plan2` (Jingle), `m14_radio_plan3` (Paulo), `m14_radio_plan4` (Paulo)

### Bloc M14-04 — ≈ 28 s, 65 mots

Scènes : m14_intro, m14_tirs, m14_oups, m14_repel, m14_item, m14_catch, m14_hit, m14_done, m14_failed

```text
Kévin : Cinq slips à remonter. Sans me faire repérer. Facile.
Ginette : Facile, il dit.
Paulo : Attention, deux témoins sur la place. Cône de vision rouge au sol.
Gendarme : Jeune homme, qu'est-ce que vous faites derrière ce monsieur ?
Kévin : Rien du tout.
Kévin : Un de plus. OUILLE, c'était beau.
Kévin : Voilà.
Kévin : Voilà.
Dylan : Cinq sur cinq. Je suis presque fier de toi.
Gendarme : Même pour un pari, on ne fait pas ça.
```

Identifiants : `m14_intro_01` (Kévin), `m14_intro_02` (Ginette), `m14_tirs_01` (Paulo), `m14_oups_01` (Gendarme), `m14_repel_01` (Kévin), `m14_item_01` (Kévin), `m14_catch_01` (Kévin), `m14_hit_01` (Kévin), `m14_done_01` (Dylan), `m14_failed_01` (Gendarme)

### Bloc M14-05 — ≈ 6 s, 9 mots

Scènes : répliques

```text
Gégé : OUILLE !
Puis : Bien joué, mon grand.
Josette : OUILLE !
Le gendarme : OUILLE !
Mme Hubert : OUILLE !
Père Bernard : OUILLE !
```

Identifiants : `m14_replique_01` (Gégé), `m14_replique_02` (Puis), `m14_replique_03` (Josette), `m14_replique_04` (Le gendarme), `m14_replique_05` (Mme Hubert), `m14_replique_06` (Père Bernard)

## M15 — Splinter Tuning

### Bloc M15-01 — ≈ 19 s, 46 mots

Scènes : m15_done, m15_failed

```text
Kévin : Mission accomplie. Ma Fusée va faire pâlir la Sapristi GT.
Dylan : Qui a volé mes jantes ? Je veux dire : qui a bien pu s'en servir ?
Dylan : Le chien vous a vus. Moi aussi. Tout le monde m'a vu vous voir.
Kévin : On a des opinions, nous aussi.
```

Identifiants : `m15_done_plan1` (Kévin), `m15_done_plan2` (Dylan), `m15_failed_plan1` (Dylan), `m15_failed_plan2` (Kévin)

### Bloc M15-02 — ≈ 15 s, 38 mots

Scènes : m15_intro

```text
Kévin : La Cindy sortira avec celui qui aura la plus belle bagnole. Dylan a déjà monté son kit.
Gégé : Je suis en pyjama et j'ai un seau. Je suis prêt.
Ginette : Quatre pièces. Un chien. Zéro bruit. On y va.
```

Identifiants : `m15_intro_plan1` (Kévin), `m15_intro_plan2` (Gégé), `m15_intro_plan3` (Ginette)

### Bloc M15-03 — ≈ 25 s, 64 mots

Scènes : m15_radio

```text
Paulo : Les pièces de Dylan ont changé de garage cette nuit. La Fusée brille. Dylan, lui, cherche qui a bien pu s'en servir.
Jingle : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
Paulo : Dylan a compris. Il revient de nuit avec deux copains. Kévin compte sur Marguerite, la vache. Et sur sa remorque.
Paulo : Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique !
```

Identifiants : `m15_radio_plan1` (Paulo), `m15_radio_plan2` (Jingle), `m15_radio_plan3` (Paulo), `m15_radio_plan4` (Paulo)

### Bloc M15-04 — ≈ 27 s, 62 mots

Scènes : m15_intro, m15_casse, m15_oups, m15_repel, m15_item, m15_catch, m15_hit, m15_done

```text
Kévin : On entre, on prend, on sort. Quatre pièces, chacun son rôle.
Gégé : Moi je garde le seau.
Paulo : Dylan en robe de chambre côté nord, le chien est rapide, le voisin lit son journal en regardant la fenêtre.
Dylan : Qui est là ? Je sens une odeur de calva !
Kévin : Chut.
Kévin : Une pièce. Trois à aller.
Kévin : Voilà.
Kévin : Voilà.
Kévin : Ma Fusée est prête. La Cindy, tu vas voir.
```

Identifiants : `m15_intro_01` (Kévin), `m15_intro_02` (Gégé), `m15_casse_01` (Paulo), `m15_oups_01` (Dylan), `m15_repel_01` (Kévin), `m15_item_01` (Kévin), `m15_catch_01` (Kévin), `m15_hit_01` (Kévin), `m15_done_01` (Kévin)

### Bloc M15-05 — ≈ 4 s, 9 mots

Scènes : m15_failed

```text
Dylan : Le chien vous a vus. Il a des opinions.
```

Identifiants : `m15_failed_01` (Dylan)

## M16 — Dylan veut ses pièces

### Bloc M16-01 — ≈ 23 s, 55 mots

Scènes : m16_done, m16_failed, m16_intro

```text
Dylan : J'abandonne. Ça sent trop fort pour continuer.
Kévin : Marguerite, tu es la meilleure artificière du canton.
Dylan : Mes pièces ! Et merci pour le parfum de la vache.
Kévin : Marguerite, la prochaine fois, vise.
Dylan : Je viens récupérer mes pièces. Avec deux copains et un sac.
Kévin : J'ai Marguerite. Elle a un tracteur, une queue et aucune retenue.
Marguerite : Meuh.
```

Identifiants : `m16_done_plan1` (Dylan), `m16_done_plan2` (Kévin), `m16_failed_plan1` (Dylan), `m16_failed_plan2` (Kévin), `m16_intro_plan1` (Dylan), `m16_intro_plan2` (Kévin), `m16_intro_plan3` (Marguerite)

### Bloc M16-02 — ≈ 29 s, 71 mots

Scènes : m16_radio, m16_intro

```text
Paulo : Dylan abandonne : ça sentait trop fort pour continuer. Marguerite est élue meilleure artificière du canton.
Jingle : ♪ « Radio Pommiers… la radio qui a du jus ! »
Paulo : Au stade, l'AS Frouch est menée deux à zéro par le Picogny FC. Tonton Gégé a une idée. Et un fût.
Paulo : Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique !
Kévin : Marguerite, en position. Une seule touche pour lever la queue.
Marguerite : Meuh.
```

Identifiants : `m16_radio_plan1` (Paulo), `m16_radio_plan2` (Jingle), `m16_radio_plan3` (Paulo), `m16_radio_plan4` (Paulo), `m16_intro_01` (Kévin), `m16_intro_02` (Marguerite)

### Bloc M16-03 — ≈ 19 s, 39 mots

Scènes : m16_voleurs, m16_salve, m16_oups, m16_repel, m16_item, m16_catch, m16_hit, m16_done, m16_failed

```text
Paulo : Trois voleurs en approche depuis la cour de Dylan. Tirez, Marguerite !
Paulo : Dernière salve ! Tenez le tempo !
Kévin : Oups.
Marguerite : Meuh !
Dylan : Ouille, mes narines !
Kévin : Voilà.
Kévin : Voilà.
Kévin : Voilà.
Dylan : J'abandonne. Même les pièces sentent la vache.
Dylan : Mes pièces ! Et merci pour le parfum.
```

Identifiants : `m16_voleurs_01` (Paulo), `m16_salve_01` (Paulo), `m16_oups_01` (Kévin), `m16_repel_01` (Marguerite), `m16_repel_02` (Dylan), `m16_item_01` (Kévin), `m16_catch_01` (Kévin), `m16_hit_01` (Kévin), `m16_done_01` (Dylan), `m16_failed_01` (Dylan)

## M17 — Le Picogny FC

### Bloc M17-01 — ≈ 17 s, 42 mots

Scènes : m17_done, m17_failed

```text
Le speaker du stade : Fin du match ! L'AS Frouch renverse le Picogny FC. Personne ne sait pourquoi.
Tonton Gégé : Je ne dis rien. Mais le fût est vide.
Le speaker du stade : Fin du match : le Picogny FC l'emporte. Les buvettes servent des regrets.
Tonton Gégé : J'ai dû rater la dose.
```

Identifiants : `m17_done_plan1` (Le speaker du stade), `m17_done_plan2` (Tonton Gégé), `m17_failed_plan1` (Le speaker du stade), `m17_failed_plan2` (Tonton Gégé)

### Bloc M17-02 — ≈ 17 s, 43 mots

Scènes : m17_intro

```text
Le speaker du stade : Coupe de la commune : l'AS Frouch, menée 2 à 0 à la mi-temps, face au Picogny FC !
Tonton Gégé : La buvette. Un fût, des gobelets et une idée. Ça va se voir.
Ginette : Regarde bien les maillots avant de servir. Rouge et noir, uniquement.
```

Identifiants : `m17_intro_plan1` (Le speaker du stade), `m17_intro_plan2` (Tonton Gégé), `m17_intro_plan3` (Ginette)

### Bloc M17-03 — ≈ 28 s, 71 mots

Scènes : m17_radio

```text
Paulo : L'AS Frouch renverse le Picogny FC ! Personne ne sait pourquoi. Le fût de la buvette est vide. Pure coïncidence.
Jingle : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
Paulo : Le comité des fêtes sort son calendrier de charité pour le toit de l'église. Douze dames, douze poses, un photographe.
Paulo : La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque !
```

Identifiants : `m17_radio_plan1` (Paulo), `m17_radio_plan2` (Jingle), `m17_radio_plan3` (Paulo), `m17_radio_plan4` (Paulo)

### Bloc M17-04 — ≈ 17 s, 40 mots

Scènes : m17_scene_second_half

```text
Le speaker du stade : Reprise du jeu ! On dirait que certains joueurs du Picogny ont une démarche… prudente.
Paulo : Bruits suspects côté rouge et noir. Je répète : bruits suspects. Ça gronde.
Le speaker du stade : Information : les toilettes sèches sont à gauche. Elles sont occupées. Elles sont toutes occupées.
```

Identifiants : `m17_scene_second_half_plan1` (Le speaker du stade), `m17_scene_second_half_plan2` (Paulo), `m17_scene_second_half_plan3` (Le speaker du stade)

### Bloc M17-05 — ≈ 29 s, 71 mots

Scènes : m17_intro, m17_prep, m17_pour

```text
Le speaker du stade : Mesdames et messieurs, mi-temps : l'AS Frouch mène... enfin, perd 2 à 0.
Gégé : Deux à zéro ! Il me faut une idée. Une très bonne idée. Ou un fût.
Ginette : Gégé, ne dis pas « idée » quand tu penses « fût ».
Gégé : Des prunes, du calva, du sucre. Le secret de famille tient en trois mots.
Paulo : Alerte buvette : un fût attend ses ingrédients. Je répète : un fût.
Gégé : Dans le fût ! Doucement, c'est du précieux.
```

Identifiants : `m17_intro_01` (Le speaker du stade), `m17_intro_02` (Gégé), `m17_intro_03` (Ginette), `m17_prep_01` (Gégé), `m17_prep_02` (Paulo), `m17_pour_01` (Gégé)

### Bloc M17-06 — ≈ 25 s, 65 mots

Scènes : m17_service, m17_serve_pic, m17_serve_gk

```text
Gégé : Les gars, c'est la mi-temps, on se calme. Je vous sers la spécialité du village.
Ginette : Rouge et noir seulement, Gégé. Les bleus, c'est les nôtres.
Paulo : Maillots rouges en approche. Regardez les couleurs avant de servir !
Joueur du Picogny : C'est quoi, ce truc ? Ça sent la prune qui a de la rancune.
Gégé : Le gardien ! Le gardien du Picogny ! Celui-là, il va avoir des surprises. !
```

Identifiants : `m17_service_01` (Gégé), `m17_service_02` (Ginette), `m17_service_03` (Paulo), `m17_serve_pic_01` (Joueur du Picogny), `m17_serve_gk_01` (Gégé)

### Bloc M17-07 — ≈ 25 s, 63 mots

Scènes : m17_serve_medic, m17_serve_asf, m17_serve_ref, m17_scene

```text
Le soigneur : Je distribue, je distribue. C'est de la tisane, non ?
Gégé : Absolument. De la tisane.
Ginette : Gégé, celui-là est de chez nous !
Gégé : Ah. Je me disais qu'il avait le teint trop sain.
L'arbitre : Monsieur Gégé, vous me servez un breuvage ?!
Gégé : C'est pour l'hydratation, monsieur l'arbitre.
L'arbitre : Carton. !
Le speaker du stade : Information importante : les toilettes sèches sont à gauche. Elles sont occupées. Elles sont toutes occupées.
```

Identifiants : `m17_serve_medic_01` (Le soigneur), `m17_serve_medic_02` (Gégé), `m17_serve_asf_01` (Ginette), `m17_serve_asf_02` (Gégé), `m17_serve_ref_01` (L'arbitre), `m17_serve_ref_02` (Gégé), `m17_serve_ref_03` (L'arbitre), `m17_scene_01` (Le speaker du stade)

### Bloc M17-08 — ≈ 16 s, 43 mots

Scènes : m17_done_win, m17_failed_lose

```text
Gégé : Quatre à deux. On ne dira pas pourquoi. Mais on dira que j'ai de la suite dans les idées.
Ginette : Gégé, on t'a vu. Tout le stade t'a vu.
Gégé : J'ai dû rater la dose. Ou les joueurs. Ou le fût.
```

Identifiants : `m17_done_win_01` (Gégé), `m17_done_win_02` (Ginette), `m17_failed_lose_01` (Gégé)

## M18 — Miss Patelin 2027

### Bloc M18-01 — ≈ 15 s, 40 mots

Scènes : m18_done, m18_failed

```text
Josette : Le calendrier est prêt. Le toit de l'église est sauvé !
Mémé Odette : Et dire qu'on me trouvait trop timide.
Josette : Le calendrier n'est pas fini. L'église aura un toit en 2028.
Gégé : Les mémés avaient plus d'idées que moi.
```

Identifiants : `m18_done_plan1` (Josette), `m18_done_plan2` (Mémé Odette), `m18_failed_plan1` (Josette), `m18_failed_plan2` (Gégé)

### Bloc M18-02 — ≈ 17 s, 44 mots

Scènes : m18_intro

```text
Josette : Pour le toit de l'église, on sort un calendrier. Douze dames, douze mois, un maillot à pois chacune.
Gégé : Je suis le photographe. J'ai un appareil, un cadre et une mission.
Mémé Odette : Dans le plus grand respect de notre dignité. Et de nos maillots.
```

Identifiants : `m18_intro_plan1` (Josette), `m18_intro_plan2` (Gégé), `m18_intro_plan3` (Mémé Odette)

### Bloc M18-03 — ≈ 25 s, 63 mots

Scènes : m18_radio

```text
Paulo : Le calendrier Miss Patelin est prêt, le toit de l'église est sauvé. Mémé Odette fait la couverture. Et la timide.
Jingle : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
Paulo : Orage sur Frouch : Titine la vache traverse le village en démolissant tout. Il faut ressortir le drapeau rouge.
Paulo : C'était Paulo, sur Radio Pommiers. Ne touchez pas au bouton, il est collé de toute façon !
```

Identifiants : `m18_radio_plan1` (Paulo), `m18_radio_plan2` (Jingle), `m18_radio_plan3` (Paulo), `m18_radio_plan4` (Paulo)

### Bloc M18-04 — ≈ 25 s, 59 mots

Scènes : m18_intro, m18_calendrier, m18_oups, m18_repel, m18_item, m18_catch, m18_hit, m18_done, m18_failed

```text
Josette : Douze Miss, douze mois. Les poses, c'est elles qui les choisissent.
Gégé : Et moi, je n'ai rien à dire.
Paulo : Douze Miss à photographier. Je les ai repérées sur la carte, une par mois.
Gégé : Raté.
Gégé : Dylan, hors du cadre !
Gégé : Flash !
Gégé : Flash !
Gégé : Flash !
Josette : Le toit de l'église est sauvé. Et le calendrier, magnifique.
Josette : On fera mieux l'an prochain.
```

Identifiants : `m18_intro_01` (Josette), `m18_intro_02` (Gégé), `m18_calendrier_01` (Paulo), `m18_oups_01` (Gégé), `m18_repel_01` (Gégé), `m18_item_01` (Gégé), `m18_catch_01` (Gégé), `m18_hit_01` (Gégé), `m18_done_01` (Josette), `m18_failed_01` (Josette)

### Bloc M18-05 — ≈ 19 s, 44 mots

Scènes : répliques

```text
Miss Avril : Ça fait vacances.
Miss Février : Mon bonnet de bain à fleurs, il est parfait ?
Miss Janvier : Pose du phoque sur la serviette. Flash !
Miss Juin, : Faites-moi un petit air de dignité.
Miss Mars : On ne voit pas assez ma fierté.
Miss Novembre : Il fait frisquet pour les maillots.
Miss Octobre : Quel est mon bon profil ?
```

Identifiants : `m18_replique_01` (Miss Avril), `m18_replique_02` (Miss Février), `m18_replique_03` (Miss Janvier), `m18_replique_04` (Miss Juin,), `m18_replique_05` (Miss Mars), `m18_replique_06` (Miss Novembre), `m18_replique_07` (Miss Octobre)

## M19 — Top à la vachette

### Bloc M19-01 — ≈ 17 s, 44 mots

Scènes : m19_done, m19_failed

```text
Mémé Odette : Titine est rentrée au pré. Elle a mangé le drapeau. Ce n'est pas grave.
Gégé : Je n'avais jamais couru aussi vite. Ni aussi mal.
Le maire : Titine a gagné. La place est à refaire. Les tables aussi.
Gégé : Je crois que j'ai perdu une chaussure.
```

Identifiants : `m19_done_plan1` (Mémé Odette), `m19_done_plan2` (Gégé), `m19_failed_plan1` (Le maire), `m19_failed_plan2` (Gégé)

### Bloc M19-02 — ≈ 15 s, 37 mots

Scènes : m19_intro

```text
Le maire : Mes chers administrés, Titine est sortie du pré. Elle est énervée. Elle sent l'orage.
Gégé : On doit aller chercher le drapeau rouge au café. C'est la tradition : top à la vachette !
Ginette : Et après, on court. Beaucoup.
```

Identifiants : `m19_intro_plan1` (Le maire), `m19_intro_plan2` (Gégé), `m19_intro_plan3` (Ginette)

### Bloc M19-03 — ≈ 24 s, 62 mots

Scènes : m19_radio

```text
Paulo : Titine est rentrée au pré. Elle a mangé le drapeau. Gégé n'a jamais couru aussi vite. Ni aussi mal.
Jingle : ♪ « Radio Pommiers… la radio qui a du jus ! »
Paulo : Mystère au lavoir : un soutien-gorge rose sur le fil, et personne pour le réclamer. La Cindy ouvre l'enquête.
Paulo : Restez sur la fréquence qui sent la pomme. On se retrouve après le disque !
```

Identifiants : `m19_radio_plan1` (Paulo), `m19_radio_plan2` (Jingle), `m19_radio_plan3` (Paulo), `m19_radio_plan4` (Paulo)

### Bloc M19-04 — ≈ 28 s, 63 mots

Scènes : m19_intro, m19_drapeau, m19_course, m19_oups, m19_repel, m19_item, m19_catch, m19_hit, m19_done

```text
Le maire : Titine est lâchée. Il lui faut un drapeau rouge. Au café, tout au fond du village.
Gégé : C'est parti pour la course de ma vie.
Paulo : Titine détruit les terrasses. Le drapeau est au café, vite !
Paulo : Elle arrive derrière vous. Agitez le drapeau, ou courez !
Gégé : Aïe.
Gégé : Top à la vachette !
Gégé : Ouf.
Gégé : Ouf.
Gégé : Ouf.
Mémé Odette : Titine est rentrée. Elle a mangé le drapeau. Rien de grave.
```

Identifiants : `m19_intro_01` (Le maire), `m19_intro_02` (Gégé), `m19_drapeau_01` (Paulo), `m19_course_01` (Paulo), `m19_oups_01` (Gégé), `m19_repel_01` (Gégé), `m19_item_01` (Gégé), `m19_catch_01` (Gégé), `m19_hit_01` (Gégé), `m19_done_01` (Mémé Odette)

### Bloc M19-05 — ≈ 3 s, 8 mots

Scènes : m19_failed

```text
Le maire : Titine a gagné. Les tables sont à refaire.
```

Identifiants : `m19_failed_01` (Le maire)

## M20 — C'est pas mon soutif !

### Bloc M20-01 — ≈ 29 s, 76 mots

Scènes : m20_done, m20_failed, m20_intro

```text
La Cindy : L'affaire est classée. Le soutif appartenait à… un spectacle de mémé. Ça restera entre nous.
Mémé Odette : Il était à moi. Mais chut.
La Cindy : L'enquête est au point mort. Les lunettes me glissent du nez.
Ginette : La vérité est ailleurs, Cindy. Vraiment ailleurs.
La Cindy : Un soutien-gorge rose sur le fil du lavoir. Et personne qui le réclame. Ça sent l'affaire.
Ginette : Cindy, ce n'est qu'un soutien-gorge.
La Cindy : C'est ce qu'ils veulent nous faire croire.
```

Identifiants : `m20_done_plan1` (La Cindy), `m20_done_plan2` (Mémé Odette), `m20_failed_plan1` (La Cindy), `m20_failed_plan2` (Ginette), `m20_intro_plan1` (La Cindy), `m20_intro_plan2` (Ginette), `m20_intro_plan3` (La Cindy)

### Bloc M20-02 — ≈ 25 s, 66 mots

Scènes : m20_radio

```text
Paulo : Affaire du soutif classée. Le propriétaire restera secret. Je peux juste vous dire qu'il a beaucoup voyagé.
Jingle : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
Paulo : Les Bretons reviennent pour la Coupe des régions, avec un Mont-Saint-Michel gonflable et du chouchen plein la soute.
Paulo : Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite !
```

Identifiants : `m20_radio_plan1` (Paulo), `m20_radio_plan2` (Jingle), `m20_radio_plan3` (Paulo), `m20_radio_plan4` (Paulo)

### Bloc M20-03 — ≈ 29 s, 66 mots

Scènes : m20_intro, m20_indices, m20_lavoir, m20_revelation, m20_oups, m20_repel, m20_item, m20_catch, m20_hit, m20_done

```text
La Cindy : Un soutien-gorge rose, un fil à linge, un village muet. J'enquête.
Ginette : Elle a mis ses lunettes de soleil. C'est sérieux.
La Cindy : Interrogez tout le monde. Même les bottes de paille.
La Cindy : Retournons sur les lieux du crime. Au ralenti.
Paulo : Musique de générique. Lunettes au ralenti. Au rythme !
La Cindy : Hm.
La Cindy : Pas maintenant.
La Cindy : Un indice. La vérité est ailleurs.
La Cindy : Intéressant.
La Cindy : Intéressant.
La Cindy : Affaire classée. Il était à Odette. Chut.
```

Identifiants : `m20_intro_01` (La Cindy), `m20_intro_02` (Ginette), `m20_indices_01` (La Cindy), `m20_lavoir_01` (La Cindy), `m20_revelation_01` (Paulo), `m20_oups_01` (La Cindy), `m20_repel_01` (La Cindy), `m20_item_01` (La Cindy), `m20_catch_01` (La Cindy), `m20_hit_01` (La Cindy), `m20_done_01` (La Cindy)

### Bloc M20-04 — ≈ 18 s, 45 mots

Scènes : m20_failed, répliques

```text
La Cindy : L'enquête continue. Les lunettes aussi.
Gégé : Un soutif rose ? À mon âge, je ne porte que des bretelles. Demandez plutôt aux dames, Cindy.
Josette : J'ai vu quelque chose de rose. Et fier.
Kévin : J'étais en train de réparer ma Fusée. Avec un fer à repasser.
```

Identifiants : `m20_failed_01` (La Cindy), `m20_replique_01` (Gégé), `m20_replique_02` (Josette), `m20_replique_03` (Kévin)

## M21 — Kenavo again !

### Bloc M21-01 — ≈ 16 s, 38 mots

Scènes : m21_done, m21_failed

```text
Le speaker du stade : Le public a voté : le calva reste la boisson officielle de la saison.
Un Breton : On reviendra. Avec des crêpes.
Le speaker du stade : Le public a voté : le chouchen est la boisson officielle de la saison.
Gégé : Ça sent la crêpe. Et la défaite.
```

Identifiants : `m21_done_plan1` (Le speaker du stade), `m21_done_plan2` (Un Breton), `m21_failed_plan1` (Le speaker du stade), `m21_failed_plan2` (Gégé)

### Bloc M21-02 — ≈ 17 s, 42 mots

Scènes : m21_intro

```text
Un Breton : Kenavo, les Normands ! On remplace le calva par du chouchen, c'est vote du public.
Gégé : Le public ne va pas être d'accord. Je vais le convaincre.
Le speaker du stade : Mesdames et messieurs, la buvette du stade ouvre ses portes. Que le meilleur breuvage gagne.
```

Identifiants : `m21_intro_plan1` (Un Breton), `m21_intro_plan2` (Gégé), `m21_intro_plan3` (Le speaker du stade)

### Bloc M21-03 — ≈ 23 s, 58 mots

Scènes : m21_radio

```text
Paulo : Le calva reste la boisson officielle de la saison ! Les Bretons repartent en promettant de revenir. Avec des crêpes.
Jingle : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
Paulo : La Cindy a transformé le soutif de l'enquête en fronde géante. Munitions : des pastèques. Cible : devinez qui.
Paulo : Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique !
```

Identifiants : `m21_radio_plan1` (Paulo), `m21_radio_plan2` (Jingle), `m21_radio_plan3` (Paulo), `m21_radio_plan4` (Paulo)

### Bloc M21-04 — ≈ 29 s, 65 mots

Scènes : m21_intro, m21_buvette, m21_pour, m21_serve, m21_breton_serve, m21_oups, m21_repel, m21_item, m21_catch, m21_hit, m21_done

```text
Gégé : Le Mont-Saint-Michel gonflable à l'entrée du stade. Ils ne doutent de rien.
Un Breton : Il est à nous. Il est à vous. On verra.
Paulo : Deux barmans, deux fûts. Premier gobelet tendu, premier supporter converti. Courez !
Gégé : Plein à ras bord.
Gégé : Un calva pour le monsieur !
Un Breton : Kenavo, un chouchen !
Gégé : Raté.
Gégé : Un calva pour le monsieur !
Gégé : Voilà.
Gégé : Voilà.
Gégé : Voilà.
Le speaker du stade : Le public a voté : le calva reste officiel.
```

Identifiants : `m21_intro_01` (Gégé), `m21_intro_02` (Un Breton), `m21_buvette_01` (Paulo), `m21_pour_01` (Gégé), `m21_serve_01` (Gégé), `m21_breton_serve_01` (Un Breton), `m21_oups_01` (Gégé), `m21_repel_01` (Gégé), `m21_item_01` (Gégé), `m21_catch_01` (Gégé), `m21_hit_01` (Gégé), `m21_done_01` (Le speaker du stade)

### Bloc M21-05 — ≈ 2 s, 5 mots

Scènes : m21_failed

```text
Le speaker du stade : Le public a voté : chouchen.
```

Identifiants : `m21_failed_01` (Le speaker du stade)

## M22 — Pastèque en piqué

### Bloc M22-01 — ≈ 27 s, 68 mots

Scènes : m22_done, m22_failed, m22_intro

```text
La Cindy : Ça, c'est de la balistique de précision.
Dylan : Mon pare-brise est rose. Je ne sais pas pourquoi.
La Cindy : On a manqué de pastèques. Ou de visée.
Paulo : Dylan a continué à frimer. Un triste constat.
La Cindy : Mon soutien-gorge a un excellent élastique. Il va servir à quelque chose.
Paulo : Une fronde géante, des pastèques et une voiture qui frime. Je commente.
Dylan : Je fais juste des allers-retours. Pour mon plaisir.
```

Identifiants : `m22_done_plan1` (La Cindy), `m22_done_plan2` (Dylan), `m22_failed_plan1` (La Cindy), `m22_failed_plan2` (Paulo), `m22_intro_plan1` (La Cindy), `m22_intro_plan2` (Paulo), `m22_intro_plan3` (Dylan)

### Bloc M22-02 — ≈ 25 s, 64 mots

Scènes : m22_radio

```text
Paulo : Pare-brise de Dylan : rose pastèque. La Cindy appelle ça de la balistique de précision. Nous, on appelle ça du sport.
Jingle : ♪ « Radio Pommiers… la radio qui a du jus ! »
Paulo : Des cars de touristes envahissent l'aire de repos, et la harde de sangliers a décidé de défendre son territoire.
Paulo : Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique !
```

Identifiants : `m22_radio_plan1` (Paulo), `m22_radio_plan2` (Jingle), `m22_radio_plan3` (Paulo), `m22_radio_plan4` (Paulo)

### Bloc M22-03 — ≈ 28 s, 62 mots

Scènes : m22_intro, m22_pasteques, m22_tir, m22_oups, m22_repel, m22_item, m22_catch, m22_hit, m22_done, m22_failed, répliques

```text
La Cindy : Une fronde, des pastèques, une cible. La science, c'est simple.
Paulo : Je suis le commentateur et le chargeur.
Paulo : Trois pastèques à rapporter à la fronde.
Paulo : La voiture passe. Tir au repère depuis la fronde. Trois, deux, un.
Paulo : Raté.
Paulo : Hop.
Paulo : Pastèque en main.
Paulo : Hop.
Dylan : Mon pare-brise !
La Cindy : Pastèque en piqué : réussi.
La Cindy : Pas assez de pastèques.
Paulo : Et une pastèque de plus dans le soutif !
```

Identifiants : `m22_intro_01` (La Cindy), `m22_intro_02` (Paulo), `m22_pasteques_01` (Paulo), `m22_tir_01` (Paulo), `m22_oups_01` (Paulo), `m22_repel_01` (Paulo), `m22_item_01` (Paulo), `m22_catch_01` (Paulo), `m22_hit_01` (Dylan), `m22_done_01` (La Cindy), `m22_failed_01` (La Cindy), `m22_replique_01` (Paulo)

## M23 — Les sangliers contre-attaquent

### Bloc M23-01 — ≈ 26 s, 66 mots

Scènes : m23_done, m23_failed, m23_intro

```text
Un Parisien : On reviendra… peut-être pas. Les cars repartent.
Gégé : Les sangliers ont déclaré l'aire libre.
Une Parisienne : Quelle ambiance conviviale. On reste déjeuner !
Gégé : Les touristes ont gagné. Ce sont des durs.
Un Parisien : Quelle jolie aire de repos ! On déjeune sur l'herbe, avec nos cols roulés.
Gégé : Ici, c'est chez les sangliers. Et ils vont le faire savoir.
Une Parisienne : Oh, un petit cochon, c'est mignon… il est gros, non ?
```

Identifiants : `m23_done_plan1` (Un Parisien), `m23_done_plan2` (Gégé), `m23_failed_plan1` (Une Parisienne), `m23_failed_plan2` (Gégé), `m23_intro_plan1` (Un Parisien), `m23_intro_plan2` (Gégé), `m23_intro_plan3` (Une Parisienne)

### Bloc M23-02 — ≈ 27 s, 70 mots

Scènes : m23_radio

```text
Paulo : L'aire de repos est libérée. Les sangliers ont gardé le pique-nique. Les cars sont repartis plus vite qu'ils sont venus.
Jingle : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
Paulo : Samedi de rush au supermarché : Judith tient la caisse et la sécurité. Deux casquettes, un seul gilet.
Paulo : La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque !
```

Identifiants : `m23_radio_plan1` (Paulo), `m23_radio_plan2` (Jingle), `m23_radio_plan3` (Paulo), `m23_radio_plan4` (Paulo)

### Bloc M23-03 — ≈ 23 s, 53 mots

Scènes : m23_intro, m23_pique_nique, m23_oups, m23_repel, m23_item, m23_catch, m23_hit, m23_done, m23_failed

```text
Gégé : Les sangliers contre-attaquent. Vous êtes le meneur de harde.
Un Parisien : Oh, la jolie nature. Prenez une photo.
Paulo : Six touristes sur l'aire. Chargez-les un par un, ils partiront seuls.
Gégé : Raté.
Gégé : Hop.
Gégé : Hop.
Un Parisien : Au secours ! Mon sandwich !
Gégé : Hop.
Un Parisien : Les cars repartent. On a oublié les chaises.
Une Parisienne : On reste déjeuner. L'ambiance est conviviale.
```

Identifiants : `m23_intro_01` (Gégé), `m23_intro_02` (Un Parisien), `m23_pique_nique_01` (Paulo), `m23_oups_01` (Gégé), `m23_repel_01` (Gégé), `m23_item_01` (Gégé), `m23_catch_01` (Un Parisien), `m23_hit_01` (Gégé), `m23_done_01` (Un Parisien), `m23_failed_01` (Une Parisienne)

## M24 — Ta mère la caissière

### Bloc M24-01 — ≈ 27 s, 67 mots

Scènes : m24_done, m24_failed, m24_intro

```text
Judith : Caisse 3 fermée. Rien volé, tout le monde a ri.
Le gendarme : Judith, vous nous faites gagner un temps fou.
Judith : Trop de voleurs. Pas assez de mains.
Le gendarme : On fera une enquête. Sans lunettes.
Judith : Caisse 3, samedi de rush, une casquette de caissière et une de sécurité.
Paulo : Une file interminable, un voleur par allée. Judith voit tout.
Judith : Je scanne, j'ensache, j'encaisse, j'alerte. Ça me fait quatre mains.
```

Identifiants : `m24_done_plan1` (Judith), `m24_done_plan2` (Le gendarme), `m24_failed_plan1` (Judith), `m24_failed_plan2` (Le gendarme), `m24_intro_plan1` (Judith), `m24_intro_plan2` (Paulo), `m24_intro_plan3` (Judith)

### Bloc M24-02 — ≈ 25 s, 65 mots

Scènes : m24_radio

```text
Paulo : Caisse 3 fermée, rien volé, tout le monde a ri. Les gendarmes veulent décorer Judith. Elle préfère une prime.
Jingle : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
Paulo : Descente de caisses à savon : la rampe du comité, la rue des Fontaines… et l'arrivée dans l'étang. Prévoyez une serviette.
Paulo : C'était Paulo, sur Radio Pommiers. Ne touchez pas au bouton, il est collé de toute façon !
```

Identifiants : `m24_radio_plan1` (Paulo), `m24_radio_plan2` (Jingle), `m24_radio_plan3` (Paulo), `m24_radio_plan4` (Paulo)

### Bloc M24-03 — ≈ 29 s, 63 mots

Scènes : m24_intro, m24_caisse, m24_vol, m24_oups, m24_repel, m24_item, m24_catch, m24_hit, m24_done, m24_failed, répliques

```text
Judith : Un samedi de rush. J'aime ça comme on aime un orage.
Paulo : Judith, vous avez trois files et quatre voleurs.
Judith : Scanner, ensacher, encaisser. Tout est dans le rythme.
Judith : Un voleur ! Un autre ! Ils sont tous mal cachés !
Judith : Raté.
Gendarme : Rangez ça, jeune homme.
Judith : Voilà.
Judith : Voilà.
Judith : Voilà.
Judith : Rien volé. Tout le monde a ri.
Judith : Trop de voleurs, pas assez de mains.
Alerte : Rangez ça, jeune homme.
```

Identifiants : `m24_intro_01` (Judith), `m24_intro_02` (Paulo), `m24_caisse_01` (Judith), `m24_vol_01` (Judith), `m24_oups_01` (Judith), `m24_repel_01` (Gendarme), `m24_item_01` (Judith), `m24_catch_01` (Judith), `m24_hit_01` (Judith), `m24_done_01` (Judith), `m24_failed_01` (Judith), `m24_replique_01` (Alerte)

## M25 — Savonnette les Bains

### Bloc M25-01 — ≈ 29 s, 73 mots

Scènes : m25_done, m25_failed, m25_intro

```text
Josette : Quelle éclaboussure ! Dix sur dix pour le style.
Kévin : Plouf. Je n'ai jamais été aussi propre.
Josette : La caisse s'est arrêtée. À mi-pente.
Kévin : Au moins, j'ai séché sur place.
Josette : Descente de caisses à savon : départ à la rampe du comité, arrivée à l'étang des Bains.
Kévin : Ma caisse a des roues de brouette et un volant de tracteur. Je me sens prêt.
Mémé Odette : On note la vitesse, le style et l'éclaboussure.
```

Identifiants : `m25_done_plan1` (Josette), `m25_done_plan2` (Kévin), `m25_failed_plan1` (Josette), `m25_failed_plan2` (Kévin), `m25_intro_plan1` (Josette), `m25_intro_plan2` (Kévin), `m25_intro_plan3` (Mémé Odette)

### Bloc M25-02 — ≈ 24 s, 61 mots

Scènes : m25_radio

```text
Paulo : Savonnette les Bains : dix sur dix pour l'éclaboussure ! Kévin n'a jamais été aussi propre.
Jingle : ♪ « Radio Pommiers… la radio qui a du jus ! »
Paulo : L'été arrive, et les Parisiens envahissent la plage du lac. Tonton Gégé a son avis sur la question. Et sur leurs serviettes.
Paulo : Restez sur la fréquence qui sent la pomme. On se retrouve après le disque !
```

Identifiants : `m25_radio_plan1` (Paulo), `m25_radio_plan2` (Jingle), `m25_radio_plan3` (Paulo), `m25_radio_plan4` (Paulo)

### Bloc M25-03 — ≈ 24 s, 54 mots

Scènes : m25_intro, m25_poussee, m25_descente, m25_oups, m25_repel, m25_item, m25_catch, m25_hit, m25_done, m25_failed

```text
Kévin : Caisse à savon. Je pousse, je descends, je plonge.
Mémé Odette : Style, vitesse, éclaboussure. Dans cet ordre.
Paulo : Poussée de départ ! Au tempo, les amis !
Paulo : Vous dévalez la rue des Fontaines. Virage à gauche, puis à droite.
Kévin : Aïe.
Kévin : Pas le temps.
Kévin : Voilà.
Kévin : Voilà.
Kévin : Voilà.
Josette : Quelle éclaboussure. Dix sur dix.
Josette : La caisse s'est arrêtée à mi-pente.
```

Identifiants : `m25_intro_01` (Kévin), `m25_intro_02` (Mémé Odette), `m25_poussee_01` (Paulo), `m25_descente_01` (Paulo), `m25_oups_01` (Kévin), `m25_repel_01` (Kévin), `m25_item_01` (Kévin), `m25_catch_01` (Kévin), `m25_hit_01` (Kévin), `m25_done_01` (Josette), `m25_failed_01` (Josette)

## M26 — Frouch Beach

### Bloc M26-01 — ≈ 26 s, 62 mots

Scènes : m26_done, m26_failed, m26_intro

```text
Un Parisien : Où est ma serviette ? Bon, tant pis, je rentre.
Gégé : Plage vide. Tout le monde est poli.
Le maître-nageur : Monsieur, on ne vole pas les serviettes. Même poliment.
Gégé : Je reviens avec une meilleure méthode.
Gégé : La plage, c'est comme la cave : ça ne se partage pas.
Un Parisien : Chérie, mets de la crème, le soleil est fort.
Gégé : Quand ils vont à l'eau, on vide la plage.
```

Identifiants : `m26_done_plan1` (Un Parisien), `m26_done_plan2` (Gégé), `m26_failed_plan1` (Le maître-nageur), `m26_failed_plan2` (Gégé), `m26_intro_plan1` (Gégé), `m26_intro_plan2` (Un Parisien), `m26_intro_plan3` (Gégé)

### Bloc M26-02 — ≈ 27 s, 68 mots

Scènes : m26_radio

```text
Paulo : La plage du lac est redevenue calme. Les serviettes ont toutes disparu. Personne ne sait où, et Gégé sifflote.
Jingle : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
Paulo : Fête régionale ! Trois cents personnes sur la place, et le DJ officiel, c'est… moi. Les mamies ont déjà des demandes.
Paulo : Radio Pommiers, 98.3 : la seule radio qu'on capte derrière la grange. À tout de suite !
```

Identifiants : `m26_radio_plan1` (Paulo), `m26_radio_plan2` (Jingle), `m26_radio_plan3` (Paulo), `m26_radio_plan4` (Paulo)

### Bloc M26-03 — ≈ 25 s, 56 mots

Scènes : m26_intro, m26_serviettes, m26_oups, m26_repel, m26_item, m26_catch, m26_hit, m26_done, m26_failed

```text
Gégé : La plage, c'est une cave sans toit. Je défends mon territoire.
Un Parisien : Je vais piquer une tête. Mes affaires ne risquent rien.
Paulo : Cinq serviettes, trois surveillants. Cônes de vision rouges au sol.
Le maître-nageur : Hé, monsieur !
Gégé : Je range.
Gégé : Une de moins.
Gégé : Voilà.
Gégé : Voilà.
Un Parisien : Où est ma serviette ? Tant pis, je rentre.
Le maître-nageur : Monsieur, on ne vole pas les serviettes.
```

Identifiants : `m26_intro_01` (Gégé), `m26_intro_02` (Un Parisien), `m26_serviettes_01` (Paulo), `m26_oups_01` (Le maître-nageur), `m26_repel_01` (Gégé), `m26_item_01` (Gégé), `m26_catch_01` (Gégé), `m26_hit_01` (Gégé), `m26_done_01` (Un Parisien), `m26_failed_01` (Le maître-nageur)

## M27 — DJ Musette

### Bloc M27-01 — ≈ 26 s, 64 mots

Scènes : m27_done, m27_failed, m27_intro

```text
Paulo : Feu d'artifice parfait. La foule applaudit. Les mamies aussi.
Mémé Odette : Un peu fort, mais bien.
Paulo : Panne de tempo. Les fusées ont été tirées dans le désordre.
Mémé Josette : C'était trop fort, mon petit.
Paulo : Trois cents personnes, une scène, un DJ. Et vingt mamies qui ont des choses à me dire.
Mémé Odette : Mets Dalida, mon petit.
Mémé Josette : Mon petit-fils veut du rap. Et où sont mes lunettes ?
```

Identifiants : `m27_done_plan1` (Paulo), `m27_done_plan2` (Mémé Odette), `m27_failed_plan1` (Paulo), `m27_failed_plan2` (Mémé Josette), `m27_intro_plan1` (Paulo), `m27_intro_plan2` (Mémé Odette), `m27_intro_plan3` (Mémé Josette)

### Bloc M27-02 — ≈ 29 s, 74 mots

Scènes : m27_radio, m27_intro

```text
Paulo : Quelle soirée ! Feu d'artifice parfait, les mamies ont dansé, et Mémé Odette trouve que c'était un peu fort. Donc parfait.
Jingle : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
Paulo : Alerte quinoa ! Des food-trucks parisiens débarquent place du marché. Et les Bretons viennent nous prêter main-forte.
Paulo : Vous êtes sur Radio Pommiers. Si vous entendez des vaches, c'est normal. Musique !
Paulo : Je suis le DJ, l'artificier et la cible des mamies.
Mémé Odette : Mets Dalida.
```

Identifiants : `m27_radio_plan1` (Paulo), `m27_radio_plan2` (Jingle), `m27_radio_plan3` (Paulo), `m27_radio_plan4` (Paulo), `m27_intro_01` (Paulo), `m27_intro_02` (Mémé Odette)

### Bloc M27-03 — ≈ 19 s, 42 mots

Scènes : m27_mix, m27_feu, m27_oups, m27_repel, m27_item, m27_catch, m27_hit, m27_done, m27_failed, répliques

```text
Paulo : Il faut mixer au tempo et esquiver les mamies. Facile.
Paulo : Feu d'artifice dans dix temps. Prêt ?
Mémé Josette : Mon petit, où sont mes lunettes ?
Paulo : Voilà.
Paulo : Voilà.
Paulo : Voilà.
Paulo : Voilà.
Mémé Odette : Un peu fort, mais bien.
Mémé Josette : C'était trop fort, mon petit.
Les : c'est trop fort
```

Identifiants : `m27_mix_01` (Paulo), `m27_feu_01` (Paulo), `m27_oups_01` (Mémé Josette), `m27_repel_01` (Paulo), `m27_item_01` (Paulo), `m27_catch_01` (Paulo), `m27_hit_01` (Paulo), `m27_done_01` (Mémé Odette), `m27_failed_01` (Mémé Josette), `m27_replique_01` (Les)

## M28 — Kikinoa Clash

### Bloc M28-01 — ≈ 23 s, 55 mots

Scènes : m28_done, m28_failed, m28_intro

```text
Un vendeur de quinoa : J'ai goûté la galette. Je change de métier.
Un Breton : Kenavo, Frouch ! Et merci pour le calva.
Un vendeur de quinoa : Dégustation de quinoa pour tout le monde !
Gégé : On se rattrapera. Avec une bonne galette.
Un vendeur de quinoa : Mangez conscient ! Sans gluten, sans calva, sans âme !
Un Breton : Kenavo, l'oppresseur ! Bretons et Normands, même combat !
Gégé : On les convertit à la galette. Avec le sourire.
```

Identifiants : `m28_done_plan1` (Un vendeur de quinoa), `m28_done_plan2` (Un Breton), `m28_failed_plan1` (Un vendeur de quinoa), `m28_failed_plan2` (Gégé), `m28_intro_plan1` (Un vendeur de quinoa), `m28_intro_plan2` (Un Breton), `m28_intro_plan3` (Gégé)

### Bloc M28-02 — ≈ 29 s, 74 mots

Scènes : m28_radio, m28_intro

```text
Paulo : Le quinoa a battu en retraite. Un vendeur a goûté la galette et change de métier. Merci les Bretons, kenavo !
Jingle : ♪ « Radio Pommiers… la radio qui a du jus ! »
Paulo : L'Inspectrice contrôle la distillerie à l'aube. Le vieux fût de 1987 de Gégé doit déménager. Discrètement.
Paulo : Petit message pour Mémé Odette : votre tarte est prête. Et pour les autres : la musique !
Gégé : Un convoi de food-trucks. Du quinoa. Place du marché.
Un Breton : Kenavo, l'oppresseur !
```

Identifiants : `m28_radio_plan1` (Paulo), `m28_radio_plan2` (Jingle), `m28_radio_plan3` (Paulo), `m28_radio_plan4` (Paulo), `m28_intro_01` (Gégé), `m28_intro_02` (Un Breton)

### Bloc M28-03 — ≈ 14 s, 29 mots

Scènes : m28_vague1, m28_vague2, m28_oups, m28_repel, m28_item, m28_catch, m28_hit, m28_done, m28_failed

```text
Paulo : Trois food-trucks en approche. Galettes prêtes !
Paulo : Seconde vague, plus rapide. Tenez bon.
Gégé : Raté.
Gégé : Galette !
Gégé : Voilà.
Gégé : Voilà.
Gégé : Voilà.
Un Breton : Kenavo, Frouch. Merci pour le calva.
Un vendeur de quinoa : Dégustation pour tout le monde !
```

Identifiants : `m28_vague1_01` (Paulo), `m28_vague2_01` (Paulo), `m28_oups_01` (Gégé), `m28_repel_01` (Gégé), `m28_item_01` (Gégé), `m28_catch_01` (Gégé), `m28_hit_01` (Gégé), `m28_done_01` (Un Breton), `m28_failed_01` (Un vendeur de quinoa)

## M29 — La cave de la carrière

### Bloc M29-01 — ≈ 18 s, 45 mots

Scènes : m29_done, m29_failed

```text
Inspectrice Hautefeuille : Rien dans la distillerie, rien dans la carrière. Je n'ai pourtant jamais été aussi suspicieuse.
Gégé : Trente-sept ans de patience. Et une bonne cave.
Inspectrice Hautefeuille : Un fût de 1987, sans déclaration. Je vais devoir noter ça.
Gégé : Je n'étais pas là. Le fût non plus.
```

Identifiants : `m29_done_plan1` (Inspectrice Hautefeuille), `m29_done_plan2` (Gégé), `m29_failed_plan1` (Inspectrice Hautefeuille), `m29_failed_plan2` (Gégé)

### Bloc M29-02 — ≈ 19 s, 49 mots

Scènes : m29_intro

```text
Gégé : Mon fût de 1987 ne doit pas dormir ici cette nuit. Il a besoin d'air frais. Et d'obscurité.
Ginette : Deux contrôleurs dans la cour. Et un troisième, plus loin, qui renifle.
Paulo : Cave d'affinage au fond de la carrière. Sept cent quatre-vingts mètres à pied. Bonne promenade.
```

Identifiants : `m29_intro_plan1` (Gégé), `m29_intro_plan2` (Ginette), `m29_intro_plan3` (Paulo)

### Bloc M29-03 — ≈ 28 s, 70 mots

Scènes : m29_radio

```text
Paulo : Rien dans la distillerie, rien dans la carrière. Le fût de 1987 vieillit tranquille. Trente-sept ans de patience.
Jingle : ♪ « Radio Pommiers, 98.3 : on presse, on mixe, on vous informe ! »
Paulo : Dernière nouvelle : le maire veut bâtir une usine de fringues sur le pré de Mémé Odette. Les oies ont un plan.
Paulo : La météo : il pleut. Ou il va pleuvoir. Ou il a plu. On est en Normandie. Allez, un disque !
```

Identifiants : `m29_radio_plan1` (Paulo), `m29_radio_plan2` (Jingle), `m29_radio_plan3` (Paulo), `m29_radio_plan4` (Paulo)

### Bloc M29-04 — ≈ 26 s, 67 mots

Scènes : m29_intro, m29_fut, m29_inspection, m29_trinquer, m29_oups

```text
Gégé : Demain à l'aube, l'Inspectrice contrôle la distillerie. Mon fût de 1987 prend l'air.
Ginette : À pied. Sur sept cents mètres. En roulant un fût.
Paulo : Contrôleurs en patrouille dans la cour. Un fût, une brouette, et du sang-froid.
Paulo : Ils ont suivi le parfum jusqu'à la carrière. Jus de pomme en réserve ?
L'Inspectrice : Un petit verre ? Strictement pour le contrôle.
L'Inspectrice : Ça sent la pomme, ici. Beaucoup.
```

Identifiants : `m29_intro_01` (Gégé), `m29_intro_02` (Ginette), `m29_fut_01` (Paulo), `m29_inspection_01` (Paulo), `m29_trinquer_01` (L'Inspectrice), `m29_oups_01` (L'Inspectrice)

### Bloc M29-05 — ≈ 18 s, 41 mots

Scènes : m29_repel, m29_item, m29_catch, m29_hit, m29_done, m29_failed, répliques

```text
Gégé : Un jus de pomme ? C'est la maison qui offre.
Gégé : Il est lourd, mais il est vieux, il a le droit.
Gégé : Voilà.
Gégé : Voilà.
L'Inspectrice : Rien à signaler. Strictement rien. Vraiment rien.
L'Inspectrice : Un fût sans déclaration. Je note.
Le contrôleur renifle le fût : Ça sent la pomme, monsieur.
```

Identifiants : `m29_repel_01` (Gégé), `m29_item_01` (Gégé), `m29_catch_01` (Gégé), `m29_hit_01` (Gégé), `m29_done_01` (L'Inspectrice), `m29_failed_01` (L'Inspectrice), `m29_replique_01` (Le contrôleur renifle le fût)

## M30 — Assaut Poul(allié)

### Bloc M30-01 — ≈ 18 s, 45 mots

Scènes : m30_done, m30_failed

```text
Le maire : Le ruban a fondu. L'usine aussi. Je ne sais plus s'il faut démissionner ou goûter.
Mémé Odette : Un pré, ça ne se bétonne pas. Ça se broute.
Le maire : Cérémonie réussie ! Merci à nos amies les oies pour l'ambiance.
Mémé Odette : On recommence demain. Avec plus de camembert.
```

Identifiants : `m30_done_plan1` (Le maire), `m30_done_plan2` (Mémé Odette), `m30_failed_plan1` (Le maire), `m30_failed_plan2` (Mémé Odette)

### Bloc M30-02 — ≈ 19 s, 49 mots

Scènes : m30_intro

```text
Mémé Odette : Mes petites ! Le nouveau maire inaugure demain une usine de fripes à deux euros, sur mon pré. C'est la guerre.
Le maire : Chers administrés ! Une usine, c'est des emplois, des vêtements qui durent une semaine et un parking !
Ginette : D'abord, le camembert. Ça donne du caractère. Et du volume.
```

Identifiants : `m30_intro_plan1` (Mémé Odette), `m30_intro_plan2` (Le maire), `m30_intro_plan3` (Ginette)

### Bloc M30-03 — ≈ 24 s, 62 mots

Scènes : m30_radio

```text
Paulo : Le pré de Mémé Odette est sauvé ! L'usine a fondu sous les fientes. Le maire hésite entre démissionner et goûter.
Jingle : ♪ « Radio Pommiers… même les vaches nous écoutent ! »
Paulo : Voilà, Frouch, c'était la dernière de la saison. Merci d'avoir écouté Radio Pommiers. Gardez le calva au frais.
Paulo : Bonne nuit, Frouch. Ici Paulo, je rends l'antenne. Et je garde les disques.
```

Identifiants : `m30_radio_plan1` (Paulo), `m30_radio_plan2` (Jingle), `m30_radio_plan3` (Paulo), `m30_radio_plan4` (Paulo)

### Bloc M30-04 — ≈ 27 s, 67 mots

Scènes : m30_intro, m30_camembert, m30_piste, m30_decollage

```text
Mémé Odette : Mes petites ! Une usine de fripes à deux euros sur mon pré : on riposte par les airs.
Ginette : Je prends les poules. Elles ont des comptes à régler avec le ruban.
Mémé Odette : Une oie qui n'a pas mangé de camembert ne largue que du blanc de poule.
Mémé Odette : À la piste d'envol, tout le monde ! Formation en V, le bec dans le vent.
Mémé Odette : Décollage ! Honk honk, mes aviatrices !
```

Identifiants : `m30_intro_01` (Mémé Odette), `m30_intro_02` (Ginette), `m30_camembert_01` (Mémé Odette), `m30_piste_01` (Mémé Odette), `m30_decollage_01` (Mémé Odette)

### Bloc M30-05 — ≈ 28 s, 66 mots

Scènes : m30_bombe, m30_largage, m30_fonte, m30_oups, m30_repel, m30_item, m30_catch, m30_hit, m30_done

```text
Paulo : Cap sur l'usine. Les fientes sont à volonté, le vent est de face.
Mémé Odette : Larguez ! Qu'il pleuve du solide !
Le maire : Mon usine ! Elle coule ? Mais c'est du béton écologique, garanti trois jours !
Le maire : Mes vigiles ! À moi !
Mémé Odette : Un honk bien placé, ma fille.
Mémé Odette : Miam. Un de plus.
Mémé Odette : Voilà.
Mémé Odette : Voilà.
Le maire : Le ruban a fondu. L'usine aussi.
Mémé Odette : Un pré, ça ne se bétonne pas. Ça se broute.
```

Identifiants : `m30_bombe_01` (Paulo), `m30_largage_01` (Mémé Odette), `m30_fonte_01` (Le maire), `m30_oups_01` (Le maire), `m30_repel_01` (Mémé Odette), `m30_item_01` (Mémé Odette), `m30_catch_01` (Mémé Odette), `m30_hit_01` (Mémé Odette), `m30_done_01` (Le maire), `m30_done_02` (Mémé Odette)

### Bloc M30-06 — ≈ 3 s, 8 mots

Scènes : m30_failed

```text
Le maire : Cérémonie réussie ! Merci aux oies pour l'ambiance.
```

Identifiants : `m30_failed_01` (Le maire)

