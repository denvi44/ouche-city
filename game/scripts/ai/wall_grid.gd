class_name WallGrid
extends RefCounted
## Les murs de la ville pour les PNJ des missions : contours des bâtiments rangés dans une grille de 40 m.
## `blocked` : un point (avec l'épaisseur d'un corps) est-il dans un bâtiment ? `crosses` : un segment traverse-t-il un mur ?
## `step` : avance de `dist` mètres vers `dir` sans jamais entrer dans un mur (on longe le mur au lieu de le traverser).
## Repère : x est, y = z sud (un Vector2 porte (x, z)).

const CELL := 40.0
const BODY := 0.45                # rayon d'un PNJ
const SAMPLE := 0.6               # pas d'échantillonnage d'un segment (m) : plus petit qu'un mur

var _grid := {}
var count := 0
## Sonde physique facultative : (point) -> vrai si un obstacle du monde (clôture, décor, mur sans contour sur la carte) occupe ce point. Les bâtiments de la carte sont testés sans physique.
var probe := Callable()


## Tous les bâtiments de la ville (mêmes contours que la navigation des piétons).
static func from_city() -> WallGrid:
	var g := WallGrid.new()
	g.index(load("res://scripts/ai/road_nav.gd").footprints())
	return g


func index(rings: Array) -> void:
	for ring in rings:
		var r := ring as PackedVector2Array
		if r.size() < 3:
			continue
		count += 1
		var lo := r[0]
		var hi := r[0]
		for v in r:
			lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.y))
			hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.y))
		for cx in range(int(floor(lo.x / CELL)), int(floor(hi.x / CELL)) + 1):
			for cz in range(int(floor(lo.y / CELL)), int(floor(hi.y / CELL)) + 1):
				var key := Vector2i(cx, cz)
				if not _grid.has(key):
					_grid[key] = []
				_grid[key].append(r)


func _inside(p: Vector2) -> bool:
	for r in _grid.get(Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL))), []):
		if Geometry2D.is_point_in_polygon(p, r):
			return true
	return false


## Le centre ou l'un des quatre points à BODY mètres est dans un bâtiment, ou la sonde physique y trouve un obstacle.
func blocked(p: Vector2) -> bool:
	if _inside(p) or _inside(p + Vector2(BODY, 0)) or _inside(p - Vector2(BODY, 0)) or _inside(p + Vector2(0, BODY)) or _inside(p - Vector2(0, BODY)):
		return true
	return probe.is_valid() and bool(probe.call(p))


func crosses(a: Vector2, b: Vector2) -> bool:
	var d := a.distance_to(b)
	var n := int(ceil(d / SAMPLE))
	for i in range(1, n + 1):
		if _inside(a.lerp(b, float(i) / float(maxi(n, 1)))):
			return true
	return false


## Côté pris par le dernier `step` qui a dû dévier (+1 / -1 ; 0 = cap direct).
var last_side := 0.0


## Nouveau point après `dist` m vers `dir` : cap direct, sinon on tourne de 25° en 25° jusqu'à 100° ; collé à un mur sans issue, on ne bouge pas.
## `side` (+1 / -1) = côté préféré pour contourner : le PNJ garde le même côté tant qu'il longe le mur, et finit par en atteindre le bout au lieu d'osciller.
func step(p: Vector2, dir: Vector2, dist: float, side := 0.0) -> Vector2:
	last_side = 0.0
	if dir.length() < 0.0001 or dist <= 0.0:
		return p
	var d := dir.normalized()
	var q := p + d * dist
	if not blocked(q):
		return q
	var first := 1.0 if side >= 0.0 else -1.0
	for k in range(1, 5):
		for sgn in [first, -first]:
			var c: Vector2 = p + d.rotated(deg_to_rad(25.0) * float(k) * sgn) * dist
			if not blocked(c):
				last_side = sgn
				return c
	return p


## Bâtiments seulement (sans la sonde physique, trop lente pour une grille entière), avec l'épaisseur d'un corps.
func blocked_map(p: Vector2) -> bool:
	return _inside(p) or _inside(p + Vector2(BODY, 0)) or _inside(p - Vector2(BODY, 0)) or _inside(p + Vector2(0, BODY)) or _inside(p - Vector2(0, BODY))


## Itinéraire de a à b par une grille locale de 1 m (A*, bâtiments seulement), dans le rectangle qui les contient plus `margin` m de chaque côté ; vide si aucun chemin.
## Sert quand le détour par les rues est absurde (cul-de-sac contre un grand bâtiment) : un point sur trois est gardé.
## `physical` : compte aussi les obstacles de la sonde physique (clôtures, décor sans contour) : lent, réservé aux PNJ coincés.
func grid_path(a: Vector2, b: Vector2, margin := 30.0, physical := false) -> PackedVector2Array:
	var lo := Vector2(minf(a.x, b.x) - margin, minf(a.y, b.y) - margin).floor()
	var hi := Vector2(maxf(a.x, b.x) + margin, maxf(a.y, b.y) + margin).ceil()
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i(lo), Vector2i(hi - lo))
	grid.cell_size = Vector2(1, 1)
	grid.offset = Vector2(0.5, 0.5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for x in range(int(lo.x), int(hi.x)):
		for z in range(int(lo.y), int(hi.y)):
			if (blocked(Vector2(x + 0.5, z + 0.5)) if physical else blocked_map(Vector2(x + 0.5, z + 0.5))):
				grid.set_point_solid(Vector2i(x, z), true)
	var ca := Vector2i(a.floor())
	var cb := Vector2i(b.floor())
	grid.set_point_solid(ca, false)                       # départ et arrivée restent praticables (collés à un mur)
	grid.set_point_solid(cb, false)
	var ids := grid.get_point_path(ca, cb)
	var out := PackedVector2Array()
	for i in ids.size():
		if physical or i % 3 == 0 or i == ids.size() - 1:      # avec la sonde physique on garde tous les points : couper un coin de clôture bloquerait le PNJ
			out.append(ids[i])
	return out
