# 0026 — Missions annexes de la balade

**Date** : 4 décembre 2026 · **Demande** : Leepoko (« des missions annexes dans le village, par exemple retrouver 100 bouteilles de calva entre les missions ;
la réussite, c'est la fromagère qui te donne le fromage le plus pourri de la région, il faut le ramener chez soi sans vomir »).

## Décision
- Les annexes se jouent **pendant la balade d'après-mission** (`AfterMission.active`, solo), jamais pendant une mission : les 30 missions, leurs temps et
  leurs trajets ne changent pas. Comme la balade, elles n'existent qu'en solo (serveur local, même code).
- Chaque annexe appartient à une ou plusieurs saisons (`Annexes.SEASONS`) ; sa progression est commune à tout le jeu (`Progress.annexe_state(<id>)`, voir plus bas).
- Première annexe, ouverte dans **les trois saisons** (demande de Leepoko) : **Les 100 bouteilles de calva** (`AnnexeCalva`).
  **Un seul compteur pour tout le jeu** (demande de Leepoko) : la progression des annexes vit dans `user://saves/annexes.json`
  (`contracts/annexes.schema.json`), à part des sauvegardes de saison ; une bouteille trouvée en saison 1 reste trouvée en saison 3.
  L'ancienne progression rangée dans chaque saison (save v2) est fusionnée une fois (`Progress.merge_annexes`). La récompense en argent va dans la saison en cours.
  - Cachettes calculées hors ligne par `tools/plan_calva.py` (`make calva`, puis `make city`) : 100 points, 25 m d'écart, au pied des murs, dans les cours,
    sous les arbres, au bord des champs, près des lieux connus ; ni bâtiment, ni chaussée, ni eau, ni lieu de mission.
  - Rendu : un `MultiMesh` (corps + contour) pour les 100 bouteilles ; une bouteille ramassée devient une instance d'échelle nulle.
  - Aides : jauge « Flair à calva » (40 m), reflet sur la plus proche (12 m). **Aucune bouteille sur la carte** ni la minicarte (demande de Leepoko).
  - Récompense : la fromagère du Comptoir à Fromages offre le Vieux Fétide de Frouch, à rapporter à la maison de la mission 7 sans vomir.
    Jauge de nausée (`AnnexeCalva.nausea_step`, pure et testée) : odeur permanente qui s'aggrave, course à pied, et au volant accélérations, freinages,
    virages, bosses, chocs. À 100 % : flaque, le fromage retourne chez la fromagère. Réussite : trophée sous cloche devant la porte, 150 €.
- Code à part (`game/scripts/world/annexes/`), branchements minimes dans `world.gd` (création, touche E), `hud.gd` (balises, invite) et `PropKit.carried`.

## Annexes proposées ensuite
Les nains de jardin en cavale (saison 2), le taxi de Mémé et son dentier (saison 3, même jauge que le fromage), la tournée de teurgoule.

## Tests
`qa/unit/test_annexes.py`, `qa/integration/annexes_audit.gd` ; captures : `qa/screenshots/capture_annexes.gd`.
