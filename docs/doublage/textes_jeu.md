# Frouch City — textes du jeu hors dialogues (pour le doublage)

Export automatique (`tools/export_dialogues.py`) : messages radio de Paulo, journal de mission, consignes, champs des missions (résumés, actions des PNJ, libellés), cartons de cinématique.
Le texte entre guillemets « » et précédé d'un nom (`Miss Janvier : « … »`) est repris à part comme **réplique dans le texte** avec son locuteur (deviné d'après le nom : à vérifier ; à doubler). Le reste est du texte d'interface (journal, consigne) : à doubler seulement si vous voulez un narrateur.
Les `%d` / `%s` sont des valeurs insérées par le jeu (nombres, noms) : à remplacer ou à éviter pour un doublage.

## Commun — 


### journal de mission

- %s a franchi la ligne !  `mission_generic.gd`
- %s livré (%d/%d).  `mission_generic.gd`
- %s monte dans le tracteur.  `mission_generic.gd`
- Décollage en formation de guerre aérienne !  `mission_generic.gd`
- L'usine se met à couler… %d %%  `mission_generic.gd`
- Le temps est écoulé.  `mission_generic.gd`
- Mission accomplie : %d erreur(s).  `mission_generic.gd`
- Pas assez au rythme.  `mission_generic.gd`
- Plus de fientes : l'usine tient encore debout.  `mission_generic.gd`
- Plus de munitions.  `mission_generic.gd`
- Raté…  `mission_generic.gd`
- Retournez à la fronde : c'est le soutien-gorge rose qui lance les pastèques !  `mission_generic.gd`
- Trop d'erreurs : la mission est ratée.  `mission_generic.gd`
- Trop de passages : la mission est ratée.  `mission_generic.gd`
- Vous franchissez la ligne en %s position sur %d !  `mission_generic.gd`

## M01 — Le Calva de Tonton Gégé


### carton de cinématique (subtitle)

- Chapitre 2 · Tuning du samedi soir  `m01_bridge`
- Samedi · 17 h 00 · Frouch  `m01_intro`

### carton de cinématique (title)

- À suivre…  `m01_bridge`
- Le Calva de Tonton Gégé  `m01_intro`

### consigne (objectif)

- Barrage de gendarmes ! %s. Décision dans %d s, sinon Ginette s'en charge.  `mission_m01.gd`
- Conduisez avec douceur : nids-de-poule, tracteur et vaches font casser ! Klaxon [H]. Suivez les chevrons jaunes : les checkpoints dans l'ordre (%d/%d passés), puis le barrage du Bosc-Tenney ; le stand du Comité est juste derrière.  `mission_m01.gd`
- Dernier checkpoint passé : le barrage de l'avenue du Bosc-Tenney est droit devant. Doucement !  `mission_m01.gd`
- Le barrage : on discute avec le gendarme…  `mission_m01.gd`
- Le barrage est ouvert. Le stand du Comité des fêtes est juste après, sur la même avenue : déchargez les bouteilles.  `mission_m01.gd`
- Mission accomplie.  `mission_m01.gd`
- Mission échouée.  `mission_m01.gd`
- Récupérez les %d caisses (cave, grange, poulailler, fumier) et chargez-les dans la camionnette. Reste : %d.  `mission_m01.gd`

### message radio

- **Paulo** : Barrage en vue plus loin : un gendarme et sa moustache. Ginette est en position, Kévin aussi.  `mission_m01.gd`
- **Paulo** : Dernier checkpoint ! Le barrage est devant vous, doucement.  `mission_m01.gd`
- **Paulo** : La voie est libre ! Le stand du Comité est juste après le barrage, sur la même avenue : je vous vois d'ici.  `mission_m01.gd`
- **Paulo** : Le barrage est devant vous ! Moi je dis : laissez parler Ginette.  `mission_m01.gd`
- **Paulo** : Les vaches ! Elles sont trois, elles broutent le bitume. Un coup de klaxon et elles décampent.  `mission_m01.gd`
- **Paulo** : Plus que trois minutes avant la fin de la foire !  `mission_m01.gd`
- **Paulo** : Sur la route : des nids-de-poule, un tracteur et, paraît-il, des vaches. Klaxonnez [H] !  `mission_m01.gd`
- **Paulo** : Tout est à bord ? Alors roulez doux : chaque cahot coûte une bouteille.  `mission_m01.gd`
- **Paulo** : Tracteur devant ! Il fait du 11 à l'heure, c'est Lepommier, il ne s'arrête jamais.  `mission_m01.gd`
- **Paulo** : Vous arrivez au barrage sans passer les checkpoints : retournez au checkpoint %d.  `mission_m01.gd`
- **Paulo** : Vous passez à contresens : refaites le checkpoint %d dans le bon sens !  `mission_m01.gd`

### journal de mission

- %s prend une caisse (%s).  `mission_m01.gd`
- Aïe ! %d bouteille%s cassée%s (choc à %d km/h).  `mission_m01.gd`
- Barrage ! [1] Bluffer · [2] Contourner (+%d s) · [3] Diversion de Kévin. Décidez vite.  `mission_m01.gd`
- C'est parti : %d bouteilles de calva à livrer à la foire !  `mission_m01.gd`
- Caisse chargée : %d bouteilles à bord.  `mission_m01.gd`
- Checkpoint %d/%d franchi.  `mission_m01.gd`
- Dernier checkpoint passé : le barrage est droit devant.  `mission_m01.gd`
- Des vaches traversent la route ! Freinez, ou klaxonnez [H] pour les presser.  `mission_m01.gd`
- Détour par les chemins de terre : +%d s au compteur.  `mission_m01.gd`
- Ginette s'avance : « Bonjour mon p'tit gars, c'est pour la bonne cause ! »  `mission_m01.gd`
- Kévin hurle « Au feu ! » en agitant un fanion : tous les gendarmes courent. La voie est libre !  `mission_m01.gd`
- Le tracteur tourne dans un champ : la route est libre.  `mission_m01.gd`
- Les vaches ont dégagé la route. Bonne continuation !  `mission_m01.gd`
- Livré ! %d bouteilles au stand du Comité des fêtes. Médaille : %s. +%d €.  `mission_m01.gd`
- Nid-de-poule : vous passez doucement, rien de cassé.  `mission_m01.gd`
- Nid-de-poule à %d km/h : %d bouteille%s de moins !  `mission_m01.gd`
- Pas de Kévin à portée : la diversion tombe à plat (+%d s). Choisissez autre chose.  `mission_m01.gd`
- Paulo :   `mission_m01.gd`
- Personne ne dit rien : Ginette prend la parole.  `mission_m01.gd`
- Personne ne dit rien : on contourne par les chemins.  `mission_m01.gd`
- Pouet pouet !  `mission_m01.gd`
- Raté ! Le gendarme « goûte pour vérifier » : %d bouteilles saisies.  `mission_m01.gd`
- Tout est chargé. Cap sur le barrage de l'avenue du Bosc-Tenney !  `mission_m01.gd`
- Un tracteur s'engage sur la route, devant vous. Doublez prudemment… ou prenez votre mal en patience.  `mission_m01.gd`
- Vous tentez le bluff, sans Ginette pour amadouer le gendarme…  `mission_m01.gd`
- Ça passe : le gendarme lève la barrière en souriant.  `mission_m01.gd`

### réplique dans le texte

- **Ginette** : Bonjour mon p'tit gars, c'est pour la bonne cause !  `mission_m01.gd`

## M02 — Tuning du samedi soir


### carton de cinématique (subtitle)

- Chapitre 3 · Battle de sono  `m02_bridge`
- Samedi · 19 h 00 · le garage de Kévin  `m02_intro`

### carton de cinématique (title)

- À suivre…  `m02_bridge`
- Tuning du samedi soir  `m02_intro`

### consigne (objectif)

- 400 m ! Turbo [Maj] quand le moteur est lancé (%s).  `mission_m02.gd`
- Essai routier : montez dans la Fusée, passez les %d contrôles jusqu'au parking du rendez-vous. Radar : 30 km/h !  `mission_m02.gd`
- Jury passé (%d/%d). Rendez-vous sur la ligne de départ du drag : E pour lancer. Turbo : Maj (une seule fois, moteur lancé !).  `mission_m02.gd`
- Montage : appuyez sur E quand le curseur est dans la zone verte (pièce %d/%d).  `mission_m02.gd`
- Prêt ? %d…  `mission_m02.gd`
- Samedi soir raté.  `mission_m02.gd`
- Samedi soir terminé.  `mission_m02.gd`
- Trouvez %d pièces avant 22 h : la casse (furtif, gratuit), l'annonce (marchandage), Auto Bling 27 (cher) ou la cour de Dylan (volé). Puis direction le garage de Kévin.  `mission_m02.gd`

### journal de mission

- %d…  `mission_m02.gd`
- %s : « Tope là ! » Pot d'échappement acheté %d €.  `mission_m02.gd`
- %s embarque les néons de Dylan ! Recherché niveau 1 : la gendarmerie rôde. Dylan reconnaîtra ses pièces.  `mission_m02.gd`
- %s fouille la casse en silence…  `mission_m02.gd`
- %s monté%s : %s.  `mission_m02.gd`
- %s n'a pas de quoi offrir %d €.  `mission_m02.gd`
- Achat chez Auto Bling 27 : %s pour %d €.  `mission_m02.gd`
- Bingo : un jeu de jantes presque neuves dans la casse ! Personne ne vous a vu.  `mission_m02.gd`
- FLASH ! %d km/h au radar : amende de %d €.  `mission_m02.gd`
- Il est 22 h : le samedi soir est fini, la Fusée reste au garage.  `mission_m02.gd`
- Kévin déroule le cric : %d pièces à monter. Appuyez quand le curseur est dans la zone verte !  `mission_m02.gd`
- La Fusée est prête ! Essai routier : passez tous les points de contrôle, et levez le pied devant le radar.  `mission_m02.gd`
- La casse ne contient rien d'autre d'intéressant : vous avez déjà des jantes.  `mission_m02.gd`
- La gendarmerie vous a oublié (recherché : 0).  `mission_m02.gd`
- Le jury délibère : look %d, son %d, présence %d. Note finale : %d/%d%s  `mission_m02.gd`
- Le père Bernard hésite : « Tu t'approches… mais pas assez. » (réessayez dans %d s : proposez un peu plus)  `mission_m02.gd`
- Le père Bernard refuse : « Pour ce prix-là, je le garde ! » (réessayez dans %d s : bien plus haut)  `mission_m02.gd`
- Les moteurs rugissent ! Départ dans 3…  `mission_m02.gd`
- PARTEZ !  `mission_m02.gd`
- Perdu : Dylan passe en premier. Mais la Fusée a été présentée !  `mission_m02.gd`
- Place au drag : rendez-vous sur la ligne de départ, 400 m contre Dylan. Un seul turbo, à lancer quand le moteur est lancé !  `mission_m02.gd`
- Point de contrôle %d/%d franchi.  `mission_m02.gd`
- Raté ! %s monté de travers (−%d point au jury).  `mission_m02.gd`
- Samedi, 18 h 30. Budget : %d € (400 € + vos gains précédents). Trouvez %d pièces avant 22 h !  `mission_m02.gd`
- TURBO ! Accrochez-vous !  `mission_m02.gd`
- TURBO TROP TÔT ! Le moteur a surchauffé : plus que %d km/h.  `mission_m02.gd`
- Trop cher : %s coûte %d €, il vous reste %d €.  `mission_m02.gd`
- VICTOIRE ! Vous passez la ligne en %.1f s, Dylan est derrière.  `mission_m02.gd`
- Vous avez déjà : %s.  `mission_m02.gd`

### réplique dans le texte

- **Le père Bernard** : Tu t'approches… mais pas assez.  `mission_m02.gd`
- **Le père Bernard** : Pour ce prix-là, je le garde !  `mission_m02.gd`

## M03 — Battle de sono


### carton de cinématique (subtitle)

- Chapitre 4 · Le méchoui de la Saint-Jean  `m03_bridge`
- Dimanche · 14 h 00 · lotissement des Pommiers  `m03_intro`

### carton de cinématique (title)

- À suivre…  `m03_bridge`
- Battle de sono  `m03_intro`

### consigne (objectif)

- Battle gagnée ! Prochaine mission : le méchoui, place des fêtes (suivez le rendez-vous sur la carte).  `mission_m03.gd`
- Battle perdue.  `mission_m03.gd`
- Les gendarmes sont là : répondez (touches 1 à 3), %d s !  `mission_m03.gd`
- Manche %d terminée. Prochaine manche dans %d s.  `mission_m03.gd`
- Manche %d — allez à la sono (marqueur « Votre sono ») et préparez-vous : appuyez sur la flèche qui arrive (← ↓ ↑ →) quand elle touche la ligne. Début dans %d…  `mission_m03.gd`
- Manche %d — montez sur la scène (marqueur « Votre sono ») : le rythme démarre dès que vous y êtes. Flèches ← ↓ ↑ → pour jouer.  `mission_m03.gd`
- Rassemblez le matériel avant la nuit (%s) : %s.  `mission_m03.gd`
- Restez près de la sono et appuyez sur la flèche du clavier (← ↓ ↑ →) qui touche la ligne, à chaque coup de grosse caisse.%s  `mission_m03.gd`

### journal de mission

- %s déjoue le sabotage !  `mission_m03.gd`
- %s prend %s.  `mission_m03.gd`
- Barbecue : les gendarmes se resservent de merguez, la nuisance retombe.  `mission_m03.gd`
- Ginette tient les portes : +%d points d'ambiance.  `mission_m03.gd`
- Le Clos Fleuri est accusé à tort : les gendarmes filent chez eux.  `mission_m03.gd`
- Le Clos Fleuri l'emporte : demain, il faudra faire plus fort.  `mission_m03.gd`
- Le son est coupé : rebranchez la rallonge !  `mission_m03.gd`
- Lemoine, le voisin, débarque : Ginette le retient à la porte.  `mission_m03.gd`
- Lemoine, le voisin, débarque en robe de chambre (+8 % de nuisance).  `mission_m03.gd`
- Les gendarmes arrivent (nuisance %d %%) !  `mission_m03.gd`
- Les gendarmes n'ont pas eu de réponse : ils notent le tapage (+10 %).  `mission_m03.gd`
- Manche %d : %s (%d à %d).  `mission_m03.gd`
- Manche %d/%d.  `mission_m03.gd`
- Merguez pour tout le monde : la foule applaudit (+3 points).  `mission_m03.gd`
- Montez sur la scène (repère « Votre sono ») : le rythme démarre dès que vous y êtes.  `mission_m03.gd`
- Personne ne vous croit : « C'est bien chez vous que ça fait du bruit ! »  `mission_m03.gd`
- Sabotage réussi : %s  `mission_m03.gd`
- Samedi soir. Rassemblez le caisson, la rallonge et le groupe électrogène : 5 minutes !  `mission_m03.gd`
- Sur scène : le rythme démarre !  `mission_m03.gd`
- Tout le matériel est là : la sono des Pommiers est montée. À vous la première manche !  `mission_m03.gd`
- VICTOIRE ! Le Clos Fleuri range ses enceintes. %s  `mission_m03.gd`

### réplique dans le texte

- **Personne** : C'est bien chez vous que ça fait du bruit !  `mission_m03.gd`

## M04 — Le méchoui de la Saint-Jean


### carton de cinématique (subtitle)

- Chapitre 5 · Les vaches sont de sortie  `m04_bridge`
- Lundi · 18 h 00 · la place de la fête  `m04_intro`

### carton de cinématique (title)

- À suivre…  `m04_bridge`
- Le méchoui de la Saint-Jean  `m04_intro`

### consigne (objectif)

- Allumez le bûcher de la Saint-Jean (près de la lueur rouge).  `mission_m04.gd`
- Fête ratée.  `mission_m04.gd`
- Fête terminée.  `mission_m04.gd`
- Rapportez le matériel du méchoui (%s) : %s.  `mission_m04.gd`
- Servez les huit assiettes (%s) : prenez-les au foyer, portez-les aux tables.  `mission_m04.gd`
- Tenez le feu dans la zone ▒ en attisant (E répété) : trop froid, ça ne cuit pas ; trop chaud, ça brûle. Chassez les chiens !  `mission_m04.gd`

### journal de mission

- %s allume le bûcher : le feu d'artifice éclate !  `mission_m04.gd`
- %s chasse le chien !  `mission_m04.gd`
- %s prend %s.  `mission_m04.gd`
- %s prend une assiette de méchoui.  `mission_m04.gd`
- %s sert la table %d.  `mission_m04.gd`
- Kévin chasse le chien !  `mission_m04.gd`
- L'agneau est doré ! Huit assiettes à servir aux quatre tables, vite !  `mission_m04.gd`
- Satisfaction du village : %d %%. Le Comité des fêtes fera mieux l'an prochain.  `mission_m04.gd`
- Satisfaction du village : %d %%. Médaille : %s.  `mission_m04.gd`
- Tout est là : la broche est montée, le charbon rougeoie. Attisez, il faut tenir le feu !  `mission_m04.gd`
- Un chien errant flaire le méchoui !  `mission_m04.gd`
- Un chien file avec un gigot ! (%d/%d perdus)  `mission_m04.gd`
- Veille de la Saint-Jean. Rapportez l'agneau, la broche et le charbon : 4 minutes !  `mission_m04.gd`

### mission (summary)

- Le Comité des fêtes compte sur vous : un agneau à la broche pour huit convives, le feu de la Saint-Jean à allumer, et des chiens du quartier qui ont flairé la bonne affaire.  `m04_mechoui_saint_jean.json`

## M05 — Les vaches sont de sortie


### carton de cinématique (subtitle)

- Chapitre 6 · Les courses de 8 h  `m05_bridge`
- Mardi · 4 h 00 · la ferme de Mémé Odette  `m05_intro`

### carton de cinématique (title)

- À suivre…  `m05_bridge`
- Les vaches sont de sortie  `m05_intro`

### consigne (objectif)

- Les vaches courent toujours.  `mission_m05.gd`
- Les vaches sont rentrées.  `mission_m05.gd`
- Rabattez les vaches dans l'enclos : elles fuient les gens, placez-vous derrière elles. Sifflez (E) pour les pousser de loin.  `mission_m05.gd`
- Toutes les vaches sont dedans : fermez la barrière de l'enclos !  `mission_m05.gd`

### journal de mission

- %d vache(s) sur %d à l'abri : %s.  `mission_m05.gd`
- %s est dans l'enclos ! (%d/%d)  `mission_m05.gd`
- %s ferme la barrière.  `mission_m05.gd`
- Le laitier arrive : le temps est écoulé.  `mission_m05.gd`
- Les huit vaches sont rentrées ! Fermez la barrière avant qu'elles ne changent d'avis.  `mission_m05.gd`
- Quatre heures du matin : la barrière de Mémé Odette est restée ouverte ! Rabattez les huit vaches dans l'enclos.  `mission_m05.gd`
- Seulement %d vache(s) sur %d : Mémé Odette ira chercher les autres en pantoufles.  `mission_m05.gd`

### mission (summary)

- Au petit matin, la barrière de Mémé Odette est restée ouverte : huit vaches normandes se promènent dans le pré. Il faut les rabattre dans l'enclos avant que le laitier ne passe.  `m05_vaches_en_goguette.json`

## M06 — Les courses de 8 h


### carton de cinématique (subtitle)

- Chapitre 7 · Le jus de pomme de Tonton Gégé  `m06_bridge`
- Mardi · 8 h 00 · Le Panier de Frouch  `m06_intro`

### carton de cinématique (title)

- À suivre…  `m06_bridge`
- Les courses de 8 h  `m06_intro`

### consigne (objectif)

- Comptez la monnaie : E quand le curseur est dans la zone ▒. Prenez votre temps (la file, un peu moins).  `mission_m06.gd`
- Courses ratées.  `mission_m06.gd`
- Courses terminées.  `mission_m06.gd`
- Le cabas est plein : passez en caisse (à droite, caisse 2).  `mission_m06.gd`
- Liste de courses : %s.  `mission_m06.gd`
- Sortez du magasin : la porte automatique vous attend.  `mission_m06.gd`

### journal de mission

- %s : « Après vous, je vous en prie ! » La file s'écoule.  `mission_m06.gd`
- %s lit l'étiquette : « Sans conservateurs… »  `mission_m06.gd`
- Caisse 2 : Josette vous sourit. Il vous faut 17,43 € en petite monnaie.  `mission_m06.gd`
- Dans le cabas : %s (%d/%d).  `mission_m06.gd`
- Huit heures. Le Panier de Frouch ouvre ses portes. Six articles sur la liste, deux kilomètres à l'heure : prenez votre temps.  `mission_m06.gd`
- Il est %s quand vous sortez : le magasin a fermé pour la pause de midi.  `mission_m06.gd`
- Mme Hubert : « Ah, mais c'est vous ! Je vous raconte pour ma hanche… »  `mission_m06.gd`
- Payé ! Josette tamponne le ticket. Dirigez-vous vers la sortie.  `mission_m06.gd`
- Pièce %d/%d : « Voilà, voilà. »  `mission_m06.gd`
- Sortie du magasin à %s : %s. %d incident(s), %d « Après vous ».  `mission_m06.gd`
- Un client : « Dites donc, vous allez bouger ?! » (incident %d/%d, +%d s)  `mission_m06.gd`
- « Ah non, pas cette pièce-là… » Elle fouille encore dans son porte-monnaie (+%d s).  `mission_m06.gd`
- « Bon, faut que j'y aille ! » Mme Hubert est vexée pour trois minutes.  `mission_m06.gd`

### mission (summary)

- Huit heures, ouverture du Panier de Frouch. Vous avez six articles sur votre liste, un cabas à roulettes et toute la patience du monde. Les autres clients, eux, ont un train à prendre. Vous avancez à 2 à l'heure : la file derrière vous aussi.  `m06_courses_de_8h.json`

### réplique dans le texte

- **Mme Hubert** : Ah, mais c'est vous ! Je vous raconte pour ma hanche…  `mission_m06.gd`
- **Pièce** : Voilà, voilà.  `mission_m06.gd`
- **Un** : Dites donc, vous allez bouger ?!  `mission_m06.gd`

## M07 — Le jus de pomme de Tonton Gégé


### carton de cinématique (subtitle)

- Chapitre 8 · Les oies font grève  `m07_bridge`
- Mercredi · 16 h 00 · la fête de la pomme  `m07_intro`

### carton de cinématique (title)

- À suivre…  `m07_bridge`
- Le jus de pomme de Tonton Gégé  `m07_intro`

### consigne (objectif)

- Accident.  `mission_m07.gd`
- Courez aux toilettes publiques (flèche) avant l'accident ! Serrez (E) si ça devient trop dur.  `mission_m07.gd`
- Soulagement.  `mission_m07.gd`
- Trop de monde aux toilettes publiques : rentrez chez vous (flèche : la maison, là-bas) avant l'accident. Courez, serrez (E).  `mission_m07.gd`

### journal de mission

- %s n'a pas tenu. PRRRRRT ! On fera comme si de rien n'était (le voisin a tout vu).  `mission_m07.gd`
- %s ouvre la porte, fonce, et… AAAAAH. Sauvé !  `mission_m07.gd`
- Chez vous avec %d %% de pression : %s.  `mission_m07.gd`
- Fête de la pomme, seize heures. Le jus de Gégé était « un peu vif » : ça gargouille. Vite, aux toilettes publiques, juste là-bas !  `mission_m07.gd`
- Ginette : « J'ai la clé ! » Elle ouvre la porte à la volée.  `mission_m07.gd`
- Kévin occupe Mme Hubert : « Dites donc, ma tante, vous avez vu mon fanion ? » Vous passez.  `mission_m07.gd`
- La clé était sous le pot de fleurs, évidemment. La porte s'ouvre !  `mission_m07.gd`
- Le chien du portail aboie : sursaut ! (+%d %%)  `mission_m07.gd`
- Le temps est écoulé : la nuit tombe sur la fête de la pomme, et sur vos bonnes résolutions. PRRRT.  `mission_m07.gd`
- Les muscles lâchent ! Impossible de serrer pendant %d s.  `mission_m07.gd`
- Mme Hubert : « Ah, mais c'est vous ! Je vous raconte pour ma hanche… »  `mission_m07.gd`
- Soulagé aux toilettes publiques : médaille de bronze, mais la dignité est sauve.  `mission_m07.gd`
- Toilettes publiques : « Occupé ! » Il y a encore la queue, tout le village a bu le même jus…  `mission_m07.gd`
- Toujours trop de monde, la queue n'avance pas : il va falloir rentrer chez vous, vite !  `mission_m07.gd`
- « Bon, faut que j'y aille ! » Mme Hubert est vexée.  `mission_m07.gd`

### mission (summary)

- Fête de la pomme, seize heures. Le jus « maison » de Tonton Gégé était un peu vif : ça gargouille, ça se tord. D'abord, courez aux toilettes publiques… où il y a trop de monde et encore la queue. Alors, seulement alors, il faut rentrer chez vous, tout là-bas, au bout de la rue. Courez, serrez, négociez avec Mme Hubert, et ne vous faites surtout pas dessus.  `m07_jus_de_pomme.json`

### réplique dans le texte

- **Ginette** : J'ai la clé !  `mission_m07.gd`
- **Kévin** : Dites donc, ma tante, vous avez vu mon fanion ?  `mission_m07.gd`
- **Mme Hubert** : Ah, mais c'est vous ! Je vous raconte pour ma hanche…  `mission_m07.gd`
- **Toilettes** : Occupé !  `mission_m07.gd`

## M08 — Les oies font grève


### carton de cinématique (subtitle)

- Le Label est à Frouch · merci à tout le village  `m08_epilogue`
- Vendredi · 17 h 00 · la mare de Mémé Odette  `m08_intro`

### carton de cinématique (title)

- Frouch City  `m08_epilogue`
- Les oies font grève  `m08_intro`

### consigne (objectif)

- Le train arrive : installez les oies sur la voie, devant lui !  `mission_m08.gd`
- Le train est arrêté : gardez au moins %d oies sur la voie pendant %d s. Criez pour les rassurer et pour faire reculer le garde-barrière !  `mission_m08.gd`
- Le train est arrêté : les Parisiens descendent.  `mission_m08.gd`
- Le train est passé.  `mission_m08.gd`
- Vous êtes l'oie meneuse : criez « HONK ! » (E) près des oies de la mare pour qu'elles vous suivent, puis menez-les sur la voie ferrée.  `mission_m08.gd`

### journal de mission

- Le Train des Vacances de 17 h 42 approche ! Les oies sur la voie, vite !  `mission_m08.gd`
- Le train est bloqué ! %s Les Parisiens descendent, sortent leurs téléphones et… se laissent attendrir.  `mission_m08.gd`
- Le train s'arrête devant les oies ! Tenez la voie pendant %d secondes.  `mission_m08.gd`
- Trop peu d'oies pour impressionner le train : il repartira dès qu'on aura le dos tourné.  `mission_m08.gd`
- Trop peu d'oies sur la voie : le train redémarre !  `mission_m08.gd`
- Vendredi, 17 h : le Train des Vacances ramène les Parisiens à 17 h 42. Rassemblez la basse-cour d'un « HONK ! » et barrez la voie !  `mission_m08.gd`
- « HONK ! » : le garde-barrière a sursauté, il bat en retraite.  `mission_m08.gd`

### mission (summary)

- Vendredi, 17 h : le Train des Vacances ramène les Parisiens à 17 h 42. Les oies de Mémé Odette ont décidé de leur réserver un accueil… bloquant. Vous êtes l'oie meneuse : un « HONK ! » rassemble la basse-cour, un autre la rassure, et un troisième fait reculer le garde-barrière. Le train s'arrête toujours : personne n'est blessé, tout le monde finit par prendre des photos.  `m08_oies_en_greve.json`

## M09 — Le siège des Bretons


### carton de cinématique (subtitle)

- Fin de la saison 1 · le village tient bon  `m09_epilogue`
- Pluie · beurre salé · camembert  `m09_intro`

### carton de cinématique (title)

- Frouch City  `m09_epilogue`
- Le siège des Bretons  `m09_intro`

### consigne (objectif)

- Feu ! Regardez la fumée verte faire fuir les Bretons.  `mission_m09.gd`
- Le village est englouti sous le beurre salé.  `mission_m09.gd`
- Les Bretons sont repartis sous la pluie. Frouch est sauvée.  `mission_m09.gd`
- Portez votre camembert à la catapulte (marqueur) et chargez-le (E) : %d sur %d.  `mission_m09.gd`
- Prenez un camembert à un étal (E), portez-le à la catapulte, chargez-le : %d sur %d. Fuyez les flaques de beurre !  `mission_m09.gd`

### journal de mission

- %s prend un bloc de beurre salé de plein fouet : ça glisse !  `mission_m09.gd`
- %s prend un camembert.  `mission_m09.gd`
- Camembert chargé : %d sur %d.  `mission_m09.gd`
- Dix camemberts à bord : FEU !  `mission_m09.gd`
- Il pleut des Bretons en ciré jaune, et du beurre salé sur les façades ! Dix camemberts dans la catapulte, vite.  `mission_m09.gd`
- Le village est englouti sous le beurre salé : il faudra tout nettoyer au savon noir.  `mission_m09.gd`
- Les Bretons s'enfuient sous la pluie, dans la fumée verte : %s.  `mission_m09.gd`

### mission (summary)

- Sous la pluie, des Bretons en ciré jaune débarquent et lancent du beurre salé sur les façades du village. Il faut remplir la catapulte de la Saint-Camembert avec dix camemberts avant que le village ne soit englouti, puis tirer : la fumée verte fera le reste.  `m09_siege_des_bretons.json`

## M10 — La foire aux fromages


### carton de cinématique (subtitle)

- coulants, mais pas trop  `m10_intro`

### carton de cinématique (title)

- La foire aux fromages  `m10_intro`

### mission (deliver/label)

- Plateau du jury  `m10_foire_aux_fromages.json`

### mission (done_text)

- Mission accomplie : La foire aux fromages.  `m10_foire_aux_fromages.json`

### mission (failed_text)

- Mission ratée : La foire aux fromages.  `m10_foire_aux_fromages.json`

### mission (intro_log)

- Le jury ouvre dans quatre minutes. Gare à l'espion en ciré jaune.  `m10_foire_aux_fromages.json`

### mission (items/label)

- Camembert n°1  `m10_foire_aux_fromages.json`
- Camembert n°2  `m10_foire_aux_fromages.json`
- Camembert n°3  `m10_foire_aux_fromages.json`
- Camembert n°4  `m10_foire_aux_fromages.json`
- Camembert n°5  `m10_foire_aux_fromages.json`

### mission (pests/hit_text)

- L'espion goûte un camembert « pour vérifier » !  `m10_foire_aux_fromages.json`

### mission (pests/label)

- Espion breton  `m10_foire_aux_fromages.json`

### mission (pests/repel_text)

- L'espion repart, vexé, avec un peu de croûte.  `m10_foire_aux_fromages.json`

### mission (points/at/label)

- Jury de la foire  `m10_foire_aux_fromages.json`

### mission (summary)

- La foire ouvre à 14 h et la fromagerie est en panne de froid : rapatrier cinq camemberts jusqu'au stand du jury sans les laisser couler, pendant qu'un espion breton veut les « goûter pour vérifier ».  `m10_foire_aux_fromages.json`

### mission (text)

- Présentez-vous devant le jury, assis sous l'auvent  `m10_foire_aux_fromages.json`
- Rapportez les camemberts au stand du jury avant qu'ils ne coulent  `m10_foire_aux_fromages.json`

## M11 — Course de tracteurs


### carton de cinématique (subtitle)

- à 8 à l'heure  `m11_intro`

### carton de cinématique (title)

- Course de tracteurs  `m11_intro`

### mission (done_text)

- Mission accomplie : Course de tracteurs.  `m11_course_de_tracteurs.json`

### mission (failed_text)

- Mission ratée : Course de tracteurs.  `m11_course_de_tracteurs.json`

### mission (intro_log)

- Quatre tracteurs de front sur la ligne, un circuit de boue devant : montez dans le vôtre (E), deux tours, portes dans l'ordre. Ça glisse, les flaques freinent, et Dylan a son turbo à purin.  `m11_course_de_tracteurs.json`

### mission (pests/hit_text)

- Une poule écrasée ! L'Inspectrice grimace.  `m11_course_de_tracteurs.json`

### mission (pests/label)

- Poule de Ginette  `m11_course_de_tracteurs.json`

### mission (pests/repel_text)

- La poule s'écarte, outrée.  `m11_course_de_tracteurs.json`

### mission (points/at/label)

- Ligne (tour 1)  `m11_course_de_tracteurs.json`
- Tour 1 · porte n°1  `m11_course_de_tracteurs.json`
- Tour 1 · porte n°2  `m11_course_de_tracteurs.json`
- Tour 1 · porte n°3  `m11_course_de_tracteurs.json`
- Tour 2 · porte n°1  `m11_course_de_tracteurs.json`
- Tour 2 · porte n°2  `m11_course_de_tracteurs.json`
- Tour 2 · porte n°3  `m11_course_de_tracteurs.json`

### mission (race/rivals/label)

- Dylan (turbo à purin)  `m11_course_de_tracteurs.json`
- M. Lepommier  `m11_course_de_tracteurs.json`

### mission (summary)

- Le concours de tracteurs de la foire récompense la précision, pas la vitesse. Dylan a truqué le sien (turbo à purin) : il faut gagner, sur un circuit de motocross plein de boue, la course contre trois rivaux, sans écraser de poule.  `m11_course_de_tracteurs.json`

### mission (text)

- Motocross de tracteurs dans la boue : deux tours de circuit, les portes dans l'ordre, et la ligne avant les autres  `m11_course_de_tracteurs.json`

### mission (vehicle/label)

- Tracteur de la foire  `m11_course_de_tracteurs.json`

## M12 — L'Inspectrice débarque


### carton de cinématique (subtitle)

- chut  `m12_intro`

### carton de cinématique (title)

- L'Inspectrice débarque  `m12_intro`

### mission (done_text)

- Mission accomplie : L'Inspectrice débarque.  `m12_inspectrice_debarque.json`

### mission (failed_text)

- Mission ratée : L'Inspectrice débarque.  `m12_inspectrice_debarque.json`

### mission (guards/label)

- Adjoint de l'Inspectrice  `m12_inspectrice_debarque.json`
- Inspectrice Hautefeuille  `m12_inspectrice_debarque.json`

### mission (intro_log)

- Elle arrive par la rue. Cachez tout ce qui sent le calva ou la plume.  `m12_inspectrice_debarque.json`

### mission (items/act)

- Alambic planqué sous une bâche.  `m12_inspectrice_debarque.json`
- Fût déplacé « pour le nettoyage ».  `m12_inspectrice_debarque.json`
- L'oie est partie bouder dans le jardin.  `m12_inspectrice_debarque.json`
- Oie rangée derrière le comptoir.  `m12_inspectrice_debarque.json`

### mission (items/label)

- Alambic de Gégé  `m12_inspectrice_debarque.json`
- Fût de calva  `m12_inspectrice_debarque.json`
- Oie dans la cuisine  `m12_inspectrice_debarque.json`
- Oie dans le café  `m12_inspectrice_debarque.json`

### mission (summary)

- L'Inspectrice Hautefeuille visite Frouch. Il faut lui faire visiter le village sans qu'elle voie l'alambic clandestin de Gégé ni les oies dans la cuisine du café : on cache tout, puis on la conduit à la mairie.  `m12_inspectrice_debarque.json`

### mission (text)

- Cachez l'alambic et les oies sans que l'Inspectrice vous voie  `m12_inspectrice_debarque.json`

## M13 — La nuit des lanternes


### carton de cinématique (subtitle)

- douce et lumineuse  `m13_intro`

### carton de cinématique (title)

- La nuit des lanternes  `m13_intro`

### mission (done_text)

- Mission accomplie : La nuit des lanternes.  `m13_nuit_des_lanternes.json`

### mission (failed_text)

- Mission ratée : La nuit des lanternes.  `m13_nuit_des_lanternes.json`

### mission (intro_log)

- La nuit tombe. Allumez chaque lanterne et gardez l'oreille ouverte : l'une d'elles était déjà tiède.  `m13_nuit_des_lanternes.json`

### mission (items/act)

- Lanterne allumée. Du jus de pomme sur la mèche : Gégé est passé par là.  `m13_nuit_des_lanternes.json`
- Lanterne allumée. Elle était déjà tiède. Étrange.  `m13_nuit_des_lanternes.json`
- Lanterne allumée. La coupable : Mémé Odette, qui voulait « vérifier ».  `m13_nuit_des_lanternes.json`
- Lanterne allumée. Une empreinte de bottes de mémé, très loin du village.  `m13_nuit_des_lanternes.json`
- Lanterne allumée. Une trace de graisse de cuisine sur le verre : quelqu'un a mangé ici.  `m13_nuit_des_lanternes.json`
- Lanterne allumée. Ça sent le calva. Évidemment.  `m13_nuit_des_lanternes.json`

### mission (items/label)

- Lanterne de la haie  `m13_nuit_des_lanternes.json`
- Lanterne du champ de blé  `m13_nuit_des_lanternes.json`
- Lanterne du flanc de colline  `m13_nuit_des_lanternes.json`
- Lanterne du pré  `m13_nuit_des_lanternes.json`
- Lanterne du sentier  `m13_nuit_des_lanternes.json`
- Lanterne du verger  `m13_nuit_des_lanternes.json`

### mission (points/at/label)

- Sommet de la colline  `m13_nuit_des_lanternes.json`

### mission (summary)

- Soirée de clôture : allumer six lanternes dans les champs, loin des maisons, monter sur la vraie colline au bout du sentier, puis lancer le feu d'artifice au rythme de la musique. Une mission calme, avec un petit mystère : qui a allumé une lanterne avant l'heure ?  `m13_nuit_des_lanternes.json`

### mission (text)

- Allumez les six lanternes des champs  `m13_nuit_des_lanternes.json`
- Feu d'artifice : lancez les fusées au tempo (E)  `m13_nuit_des_lanternes.json`
- Montez au sommet de la colline  `m13_nuit_des_lanternes.json`

## M14 — Le tir de slip


### carton de cinématique (subtitle)

- discrètement  `m14_intro`

### carton de cinématique (title)

- Le tir de slip  `m14_intro`

### mission (done_text)

- Mission accomplie : Le tir de slip.  `m14_tir_de_slip.json`

### mission (failed_text)

- Mission ratée : Le tir de slip.  `m14_tir_de_slip.json`

### mission (guards/label)

- Témoin n°1  `m14_tir_de_slip.json`
- Témoin n°2  `m14_tir_de_slip.json`

### mission (intro_log)

- Chaque victime surveille devant elle (cône jaune au sol) : on ne remonte un slip que par derrière.  `m14_tir_de_slip.json`

### mission (items/act)

- Gégé : « OUILLE ! » Puis : « Bien joué, mon grand. »  `m14_tir_de_slip.json`
- Josette : « OUILLE ! » Petit bond, grand sourire.  `m14_tir_de_slip.json`
- Le gendarme : « OUILLE ! » Il fait semblant de n'avoir rien senti.  `m14_tir_de_slip.json`
- Mme Hubert : « OUILLE ! » Elle a reconnu Kévin, elle rira plus tard.  `m14_tir_de_slip.json`
- Père Bernard : « OUILLE ! » (il en rira ce soir).  `m14_tir_de_slip.json`

### mission (items/label)

- Le gendarme  `m14_tir_de_slip.json`
- Mme Hubert  `m14_tir_de_slip.json`
- Père Bernard  `m14_tir_de_slip.json`
- Tonton Gégé  `m14_tir_de_slip.json`

### mission (summary)

- La kermesse bat son plein. Kévin a parié avec Dylan qu'il pouvait « remonter » le slip de cinq personnes sans se faire repérer. Slapstick pur : un « OUILLE ! », un petit bond, et tout le monde finit par en rire au repas du soir.  `m14_tir_de_slip.json`

### mission (text)

- Remontez le slip de cinq personnes : approchez-les par derrière, hors de leur cône de vision (touche E)  `m14_tir_de_slip.json`

### réplique dans le texte

- **Gégé** : OUILLE !  `m14_tir_de_slip.json`
- **Puis** : Bien joué, mon grand.  `m14_tir_de_slip.json`
- **Josette** : OUILLE !  `m14_tir_de_slip.json`
- **Le gendarme** : OUILLE !  `m14_tir_de_slip.json`
- **Mme Hubert** : OUILLE !  `m14_tir_de_slip.json`
- **Père Bernard** : OUILLE !  `m14_tir_de_slip.json`

## M15 — Splinter Tuning


### carton de cinématique (subtitle)

- discrétion garantie  `m15_intro`

### carton de cinématique (title)

- Splinter Tuning  `m15_intro`

### mission (deliver/label)

- Garage de Kévin  `m15_splinter_tuning.json`

### mission (done_text)

- Mission accomplie : Splinter Tuning.  `m15_splinter_tuning.json`

### mission (failed_text)

- Mission ratée : Splinter Tuning.  `m15_splinter_tuning.json`

### mission (guards/label)

- Dylan (en robe de chambre)  `m15_splinter_tuning.json`
- Le chien (a des opinions)  `m15_splinter_tuning.json`
- Voisin insomniaque  `m15_splinter_tuning.json`

### mission (intro_log)

- Quatre pièces dans la cour de Dylan. Le chien a des opinions, le voisin ne dort pas.  `m15_splinter_tuning.json`

### mission (items/label)

- Jantes chromées  `m15_splinter_tuning.json`
- Néons de caisse  `m15_splinter_tuning.json`
- Pot d'échappement  `m15_splinter_tuning.json`

### mission (summary)

- La Cindy sortira avec celui qui aura la plus belle voiture. Dylan vient de monter un kit complet : l'équipe prépare un casse de nuit, quatre pièces à récupérer dans sa cour surveillée, puis à planquer au garage de Kévin.  `m15_splinter_tuning.json`

### mission (text)

- Récupérez les quatre pièces dans la cour de Dylan et planquez-les au garage de Kévin  `m15_splinter_tuning.json`

## M16 — Dylan veut ses pièces


### carton de cinématique (subtitle)

- la vache de Kévin  `m16_intro`

### carton de cinématique (title)

- Dylan veut ses pièces  `m16_intro`

### mission (done_text)

- Mission accomplie : Dylan veut ses pièces.  `m16_dylan_veut_ses_pieces.json`

### mission (failed_text)

- Mission ratée : Dylan veut ses pièces.  `m16_dylan_veut_ses_pieces.json`

### mission (intro_log)

- Marguerite est en position sur le tracteur-remorque. Une seule touche pour lever la queue : E.  `m16_dylan_veut_ses_pieces.json`

### mission (pests/label)

- Voleur de Dylan  `m16_dylan_veut_ses_pieces.json`

### mission (pests/repel_text)

- Marguerite a parlé : le voleur fuit en se bouchant le nez !  `m16_dylan_veut_ses_pieces.json`

### mission (summary)

- Dylan a compris qui a vidé sa cour. Avec deux copains, il vient de nuit reprendre ses pièces. Kévin n'a qu'une défense : Marguerite, la vache de la ferme voisine, sur son tracteur-remorque. Vise les voleurs, lève la queue et laisse parler la nature, en rythme.  `m16_dylan_veut_ses_pieces.json`

### mission (target/label)

- Garage de Kévin  `m16_dylan_veut_ses_pieces.json`

### mission (text)

- Repoussez les voleurs de Dylan avant qu'ils n'atteignent le garage  `m16_dylan_veut_ses_pieces.json`
- Salve finale de Marguerite : levez la queue au tempo (E)  `m16_dylan_veut_ses_pieces.json`

## M17 — Le Picogny FC


### carton de cinématique (subtitle)

- Mi-temps explosive  `m17_intro`

### carton de cinématique (title)

- Le Picogny FC  `m17_intro`

### consigne (objectif)

- Le Picogny a gagné.  `mission_m17.gd`
- Le match est renversé.  `mission_m17.gd`
- Mi-temps : faites des allers-retours entre les trois fûts et le comptoir. Servez le breuvage commandé aux joueurs rouge et noir, pas à l'AS Frouch ni à l'arbitre !  `mission_m17.gd`
- Seconde mi-temps…  `mission_m17.gd`

### journal de mission

- %s : « Moi, c'est du %s ! »  `mission_m17.gd`
- %s a bu. Il a l'air content… pour l'instant.  `mission_m17.gd`
- %s repart sans avoir bu.  `mission_m17.gd`
- AS Frouch %d, Picogny FC %d : le Picogny tient bon.  `mission_m17.gd`
- AS Frouch %d, Picogny FC %d : le match est renversé !  `mission_m17.gd`
- Carton %s pour Gégé !  `mission_m17.gd`
- Gobelet rempli au fût de %s.  `mission_m17.gd`
- Il vous faut un gobelet : courez au fût de %s !  `mission_m17.gd`
- Le soigneur du Picogny distribue les gobelets : le breuvage monte de 15 %.  `mission_m17.gd`
- Mi-temps ! Vous êtes au comptoir : chaque client commande un breuvage, courez le chercher au bon fût. Seulement les rouge et noir !  `mission_m17.gd`
- Oups : %s est de chez nous !  `mission_m17.gd`
- Reprise ! Le breuvage fait son effet…  `mission_m17.gd`

### mission (summary)

- L'AS Frouch est menée 2-0 à la mi-temps. Tonton Gégé a une idée : servir son fameux breuvage aux joueurs du Picogny FC. Vous tenez le comptoir de la buvette et faites des allers-retours jusqu'aux trois fûts (prunes, calva, sucre) pour servir à chaque client le breuvage qu'il commande. Rouge et noir seulement ! Plus les trois breuvages sont servis, plus la seconde mi-temps change.  `m17_picogny_fc.json`

## M18 — Miss Patelin 2027


### carton de cinématique (subtitle)

- douze mois, douze mémés  `m18_intro`

### carton de cinématique (title)

- Miss Patelin 2027  `m18_intro`

### mission (done_text)

- Mission accomplie : Miss Patelin 2027.  `m18_miss_patelin_2027.json`

### mission (failed_text)

- Mission ratée : Miss Patelin 2027.  `m18_miss_patelin_2027.json`

### mission (intro_log)

- Douze dames, douze mois, un seul photographe. Chacune a ses exigences.  `m18_miss_patelin_2027.json`

### mission (items/act)

- Miss Août pose avec une poule. La poule a l'air consentante.  `m18_miss_patelin_2027.json`
- Miss Avril pose devant les surgelés : « Ça fait vacances. »  `m18_miss_patelin_2027.json`
- Miss Décembre en bonnet de Noël et maillot à pois. Flash !  `m18_miss_patelin_2027.json`
- Miss Février : « Mon bonnet de bain à fleurs, il est parfait ? »  `m18_miss_patelin_2027.json`
- Miss Janvier : « Pose du phoque sur la serviette. Flash ! »  `m18_miss_patelin_2027.json`
- Miss Juillet saute sous les fanions. Photo floue, mais joyeuse.  `m18_miss_patelin_2027.json`
- Miss Juin, au bord de l'étang : « Faites-moi un petit air de dignité. » Les oies, elles, refusent.  `m18_miss_patelin_2027.json`
- Miss Mai a apporté son propre transat. Et sa piscine. Flash !  `m18_miss_patelin_2027.json`
- Miss Mars exige une retouche : « On ne voit pas assez ma fierté. »  `m18_miss_patelin_2027.json`
- Miss Novembre apporte un thermos : « Il fait frisquet pour les maillots. »  `m18_miss_patelin_2027.json`
- Miss Octobre : « Quel est mon bon profil ? » Les deux.  `m18_miss_patelin_2027.json`
- Miss Septembre, en maillot vache, pose contre le tracteur : « Pas de commentaire. »  `m18_miss_patelin_2027.json`

### mission (items/label)

- Miss Août  `m18_miss_patelin_2027.json`
- Miss Avril  `m18_miss_patelin_2027.json`
- Miss Décembre  `m18_miss_patelin_2027.json`
- Miss Février  `m18_miss_patelin_2027.json`
- Miss Janvier  `m18_miss_patelin_2027.json`
- Miss Juillet  `m18_miss_patelin_2027.json`
- Miss Juin  `m18_miss_patelin_2027.json`
- Miss Mai  `m18_miss_patelin_2027.json`
- Miss Mars  `m18_miss_patelin_2027.json`
- Miss Novembre  `m18_miss_patelin_2027.json`
- Miss Octobre  `m18_miss_patelin_2027.json`
- Miss Septembre  `m18_miss_patelin_2027.json`

### mission (pests/hit_text)

- Dylan s'est mis dans le cadre en faisant les cornes !  `m18_miss_patelin_2027.json`

### mission (pests/label)

- Photobomb de Dylan  `m18_miss_patelin_2027.json`

### mission (pests/repel_text)

- Dylan est sorti du cadre.  `m18_miss_patelin_2027.json`

### mission (summary)

- Pour financer le toit de l'église, le comité des fêtes sort son calendrier de charité : douze dames du village, une par mois, dans des poses de plage rétro. Le joueur est le photographe : il retrouve les douze Miss et prend la photo du mois. Elles mènent la danse, et l'équipe est dépassée.  `m18_miss_patelin_2027.json`

### mission (text)

- Retrouvez les douze Miss du village et prenez la photo du mois  `m18_miss_patelin_2027.json`

### réplique dans le texte

- **Miss Avril** : Ça fait vacances.  `m18_miss_patelin_2027.json`
- **Miss Février** : Mon bonnet de bain à fleurs, il est parfait ?  `m18_miss_patelin_2027.json`
- **Miss Janvier** : Pose du phoque sur la serviette. Flash !  `m18_miss_patelin_2027.json`
- **Miss Juin,** : Faites-moi un petit air de dignité.  `m18_miss_patelin_2027.json`
- **Miss Mars** : On ne voit pas assez ma fierté.  `m18_miss_patelin_2027.json`
- **Miss Novembre** : Il fait frisquet pour les maillots.  `m18_miss_patelin_2027.json`
- **Miss Octobre** : Quel est mon bon profil ?  `m18_miss_patelin_2027.json`

## M19 — Top à la vachette


### carton de cinématique (subtitle)

- sauve qui peut  `m19_intro`

### carton de cinématique (title)

- Top à la vachette  `m19_intro`

### mission (done_text)

- Mission accomplie : Top à la vachette.  `m19_top_a_la_vachette.json`

### mission (failed_text)

- Mission ratée : Top à la vachette.  `m19_top_a_la_vachette.json`

### mission (intro_log)

- Titine est lâchée ! Le drapeau rouge est au café.  `m19_top_a_la_vachette.json`

### mission (pests/hit_text)

- Titine vous a bousculé : tables et chaises volent !  `m19_top_a_la_vachette.json`

### mission (pests/repel_text)

- Le drapeau rouge a détourné Titine, qui renâcle.  `m19_top_a_la_vachette.json`

### mission (points/at/label)

- Café de la place  `m19_top_a_la_vachette.json`
- Enclos d'Odette  `m19_top_a_la_vachette.json`
- Rue du pré  `m19_top_a_la_vachette.json`

### mission (summary)

- Titine, énervée par l'orage, traverse le village en détruisant tout. Le maire a une idée : la ramener au pré avec le drapeau rouge de la tradition locale. Il faut aller le chercher au café de la place, puis courir pour sauver sa peau jusqu'à l'enclos d'Odette.  `m19_top_a_la_vachette.json`

### mission (text)

- Courez jusqu'à l'enclos d'Odette ! Agitez le drapeau (E) quand Titine approche  `m19_top_a_la_vachette.json`
- Récupérez le drapeau rouge au café de la place  `m19_top_a_la_vachette.json`

## M20 — C'est pas mon soutif !


### carton de cinématique (subtitle)

- Les Experts de Frouch  `m20_intro`

### carton de cinématique (title)

- C'est pas mon soutif !  `m20_intro`

### mission (done_text)

- Mission accomplie : C'est pas mon soutif !.  `m20_cest_pas_mon_soutif.json`

### mission (failed_text)

- Mission ratée : C'est pas mon soutif !.  `m20_cest_pas_mon_soutif.json`

### mission (intro_log)

- Zoom sur les indices, lunettes de soleil. La vérité est ailleurs.  `m20_cest_pas_mon_soutif.json`

### mission (items/act)

- Gégé : « Un soutif rose ? À mon âge, je ne porte que des bretelles. Demandez plutôt aux dames, Cindy. »  `m20_cest_pas_mon_soutif.json`
- Josette : « J'ai vu quelque chose de rose. Et fier. »  `m20_cest_pas_mon_soutif.json`
- Kévin : « J'étais en train de réparer ma Fusée. Avec un fer à repasser. »  `m20_cest_pas_mon_soutif.json`
- Le fil à linge du lavoir : un soutien-gorge rose, et une pince à linge qui manque. La vérité est ailleurs.  `m20_cest_pas_mon_soutif.json`
- Un ticket de caisse : trois pinces à linge. Acheté par… une inconnue.  `m20_cest_pas_mon_soutif.json`
- Une botte de paille. « La vérité est ailleurs. » La Cindy enlève ses lunettes au ralenti.  `m20_cest_pas_mon_soutif.json`

### mission (items/label)

- Gégé (suspect n°1)  `m20_cest_pas_mon_soutif.json`
- Kévin (suspect n°2)  `m20_cest_pas_mon_soutif.json`
- Le fil à linge du lavoir  `m20_cest_pas_mon_soutif.json`
- Mémé Josette  `m20_cest_pas_mon_soutif.json`
- Ticket de caisse  `m20_cest_pas_mon_soutif.json`
- Une botte de paille  `m20_cest_pas_mon_soutif.json`

### mission (points/at/label)

- La révélation  `m20_cest_pas_mon_soutif.json`

### mission (summary)

- Un soutien-gorge rose flotte sur le fil à linge du lavoir. Personne ne le réclame. La Cindy décide de mener l'enquête, lunettes de soleil sur le nez, parodie assumée des séries policières. Le joueur la dirige ; tout le village joue la comédie, et personne n'est touché ni humilié.  `m20_cest_pas_mon_soutif.json`

### mission (text)

- Interrogez les habitants et examinez les indices (six au total)  `m20_cest_pas_mon_soutif.json`
- Rendez-vous à la mairie pour la révélation  `m20_cest_pas_mon_soutif.json`
- Révélation : lunettes au ralenti, tempo dramatique (E)  `m20_cest_pas_mon_soutif.json`

### réplique dans le texte

- **Gégé** : Un soutif rose ? À mon âge, je ne porte que des bretelles. Demandez plutôt aux dames, Cindy.  `m20_cest_pas_mon_soutif.json`
- **Josette** : J'ai vu quelque chose de rose. Et fier.  `m20_cest_pas_mon_soutif.json`
- **Kévin** : J'étais en train de réparer ma Fusée. Avec un fer à repasser.  `m20_cest_pas_mon_soutif.json`

## M21 — Kenavo again !


### carton de cinématique (subtitle)

- le chouchen contre-attaque  `m21_intro`

### carton de cinématique (title)

- Kenavo again !  `m21_intro`

### consigne (objectif)

- Le calva reste la boisson officielle.  `mission_m21.gd`
- Le chouchen l'emporte.  `mission_m21.gd`
- Servez plus de supporters que le barman breton : gobelet de calva au fût, puis au comptoir. Premier servi, premier converti !  `mission_m21.gd`

### journal de mission

- Calva %d, chouchen %d : %s  `mission_m21.gd`
- Calva servi ! (%d – %d)  `mission_m21.gd`
- Deux barmans, deux fûts : calva pour vous, chouchen pour le Breton. Les supporters boivent ce qu'on leur tend : soyez plus rapide que lui !  `mission_m21.gd`
- Gobelet de calva rempli.  `mission_m21.gd`
- Il vous faut un gobelet : courez au fût de calva !  `mission_m21.gd`
- Le Breton sert un supporter : chouchen ! (%d – %d)  `mission_m21.gd`
- Un supporter repart sans avoir bu (trop lents tous les deux).  `mission_m21.gd`

### mission (done_text)

- Mission accomplie : Kenavo again !.  `m21_kenavo_again.json`

### mission (failed_text)

- Mission ratée : Kenavo again !.  `m21_kenavo_again.json`

### mission (intro_log)

- Le chouchen est en face, le calva est chez vous. Servez les supporters un par un.  `m21_kenavo_again.json`

### mission (pests/repel_text)

- Un supporter converti au calva !  `m21_kenavo_again.json`

### mission (summary)

- Les Bretons reviennent avec une maquette gonflable du Mont-Saint-Michel. Pendant la Coupe des régions, ils veulent remplacer le calva des buvettes par du chouchen. La buvette du stade a désormais deux barmans : Gégé sert du calva, un Breton sert du chouchen. Les supporters ne choisissent pas : ils boivent ce qu'on leur tend en premier. Celui qui en sert le plus gagne la saison.  `m21_kenavo_again.json`

### mission (target/label)

- Buvette de Gégé  `m21_kenavo_again.json`

### mission (text)

- Servez les supporters avant qu'ils n'aillent chez les Bretons  `m21_kenavo_again.json`

## M22 — Pastèque en piqué


### carton de cinématique (subtitle)

- la Cindy contre-attaque  `m22_intro`

### carton de cinématique (title)

- Pastèque en piqué  `m22_intro`

### consigne (objectif)

- %s (%d/%d) · pastèques : %d à la fronde, %d à l'étal  `mission_m22.gd`

### journal de mission

- La poche revient en place : reculez avec elle pour tendre le soutif avant de lâcher.  `mission_m22.gd`
- La poche vous échappe des mains et revient en claquant. La pastèque est toujours dedans.  `mission_m22.gd`
- Pastèque chargée (%d à la fronde).  `mission_m22.gd`
- Paulo : « Et une pastèque de plus dans le soutif ! »  `mission_m22.gd`
- Plus une seule pastèque, ni à la fronde ni à l'étal. Dylan repart en klaxonnant.  `mission_m22.gd`
- SPLAAASH ! Dylan cale au milieu de la rue, le pare-brise tout rose. Il sort son chiffon.  `mission_m22.gd`
- SPLASH ! Pare-brise rose. Dylan met les essuie-glaces à fond… et accélère pour faire le malin.  `mission_m22.gd`
- SPLOTCH ! Dylan panique : coups de frein, demi-tours, il ne sait plus où aller.  `mission_m22.gd`

### mission (deliver/at/label)

- La fronde géante  `m22_pasteque_en_pique.json`

### mission (done_text)

- Mission accomplie : Pastèque en piqué.  `m22_pasteque_en_pique.json`

### mission (etal/label)

- L'étal du primeur  `m22_pasteque_en_pique.json`

### mission (failed_text)

- Mission ratée : Pastèque en piqué.  `m22_pasteque_en_pique.json`

### mission (intro_log)

- Dylan frime en bas, rue des Fontaines. Reculez avec la poche pour tendre le soutif, décalez-vous pour viser, et prévoyez de l'avance : la pastèque met trois secondes à descendre.  `m22_pasteque_en_pique.json`

### mission (items/label)

- Pastèque n°1  `m22_pasteque_en_pique.json`
- Pastèque n°2  `m22_pasteque_en_pique.json`
- Pastèque n°3  `m22_pasteque_en_pique.json`

### mission (label)

- Voiture de Dylan  `m22_pasteque_en_pique.json`

### mission (summary)

- La Cindy transforme le soutien-gorge de l'enquête en poche d'une fronde géante tendue entre deux tilleuls, sur la terrasse du jardin de la mairie. Munitions : des pastèques. Cible : la voiture de Dylan, qui frime en allers-retours sur la rue des Fontaines, trente mètres plus bas, devant le barnum de son rassemblement tuning. Aucun blessé : seul son pare-brise prend un coup de jus.  `m22_pasteque_en_pique.json`

### mission (targets/label)

- La pyramide de packs  `m22_pasteque_en_pique.json`
- Le barbecue de Dylan  `m22_pasteque_en_pique.json`
- Le flamant gonflable  `m22_pasteque_en_pique.json`

### mission (text)

- Chargez la fronde : trois pastèques de l'étal du primeur  `m22_pasteque_en_pique.json`
- Saisissez la poche (E), reculez pour tendre, visez, lâchez (E) : trois pastèques sur la voiture de Dylan  `m22_pasteque_en_pique.json`

### réplique dans le texte

- **Paulo** : Et une pastèque de plus dans le soutif !  `mission_m22.gd`

## M23 — Les sangliers contre-attaquent


### carton de cinématique (subtitle)

- aire de pique-nique, aire de panique  `m23_intro`

### carton de cinématique (title)

- Les sangliers contre-attaquent  `m23_intro`

### mission (catch_text)

- Un Parigot hurle et lâche son sandwich !  `m23_sangliers_contre_attaquent.json`

### mission (done_text)

- Mission accomplie : Les sangliers contre-attaquent.  `m23_sangliers_contre_attaquent.json`

### mission (failed_text)

- Mission ratée : Les sangliers contre-attaquent.  `m23_sangliers_contre_attaquent.json`

### mission (intro_log)

- Vous êtes le sanglier meneur. Foncez sur les touristes : ils crient, ils courent, ils repartent.  `m23_sangliers_contre_attaquent.json`

### mission (runners/label)

- Parigot au col roulé  `m23_sangliers_contre_attaquent.json`
- Parigot au sandwich  `m23_sangliers_contre_attaquent.json`
- Parigot aux chaussures de ville  `m23_sangliers_contre_attaquent.json`
- Parisienne au chapeau  `m23_sangliers_contre_attaquent.json`
- Parisienne au thermos  `m23_sangliers_contre_attaquent.json`
- Touriste photographe  `m23_sangliers_contre_attaquent.json`

### mission (summary)

- Trois cars de touristes parisiens déferlent sur l'aire de repos, qui est à la harde de sangliers. Cette fois, c'est elle qui passe à l'offensive : effrayer les touristes et abîmer leur pique-nique. Mission en inversion : le joueur est le sanglier meneur. Personne n'est blessé, on les fait hurler et perdre leur déjeuner.  `m23_sangliers_contre_attaquent.json`

### mission (text)

- Chargez les Parigots pour les faire fuir (six au total)  `m23_sangliers_contre_attaquent.json`

## M24 — Ta mère la caissière


### carton de cinématique (subtitle)

- Judith est à la caisse, Judith voit tout  `m24_intro`

### carton de cinématique (title)

- Ta mère la caissière  `m24_intro`

### mission (done_text)

- Mission accomplie : Ta mère la caissière.  `m24_ta_mere_la_caissiere.json`

### mission (failed_text)

- Mission ratée : Ta mère la caissière.  `m24_ta_mere_la_caissiere.json`

### mission (intro_log)

- Samedi de rush. Un article toutes les huit secondes… non, toutes les 0,8.  `m24_ta_mere_la_caissiere.json`

### mission (pests/label)

- Voleur maladroit  `m24_ta_mere_la_caissiere.json`

### mission (pests/repel_text)

- Alerte ! Le gendarme arrive : « Rangez ça, jeune homme. »  `m24_ta_mere_la_caissiere.json`

### mission (summary)

- Judith est caissière et agent de sécurité du supermarché : deux casquettes, un seul gilet. Un samedi de rush, elle doit scanner, ensacher, encaisser, et alerter la gendarmerie dès qu'elle voit un vol. Les voleurs sont maladroits, mal cachés, et presque tous des habitués du village. Personne n'est blessé.  `m24_ta_mere_la_caissiere.json`

### mission (target/label)

- Sortie du magasin  `m24_ta_mere_la_caissiere.json`

### mission (text)

- Caisse 3 : scannez les articles au rythme (E)  `m24_ta_mere_la_caissiere.json`
- Repérez les voleurs et alertez la gendarmerie avant qu'ils ne sortent  `m24_ta_mere_la_caissiere.json`

### réplique dans le texte

- **Alerte** : Rangez ça, jeune homme.  `m24_ta_mere_la_caissiere.json`

## M25 — Savonnette les Bains


### carton de cinématique (subtitle)

- plouf garanti  `m25_intro`

### carton de cinématique (title)

- Savonnette les Bains  `m25_intro`

### mission (done_text)

- Mission accomplie : Savonnette les Bains.  `m25_savonnette_les_bains.json`

### mission (failed_text)

- Mission ratée : Savonnette les Bains.  `m25_savonnette_les_bains.json`

### mission (points/at/label)

- Dernier virage  `m25_savonnette_les_bains.json`
- Virage 1  `m25_savonnette_les_bains.json`
- Virage 2  `m25_savonnette_les_bains.json`
- Étang des Bains  `m25_savonnette_les_bains.json`

### mission (summary)

- La descente de caisses à savon de la fête du village : on pousse depuis la rampe du comité, on dévale la rue des Fontaines, et l'arrivée se fait dans l'eau de l'étang. Course d'arcade, drôle et sans danger : on tombe, on rit, on sèche.  `m25_savonnette_les_bains.json`

### mission (text)

- Dévalez la rue des Fontaines jusqu'à l'étang  `m25_savonnette_les_bains.json`
- Poussez la caisse au départ, en rythme (E)  `m25_savonnette_les_bains.json`

## M26 — Frouch Beach


### carton de cinématique (subtitle)

- serviettes en danger  `m26_intro`

### carton de cinématique (title)

- Frouch Beach  `m26_intro`

### mission (deliver/label)

- La poubelle  `m26_frouch_beach.json`

### mission (done_text)

- Mission accomplie : Frouch Beach.  `m26_frouch_beach.json`

### mission (failed_text)

- Mission ratée : Frouch Beach.  `m26_frouch_beach.json`

### mission (guards/label)

- Baigneur qui revient  `m26_frouch_beach.json`
- Parisienne à lunettes  `m26_frouch_beach.json`

### mission (intro_log)

- Dès qu'un baigneur file à l'eau, la serviette est à vous. Évitez ceux qui reviennent.  `m26_frouch_beach.json`

### mission (items/label)

- Serviette bleue  `m26_frouch_beach.json`
- Serviette en peluche  `m26_frouch_beach.json`
- Serviette rayée  `m26_frouch_beach.json`
- Serviette à fleurs  `m26_frouch_beach.json`
- Serviette à rayures  `m26_frouch_beach.json`

### mission (summary)

- L'été, des cars de Parisiens envahissent la plage du lac. Tonton Gégé estime que la plage, c'est comme la cave : ça ne se partage pas. Dès qu'un Parigot va se baigner, on pique sa serviette et on la jette à la poubelle. Tout le monde est poli, personne n'est blessé, et la plage se vide.  `m26_frouch_beach.json`

### mission (text)

- Jetez cinq serviettes à la poubelle sans vous faire voir des baigneurs  `m26_frouch_beach.json`

## M27 — DJ Musette


### carton de cinématique (subtitle)

- on mixe, on esquive  `m27_intro`

### carton de cinématique (title)

- DJ Musette  `m27_intro`

### mission (done_text)

- Mission accomplie : DJ Musette.  `m27_dj_musette.json`

### mission (failed_text)

- Mission ratée : DJ Musette.  `m27_dj_musette.json`

### mission (intro_log)

- Les mamies arrivent : « c'est trop fort », « mets Dalida », « où sont mes lunettes ? ».  `m27_dj_musette.json`

### mission (pests/hit_text)

- Une mamie vous parle de ses lunettes pendant le mix !  `m27_dj_musette.json`

### mission (pests/label)

- Mamie aux doléances  `m27_dj_musette.json`

### mission (summary)

- C'est la fête régionale : trois cents personnes sur la place, une scène, des guirlandes, et Paulo aux platines. Il est DJ officiel et artificier. Toutes les mamies ont des doléances et le suivent dans la foule : il doit passer sa musique en rythme tout en les évitant, avant de lancer le feu d'artifice.  `m27_dj_musette.json`

### mission (text)

- Feu d'artifice : lancez les fusées sur le temps fort (E)  `m27_dj_musette.json`
- Mixez au tempo (E) et évitez les mamies qui vous suivent  `m27_dj_musette.json`

### réplique dans le texte

- **Les** : c'est trop fort  `m27_dj_musette.json`

## M28 — Kikinoa Clash


### carton de cinématique (subtitle)

- le quinoa, c'est pas la vie  `m28_intro`

### carton de cinématique (title)

- Kikinoa Clash  `m28_intro`

### mission (done_text)

- Mission accomplie : Kikinoa Clash.  `m28_kikinoa_clash.json`

### mission (failed_text)

- Mission ratée : Kikinoa Clash.  `m28_kikinoa_clash.json`

### mission (intro_log)

- Quinoa Power, Graines & Co, Bol Éthique : trois food-trucks. Kenavo, l'oppresseur !  `m28_kikinoa_clash.json`

### mission (pests/label)

- Food-truck Bol Éthique  `m28_kikinoa_clash.json`
- Food-truck Quinoa Power  `m28_kikinoa_clash.json`

### mission (pests/repel_text)

- Galette ! Le food-truck repart converti au sarrasin.  `m28_kikinoa_clash.json`
- Galette ! Un bol éthique devient une crêpe.  `m28_kikinoa_clash.json`

### mission (summary)

- Un convoi de food-trucks parisiens se pose sur la place du marché pour initier le village au quinoa. Alerte générale ! Les Bretons, remontés depuis la mission 21, viennent prêter main-forte : Bretons et Normands font front commun. On gêne, on dévie, on convertit à la galette. Aucune violence.  `m28_kikinoa_clash.json`

### mission (target/label)

- Place du marché  `m28_kikinoa_clash.json`

### mission (text)

- Première vague : repoussez les food-trucks à la galette avant qu'ils n'atteignent le marché  `m28_kikinoa_clash.json`
- Seconde vague : Bretons et Normands font front commun  `m28_kikinoa_clash.json`

## M29 — La cave de la carrière


### carton de cinématique (subtitle)

- vieilli en profondeur  `m29_intro`

### carton de cinématique (title)

- La cave de la carrière  `m29_intro`

### mission (deliver/label)

- Cave d'affinage  `m29_cave_de_la_carriere.json`

### mission (done_text)

- Mission accomplie : La cave de la carrière.  `m29_cave_de_la_carriere.json`

### mission (failed_text)

- Mission ratée : La cave de la carrière.  `m29_cave_de_la_carriere.json`

### mission (guards/label)

- Contrôleur Dupont  `m29_cave_de_la_carriere.json`
- Contrôleuse Martin  `m29_cave_de_la_carriere.json`

### mission (intro_log)

- Deux contrôleurs patrouillent dans la cour. Le fût est au fond, près des alambics : cône rouge au sol, évitez-le.  `m29_cave_de_la_carriere.json`
- Ils ont suivi le parfum jusqu'à la carrière. Un jus de pomme chacun, et ils repartent.  `m29_cave_de_la_carriere.json`

### mission (items/act)

- Le fût de 1987 sur l'épaule : trente litres de patience.  `m29_cave_de_la_carriere.json`

### mission (items/label)

- Fût de 1987  `m29_cave_de_la_carriere.json`

### mission (pests/hit_text)

- Le contrôleur renifle le fût : « Ça sent la pomme, monsieur. »  `m29_cave_de_la_carriere.json`

### mission (pests/label)

- Contrôleur curieux  `m29_cave_de_la_carriere.json`
- Contrôleur flaireur  `m29_cave_de_la_carriere.json`

### mission (pests/repel_text)

- Un verre de jus de pomme : le contrôleur repart, rassuré.  `m29_cave_de_la_carriere.json`
- Une tournée de jus de pomme : le contrôleur fait demi-tour.  `m29_cave_de_la_carriere.json`

### mission (summary)

- L'Inspectrice contrôle la distillerie Pommier & Fils demain à l'aube. Le plus vieux fût de calva (1987) ne doit pas s'y trouver : Gégé le sort de la cour sous le nez des contrôleurs, le convoie à pied à travers le village jusqu'à la carrière de pierres du Bocage, et le cache dans la cave d'affinage, au fond. Les contrôleurs suivent le parfum.  `m29_cave_de_la_carriere.json`

### mission (text)

- L'Inspectrice goûte : trinquez au tempo pour la rassurer (E)  `m29_cave_de_la_carriere.json`
- L'Inspectrice monte à la carrière : arrêtez ses contrôleurs avant la cave  `m29_cave_de_la_carriere.json`
- Sortez le fût de 1987 de la distillerie sans croiser les contrôleurs, puis roulez-le jusqu'à la cave de la carrière  `m29_cave_de_la_carriere.json`

### réplique dans le texte

- **Le contrôleur renifle le fût** : Ça sent la pomme, monsieur.  `m29_cave_de_la_carriere.json`

## M30 — Assaut Poul(allié)


### carton de cinématique (subtitle)

- le siège des oies  `m30_intro`

### carton de cinématique (title)

- Assaut Poul(allié)  `m30_intro`

### mission (allies/label)

- Poule alliée  `m30_assaut_poul_allie.json`

### mission (at/label)

- Piste d'envol  `m30_assaut_poul_allie.json`

### mission (decor/label)

- Mémé Odette  `m30_assaut_poul_allie.json`

### mission (done_text)

- Mission accomplie : Assaut Poul(allié).  `m30_assaut_poul_allie.json`

### mission (failed_text)

- Mission ratée : Assaut Poul(allié).  `m30_assaut_poul_allie.json`

### mission (intro_log)

- Les camemberts sont autour du stand. Un vigile rôde : un HONK (E) le fait reculer.  `m30_assaut_poul_allie.json`
- Six salves de fientes. Quatre poules alliées montent à l'assaut du ruban : chacune compte pour deux impacts.  `m30_assaut_poul_allie.json`
- Toute l'escadrille derrière vous : à la piste, puis E pour décoller. Ensuite, gauche et droite pour virer, avant et arrière pour la vitesse.  `m30_assaut_poul_allie.json`

### mission (items/label)

- Camembert n°1  `m30_assaut_poul_allie.json`
- Camembert n°2  `m30_assaut_poul_allie.json`
- Camembert n°3  `m30_assaut_poul_allie.json`
- Camembert n°4  `m30_assaut_poul_allie.json`
- Camembert n°5  `m30_assaut_poul_allie.json`
- Camembert n°6  `m30_assaut_poul_allie.json`
- Camembert n°7  `m30_assaut_poul_allie.json`
- Camembert n°8  `m30_assaut_poul_allie.json`

### mission (pests/hit_text)

- Un vigile vous chasse du pré à coups de sac plastique !  `m30_assaut_poul_allie.json`

### mission (pests/label)

- Vigile de VITEFRINGUE  `m30_assaut_poul_allie.json`

### mission (pests/repel_text)

- HONK ! Le vigile s'enfuit, son badge de travers.  `m30_assaut_poul_allie.json`

### mission (points/at/label)

- Admirer l'usine fondre  `m30_assaut_poul_allie.json`

### mission (summary)

- Le nouveau maire inaugure VITEFRINGUE, une usine de fast fashion, sur le pré de Mémé Odette. Les oies avalent du camembert, décollent en formation de guerre aérienne et larguent une pluie de fientes qui fait fondre l'usine, pendant que des poules alliées donnent l'assaut au sol.  `m30_assaut_poul_allie.json`

### mission (target/label)

- Usine VITEFRINGUE  `m30_assaut_poul_allie.json`

### mission (text)

- Mangez du camembert : les fientes en seront plus corrosives  `m30_assaut_poul_allie.json`
- Posez-vous devant le maire et admirez l'usine qui fond  `m30_assaut_poul_allie.json`
- Rejoignez la piste d'envol et décollez en formation de guerre aérienne  `m30_assaut_poul_allie.json`
- Survolez l'usine et larguez les fientes (E) : une pluie de fientes la fera fondre  `m30_assaut_poul_allie.json`

