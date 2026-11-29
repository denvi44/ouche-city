# 0024 — Un jeu par saison

Date : 29/11/2026 · Demandé par le propriétaire.

## Décision

Le jeu est découpé en trois saisons, dans **un seul jeu** (une seule appli, mêmes exports qu'avant). L'écran titre propose les trois saisons ; **une saison ne s'ouvre que quand la précédente est finie** (sa dernière mission réussie : 9 pour ouvrir la 2, 19 pour ouvrir la 3).

| Saison | Missions | Fil rouge |
| --- | --- | --- |
| 1 · Le Label | 1 à 9 | Carnet d'épreuves de l'inspectrice Hautefeuille (8 tampons, missions 1 à 8, Label à la 8) ; la 9 (siège des Bretons) est le final |
| 2 | 10 à 19 | pas de carnet pour l'instant |
| 3 | 20 à 30 | pas de carnet pour l'instant |

## Mise en œuvre

- `game/scripts/core/seasons.gd` (`Seasons`) : bornes, titres, chemin de sauvegarde, découpage de l'ancienne sauvegarde. Seul endroit à modifier pour déplacer une borne.
- Saison active : `--saison=N` (tests), sinon le dernier choix fait à l'écran titre (`Settings.last_season`), ramené à une saison ouverte. Ouverture : `Progress.season_open` lit la sauvegarde de la saison précédente (`Seasons.finished`).
- Sauvegarde par saison : `user://saves/saisonN.json` (contrat `save.schema.json` inchangé, la saison est dans le nom du fichier). L'ancienne `solo.json` est répartie à la première ouverture de chaque saison, sans être effacée ; l'argent, la réputation et les véhicules restent à la saison 1.
- Dans une saison ouverte, on commence à sa première mission (1, 10, 20). `requires` de m10 et m20 vides (le verrou est celui de la saison) ; m17 exige désormais m16 (la saison 2 est une suite simple).
- `AfterMission.next_key_for` ne propose plus de rendez-vous après 9, 19 et 30 : bandeau « Fin de la saison N ».
- Réseau : le serveur passe dans la saison de sa mission (`NetworkManager.season_guard`) ; un invité suit la saison de l'hôte, même s'il ne l'a pas encore ouverte. Pas de changement de protocole.
- Carnet du Label : bouton du menu pause masqué hors saison 1.
