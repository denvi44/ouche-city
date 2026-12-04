extends SceneTree
## Décors de mission et mobilier de commerce : rien ne traverse un mur ni ne bloque la chaussée.
## Pour chaque décor (POI portant `prop`) : l'emprise réelle de ses maillages (jusqu'à 4 m de haut) est échantillonnée au pas de 40 cm ;
## on compte les points dans un bâtiment et ceux sur la chaussée. Même contrôle pour les bancs, jardinières et bornes devant les commerces.
## Usage : godot --headless --path game -s ../qa/integration/props_audit.gd [-- --verbose]
const CITY := "res://assets/city"
const ON_ROAD_OK := ["barrier", "strip", "rail", "van", "car", "gare", "pond", "carriere", "pen"]   # décors faits pour la chaussée ou hors village
var fails := 0
var rings: Array = []
var ring_rects: Array = []   # boîte englobante de chaque contour : filtre rapide (is_point_in_polygon donne parfois un faux positif sur un polygone concave lointain)
var roads: Array = []      # [PackedVector2Array, demi-largeur]


func check(ok: bool, label: String) -> void:
	if ok and OS.get_cmdline_user_args().has("--verbose") == false:
		return
	print(("  ok  " if ok else "  ÉCHEC  ") + label)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _in_building(p: Vector2, margin: float) -> bool:
	for k in rings.size():
		if not (ring_rects[k] as Rect2).grow(margin + 0.01).has_point(p):
			continue
		var ring: PackedVector2Array = rings[k]
		if Geometry2D.is_point_in_polygon(p, ring):
			return true
		if margin > 0.0:
			for i in ring.size():
				var a := ring[i]
				var b := ring[(i + 1) % ring.size()]
				if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < margin:
					return true
	return false


func _on_road(p: Vector2, slack: float) -> bool:
	for r in roads:
		var pts: PackedVector2Array = r[0]
		for i in pts.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_to(p) < float(r[1]) - slack:
				return true
	return false


func _boxes(n: Node, xf: Transform3D, acc: Array) -> void:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var bb: AABB = (n as MeshInstance3D).mesh.get_aabb()
		var lo := Vector3(INF, INF, INF)
		var hi := Vector3(-INF, -INF, -INF)
		for i in 8:
			var c: Vector3 = t * bb.get_endpoint(i)
			lo = lo.min(c)
			hi = hi.max(c)
		if lo.y < 4.0 and hi.y > 0.15:
			acc.append(AABB(lo, hi - lo))
	for c in n.get_children():
		_boxes(c, t, acc)


## Décor de bourg (HomeDressing) : chaque objet (emprise au sol de son maillage, réduite de 15 %) hors des murs et de la chaussée,
## loin des lieux de mission ; et assez d'objets posés (boîtes aux lettres, haies, voitures garées).
const TRUNK_ONLY := ["tree_lime", "thuja", "tree_apple"]            # houppier au-dessus des trottoirs : seul le pied compte
const AGAINST_WALL := ["mailbox_wall"]                # fixée au mur : seul son avant compte


func _audit_home_dressing(city: Node, pois: Array, builder: CityBuilder) -> void:
	check(city.get_node_or_null("DecorBourg") != null, "décor de bourg présent")
	var tiles: Array = []
	var manifest = CityBuilder.read_json(CITY + "/manifest.json")
	for key in manifest.tiles:
		tiles.append(CityBuilder.read_json(CITY + "/tiles/%s.json" % key))
	var hd := HomeDressing.plan(tiles, pois, builder)
	var keep: Array = []
	for p in pois:
		if p.has("prop") or str(p.get("kind", "")) in ["mission_target", "mission_start"]:
			keep.append([Vector2(float(p.position[0]), float(p.position[1])), maxf(HomeDressing.KEEP_MISSION, float(p.get("radius", 0.0)) + 4.0) - 0.5])
	var counts := {}
	var bad := {}
	var items: Array = []           # [genre, Transform3D, AABB du maillage]
	for kind in hd.out:
		var bb := StreetFurniture.kit(kind).mesh().get_aabb()
		for xf in hd.out[kind]:
			items.append([kind, xf, bb])
	for c in hd.car_xfs:
		items.append(["voiture", c[0], HomeDressing.car_kit(c[1], int(c[2])).mesh().get_aabb()])
	for it in items:
		var kind: String = it[0]
		var xf: Transform3D = it[1]
		var bb: AABB = it[2]
		var pts: Array = []
		if kind in TRUNK_ONLY:
			pts = [Vector3.ZERO]
		elif kind in AGAINST_WALL:
			pts = [Vector3(0, 0, 0.12)]
		else:
			var c := bb.get_center()
			var e := bb.size * 0.5 * 0.85
			pts = [Vector3(c.x, 0, c.z), Vector3(c.x - e.x, 0, c.z - e.z), Vector3(c.x + e.x, 0, c.z - e.z), Vector3(c.x - e.x, 0, c.z + e.z), Vector3(c.x + e.x, 0, c.z + e.z)]
		var hit := false
		for q in pts:
			var w: Vector3 = xf * q
			var w2 := Vector2(w.x, w.z)
			var why := ""
			if _in_building(w2, 0.0):
				why = "mur"
			elif kind != "parking_bay" and _on_road(w2, 0.3):
				why = "chaussée"
			for k in keep:
				if w2.distance_to(k[0]) < float(k[1]):
					why = "mission"
			if why != "":
				hit = true
				bad[why] = int(bad.get(why, 0)) + 1
		counts[kind] = int(counts.get(kind, 0)) + 1
		if hit:
			bad[kind] = int(bad.get(kind, 0)) + 1
	print("  décor de bourg, causes : mur %d, chaussée %d, mission %d" % [int(bad.get("mur", 0)), int(bad.get("chaussée", 0)), int(bad.get("mission", 0))])
	for kind in counts:
		check(int(bad.get(kind, 0)) <= maxi(1, int(counts[kind]) / 100), "décor de bourg « %s » : %d sur %d dans un mur, sur la chaussée ou sur un lieu de mission" % [kind, int(bad.get(kind, 0)), counts[kind]])
	# Solidité : tout accessoire du décor de bourg haut de plus de 0,8 m et large de plus de 0,12 m a une forme de collision (SOLIDS) ou figure dans la liste des
	# accessoires volontairement traversables (végétation basse, linge, panneaux muraux).
	var passable := ["bush", "flowers_red", "flowers_yellow", "flowers_white", "garden_gnome", "grass_tuft", "parking_bay", "mailbox_wall", "hedge_low_gap"]
	for kind in counts:
		if kind in passable or not Callable(PropKit, str(kind)).is_valid():
			continue
		var kb: AABB = StreetFurniture.kit(str(kind)).bounds()
		if kb.size.y >= 0.8 and maxf(kb.size.x, kb.size.z) >= 0.12:
			check(HomeDressing.SOLIDS.has(kind) or kind == "clothesline", "décor de bourg « %s » (%.1f m de haut) est solide" % [kind, kb.size.y])
	var mail := 0
	for k in counts:
		if str(k).begins_with("mailbox"):
			mail += int(counts[k])
	check(mail >= 300, "%d boîtes aux lettres" % mail)
	check(int(counts.get("hedge", 0)) + int(counts.get("garden_wall", 0)) >= 200, "haies et murets : %d" % (int(counts.get("hedge", 0)) + int(counts.get("garden_wall", 0))))
	check(int(counts.get("voiture", 0)) >= 60, "%d voitures garées (décor)" % int(counts.get("voiture", 0)))


func _run() -> void:
	var manifest = CityBuilder.read_json(CITY + "/manifest.json")
	for key in manifest.tiles:
		var t = CityBuilder.read_json(CITY + "/tiles/%s.json" % key)
		for b in t.buildings:
			var ring := PackedVector2Array()
			for q in b.footprint:
				ring.append(Vector2(float(q[0]), float(q[1])))
			rings.append(ring)
			var lo := ring[0]
			var hi := ring[0]
			for v in ring:
				lo = lo.min(v)
				hi = hi.max(v)
			ring_rects.append(Rect2(lo, hi - lo))
		for r in t.roads:
			if str(r.kind) in ["footway", "track"]:
				continue
			var pts := PackedVector2Array()
			for q in r.points:
				pts.append(Vector2(float(q[0]), float(q[1])))
			roads.append([pts, float(r.get("width", 5.0)) / 2.0])
	var builder := CityBuilder.new()
	var city := builder.build_city(CITY, "")
	var pois: Array = CityBuilder.read_json(CITY + "/poi.json").pois
	var n_props := 0
	for p in pois:
		if not p.has("prop") or str(p.prop) in ["carriere", "gare", "rail", "pond", "supermarket"]:
			continue
		n_props += 1
		var node := Node3D.new()
		builder._add_prop(node, str(p.prop))
		var acc: Array = []
		_boxes(node, Transform3D.IDENTITY, acc)
		var pos := Vector2(float(p.position[0]), float(p.position[1]))
		var bas := Basis(Vector3.UP, float(p.get("facing", 0.0)))
		var hit_b := 0
		var hit_r := 0
		var total := 0
		for bb: AABB in acc:
			var x := bb.position.x
			while x <= bb.end.x + 0.001:
				var z := bb.position.z
				while z <= bb.end.z + 0.001:
					var q: Vector3 = bas * Vector3(x, 0, z)
					var w := pos + Vector2(q.x, q.z)
					total += 1
					if _in_building(w, 0.0):
						hit_b += 1
					if not (str(p.prop) in ON_ROAD_OK) and _on_road(w, 0.3):
						hit_r += 1
					z += 0.4
				x += 0.4
		check(hit_b == 0 and hit_r == 0, "décor %s (%s) : %d points dans un bâtiment, %d sur la chaussée (sur %d)" % [p.id, p.prop, hit_b, hit_r, total])
		node.free()
	# Mobilier de commerce.
	var spots: Dictionary = StreetFurniture.shop_spots(pois, builder.height_at, rings, roads)
	for kind in spots:
		var bad := 0
		for xf: Transform3D in spots[kind]:
			var c := Vector2(xf.origin.x, xf.origin.z)
			var side := Vector2(xf.basis.x.x, xf.basis.x.z).normalized()
			var half := 0.9 if kind == "bench" else (0.5 if kind == "planter" else 0.0)
			for s in [-1.0, 0.0, 1.0]:
				var q: Vector2 = c + side * s * half
				if _in_building(q, 0.2) or _on_road(q, 0.1):
					bad += 1
					break
		check(bad == 0, "mobilier « %s » : %d sur %d dans un mur ou sur la chaussée" % [kind, bad, spots[kind].size()])
	_audit_home_dressing(city, pois, builder)
	check(n_props >= 12, "%d décors audités" % n_props)
	print("--- props_audit : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(1 if fails > 0 else 0)
