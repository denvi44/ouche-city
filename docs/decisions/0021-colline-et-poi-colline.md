# 0021 — Prop `colline` et champ `height` du contrat POI (v18)

**Date** : 2026-11-26 · **Statut** : accepté (orchestrateur)

**Contexte** : la mission 13 « La nuit des lanternes » demandait une vraie colline (relief jouable), et non un décor posé sur le sol. Le contrat `contracts/poi.schema.json` n'avait pas de moyen de la déclarer.

**Décision** : ajout du prop `colline` et du champ `height` (hauteur du sommet, `radius` = rayon du pied) au contrat POI, version 18. Godot relève le relief des tuiles avant leur construction (`CityBuilder.raise_hills`, dôme smoothstep, ~30° au plus) : `height_at`, collisions, arbres et objets de mission suivent la colline. La colline est générée par `gis/fiction.py` (`lieux_colline_m13`) ; le POI n'a ni `step` ni lieu de mission construit (simple relief).

**Conséquences** : la colline existe dans toutes les missions (site à 100 m des maisons, sans autre lieu à 95 m). Les arbres du site sont retirés des tuiles. Modification faite avec les corrections de la mission 13 ; à l'avenir, un changement de contrat passe par une PR dédiée (CLAUDE.md).
