extends SceneTree
## Points d'intérêt orphelins : aucune balise ne doit rester sans raison, sur les 30 missions.
## 1. Données : chaque lieu de mission (POI avec `step`) est utilisé par une mission (liste `missions` ou `{"poi": …}` d'un fichier de mission) ;
##    chaque `missions` du POI nomme une mission existante ; chaque `{"poi": …}` d'une mission existe.
## 2. Monde, pour les 30 missions (et chaque étape des missions à étapes) : toute balise visible (bande, anneau) est sur la balise du moment
##    (boussole / minicarte, `focus_markers`) ; à la fin de la mission (réussie ou ratée) plus aucune balise ni lieu actif.
## 3. Balises : toutes sur le calque à part (invisible des caméras de cinématique) avec une portée de 100 m ; la caméra de cinématique les exclut.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/poi_orphans_audit.gd [-- --only=m05,m12]
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0
var checked := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> bool:
	checked += 1
	if not cond:
		fails += 1
		printerr("ÉCHEC ", label)
	return cond


func _refs(v: Variant, out: Dictionary) -> void:
	if v is Dictionary:
		if v.get("poi") is String:
			out[v.poi] = true
		for x in v.values():
			_refs(x, out)
	elif v is Array:
		for x in v:
			_refs(x, out)


func data_audit() -> void:
	var pois: Array = CityBuilder.read_json("res://assets/city/poi.json").get("pois", [])
	var ids := {}
	for p in pois:
		ids[str(p.id)] = p
	var files := {}
	var d := DirAccess.open("res://assets/missions")
	for f in d.get_files():
		if f.ends_with(".json"):
			files[f.get_basename()] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/missions/" + f))
	var used := {}
	for mid in files:
		var r := {}
		_refs(files[mid], r)
		for id in r:
			check(ids.has(id), "%s : le POI « %s » cité n'existe pas" % [mid, id])
			used[id] = true
	for p in pois:
		for mid in p.get("missions", []):
			used[str(p.id)] = true
			check(files.has(str(mid)), "POI %s : mission « %s » inconnue (lieu hérité d'une ancienne mission)" % [p.id, mid])
	for p in pois:
		if p.has("step"):
			check(used.has(str(p.id)), "POI %s (step %s) : aucune mission ne l'utilise : lieu orphelin" % [p.id, p.step])
	print("  données : %d POI, %d missions, %d lieux utilisés" % [pois.size(), files.size(), used.size()])


## Balises visibles dans le monde : [{pos, node}] (bandes et anneaux ; les décors ne comptent pas).
func visible_beacons(world: Node) -> Array:
	var out := []
	for n in get_nodes_in_group(PoiBeacon.GROUP):
		if n is GeometryInstance3D and (n as Node3D).is_visible_in_tree() and not (n is Label3D):
			out.append(n)
	return out


## Faisceaux « sauvages » : un grand cylindre translucide visible qui n'est pas passé par PoiBeacon.style (donc ni calque, ni portée de 100 m).
func audit_wild_beams(world: Node, id: String) -> void:
	var stack: Array = [world]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is CylinderMesh and (n as Node3D).is_visible_in_tree():
			var cm := (n as MeshInstance3D).mesh as CylinderMesh
			var mat = (n as MeshInstance3D).material_override if (n as MeshInstance3D).material_override != null else cm.material
			if cm.height >= 8.0 and mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and mat.albedo_color.a < 0.6:
				check(n.is_in_group(PoiBeacon.GROUP), "%s : faisceau hors PoiBeacon : %s" % [id, str(n.get_path())])


func audit_beacons_style(world: Node, id: String) -> void:
	audit_wild_beams(world, id)
	for n in get_nodes_in_group(PoiBeacon.GROUP):
		var g := n as GeometryInstance3D
		check(g.layers == PoiBeacon.BEACON_LAYER, "%s : %s doit être sur le calque des balises" % [id, g.name])
		check(is_equal_approx(g.visibility_range_end, PoiBeacon.RANGE), "%s : %s doit disparaître au-delà de 100 m" % [id, g.name])
		if g is Label3D:
			check(not g.visible, "%s : libellé 3D de balise encore affiché" % id)


func audit_state(world, id: String, expect_none: bool) -> void:
	world._update_place_focus()
	var fm: Array = world.mission.focus_markers()
	var hm: Array = world.mission.hud_markers()
	var af = world.get("after")
	var extra := []
	if af and af.active:
		extra = af.markers()
	var bs := visible_beacons(world)
	if expect_none:
		check(hm.is_empty(), "%s : mission terminée mais %d balise(s) de boussole restent" % [id, hm.size()])
		var lone := []
		for b in bs:
			if not (af and af.active and b.get_parent() == af._beam):
				lone.append(str(b.get_path()))
		check(lone.is_empty(), "%s : mission terminée mais balises visibles : %s" % [id, str(lone)])
		return
	for b in bs:
		var p: Vector3 = (b as Node3D).global_position
		var near := false
		for e in world.mission.get("data").get("ents", []) if world.mission.get("data") is Dictionary else []:
			if str(e.k) == "next" and Vector2(float(e.x), float(e.z)).distance_to(Vector2(p.x, p.z)) < 4.0:
				near = true          # le repère esquissé du point de passage suivant (course) : voulu
		for m in fm:
			if Vector2(m.pos.x, m.pos.z).distance_to(Vector2(p.x, p.z)) < 30.0:
				near = true
		if af and af.active:
			near = near or Vector2(af.rdv.x, af.rdv.z).distance_to(Vector2(p.x, p.z)) < 30.0
		check(near, "%s (étape %s) : balise orpheline %s en %s, aucune balise du moment à moins de 30 m" % [id, str(world.mission.step), (b as Node).get_path(), p])


func boot(key: String):
	root.get_node("Net").mission_id = key
	var w = load(WORLD).instantiate()
	root.add_child(w)
	for i in 60:
		await physics_frame
	return w


func _run() -> void:
	create_timer(1500.0).timeout.connect(func(): printerr("ÉCHEC délai"); quit(2))
	data_audit()
	var cam := Camera3D.new()
	PoiBeacon.hide_from_camera(cam)
	check(cam.cull_mask & PoiBeacon.BEACON_LAYER == 0 and cam.cull_mask & 1 != 0, "la caméra de cinématique exclut les balises et garde le décor")
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7).split(",")
	for n in range(1, 31):
		var key := "m%02d" % n
		if not only.is_empty() and not (key in only):
			continue
		var world = await boot(key)
		var m = world.mission
		if not check(m != null, "%s : mission chargée" % key):
			world.queue_free()
			await process_frame
			continue
		audit_state(world, key + " départ", false)
		audit_beacons_style(world, key)
		if m.has_method("_enter_stage") and "_stages" in m:
			for i in range(1, m._stages.size()):
				m._enter_stage(i)
				for f in 3:
					await physics_frame
				world.mission._refresh_visuals(0.0)
				audit_state(world, "%s étape %d" % [key, i], false)
				audit_beacons_style(world, key)
		for end in ["done", "failed"]:
			m.step = end
			await physics_frame
			audit_state(world, "%s %s" % [key, end], true)
		print("  %s : balises en jeu contrôlées" % key)
		world.queue_free()
		await process_frame
		await process_frame
	print("--- poi_orphans_audit : %d contrôles, " % checked, "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(1 if fails > 0 else 0)
