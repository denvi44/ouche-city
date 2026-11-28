# 0023 — Fin de mission : balade libre et point de rendez-vous (plus de touche Entrée)

Date : 28 novembre 2026. Demande du propriétaire.

## Décision
En solo, une fois la mission finie (gagnée ou ratée) et la cinématique de fin passée, on ne demande plus d'appuyer sur Entrée.
Après 3 s (le bandeau de résultat se lit), le joueur est libre dans le monde (`AfterMission`, `game/scripts/world/after_mission.gd`) :

- un **point de rendez-vous** apparaît au départ de la mission suivante (ou de la même après un échec) : faisceau jaune et nom dans le monde,
  balise au bord de l'écran et sur la minicarte, gros repère nommé sur la grande carte, distance dans le bandeau ;
- **humain** : à pied ou en voiture. Le véhicule de la mission reste à disposition (E pour monter / descendre) ; s'il n'y en a pas, une voiture est garée
  sur la route la plus proche, le nez vers le rendez-vous ;
- **oie** (m08, m30) : E pour s'envoler / se poser ; en vol, elle suit le relief à 16 m. Le rendez-vous ne compte que si elle **arrive en volant** ;
- entrer dans le cercle (7 m) charge la mission (`Net.go_to_mission`). Si la mission finit déjà dans le cercle (missions 1 à 7 : même départ), rien ne
  part tout seul : il faut en sortir et revenir, ou appuyer sur E (« Commencer : Mission N »).
- Après la mission 30 : pas de rendez-vous, balade libre ; « Retour au menu » reste dans la pause.

Le départ de chaque mission est lu dans `MissionStarts` (`game/scripts/world/mission_starts.gd`), **généré** par `tools/gen_mission_starts.gd`
(à relancer si un POI de départ ou un `spawn_hint` bouge ; `qa/integration/chain_audit.gd` vérifie l'écart avec le vrai départ).

En ligne : inchangé (pas d'enchaînement automatique, retour au menu par la pause).

## Tests
`qa/integration/chain_audit.gd` (rendez-vous de 1 à 30, oie qui doit voler, départ réel = rendez-vous) et `qa/integration/after_mission_audit.gd`
(monter, rouler, descendre ; voiture garée ; pas de lancement automatique sur place ; vol et atterrissage de l'oie). Captures : `qa/screenshots/capture_apres_mission.gd`.

## Vol libre de l'oie (ajout du 28/11)
- Décoller : E, ou sauter puis saut de nouveau en l'air. Se poser : E, ou descendre jusqu'au sol.
- En vol : saut maintenu = monter, course maintenue = descendre (0 à 60 m au-dessus du relief), gauche/droite = tourner, avant/arrière = vitesse.
  Les commandes s'affichent dans le bandeau. Vitesse ×1,3 par rapport au vol en formation de la mission 30 (`Player.free_flight`, `fly_alt`).
- Ailes : le modèle a désormais des ailes déployées en deux parties (bras, main) qui battent dès que l'oie est en l'air (vol ou saut) ;
  plus vif en montée, plané en descente. Avant, l'aile repliée tournait sur elle-même et ne s'ouvrait pas.
