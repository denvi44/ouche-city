# 0024 — Un jeu par saison

Date : 29/11/2026 · Demandé par le propriétaire.

## Décision

Le jeu est découpé en trois saisons, chacune jouée comme un jeu à part, avec le même code et les mêmes assets :

| Saison | Missions | Fil rouge |
| --- | --- | --- |
| 1 · Le Label | 1 à 9 | Carnet d'épreuves de l'inspectrice Hautefeuille (8 tampons, missions 1 à 8, Label à la 8) ; la 9 (siège des Bretons) est le final |
| 2 | 10 à 19 | pas de carnet pour l'instant |
| 3 | 20 à 30 | pas de carnet pour l'instant |

## Mise en œuvre

- `game/scripts/core/seasons.gd` (`Seasons`) : bornes, titres, chemin de sauvegarde, découpage de l'ancienne sauvegarde. Seul endroit à modifier pour déplacer une borne.
- Saison active : `--saison=N`, sinon étiquette d'export `saison1` / `saison2` / `saison3` (une appli par saison, choix de saison masqué au menu), sinon le dernier choix fait à l'écran titre (`Settings.last_season`).
- Sauvegarde par saison : `user://saves/saisonN.json` (contrat `save.schema.json` inchangé, la saison est dans le nom du fichier). L'ancienne `solo.json` est répartie à la première ouverture de chaque saison, sans être effacée ; l'argent, la réputation et les véhicules restent à la saison 1.
- Chaque saison s'ouvre sur sa première mission (1, 10, 20) sans exiger la précédente. `requires` de m10 et m20 vides ; m17 exige désormais m16 (la saison 2 est une suite simple).
- `AfterMission.next_key_for` ne propose plus de rendez-vous après 9, 19 et 30 : bandeau « Fin de la saison N ».
- Réseau : le serveur garde la saison de sa mission (`NetworkManager.season_guard`) ; une appli exportée pour une saison refuse les missions des autres, et un client d'une autre saison ne peut pas rejoindre. Pas de changement de protocole.
- Carnet du Label : bouton du menu pause masqué hors saison 1.
