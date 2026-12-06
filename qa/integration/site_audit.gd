extends SceneTree
## Abords des équipements publics : le stade et l'hôpital ont une route d'accès raccordée au réseau et un parking goudronné (ni dans l'eau, ni dans un bâtiment) ;
## l'hôpital est posé sur un terre-plein plat (urgences, parking et bâtiment au même niveau, pas d'urgences enterrées) ; le garage de Kévin est un vrai local :
## il remplace l'annexe d'origine, son ouverture est libre et le point d'étape du garage n'est pas dans un mur.
## Usage : godot --headless --path game -s ../qa/integration/site_audit.gd
const CITY := "res://assets/city"
var fails := 0


func check(ok: bool, label: String) -> void:
	print(("  ok  " if ok else "  ÉCHEC  ") + label)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


static func in_box(p: Vector3, size: Vector3, ctr: Vector3) -> bool:
	return absf(p.x - ctr.x) < size.x / 2.0 and absf(p.y - ctr.y) < size.y / 2.0 and absf(p.z - ctr.z) < size.z / 2.0


func _run() -> void:
	var builder := CityBuilder.new()
	var city := builder.build_city(CITY, "")
	var pois: Array = CityBuilder.read_json(CITY + "/poi.json").pois
	var by_id := {}
	for p in pois:
		by_id[str(p.id)] = p
	check(builder.site_plans.size() == 2, "deux sites équipés (hôpital, stade) : %d" % builder.site_plans.size())
	for sp in builder.site_plans:
		var id: String = sp.id
		var road: PackedVector2Array = sp.get("road", PackedVector2Array())
		check(road.size() >= 2, "%s : route d'accès tracée" % id)
		if road.size() >= 2:
			var best := INF
			for r in builder.road_lines:
				if r.get("access", false):
					continue
				var pts: PackedVector2Array = r.pts
				for i in range(pts.size() - 1):
					best = minf(best, Geometry2D.get_closest_point_to_segment(road[0], pts[i], pts[i + 1]).distance_to(road[0]))
			check(best < 0.2, "%s : la route d'accès part du réseau (écart %.2f m)" % [id, best])
			var ln := 0.0
			for i in range(road.size() - 1):
				ln += road[i].distance_to(road[i + 1])
			check(ln < 120.0, "%s : route d'accès courte (%.0f m)" % [id, ln])
		var wet := 0
		var inside_building := 0
		var n := 0
		for lot in sp.lots:
			var hw: float = lot.half.x
			var hl: float = lot.half.y
			var basis := Basis(Vector3.UP, float(lot.yaw))
			for ix in range(-4, 5):
				for iz in range(-6, 7):
					var b: Vector3 = basis * Vector3(hw * ix / 4.0, 0.0, hl * iz / 6.0)
					var q: Vector2 = lot.world + Vector2(b.x, b.z)
					n += 1
					if builder.in_water(q, 1.0):
						wet += 1
					for bi in builder.building_rings.size():
						if builder.landmark_buildings.has(builder.building_ring_ids[bi]):
							continue                        # l'emprise d'origine de l'hôpital (plus longue que le modèle) n'est plus un bâtiment
						if Geometry2D.is_point_in_polygon(q, builder.building_rings[bi]):
							inside_building += 1
							print("    bâtiment ", builder.building_ring_ids[bi], " touché en ", q.snapped(Vector2(0.1, 0.1)))
		check(wet == 0, "%s : parking hors de l'eau (%d points sur %d)" % [id, wet, n])
		check(inside_building == 0, "%s : parking hors des bâtiments (%d points)" % [id, inside_building])
		check(sp.lots[0].bays, "%s : places marquées" % id)
		if sp.has("platform"):
			var r: Rect2 = (sp.platform as Rect2).grow(-3.0)         # le bord du rectangle tombe entre deux nœuds de la grille de 5 m : on contrôle l'intérieur
			var level := float(builder.site_levels[id])
			var worst := 0.0
			for i in 9:
				for j in 13:
					var wp: Vector2 = CityBuilder.site_to_world(sp.c, sp.yaw, r.position + Vector2(r.size.x * float(i) / 8.0, r.size.y * float(j) / 12.0))
					if absf(builder.height_at(wp.x, wp.y) - level) > 0.1:
						print("    écart ", snappedf(builder.height_at(wp.x, wp.y) - level, 0.01), " en local ", (r.position + Vector2(r.size.x * float(i) / 8.0, r.size.y * float(j) / 12.0)).snapped(Vector2(0.1, 0.1)))
					worst = maxf(worst, absf(builder.height_at(wp.x, wp.y) - level))
			check(worst < 0.1, "%s : terre-plein plat (écart max %.2f m)" % [id, worst])
			var ed := city.find_child("Edifice_" + id, true, false) as Node3D
			check(ed != null and absf(ed.position.y - level) < 0.01, "%s : édifice posé au niveau du terre-plein" % id)
	# Garage de Kévin.
	var g: Dictionary = by_id["garage_kevin"]
	check(g.get("detail", "") == "garage" and g.has("rect") and g.has("center"), "garage_kevin décrit comme local détaillé")
	check(builder.landmark_buildings.has(str(g.building)), "l'annexe d'origine (%s) est remplacée par le garage" % str(g.building))
	var ed := city.find_child("Edifice_garage_kevin", true, false) as Node3D
	check(ed != null, "modèle du garage présent")
	if ed != null:
		var col := ed.find_child("Collision", false, false) as StaticBody3D
		var boxes: Array = []
		for cs in col.get_children():
			boxes.append([(cs.shape as BoxShape3D).size, cs.position])
		check(boxes.size() >= 8, "murs et mobilier solides (%d boîtes)" % boxes.size())
		var d := float(g.rect[1])
		var blocked := 0
		for k in 11:
			var z := -d / 2.0 + 1.7 + (d + 0.6 - 1.7) * float(k) / 10.0
			for y in [0.4, 1.0, 1.7]:
				for bx in boxes:
					if in_box(Vector3(0.0, y, z), bx[0], bx[1]) and z > -d / 2.0 + 1.5 and z < d / 2.0 + 0.5 and not (bx[1].y < 0.0):
						blocked += 1
		check(blocked == 0, "ouverture libre : on entre dans le garage et on en ressort (%d points bloqués)" % blocked)
		var loc := ed.transform.affine_inverse() * Vector3(float(g.position[0]), ed.position.y + 0.6, float(g.position[1]))
		var in_wall := false
		for bx in boxes:
			if in_box(loc, bx[0], bx[1]):
				in_wall = true
		check(not in_wall, "le point d'étape du garage n'est pas dans un mur")
	print("site_audit : %s" % ("OK" if fails == 0 else "%d échec(s)" % fails))
	quit(0 if fails == 0 else 1)
