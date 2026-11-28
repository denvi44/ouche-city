# 0022 — Enseignes par métier et noms de commerces uniques (POI v19)

Date : 2026-11-28

## Contexte

Les 95 commerces portaient tous le même panneau crème, et la moitié des noms étaient des déclinaisons
(« … Bis », « … Le Retour », « … du Pont »). Neuf maquettes d'enseignes en trois familles ont été validées.

## Décision

- `gis/fiction.py` : réservoir de noms élargi (23 métiers, plus de 100 noms) ; chaque commerce a un nom de base unique.
- Contrat POI v19 : champ `trade` (métier) sur les commerces et le comité des fêtes.
- Godot (`ShopFronts`) choisit la famille selon le métier :
  - A : bandeau peint ;
  - B : enseigne drapeau en fer forgé ;
  - C : plaque ou objet (croix de pharmacie allumée la nuit, plaque de garage, laiton de banque, annonces d'agence).
- Devant chaque boutique, des objets du métier : ardoise, étal, terrasse, tonneaux, pneus, présentoir. Ils sont posés seulement là où le trottoir est libre.
- La toile du store prend la couleur du métier.
- Lieux privés : toujours aucune pancarte (`CityBuilder.wants_sign`).
