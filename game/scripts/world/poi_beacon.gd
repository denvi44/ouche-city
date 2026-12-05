class_name PoiBeacon
extends RefCounted
## Balises de lieu dans le monde (faisceaux, anneaux, libellés) : une simple bande translucide qui n'apparaît qu'à l'approche (100 m),
## et que les cinématiques ne montrent jamais.
## - Fondu à 100 m : portée de visibilité du moteur (distance à la caméra), sans code par image.
## - Cinématiques : les balises sont sur un calque de rendu à part (BEACON_LAYER) que la caméra de cinématique ne dessine pas.
## - Les libellés 3D des lieux ne sont plus affichés : les noms restent sur la boussole, la minicarte et la grande carte.

const RANGE := 100.0                       ## distance d'apparition (m)
const FADE := 25.0                         ## largeur du fondu
const BEACON_LAYER := 1 << 19              ## calque 20 : visible du jeu, invisible des caméras de cinématique
const BAND_ALPHA := 0.26                   ## opacité de la bande (translucide)
const GROUP := "balise_mission"


## Habille un nœud de balise : calque à part + portée de 100 m pour chaque maillage (les décors posés dessous ne sont pas touchés : passer le maillage lui-même).
static func style(n: Node) -> void:
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		g.layers = BEACON_LAYER
		g.visibility_range_end = RANGE
		g.visibility_range_end_margin = FADE
		g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		g.add_to_group(GROUP)


## Faisceau de lieu : cylindre translucide, sans libellé.
static func is_beam(c: Node) -> bool:
	return c is MeshInstance3D and (c as MeshInstance3D).mesh is CylinderMesh and c.is_in_group(GROUP)


## Les caméras de cinématique ne dessinent pas les balises.
static func hide_from_camera(cam: Camera3D) -> void:
	cam.cull_mask &= ~BEACON_LAYER
