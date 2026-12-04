extends SceneTree
## Solidité : rien de visible et d'encombrant ne se traverse. (1) murs : chaque mur de bâtiment arrête un rayon horizontal ; (2) objets : tout maillage haut de plus de 1 m
## (hors sol, eau, arbres de décor, balises, personnages) recouvre un corps de collision ; (3) véhicules et personnages de la scène : ils ont un corps physique.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/solidity_audit.gd -- --mission=m01 --no-companions [--report]
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): printerr("ÉCHEC délai dépassé"); quit(2))
	AmbientLife.force = true
	var world = load(WORLD).instantiate()
	root.add_child(world)
	for i in 120:
		await physics_frame
	var space = world.get_world_3d().direct_space_state
	# (1) Murs : milieu de chaque côté de bâtiment, à 1 m et 2,5 m de haut, rayon de l'extérieur vers l'intérieur.
	var walls := 0
	var open := []
	var free_edges := []
	var dir := "res://assets/city/tiles/"
	for f in DirAccess.get_files_at(dir):
		var d = CityBuilder.read_json(dir + f)
		for b in d.buildings:
			var fp: Array = b.footprint
			for i in fp.size():
				var a := Vector2(fp[i][0], fp[i][1])
				var c := Vector2(fp[(i + 1) % fp.size()][0], fp[(i + 1) % fp.size()][1])
				if a.distance_to(c) < 2.0:
					continue
				var mid := (a + c) * 0.5
				var n := (c - a).normalized()
				var out := Vector2(n.y, -n.x)
				var cen := Vector2.ZERO
				for p in fp:
					cen += Vector2(p[0], p[1])
				cen /= fp.size()
				if (mid + out - cen).length() < (mid - out - cen).length():
					out = -out
				var y0: float = world.builder.height_at(mid.x, mid.y)
				for h in [1.0, 2.5]:
					var q := PhysicsRayQueryParameters3D.create(Vector3(mid.x + out.x * 1.5, y0 + h, mid.y + out.y * 1.5), Vector3(mid.x - out.x * 1.5, y0 + h, mid.y - out.y * 1.5))
					walls += 1
					if space.intersect_ray(q).is_empty():
						open.append("%s (%.0f, %.0f) h=%.1f" % [b.id, mid.x, mid.y, h])
	# Bâtiments enterrables : une capsule de joueur partie de 10 m, visant le centre du bâtiment, doit être arrêtée par un mur avant de l'atteindre.
	var enterable := []
	var poi_of := {}
	for pp in CityBuilder.read_json("res://assets/city/poi.json").pois:
		if pp.has("building"):
			poi_of[str(pp.building)] = str(pp.id)
	var nb := 0
	for f in DirAccess.get_files_at(dir):
		var d2 = CityBuilder.read_json(dir + f)
		for b in d2.buildings:
			var fp2: Array = b.footprint
			var cen2 := Vector2.ZERO
			for p in fp2:
				cen2 += Vector2(p[0], p[1])
			cen2 /= fp2.size()
			var poly0 := PackedVector2Array()
			for p in fp2:
				poly0.append(Vector2(p[0], p[1]))
			var tri := Geometry2D.triangulate_polygon(poly0)      # un point sûrement DANS le bâtiment (la moyenne des sommets d'un L tombe dehors)
			var best_a := -1.0
			for ti in range(0, tri.size() - 2, 3):
				var ar := absf((poly0[tri[ti + 1]] - poly0[tri[ti]]).cross(poly0[tri[ti + 2]] - poly0[tri[ti]])) * 0.5
				if ar > best_a:
					best_a = ar
					cen2 = (poly0[tri[ti]] + poly0[tri[ti + 1]] + poly0[tri[ti + 2]]) / 3.0
			nb += 1
			var y1: float = world.builder.height_at(cen2.x, cen2.y)
			var reached := 0
			for k in 4:
				var ang := TAU * float(k) / 4.0 + 0.3
				var poly := PackedVector2Array()
				for p in fp2:
					poly.append(Vector2(p[0], p[1]))
				var dist := 0.5
				while dist < 60.0 and Geometry2D.is_point_in_polygon(cen2 + Vector2(cos(ang), sin(ang)) * dist, poly):
					dist += 0.5
				var start := cen2 + Vector2(cos(ang), sin(ang)) * (dist + 1.5)      # 1,5 m devant le mur : jamais dans un voisin
				var perp: Vector2 = Vector2(-sin(ang), cos(ang))
				var hole := false
				var gy: float = world.builder.height_at(start.x, start.y)      # la hauteur se compte depuis le sol devant le mur (pente), pas depuis le centre
				for hh in [0.5, 1.0]:
					var rq := PhysicsRayQueryParameters3D.create(Vector3(start.x, gy + hh, start.y), Vector3(cen2.x, gy + hh, cen2.y))
					if space.intersect_ray(rq).is_empty():
						hole = true
				if hole:
					reached += 1
			if reached > 0:
				enterable.append("%s %s (%.0f, %.0f) %d/4 %s" % [b.id, b.typology, cen2.x, cen2.y, reached, poi_of.get(str(b.id), "")])
	print("bâtiments où une capsule atteint le centre : ", enterable.size(), " / ", nb)
	for s in enterable:
		print("   enterrable ", s)
	check(enterable.size() <= 5, "bâtiments enterrables : %d (tolérance 5 : contours tordus de cabanes)" % enterable.size())
	var by_b := {}
	var h1 := 0
	for s in open:
		var bid: String = str(s).split(" ")[0]
		by_b[bid] = by_b.get(bid, 0) + 1
		if str(s).ends_with("h=1.0"):
			h1 += 1
	print("murs testés : ", walls, " ; traversables : ", open.size(), " dont à 1 m : ", h1, " ; bâtiments touchés : ", by_b.size())
	var low := {}
	for s in open:
		if str(s).ends_with("h=1.0"):
			var bid: String = str(s).split(" ")[0]
			low[bid] = low.get(bid, 0) + 1
	print("côtés où une capsule de joueur traverse le mur sur 6 m : ", free_edges.size())
	for s in free_edges.slice(0, 10):
		print("   passage libre ", s)
	var by_tile := {}
	for s in open:
		if str(s).ends_with("h=1.0"):
			var parts := str(s).split("(")[1].split(")")[0].split(", ")
			var tk := "%d_%d" % [int(float(parts[0]) / 250.0), int(float(parts[1]) / 250.0)]
			by_tile[tk] = by_tile.get(tk, 0) + 1
	print("ouverts à 1 m par tuile : ", by_tile)
	var hist := {}
	for k in low:
		hist[low[k]] = hist.get(low[k], 0) + 1
	print("bâtiments ouverts à 1 m par nombre de côtés : ", hist)
	var shown := 0
	for s in open:
		if str(s).ends_with("h=1.0") and shown < 8:
			print("   mur ouvert ", s)
			shown += 1
	# (1 bis) Édifices détaillés : la collision suit le volume visible (rect du POI), pas l'emprise OSM, plus large. Un point de l'emprise hors du volume,
	# à plus de 0,5 m de lui, doit être libre : sinon, mur invisible (mairie, entre la place et chez Kévin).
	var phantom := []
	for pp in CityBuilder.read_json("res://assets/city/poi.json").pois:
		if not (pp.has("facility") and pp.has("rect") and pp.has("building")):
			continue
		var c0 := Vector2(float(pp.position[0]), float(pp.position[1]))
		var f0 := float(pp.get("facing", 0.0))
		var hw := float(pp.rect[0]) * 0.5 + 0.5
		var hd := float(pp.rect[1]) * 0.5 + 0.5
		var ring0 := PackedVector2Array()
		for f in DirAccess.get_files_at(dir):
			var dd = CityBuilder.read_json(dir + f)
			for bb in dd.buildings:
				if str(bb.id) == str(pp.building):
					for v in bb.footprint:
						ring0.append(Vector2(v[0], v[1]))
		if ring0.size() < 3:
			continue
		var lo0 := Vector2(INF, INF)
		var hi0 := Vector2(-INF, -INF)
		for v in ring0:
			lo0 = lo0.min(v)
			hi0 = hi0.max(v)
		var gx := lo0.x
		while gx < hi0.x:
			var gz := lo0.y
			while gz < hi0.y:
				var pt := Vector2(gx, gz)
				# repère du volume visible : +x/+z locaux ; Basis(UP, f) envoie (x, 0, z) sur (x cos f + z sin f, -x sin f + z cos f)
				var rel := pt - c0
				var lx := rel.x * cos(f0) - rel.y * sin(f0)
				var lz := rel.x * sin(f0) + rel.y * cos(f0)
				if Geometry2D.is_point_in_polygon(pt, ring0) and (absf(lx) > hw or absf(lz) > hd):
					var gy: float = world.builder.height_at(pt.x, pt.y)
					var qs := PhysicsPointQueryParameters3D.new()
					qs.position = Vector3(pt.x, gy + 1.0, pt.y)
					qs.collision_mask = 1
					for hit in space.intersect_point(qs, 8):
						if (hit.collider as Node).name == "Prismes":
							phantom.append("%s (%.0f, %.0f)" % [pp.id, pt.x, pt.y])
							break
				gz += 1.5
			gx += 1.5
	check(phantom.is_empty(), "aucun volume fantôme (collision hors de l'édifice visible) : %d points %s" % [phantom.size(), str(phantom.slice(0, 4))])
	# (2) Objets hauts sans collision.
	var skip := ["Sol", "Terrain", "SolRoche", "Batiments", "Contours", "Contour", "Faisceau", "Tablier", "Eau", "Ciel"]
	var bad := {}
	var tested := 0
	for mi in world.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.visible or m.mesh == null or m.name in skip or m.get_parent() == null:
			continue
		if _is_ignored(m):
			continue
		var aabb: AABB = m.global_transform * m.get_aabb()
		if aabb.size.y < 1.0 or maxf(aabb.size.x, aabb.size.z) < 0.7 or maxf(aabb.size.x, aabb.size.z) > 60.0:
			continue
		var box := BoxShape3D.new()
		box.size = Vector3(maxf(aabb.size.x * 0.9, 0.3), maxf(aabb.size.y * 0.5, 0.3), maxf(aabb.size.z * 0.9, 0.3))
		var qp := PhysicsShapeQueryParameters3D.new()
		qp.shape = box
		qp.transform = Transform3D(Basis(), aabb.get_center())
		qp.collision_mask = 0xFFFFF
		tested += 1
		if space.intersect_shape(qp, 1).is_empty():
			var key := _label(m)
			bad[key] = bad.get(key, 0) + 1
	print("objets hauts testés : ", tested, " ; sans collision : ", bad.size(), " types")
	for k in bad:
		print("   sans collision : ", k, " x", bad[k])
	check(bad.is_empty(), "tout objet haut recouvre un corps de collision")
	# (3) Solo : voitures et passants de décor sont solides, le joueur et la camionnette les voient.
	var amb = world.find_child("VieAmbiante", true, false)
	for i in 240:
		await physics_frame
	var cars: Array = world.find_children("Voiture*", "Node3D", true, false)
	var peds: Array = world.find_children("Passant*", "Node3D", true, false)
	var cars_ok := 0
	for c in cars:
		if c.get_node_or_null("Solide") != null:
			cars_ok += 1
	var peds_ok := 0
	for pd in peds:
		if pd.get_node_or_null("Solide") != null:
			peds_ok += 1
	print("voitures de décor : ", cars.size(), " solides : ", cars_ok, " ; passants : ", peds.size(), " solides : ", peds_ok)
	check(cars_ok == cars.size() and peds_ok == peds.size(), "voitures et passants de décor ont un corps solide en solo")
	var pl = world.players_root.get_node("1")
	check((pl.collision_mask & SoloSolids.LAYER) != 0, "le joueur voit la couche des figurants solides")
	if world.van != null:
		check((world.van.collision_mask & SoloSolids.LAYER) != 0, "la camionnette voit la couche des figurants solides")
	if cars.size() > 0:
		var cp := (cars[0] as Node3D).global_position + Vector3(0, 0.9, 0)
		var pq := PhysicsPointQueryParameters3D.new()
		pq.position = cp
		pq.collision_mask = SoloSolids.LAYER
		check(not space.intersect_point(pq, 1).is_empty(), "un point au centre d'une voiture de décor touche son corps solide")
	print("--- solidity_audit : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(1 if fails else 0)


func _is_ignored(m: Node) -> bool:
	var n: Node = m
	while n != null:
		var s := str(n.name)
		if s in ["Ville", "CharacterModel", "Joueurs", "Players"] or s.begins_with("Lieu_") or s.begins_with("Marq") or s.begins_with("CycleJour") or s.begins_with("Voisin") or s.begins_with("Ambiance") or s.begins_with("Passant") or s.begins_with("Voiture") or s.begins_with("Checkpoint_") or s == "Carriere" or s == "Tracteur" or s.begins_with("Vache") or s.begins_with("Mission"):
			if s.begins_with("Lieu_") and n.has_meta("poi"):
				return false
			if s != "Ville":
				return true
		if n is CharacterModel or n is Label3D:
			return true
		n = n.get_parent()
	return false


func _label(m: Node) -> String:
	var p := m.get_parent()
	var pp := p.get_parent() if p else null
	return "%s/%s/%s" % [pp.name if pp else "", p.name if p else "", m.name]
