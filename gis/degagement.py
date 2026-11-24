"""Dégage les chaussées : aucun bâtiment ne doit mordre sur la bande roulante.

Les emprises OSM/IGN et le tracé des voies ne sont pas toujours exacts au mètre : une façade peut
déborder sur la route, ou un bâtiment enjamber une rue (passage couvert). On rogne l'emprise du
bâtiment avec la chaussée (demi-largeur + MARGE). Un bâtiment coupé en deux devient deux bâtiments.

    python -m gis.degagement [dossier_de_tuiles]   # rogne des tuiles déjà générées, en place
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from shapely.geometry import LineString, MultiPolygon, Polygon
from shapely.ops import unary_union


MARGE = 0.3          # m laissés entre la façade et le bord de chaussée
SEUIL = 0.05         # m² : en dessous, on laisse le bâtiment tel quel
AIRE_MIN = 4.0       # m² : un reste plus petit est supprimé
HORS_CHAUSSEE = {"footway", "track"}


def chaussees(tuiles: dict, marge: float = 0.0):
    """Union des bandes roulantes de toutes les tuiles (les voies sont découpées par tuile)."""
    bandes = [LineString(r["points"]).buffer(r["width"] / 2 + marge, cap_style=2)
              for t in tuiles.values() for r in t["roads"] if r["kind"] not in HORS_CHAUSSEE]
    return unary_union(bandes)


def rogner(tuiles: dict, ring) -> list[str]:
    """Rogne les bâtiments en place (`ring` : polygone → anneau de la tuile) ; renvoie les identifiants modifiés."""
    nue = chaussees(tuiles)
    large = chaussees(tuiles, MARGE)
    touches = []
    for t in tuiles.values():
        nouveaux = []
        for b in t["buildings"]:
            poly = Polygon(b["footprint"])
            if not poly.is_valid:
                poly = poly.buffer(0)
            if poly.intersection(nue).area <= SEUIL:
                nouveaux.append(b)
                continue
            reste = poly.difference(large)
            morceaux = [g for g in (reste.geoms if isinstance(reste, MultiPolygon) else [reste])
                        if isinstance(g, Polygon) and g.area >= AIRE_MIN]
            touches.append(b["id"])
            for i, g in enumerate(sorted(morceaux, key=lambda g: -g.area)):
                anneau = ring(g)
                if len(anneau) < 3:
                    continue
                nouveaux.append({**b, "id": b["id"] if i == 0 else f"{b['id']}_{i + 1}", "footprint": anneau})
        t["buildings"] = nouveaux
    return touches


def main(argv=None) -> int:
    from gis.build import _ring, ecrire
    dossier = Path((argv or sys.argv[1:] or ["gis/out/tiles"])[0])
    fichiers = sorted(dossier.glob("*.json"))
    tuiles = {i: json.loads(f.read_text()) for i, f in enumerate(fichiers)}
    touches = rogner(tuiles, _ring)
    for f, t in zip(fichiers, tuiles.values()):
        t["buildings"].sort(key=lambda b: b["id"])
        ecrire(f, t)
    print(f"{len(touches)} bâtiments rognés : {', '.join(touches)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
