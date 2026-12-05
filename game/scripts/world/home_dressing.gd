class_name HomeDressing
extends RefCounted
## Décor de bourg autour des maisons (agent 04) : ce qui fait qu'une rue habitée a l'air habitée.
## - devant chaque maison : boîte aux lettres (sur poteau au bord du jardin, ou murale si la façade donne sur le trottoir) ;
## - jardins de devant : haie taillée, muret ou rien, piliers de portail, poubelles à roulettes, thuyas, buissons, nains de jardin, voiture garée dans l'allée ;
## - arbres d'alignement (tilleuls en grille) sur les rues à trottoir large, abribus sur les routes de transit ;
## - places : stationnement en bataille marqué au sol, voitures garées, colonne à verre.
## Tout est déterministe (hachage des identifiants : même décor sur tous les pairs, réseau d'abord), instancié en MultiMesh par cellules (un appel de dessin
## par accessoire et par cellule), et se tient à l'écart des lieux de mission (POI à accessoire, cibles, départs), des enseignes et des circuits dégagés.
## Collisions : haies, murets, poubelles, boîtes aux lettres et troncs sur la couche « mobilier » (piétons seulement) ; voitures garées en plus sur la couche
## des solides du solo (les véhicules les heurtent en solo ; ni les compagnons IA ni les rayons de mur ne les voient).

const CELL := 16.0
const DRAW_CELL := 110.0            # m : côté des cellules de MultiMesh (grandes : moins d'appels de rendu ; la portée de visibilité se mesure au centre)
const KEEP_MISSION := 14.0          # m : rien autour d'un lieu de mission (accessoire, cible, départ)
const KEEP_MISSION_CAR := 26.0      # m : pas de voiture garée près d'un lieu de mission
const KEEP_SIGN := 3.2              # m : rien devant une enseigne
const RANGE_SMALL := 60.0
const RANGE_MID := 110.0
const MAILBOXES := ["mailbox_green", "mailbox_cream", "mailbox_red", "mailbox_grey"]
const CAR_COLORS := [Color(0.62, 0.2, 0.18), Color(0.25, 0.4, 0.62), Color(0.82, 0.78, 0.66), Color(0.75, 0.75, 0.78), Color(0.35, 0.33, 0.38)]     # peu de teintes : un MultiMesh par teinte et par gabarit
const STREET_TREE_KINDS := ["secondary", "tertiary", "primary"]
const SHELTER_KINDS := ["secondary", "primary"]
const SHELTER_SPACING := 380.0
const LAYER_CARS := 2 | SoloSolids.LAYER
const LONG_KITS := ["hedge", "hedge_low", "garden_wall"]
const ROAD_REACH := 32.0            # m : une maison plus en retrait que ça n'a pas de jardin « sur rue »

var _rings: Array = []              # PackedVector2Array
var _ring_cells := {}               # Vector2i -> [indice de contour]
var _roads: Array = []              # {pts, half, sw, kind, name}
var _road_cells := {}               # Vector2i -> [[indice de route, indice de segment]]
var _keep: Array = []               # [Vector2, rayon]
var _keep_car: Array = []
var _height: Callable
var _water: Callable                # (Vector2, marge) -> bool : dans un plan d'eau ou à moins de `marge` m de sa rive
var _clear: Callable                # (Vector2) -> bool : circuits et cercles dégagés de la mission
var _used: Array = []               # [Vector2, rayon] : objets déjà posés (pas de chevauchement entre familles)
var _used_cells := {}

## Résultat : nom d'accessoire -> [Transform3D]
var out := {}
var car_xfs: Array = []             # [Transform3D, couleur, genre]
var stats := {}
var why := {}                       # identifiant de bâtiment -> raison pour laquelle il n'est pas habillé (diagnostic)


## Variable d'environnement FROUCH_SANS_DECOR : ville sans ce décor ni PNJ de métier (captures « avant », comparaison de performances).
static func disabled() -> bool:
	return OS.has_environment("FROUCH_SANS_DECOR")


static func _h(s: String) -> float:
	return float(s.hash() & 0xFFFF) / 65536.0


static func _cell(p: Vector2) -> Vector2i:
	return Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL)))


## Point d'entrée : `tiles` (données des tuiles), `pois`, `builder` (relief, enseignes, édifices, commerces, zones dégagées). Renvoie le nœud du décor.
static func build(tiles: Array, pois: Array, builder: CityBuilder) -> Node3D:
	return plan(tiles, pois, builder)._instantiate()


## Le plan seul (positions par accessoire dans `out`, voitures dans `car_xfs`), sans nœud : pour les audits (un MultiMesh ne rend pas ses transformations en headless).
static func plan(tiles: Array, pois: Array, builder: CityBuilder) -> HomeDressing:
	var hd := HomeDressing.new()
	hd._height = builder.height_at
	hd._clear = builder._in_clear_circle
	hd._water = builder.in_water
	hd._index(tiles, pois, builder.sign_spots)
	var skip: Dictionary = builder.landmark_buildings
	var shops: Dictionary = builder.shop_trades
	for data in tiles:
		for b in data.buildings:
			if skip.has(str(b.id)) or shops.has(str(b.id)):
				continue
			hd._dress_house(b)
	hd._street_trees()
	hd._shelters()
	hd._squares()
	hd._roadside_pads(builder.parking_spots, pois)
	return hd


# --- Index ---------------------------------------------------------------------------------------------------------------------------------

func _index(tiles: Array, pois: Array, signs: Array) -> void:
	for data in tiles:
		for b in data.buildings:
			var ring := CityBuilder.to_ring(b.footprint)
			var idx := _rings.size()
			_rings.append(ring)
			var box := Rect2(ring[0], Vector2.ZERO)
			for v in ring:
				box = box.expand(v)
			box = box.grow(1.0)
			for cx in range(int(floor(box.position.x / CELL)), int(floor(box.end.x / CELL)) + 1):
				for cz in range(int(floor(box.position.y / CELL)), int(floor(box.end.y / CELL)) + 1):
					var k := Vector2i(cx, cz)
					if not _ring_cells.has(k):
						_ring_cells[k] = []
					_ring_cells[k].append(idx)
		for r in data.roads:
			if str(r.kind) in ["footway", "track"]:
				continue
			var pts := CityBuilder.to_ring(r.points)
			var ri := _roads.size()
			_roads.append({"pts": pts, "half": float(r.get("width", 5.0)) * 0.5, "sw": float(r.get("sidewalk", 0.0)), "kind": str(r.kind), "name": str(r.get("name", "")) if r.get("name") != null else ""})
			for si in pts.size() - 1:
				var box := Rect2(pts[si], Vector2.ZERO).expand(pts[si + 1]).grow(ROAD_REACH)
				for cx in range(int(floor(box.position.x / CELL)), int(floor(box.end.x / CELL)) + 1):
					for cz in range(int(floor(box.position.y / CELL)), int(floor(box.end.y / CELL)) + 1):
						var k := Vector2i(cx, cz)
						if not _road_cells.has(k):
							_road_cells[k] = []
						_road_cells[k].append([ri, si])
	for data in tiles:
		for t in data.get("trees", []):          # arbres des données (forêts, vergers, alignements) : rien dans leur tronc
			_take(Vector2(float(t[0]), float(t[1])), 0.9)
	for p in pois:
		var kind := str(p.get("kind", ""))
		if p.has("prop") or p.has("missions") or kind in ["mission_target", "mission_start", "spawn", "hideout"]:
			var c := Vector2(float(p.position[0]), float(p.position[1]))
			var r := float(p.get("radius", 0.0))
			_keep.append([c, maxf(KEEP_MISSION, r + 4.0)])
			_keep_car.append([c, maxf(KEEP_MISSION_CAR, r + 8.0)])
	for s in signs:
		_keep.append([s, KEEP_SIGN])


## Le point est-il dans un bâtiment, ou à moins de `margin` d'un mur ?
func in_building(p: Vector2, margin := 0.0) -> bool:
	for i in _ring_cells.get(_cell(p), []):
		var ring: PackedVector2Array = _rings[i]
		if Geometry2D.is_point_in_polygon(p, ring):
			return true
		if margin > 0.0:
			for k in ring.size():
				if Geometry2D.get_closest_point_to_segment(p, ring[k], ring[(k + 1) % ring.size()]).distance_to(p) < margin:
					return true
	return false


## Route la plus proche (dans ROAD_REACH m) : {d, q (point sur l'axe), ri, half, sw, dir} ou {}.
func nearest_road(p: Vector2) -> Dictionary:
	var best := {}
	var bd := INF
	for e in _road_cells.get(_cell(p), []):
		var r: Dictionary = _roads[e[0]]
		var a: Vector2 = r.pts[e[1]]
		var b: Vector2 = r.pts[e[1] + 1]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := q.distance_to(p)
		if d < bd:
			bd = d
			best = {"d": d, "q": q, "ri": e[0], "half": r.half, "sw": r.sw, "dir": (b - a).normalized()}
	return best


## Sur une chaussée ou un trottoir (avec `margin` de jeu) ?
func on_road(p: Vector2, margin := 0.2) -> bool:
	for e in _road_cells.get(_cell(p), []):
		var r: Dictionary = _roads[e[0]]
		if Geometry2D.get_closest_point_to_segment(p, r.pts[e[1]], r.pts[e[1] + 1]).distance_to(p) < float(r.half) + float(r.sw) + margin:
			return true
	return false


func near_keep(p: Vector2, cars := false) -> bool:
	for k in (_keep_car if cars else _keep):
		if p.distance_to(k[0]) < float(k[1]):
			return true
	return bool(_clear.call(p))


func _free(p: Vector2, r: float) -> bool:
	var c := _cell(p)
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for u in _used_cells.get(c + Vector2i(dx, dz), []):
				if p.distance_to(u[0]) < r + float(u[1]):
					return false
	return true


func _take(p: Vector2, r: float) -> void:
	var c := _cell(p)
	if not _used_cells.has(c):
		_used_cells[c] = []
	_used_cells[c].append([p, r])


## Pose un accessoire si l'endroit est libre : hors bâtiment (marge `wall`), hors chaussée, loin des lieux de mission, sans chevaucher un autre objet.
func _put(kit: String, p: Vector2, yaw: float, r: float, wall := 0.3, road_margin := 0.2, scale := 1.0) -> bool:
	if in_building(p, wall) or on_road(p, road_margin) or near_keep(p) or not _free(p, r):
		return false
	if kit in LONG_KITS:              # haies et murets (2 m le long de X) : les deux bouts aussi
		var ax := Vector2(cos(yaw), -sin(yaw)) * 0.95
		for q in [p + ax, p - ax]:
			if in_building(q, wall) or on_road(q, road_margin) or near_keep(q):
				return false
	_take(p, r)
	if not out.has(kit):
		out[kit] = []
	var basis := Basis(Vector3.UP, yaw)
	if scale != 1.0:
		basis = basis * Basis.from_scale(Vector3.ONE * scale)
	out[kit].append(Transform3D(basis, Vector3(p.x, _height.call(p.x, p.y), p.y)))
	stats[kit] = int(stats.get(kit, 0)) + 1
	return true


# --- Maisons -------------------------------------------------------------------------------------------------------------------------------

## Habille une maison : repère la façade sur rue (arête la plus proche d'une route), mesure le jardin de devant, puis pose clôture, boîte aux lettres, etc.
func _dress_house(b: Dictionary) -> void:
	var typo := CityBuilder.annex_as_house(b)
	if typo in ["annexe", "eglise", "commerce"] or float(b.get("height", 0.0)) < 3.0:
		why[str(b.id)] = "typo " + typo
		return
	var ring := CityBuilder.to_ring(b.footprint)
	if ring.size() < 3:
		return
	var c := Vector2.ZERO
	for v in ring:
		c += v
	c /= float(ring.size())
	var id := str(b.id)
	# Façade sur rue : arête d'au moins 2,6 m dont le milieu est le plus près d'une route, et qui la regarde.
	var best := -1
	var best_d := INF
	var best_road := {}
	for i in ring.size():
		var a := ring[i]
		var e := ring[(i + 1) % ring.size()]
		if a.distance_to(e) < 2.6:
			continue
		var mid := (a + e) * 0.5
		var nr := nearest_road(mid)
		if nr.is_empty():
			continue
		var n := Vector2(-(e - a).y, (e - a).x).normalized()
		if n.dot(mid - c) < 0.0:
			n = -n
		if (nr.q - mid).normalized().dot(n) < 0.55:
			continue
		if float(nr.d) < best_d:
			best_d = float(nr.d)
			best = i
			best_road = nr
	if best < 0:
		why[str(b.id)] = "pas de façade sur rue"
		return
	var a := ring[best]
	var e := ring[(best + 1) % ring.size()]
	var t := (e - a).normalized()
	var mid := (a + e) * 0.5
	var n := Vector2(-t.y, t.x)
	if n.dot(mid - c) < 0.0:
		n = -n
	# Largeur du jardin de devant : du mur au bord extérieur du trottoir, mesurée dans l'axe de la façade.
	var gap := best_d - float(best_road.half) - float(best_road.sw)
	var yaw := atan2(n.x, n.y)               # +Z de l'accessoire vers la rue
	var h1 := _h(id)
	var h2 := _h(id + "#2")
	var h3 := _h(id + "#3")
	if gap > ROAD_REACH - 4.0:
		why[str(b.id)] = "trop en retrait %.1f" % gap
		return
	if gap < 1.8:
		# Façade sur le trottoir : boîte murale à côté de la porte (milieu de l'arête).
		var side := 1.0 if h1 < 0.5 else -1.0
		var p := mid + t * side * 1.05 + n * 0.02
		if not near_keep(p) and _free(p, 0.3):
			_take(p, 0.3)
			_add("mailbox_wall", Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, _height.call(mid.x, mid.y), p.y)))
		return
	var line_d := gap - 0.45                 # clôture à 45 cm en retrait du trottoir
	var line_c := mid + n * line_d
	var half_len := minf(a.distance_to(e) * 0.5 + 1.5, 9.0)
	var fence := "hedge" if h1 < 0.45 else ("hedge_low" if h1 < 0.62 else ("garden_wall" if h1 < 0.8 else ""))
	var door_gap := 0.75                     # demi-passage du portillon
	# Allée et voiture : à droite ou à gauche du passage, si le jardin est assez profond.
	var car_side := 1.0 if h2 < 0.5 else -1.0
	var has_car := gap >= 6.2 and h3 < 0.55
	var drive_lo := 1.6
	var drive_hi := 4.6
	if has_car:
		var cp := mid + t * car_side * 3.1 + n * (gap - 0.45 - 2.7)
		var cyaw := atan2(-n.x, -n.y)
		var ok := not near_keep(cp, true) and _free(cp, 2.0) and _pad_fits(cp, cyaw)
		if ok:
			_take(cp, 2.0)
			var pad_y := _pad(cp, cyaw)
			var kind := 0 if _h(id + "k") < 0.55 else (1 if _h(id + "k") < 0.85 else 2)
			car_xfs.append([Transform3D(Basis(Vector3.UP, atan2(-n.x, -n.y) + (_h(id + "r") - 0.5) * 0.12), Vector3(cp.x, pad_y + 0.04, cp.y)), CAR_COLORS[int(_h(id + "c") * CAR_COLORS.size()) % CAR_COLORS.size()], kind])
			stats["voiture_allee"] = int(stats.get("voiture_allee", 0)) + 1
		else:
			has_car = false
	# Clôture : segments de 2 m le long de la façade, passage au milieu (et devant l'allée).
	if fence != "":
		var s := -half_len + 1.0
		while s <= half_len - 1.0 + 0.01:
			var lo := s - 1.0
			var hi := s + 1.0
			var cut := hi > -door_gap and lo < door_gap
			if has_car:
				var dlo := minf(car_side * drive_lo, car_side * drive_hi)
				var dhi := maxf(car_side * drive_lo, car_side * drive_hi)
				cut = cut or (hi > dlo and lo < dhi)
			if not cut:
				_put(fence, line_c + t * s, yaw, 0.9, 0.35, 0.05)
			s += 2.0
		if fence != "hedge_low" and h2 > 0.35:
			for sg in [-1.0, 1.0]:
				_put("gate_pillar", line_c + t * sg * (door_gap + 0.25), yaw, 0.25, 0.3, 0.05)
	# Boîte aux lettres : au bord du passage, côté rue ; sinon au pied du mur.
	var mb_side := -car_side if has_car else (1.0 if h3 < 0.5 else -1.0)
	var mb := line_c + t * mb_side * (door_gap + (0.75 if fence != "" else 0.4)) + n * 0.25
	var kit: String = MAILBOXES[int(h1 * 97.0) % MAILBOXES.size()]
	if not _put(kit, mb, yaw, 0.25, 0.3, 0.0):
		_put(kit, mid + t * mb_side * 1.2 + n * 0.6, yaw, 0.25, 0.3, 0.1)
	# Poubelles sorties (une maison sur deux) : derrière la clôture, de l'autre côté de la boîte aux lettres.
	if h2 > 0.5:
		var bp := line_c - n * 0.7 + t * -mb_side * (door_gap + 1.0)
		_put("wheelie_bin_green", bp, yaw + PI, 0.35, 0.3, 0.1)
		if h3 > 0.6:
			_put("wheelie_bin_yellow", bp + t * -mb_side * 0.8, yaw + PI, 0.35, 0.3, 0.1)
	# Jardin : thuyas en coin, buissons, fleurs, parfois un nain de jardin.
	if gap >= 3.6:
		var depth := gap - 1.3
		for j in clampi(int(gap / 2.5), 3, 6):
			var hj := _h("%s|j%d" % [id, j])
			var side := -1.0 if j % 2 == 0 else 1.0
			var along := side * (1.6 + hj * maxf(half_len - 2.4, 0.5))
			var p := mid + n * (1.1 + hj * maxf(depth - 1.4, 0.2)) + t * along
			if has_car and signf(along) == car_side and absf(along) < drive_hi + 1.0:
				continue
			var kind: String = "thuja" if hj < 0.3 else ("bush" if hj < 0.7 else ["flowers_red", "flowers_yellow", "flowers_white"][j % 3])
			_put(kind, p, hj * TAU, 0.6 if kind == "thuja" else 0.5, 1.1, 0.3, 0.8 + hj * 0.4)
		if h1 > 0.82:
			_put("garden_gnome", mid + n * 1.0 + t * (door_gap + 0.8) * -mb_side, yaw, 0.2, 0.4, 0.3)
	# Pelouse autour de la maison : quelques buissons, thuyas et un pommier sur les côtés libres (les grands terrains de pavillon restaient nus).
	var rad := 0.0
	for v in ring:
		rad = maxf(rad, v.distance_to(c))
	var placed := 0
	for j in 8:
		if placed >= 3:
			break
		var hj := _h("%s|s%d" % [id, j])
		var ang := TAU * (float(j) + hj * 0.6) / 8.0
		var p := c + Vector2.from_angle(ang) * (rad + 2.5 + hj * 6.0)
		if on_road(p, 2.0):
			continue
		var kind: String = "bush" if hj < 0.4 else ("thuja" if hj < 0.62 else ("tree_apple" if hj < 0.82 else ""))
		if kind == "":
			continue
		var sc := 0.62 + hj * 0.2 if kind == "tree_apple" else 0.85 + hj * 0.35
		if _put(kind, p, hj * TAU, 2.2 if kind == "tree_apple" else 0.7, 2.4 if kind == "tree_apple" else 1.1, 1.5, sc):
			placed += 1
	# Linge qui sèche derrière la maison (une sur six), si le jardin de derrière est libre.
	if h3 > 0.83:
		var back := c - n * (_back_depth(ring, c, n) + 3.0)
		var ok := true
		for k in [-1.7, 0.0, 1.7]:
			ok = ok and not in_building(back + t * k, 0.6) and not on_road(back + t * k, 0.5)
		if ok:
			_put("clothesline", back, yaw, 1.8, 0.6, 0.5)


## Distance du centre de la maison à son mur arrière, le long de -n.
func _back_depth(ring: PackedVector2Array, c: Vector2, n: Vector2) -> float:
	var m := 0.0
	for v in ring:
		m = maxf(m, (c - v).dot(n))
	return m


func _add(kit: String, xf: Transform3D) -> void:
	if not out.has(kit):
		out[kit] = []
	out[kit].append(xf)
	stats[kit] = int(stats.get(kit, 0)) + 1


# --- Rues et places ------------------------------------------------------------------------------------------------------------------------

## Tilleuls d'alignement sur les trottoirs larges des rues de transit, en bourg, tous les 15 m, en quinconce, à distance des façades (houppier).
func _street_trees() -> void:
	for ri in _roads.size():
		var r: Dictionary = _roads[ri]
		if not (r.kind in STREET_TREE_KINDS) or float(r.sw) < 1.4:
			continue
		var pts: PackedVector2Array = r.pts
		var walked := 0.0
		var sgn := 1.0
		var next := 9.0
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var seg := a.distance_to(b)
			if seg < 0.01:
				continue
			var dir := (b - a) / seg
			var nrm := Vector2(-dir.y, dir.x)
			while next < walked + seg:
				var p := a + dir * (next - walked) + nrm * sgn * (float(r.half) + float(r.sw) * 0.55)
				var town := in_building(p, 14.0)
				if town and not in_building(p, 2.6) and not near_keep(p) and _free(p, 2.2):
					_take(p, 2.2)
					_add("tree_lime", Transform3D(Basis(Vector3.UP, _h("%d|%d" % [ri, int(next)]) * TAU), Vector3(p.x, _height.call(p.x, p.y) - 0.02, p.y)))
				sgn = -sgn
				next += 15.0
			walked += seg


## Abribus le long des routes de transit, en bourg, tous les SHELTER_SPACING m, dos aux maisons.
func _shelters() -> void:
	var placed: Array = []
	for ri in _roads.size():
		var r: Dictionary = _roads[ri]
		if not (r.kind in SHELTER_KINDS):
			continue
		var pts: PackedVector2Array = r.pts
		var walked := 0.0
		var next := 60.0
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var seg := a.distance_to(b)
			if seg < 0.01:
				continue
			var dir := (b - a) / seg
			var nrm := Vector2(-dir.y, dir.x)
			while next < walked + seg:
				var done := false
				for sgn in [1.0, -1.0]:
					var p: Vector2 = a + dir * (next - walked) + nrm * sgn * (float(r.half) + maxf(float(r.sw), 0.0) + 1.0)
					var far := true
					for q in placed:
						far = far and p.distance_to(q) > SHELTER_SPACING * 0.7
					if not far or not in_building(p, 25.0):
						continue
					var ok := true
					for k in [-1.7, 0.0, 1.7]:
						for dz in [-0.8, 0.8]:
							var probe: Vector2 = p + dir * k - nrm * sgn * dz
							ok = ok and not in_building(probe, 0.4) and not on_road(probe, 0.05)
					if ok and not near_keep(p) and _free(p, 2.0):
						_take(p, 2.0)
						var to_road: Vector2 = -nrm * sgn
						_add("bus_shelter", Transform3D(Basis(Vector3.UP, atan2(to_road.x, to_road.y)), Vector3(p.x, _height.call(p.x, p.y), p.y)))
						placed.append(p)
						done = true
						break
				next += SHELTER_SPACING if done else 40.0
			walked += seg


## Places (voies nommées « Place … ») : stationnement en bataille marqué au sol le long de la voie, voitures garées sur une place sur deux ou trois, colonne à verre.
func _squares() -> void:
	for ri in _roads.size():
		var r: Dictionary = _roads[ri]
		if not str(r.name).begins_with("Place"):
			continue
		var pts: PackedVector2Array = r.pts
		var walked := 0.0
		var next := 6.0
		var glass_done := false
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var seg := a.distance_to(b)
			if seg < 0.01:
				continue
			var dir := (b - a) / seg
			var nrm := Vector2(-dir.y, dir.x)
			while next < walked + seg:
				for sgn in [1.0, -1.0]:
					# Place en bataille : 5 m de profondeur, perpendiculaire à la voie, juste après le trottoir.
					var p: Vector2 = a + dir * (next - walked) + nrm * sgn * (float(r.half) + maxf(float(r.sw), 0.0) + 2.6)
					var yaw := atan2(nrm.x * sgn, nrm.y * sgn)
					if not _pad_fits(p, yaw) or near_keep(p, true) or not _free(p, 1.35):
						continue
					_take(p, 1.35)
					var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, _pad(p, yaw) + 0.045, p.y))
					_add("parking_bay", xf)
					var hh := _h("%d|%d|%d" % [ri, int(next), int(sgn)])
					if hh < 0.62:
						var col: Color = CAR_COLORS[int(hh * 53.0) % CAR_COLORS.size()]
						# Garée en marche arrière une fois sur trois (avant vers la voie).
						var flip := PI if hh < 0.2 else 0.0
						car_xfs.append([Transform3D(Basis(Vector3.UP, yaw + PI + flip + (hh - 0.3) * 0.08), xf.origin + Vector3(0, 0.0, 0)), col, 0 if hh < 0.4 else 1])
						stats["voiture_place"] = int(stats.get("voiture_place", 0)) + 1
					elif not glass_done and hh > 0.9:
						_add("glass_bank", xf)
						glass_done = true
				next += 2.7
			walked += seg


## Dalle de bitume (`parking_pad`, 2,9 × 5,2 m) : tout stationnement (allée, place, bord de rue) est goudronné, jamais sur l'herbe ni dans l'eau.
const PAD_HX := 1.45
const PAD_HZ := 2.6


## La dalle tient-elle à cet endroit : hors des murs (30 cm de jeu), hors chaussée et trottoir, hors de l'eau (2,5 m de rive) ?
func _pad_fits(p: Vector2, yaw: float) -> bool:
	var fwd := Vector2(sin(yaw), cos(yaw))
	var side := Vector2(cos(yaw), -sin(yaw))
	for k in [-1.0, 0.0, 1.0]:
		for s in [-1.0, 0.0, 1.0]:
			var probe: Vector2 = p + fwd * (PAD_HZ * float(k)) + side * (PAD_HX * float(s))
			if in_building(probe, 0.3) or on_road(probe, 0.0) or bool(_water.call(probe, 2.5)):
				return false
	return true


## Pose la dalle : son dessus affleure 4 cm au-dessus du point le plus haut de son emprise (elle s'enfonce dans la pente côté aval).
func _pad(p: Vector2, yaw: float) -> float:
	var fwd := Vector2(sin(yaw), cos(yaw))
	var side := Vector2(cos(yaw), -sin(yaw))
	var top := -INF
	for k in [-1.0, 0.0, 1.0]:
		for s in [-1.0, 1.0]:
			var q: Vector2 = p + fwd * (PAD_HZ * float(k)) + side * (PAD_HX * float(s))
			top = maxf(top, float(_height.call(q.x, q.y)))
	_add("parking_pad", Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, top, p.y)))
	return top


## Places de bord de rue où un véhicule emprunté (ParkedVehicles) est garé : les mêmes que celles que le jeu retient, goudronnées, le long du trottoir.
func _roadside_pads(spots: Array, pois: Array) -> void:
	for t in ParkingSpots.pick(spots, ParkingSpots.avoid_of(pois)):
		var xf: Transform3D = t
		var yaw := atan2(xf.basis.z.x, xf.basis.z.z) + PI / 2.0
		var p := Vector2(xf.origin.x, xf.origin.z)
		if not bool(_water.call(p, 2.5)):
			_pad(p, yaw)
			stats["place_rue"] = int(stats.get("place_rue", 0)) + 1


# --- Instanciation -------------------------------------------------------------------------------------------------------------------------

const RANGES := {"hedge": RANGE_MID, "hedge_low": RANGE_MID, "garden_wall": RANGE_MID, "gate_pillar": RANGE_SMALL, "thuja": RANGE_MID, "bush": RANGE_SMALL,
	"flowers_red": 35.0, "flowers_yellow": 35.0, "flowers_white": 35.0, "garden_gnome": 25.0, "wheelie_bin_green": 50.0, "wheelie_bin_yellow": 50.0,
	"mailbox_wall": 45.0, "tree_lime": 220.0, "tree_apple": 180.0, "bus_shelter": 150.0, "parking_bay": 90.0, "parking_pad": 90.0, "glass_bank": 90.0, "clothesline": 70.0}
const CAST_SHADOW := ["hedge", "garden_wall", "thuja", "tree_lime", "tree_apple", "bus_shelter"]
const NO_OUTLINE := ["parking_bay", "parking_pad", "flowers_red", "flowers_yellow", "flowers_white", "garden_gnome", "mailbox_wall"]
## Formes de collision par accessoire (couche mobilier) : [décalage, boîte (Vector3) ou null, cylindre (rayon, hauteur)].
const SOLIDS := {
	"hedge": [Vector3(0, 0.6, 0), Vector3(2.0, 1.2, 0.75), Vector2.ZERO],
	"hedge_low": [Vector3(0, 0.4, 0), Vector3(2.0, 0.8, 0.75), Vector2.ZERO],
	"garden_wall": [Vector3(0, 0.4, 0), Vector3(2.0, 0.8, 0.3), Vector2.ZERO],
	"gate_pillar": [Vector3(0, 0.7, 0), Vector3(0.4, 1.4, 0.4), Vector2.ZERO],
	"wheelie_bin_green": [Vector3(0, 0.5, 0), Vector3(0.6, 1.0, 0.7), Vector2.ZERO],
	"wheelie_bin_yellow": [Vector3(0, 0.5, 0), Vector3(0.6, 1.0, 0.7), Vector2.ZERO],
	"thuja": [Vector3(0, 1.0, 0), null, Vector2(0.45, 2.0)],
	"tree_apple": [Vector3(0, 1.0, 0), null, Vector2(0.22, 2.0)],
	"tree_lime": [Vector3(0, 1.5, 0), null, Vector2(0.25, 3.0)],
	"bus_shelter": [Vector3(0, 1.2, -0.6), Vector3(3.1, 2.4, 0.15), Vector2.ZERO],
	"glass_bank": [Vector3(0, 0.8, 0), Vector3(1.2, 1.6, 1.2), Vector2.ZERO],
	# Boîtes aux lettres sur poteau : le poteau et la boîte se heurtent (le joueur et les véhicules ne les traversent plus).
	"mailbox_green": [Vector3(0, 0.65, 0), Vector3(0.36, 1.3, 0.4), Vector2.ZERO],
	"mailbox_cream": [Vector3(0, 0.65, 0), Vector3(0.36, 1.3, 0.4), Vector2.ZERO],
	"mailbox_red": [Vector3(0, 0.65, 0), Vector3(0.36, 1.3, 0.4), Vector2.ZERO],
	"mailbox_grey": [Vector3(0, 0.65, 0), Vector3(0.36, 1.3, 0.4), Vector2.ZERO],
}
## Les deux poteaux d'un étendoir (le linge entre eux se traverse : on passe dessous) : décalages en x.
const CLOTHESLINE_POSTS := [-1.6, 1.6]


func _instantiate() -> Node3D:
	var root := Node3D.new()
	root.name = "DecorBourg"
	for kit in out:
		var xfs: Array = out[kit]
		var before := root.get_child_count()
		StreetFurniture._multimesh_cells(root, "Decor_" + kit, StreetFurniture.kit(kit), xfs, DRAW_CELL, float(RANGES.get(kit, RANGE_SMALL)) + DRAW_CELL * 0.4, not (kit in NO_OUTLINE))
		if not (kit in CAST_SHADOW):         # petits objets : pas d'ombre portée (chaque cascade d'ombre redessine tout ce qui en porte)
			for i in range(before, root.get_child_count()):
				for mi in root.get_child(i).get_children():
					if mi is GeometryInstance3D:
						(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if kit == "clothesline":
			var ch := Node3D.new()
			ch.name = "Solides_clothesline"
			root.add_child(ch)
			for sx in CLOTHESLINE_POSTS:
				StreetFurniture._collisions(ch, xfs, Vector3(sx, 0.9, 0), null, Vector2(0.08, 1.8))
		if SOLIDS.has(kit):
			var sd: Array = SOLIDS[kit]
			var holder := Node3D.new()
			holder.name = "Solides_" + kit
			root.add_child(holder)
			StreetFurniture._collisions(holder, xfs, sd[0], sd[1], sd[2])
	_instantiate_cars(root)
	root.set_meta("stats", stats)
	return root


## Voitures garées immobiles (décor) : un MultiMesh par couleur et par gabarit ; boîtes de collision sur la couche mobilier + solides du solo.
func _instantiate_cars(root: Node3D) -> void:
	if car_xfs.is_empty():
		return
	var groups := {}
	for c in car_xfs:
		var key := "%s|%d" % [(c[1] as Color).to_html(false), int(c[2])]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(c[0])
	for key in groups:
		var parts: PackedStringArray = key.split("|")
		var k := HomeDressing.car_kit(Color.html(parts[0]), int(parts[1]))
		var before := root.get_child_count()
		StreetFurniture._multimesh_cells(root, "AutoStationnee_" + key.replace("|", "_"), k, groups[key], DRAW_CELL, 160.0)
		for i in range(before, root.get_child_count()):          # voitures : ombre seulement par la carrosserie proche… on la coupe (une douzaine de surfaces par voiture)
			for mi in root.get_child(i).get_children():
				if mi is GeometryInstance3D:
					(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	body.name = "AutosStationnees"
	body.collision_layer = LAYER_CARS
	body.collision_mask = 0
	for c in car_xfs:
		var xf: Transform3D = c[0]
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.8, 1.4, [3.8, 4.5, 4.4][int(c[2])])
		cs.shape = bs
		cs.transform = Transform3D(xf.basis, xf.origin + Vector3(0, 0.75, 0))
		body.add_child(cs)
	root.add_child(body)


static var _car_kits := {}


static func car_kit(col: Color, kind: int) -> PropKit:
	var key := "%s|%d" % [col.to_html(false), kind]
	if not _car_kits.has(key):
		_car_kits[key] = PropKit.traffic_car(col, kind)
	return _car_kits[key]
