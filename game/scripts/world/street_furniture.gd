class_name StreetFurniture
extends RefCounted
## Mobilier de rue posé automatiquement (agent 04) : lampadaires le long des routes carrossables, bancs, jardinières et
## bornes devant les commerces. Déterministe (aucun hasard non semé), instancié en MultiMesh : un appel de dessin par
## accessoire et par tuile.

const LAMP_SPACING := 46.0
const KINDS := ["secondary", "tertiary", "residential", "primary", "service"]

static var _kits := {}
static var _meshes := {}                   # (accessoire, passe) -> maillage : construit une fois, partagé par tous les MultiMesh (le contour surtout coûtait cher à recalculer par cellule et par tuile)


const LAYER_FURNITURE := 2
const AVOID_RADIUS := 4.8                       # m : pas de lampadaire devant une enseigne


static func kit(name: String) -> PropKit:
	if not _kits.has(name):
		_kits[name] = Callable(PropKit, name).call()
	return _kits[name]


static func _inside_building(p: Vector2, rings: Array) -> bool:
	for ring in rings:
		var poly: PackedVector2Array = ring
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
	return false


## Points de pose des lampadaires d'une tuile : [Transform3D, ...] (cap vers la chaussée).
## `avoid` : centres (Vector2) des enseignes à ne pas masquer ; aucun lampadaire à moins de AVOID_RADIUS.
static func lamp_spots(data: Dictionary, height_at: Callable, avoid: Array = []) -> Array:
	var rings := []
	for b in data.buildings:
		var ring := PackedVector2Array()
		for v in b.footprint:
			ring.append(Vector2(v[0], v[1]))
		rings.append(ring)
	var out := []
	var side := 1.0
	for r in data.roads:
		if not (r.kind in KINDS):
			continue
		var pts := PackedVector2Array()
		for v in r.points:
			pts.append(Vector2(v[0], v[1]))
		var carry := LAMP_SPACING * 0.5
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var seg := a.distance_to(b)
			if seg < 0.01:
				continue
			var dir := (b - a) / seg
			var normal := Vector2(-dir.y, dir.x)
			var d := carry
			while d < seg:
				var p := a + dir * d
				var off := normal * side * (float(r.width) / 2.0 + 1.1)
				var q := p + off
				var ok := not _inside_building(q, rings)
				for k in 4:
					var probe := q + Vector2.from_angle(k * PI / 2.0) * 0.9
					ok = ok and not _inside_building(probe, rings)
				for sp in avoid:
					if q.distance_to(sp) < AVOID_RADIUS:
						ok = false
						break
				if ok:
					var to_road := -off.normalized()
					var yaw := atan2(to_road.x, to_road.y)
					out.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(q.x, height_at.call(q.x, q.y), q.y)))
				side = -side
				d += LAMP_SPACING
			carry = d - seg
	return out


static func _shared_mesh(k: PropKit, pass_name: String) -> ArrayMesh:
	var key := "%d|%s" % [k.get_instance_id(), pass_name]
	if not _meshes.has(key):
		_meshes[key] = k.mesh() if pass_name == "Corps" else k.outline_mesh()
	return _meshes[key]


static func _multimesh(root: Node3D, name: String, k: PropKit, xfs: Array, outline := true) -> void:
	if xfs.is_empty():
		return
	for pass_name in (["Corps", "Contour"] if outline else ["Corps"]):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _shared_mesh(k, pass_name)
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "%s_%s" % [name, pass_name]
		mi.multimesh = mm
		if pass_name == "Contour":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)


## Comme `_multimesh`, mais découpé en cellules carrées de `cell` m : chaque cellule est un MultiMesh avec sa propre distance de visibilité (`range_end`, mesurée
## depuis le centre de la cellule). Sans ça, un MultiMesh unique couvre toute la tuile et reste entièrement dessiné (ombres comprises) dès qu'un seul objet est en vue.
static func _multimesh_cells(root: Node3D, name: String, k: PropKit, xfs: Array, cell: float, range_end: float, outline := true) -> void:
	var buckets := {}
	for xf: Transform3D in xfs:
		var key := Vector2i(int(floor(xf.origin.x / cell)), int(floor(xf.origin.z / cell)))
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(xf)
	for key in buckets:
		var group: Array = buckets[key]
		var centre := Vector3.ZERO
		for xf: Transform3D in group:
			centre += xf.origin
		centre /= float(group.size())
		var rebased := []
		for xf: Transform3D in group:
			rebased.append(Transform3D(xf.basis, xf.origin - centre))
		var holder := Node3D.new()
		holder.name = "%s_%d_%d" % [name, key.x, key.y]
		holder.position = centre
		root.add_child(holder)
		_multimesh(holder, name, k, rebased, outline)
		for c in holder.get_children():
			if c is GeometryInstance3D:
				(c as GeometryInstance3D).visibility_range_end = range_end
				(c as GeometryInstance3D).visibility_range_end_margin = 10.0


## Mobilier d'une tuile : lampadaires. (Les commerces ont le leur : `shop_furniture`.)
## Têtes de lampadaire (positions monde) : la lumière de nuit (LampLights) les consulte.
static var lamp_heads := PackedVector3Array()


static func build_tile(data: Dictionary, height_at: Callable, avoid: Array = []) -> Node3D:
	var root := Node3D.new()
	root.name = "Mobilier"
	var spots := lamp_spots(data, height_at, avoid)
	_multimesh_cells(root, "Lampadaires", kit("lamp"), spots, 80.0, 190.0)
	for xf in spots:
		lamp_heads.append((xf as Transform3D) * Vector3(0, 3.7, 0.82))
	# Les mâts sont solides pour les joueurs (couche « mobilier », que les compagnons IA et les véhicules ignorent : fins, ils coinçaient les compagnons sur les routes de campagne, bissection m05).
	_collisions(root, spots, Vector3(0, 1.6, 0), null, Vector2(0.2, 3.2))
	return root


## Collisions du mobilier : une seule StaticBody3D, une forme par objet (les MultiMesh n'en ont pas).
static func _collisions(root: Node3D, xfs: Array, offset: Vector3, box: Variant, dims: Vector2) -> void:
	if xfs.is_empty():
		return
	var body := StaticBody3D.new()
	body.name = "Collisions"
	body.collision_layer = LAYER_FURNITURE      # les piétons les heurtent, pas les véhicules (qui roulent parfois à côté)
	body.collision_mask = 0
	for xf in xfs:
		var cs := CollisionShape3D.new()
		if box != null:
			var bs := BoxShape3D.new()
			bs.size = box
			cs.shape = bs
		else:
			var c := CylinderShape3D.new()
			c.radius = dims.x
			c.height = dims.y
			cs.shape = c
		cs.transform = Transform3D(xf.basis, xf.origin + xf.basis * offset)
		body.add_child(cs)
	root.add_child(body)


## Devant chaque commerce (POI portant `building` et `facing`, genre « shop ») : deux jardinières de part et d'autre de
## la porte, un banc pour un commerce sur trois et une borne à chaque extrémité.
static func shop_spots(pois: Array, height_at: Callable, rings: Array = [], roads: Array = []) -> Dictionary:
	var out := {"planter": [], "bench": [], "bollard": []}
	var n := 0
	# Rien sur l'emplacement des véhicules et accessoires de mission (camionnette, voiture, barrage…).
	var clear: Array = []
	for p in pois:
		if p.has("prop"):
			clear.append(Vector2(float(p.position[0]), float(p.position[1])))
	# Contours et routes rangés par boîte englobante : pour chaque commerce, on ne teste que ceux du voisinage (les candidats sont à moins de 6 m du POI).
	var ring_boxes: Array[Rect2] = []
	for ring: PackedVector2Array in rings:
		ring_boxes.append(_box_of(ring, 0.0))
	var road_boxes: Array[Rect2] = []
	for r in roads:
		road_boxes.append(_box_of(r[0], float(r[1])))
	for p in pois:
		if p.get("kind", "") != "shop" or not p.has("facing") or p.has("prop"):
			continue
		var x := float(p.position[0])
		var z := float(p.position[1])
		var near := Rect2(x - 9.0, z - 9.0, 18.0, 18.0)
		var rings_near := []
		for i in ring_boxes.size():
			if ring_boxes[i].intersects(near):
				rings_near.append(rings[i])
		var roads_near := []
		for i in road_boxes.size():
			if road_boxes[i].intersects(near):
				roads_near.append(roads[i])
		var f := float(p.facing)
		var fwd := Vector2(sin(f), cos(f))
		var side := Vector2(fwd.y, -fwd.x)
		var yaw := Basis(Vector3.UP, f)
		for s in [-1.0, 1.0]:
			var q: Vector2 = Vector2(x, z) + fwd * 0.45 + side * s * 1.7
			if not _near_any(q, clear) and not blocked(q, side, 0.5, rings_near, roads_near):
				out.planter.append(Transform3D(yaw, Vector3(q.x, height_at.call(q.x, q.y), q.y)))
			var c: Vector2 = Vector2(x, z) + fwd * 1.0 + side * s * 3.4
			if not _near_any(c, clear) and not blocked(c, side, 0.0, rings_near, roads_near):
				out.bollard.append(Transform3D(yaw, Vector3(c.x, height_at.call(c.x, c.y), c.y)))
		if n % 3 == 0:
			var q2 := Vector2(x, z) + fwd * 1.1 + side * 4.6
			if not _near_any(q2, clear) and not blocked(q2, side, 0.9, rings_near, roads_near):
				out.bench.append(Transform3D(yaw, Vector3(q2.x, height_at.call(q2.x, q2.y), q2.y)))
		n += 1
	return out


static func _box_of(pts: PackedVector2Array, margin: float) -> Rect2:
	if pts.is_empty():
		return Rect2()
	var r := Rect2(pts[0], Vector2.ZERO)
	for v in pts:
		r = r.expand(v)
	return r.grow(margin)


## Un objet de rue (centre `p`, demi-largeur `half` le long de `side`) est-il dans un mur, contre un mur voisin ou sur la chaussée ?
## `rings` : contours de bâtiments (PackedVector2Array) ; `roads` : [PackedVector2Array, demi-largeur] des routes carrossables.
static func blocked(p: Vector2, side: Vector2, half: float, rings: Array, roads: Array) -> bool:
	if rings.is_empty() and roads.is_empty():
		return false
	for k in [-1.0, 0.0, 1.0]:
		var q: Vector2 = p + side * k * half
		for ring: PackedVector2Array in rings:
			if Geometry2D.is_point_in_polygon(q, ring):
				return true
			for i in ring.size():
				if Geometry2D.get_closest_point_to_segment(q, ring[i], ring[(i + 1) % ring.size()]).distance_to(q) < 0.2:
					return true
		for r in roads:
			var pts: PackedVector2Array = r[0]
			for i in pts.size() - 1:
				if Geometry2D.get_closest_point_to_segment(q, pts[i], pts[i + 1]).distance_to(q) < float(r[1]) - 0.1:
					return true
	return false


const CLEAR_RADIUS := 6.0                       # m : dégagement autour des accessoires de mission


static func _near_any(p: Vector2, pts: Array) -> bool:
	for c in pts:
		if p.distance_to(c) < CLEAR_RADIUS:
			return true
	return false


static func build_shops(pois: Array, height_at: Callable, rings: Array = [], roads: Array = []) -> Node3D:
	var root := Node3D.new()
	root.name = "MobilierCommerces"
	var spots := shop_spots(pois, height_at, rings, roads)
	for name in spots:
		_multimesh_cells(root, name.capitalize(), kit(name), spots[name], 60.0, {"planter": 110.0, "bench": 120.0, "bollard": 90.0}.get(name, 120.0))
	# On ne traverse ni les jardinières, ni les bancs, ni les bornes.
	_collisions(root, spots.planter, Vector3(0, 0.45, 0), Vector3(1.0, 0.9, 0.5), Vector2.ZERO)
	_collisions(root, spots.bench, Vector3(0, 0.45, 0), Vector3(1.75, 0.9, 0.6), Vector2.ZERO)
	_collisions(root, spots.bollard, Vector3(0, 0.42, 0), null, Vector2(0.18, 0.85))
	return root


# --- Habillage de rue : densité d'objets du quotidien ---------------------------------------------------------------------------------------
# Vélos à l'arceau, garde-corps de trottoir, corbeilles, poteaux électriques reliés par leurs câbles, plaques d'égout, descentes d'eau.
# Tout est déterministe (positions tirées des routes et des bâtiments de la tuile) et instancié en MultiMesh par cellules.

const TOWN_KINDS := ["residential", "tertiary", "secondary", "primary", "living_street", "unclassified"]
const DRESS_RANGE := 140.0                     # m : distance de visibilité des petits objets


## Anneaux et cercles englobants des bâtiments d'une tuile : [{ring, c, r}].
static func _building_discs(data: Dictionary) -> Array:
	var out := []
	for b in data.buildings:
		var ring := PackedVector2Array()
		var c := Vector2.ZERO
		for v in b.footprint:
			ring.append(Vector2(v[0], v[1]))
			c += Vector2(v[0], v[1])
		c /= float(maxi(ring.size(), 1))
		var r := 0.0
		for p in ring:
			r = maxf(r, p.distance_to(c))
		out.append({"ring": ring, "c": c, "r": r, "h": float(b.get("height", 6.0)), "id": str(b.get("id", ""))})
	return out


static func _in_town(q: Vector2, discs: Array, radius: float) -> bool:
	for d in discs:
		if q.distance_to(d.c) < float(d.r) + radius:
			return true
	return false


static func _inside_any(q: Vector2, discs: Array, margin: float) -> bool:
	for d in discs:
		if q.distance_to(d.c) > float(d.r) + margin:
			continue
		var poly: PackedVector2Array = d.ring
		if Geometry2D.is_point_in_polygon(q, poly):
			return true
		for k in 4:
			if Geometry2D.is_point_in_polygon(q + Vector2.from_angle(k * PI / 2.0) * margin, poly):
				return true
	return false


## Points le long des routes de bourg : `lateral(route) -> float` donne l'écart au centre de la chaussée (m, négatif = refus) ;
## `side` : 0 = alterné, +1 / -1 = toujours le même côté. Cap : +Z vers la chaussée. Renvoie [[Transform3D, n° de route], ...].
static func road_spots(data: Dictionary, discs: Array, height_at: Callable, spacing: float, phase: float, lateral: Callable, side := 0, town := 14.0, margin := 0.6, avoid: Array = []) -> Array:
	var out := []
	var sgn := 1.0 if side >= 0 else -1.0
	for ri in data.roads.size():
		var r: Dictionary = data.roads[ri]
		if not (str(r.kind) in TOWN_KINDS):
			continue
		var lat: float = lateral.call(r)
		if lat < -0.5:
			continue
		var pts := PackedVector2Array()
		for v in r.points:
			pts.append(Vector2(v[0], v[1]))
		var total := 0.0
		for i in pts.size() - 1:
			total += pts[i].distance_to(pts[i + 1])
		var walked := 0.0
		var carry := phase
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var seg := a.distance_to(b)
			if seg < 0.01:
				continue
			var dir := (b - a) / seg
			var normal := Vector2(-dir.y, dir.x)
			var d := carry
			while d < seg:
				var along := walked + d
				# Pas aux carrefours : les extrémités de la voie sont laissées libres.
				if along > 7.0 and along < total - 7.0:
					var p := a + dir * d
					var q := p + normal * sgn * lat
					var ok := (town <= 0.0 or _in_town(q, discs, town)) and (lat < 0.01 or not _inside_any(q, discs, margin))
					for sp in avoid:
						if q.distance_to(sp) < AVOID_RADIUS:
							ok = false
							break
					if ok:
						var to_road := -normal * sgn if lat > 0.01 else dir
						out.append([Transform3D(Basis(Vector3.UP, atan2(to_road.x, to_road.y)), Vector3(q.x, height_at.call(q.x, q.y), q.y)), ri])
				if side == 0:
					sgn = -sgn
				d += spacing
			carry = d - seg
			walked += seg
	return out


static func _xfs(spots: Array) -> Array:
	return spots.map(func(s): return s[0])


## Câbles entre poteaux successifs d'une même route : trois fils par portée, avec un léger ventre au milieu.
static func _cable_xfs(poles: Array) -> Array:
	var out := []
	for i in poles.size() - 1:
		if poles[i][1] != poles[i + 1][1]:
			continue
		var a: Transform3D = poles[i][0]
		var b: Transform3D = poles[i + 1][0]
		if a.origin.distance_to(b.origin) > 60.0:
			continue
		for x in [-0.55, 0.0, 0.55]:
			var pa := a * Vector3(x, 7.7, 0)
			var pb := b * Vector3(x, 7.7, 0)
			var mid := (pa + pb) * 0.5 - Vector3(0, 0.45, 0)
			for seg in [[pa, mid], [mid, pb]]:
				var v: Vector3 = seg[1] - seg[0]
				if v.length() < 0.1:
					continue
				var basis: Basis = Basis.looking_at(-v.normalized(), Vector3.UP) * Basis.from_scale(Vector3(1, 1, v.length()))
				out.append(Transform3D(basis, seg[0]))
	return out


## Descentes d'eau : une à chaque angle saillant des maisons de bourg, de la gouttière au sol, à 7 cm du mur.
## `skip` : bâtiments remplacés par un édifice détaillé (mairie, église…) : leur emprise d'origine n'a plus de mur où s'accrocher.
static func _downspout_xfs(discs: Array, height_at: Callable, skip: Dictionary = {}) -> Array:
	var out := []
	for d in discs:
		if skip.has(d.id):
			continue
		var ring: PackedVector2Array = d.ring
		var h: float = d.h
		if h < 3.5 or ring.size() < 4:
			continue
		for i in ring.size():
			var p := ring[i]
			var out_dir := (p - (d.c as Vector2)).normalized()
			var q := p + out_dir * 0.1
			out.append(Transform3D(Basis.from_scale(Vector3(1, h - 0.2, 1)), Vector3(q.x, height_at.call(q.x, q.y), q.y)))
	return out


## Habillage d'une tuile. `avoid` : enseignes à ne pas masquer.
static func dress_tile(data: Dictionary, height_at: Callable, avoid: Array = [], skip: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	root.name = "Habillage"
	var discs := _building_discs(data)
	var sw_of := func(r: Dictionary) -> float: return float(r.get("sidewalk", 0.0))
	var rails := road_spots(data, discs, height_at, 15.0, 4.0, func(r): return float(r.width) / 2.0 + 0.3 if sw_of.call(r) >= 1.0 else -1.0, 0, 10.0, 0.3, avoid)
	var bikes := road_spots(data, discs, height_at, 43.0, 21.0, func(r): return float(r.width) / 2.0 + sw_of.call(r) * 0.62 if sw_of.call(r) >= 1.2 else -1.0, 0, 10.0, 0.3, avoid)
	var bins := road_spots(data, discs, height_at, 41.0, 31.0, func(r): return float(r.width) / 2.0 + maxf(sw_of.call(r) - 0.45, 0.9), 0, 12.0, 0.4, avoid)
	var poles := road_spots(data, discs, height_at, 34.0, 11.0, func(r): return float(r.width) / 2.0 + maxf(sw_of.call(r), 0.0) + 0.7, 1, 30.0, 0.5, avoid)
	var holes := road_spots(data, discs, height_at, 27.0, 9.0, func(r): return 0.0, 0, 14.0)
	# Places de stationnement (véhicules garés qu'on peut emprunter) : au-delà du trottoir, jamais sur la chaussée (ils ne barrent aucun itinéraire de mission).
	var parks := road_spots(data, discs, height_at, 120.0, 55.0, func(r): return float(r.width) / 2.0 + maxf(sw_of.call(r), 0.0) + 1.6, 0, 14.0, 1.4, avoid)
	root.set_meta("parking", _xfs(parks))
	_multimesh_cells(root, "GardeCorps", kit("railing"), _xfs(rails), 60.0, DRESS_RANGE)
	_multimesh_cells(root, "Velos", kit("bike_pair"), _xfs(bikes), 60.0, DRESS_RANGE)
	_multimesh_cells(root, "Corbeilles", kit("street_bin"), _xfs(bins), 60.0, DRESS_RANGE)
	_multimesh_cells(root, "Poteaux", kit("power_pole"), _xfs(poles), 80.0, 260.0)
	_multimesh_cells(root, "Cables", kit("cable"), _cable_xfs(poles), 80.0, 220.0, false)
	_multimesh_cells(root, "Regards", kit("manhole"), _xfs(holes), 60.0, DRESS_RANGE, false)
	_multimesh_cells(root, "Descentes", kit("downspout"), _downspout_xfs(discs, height_at, skip), 60.0, DRESS_RANGE, false)
	# Collisions (couche mobilier : les piétons les heurtent, pas les véhicules) : garde-corps, arceaux, corbeilles, poteaux.
	_collisions(root, _xfs(rails), Vector3(0, 0.5, 0), Vector3(2.5, 1.0, 0.12), Vector2.ZERO)
	_collisions(root, _xfs(bins), Vector3(0, 0.55, 0), null, Vector2(0.24, 1.1))
	var bike_box := kit("bike_pair").bounds()          # deux vélos à l'arceau : une boîte à leur taille
	_collisions(root, _xfs(bikes), bike_box.get_center(), Vector3(bike_box.size.x, maxf(bike_box.size.y, 0.9), maxf(bike_box.size.z, 0.5)), Vector2.ZERO)
	_collisions(root, _xfs(poles), Vector3(0, 4.0, 0), null, Vector2(0.15, 8.0))
	return root
