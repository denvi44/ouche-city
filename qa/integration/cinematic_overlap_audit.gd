extends SceneTree
## Cinématiques des 30 missions : deux personnages d'un même plan ne se chevauchent jamais (écart entre corps >= MIN_GAP) et restent côte à côte (<= MAX_GAP).
## Pour chaque plan, on pose les marionnettes comme le lecteur et on mesure la distance au sol entre elles.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/cinematic_overlap_audit.gd [-- --only=m17]
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
const MIN_GAP := 0.75          # m, d'axe en axe : en dessous, les corps (rayon ~0,3 m) se traversent
const MAX_GAP := 2.6           # m : au-delà, ils ne semblent plus converser
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(1800.0).timeout.connect(func(): printerr("ÉCHEC délai"); quit(2))
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	var files := DirAccess.get_files_at("res://assets/cinematics")
	var world = null
	var checked := 0
	for n in range(1, 31):
		var m := "m%02d" % n
		if only != "" and m != only:
			continue
		var ids := []
		for f in files:
			if f.begins_with(m + "_") and f.ends_with(".json"):
				ids.append(f.get_basename())
		if ids.is_empty():
			continue
		if world:
			world.queue_free()
			await process_frame
		root.get_node("Net").mission_id = m
		world = load(WORLD).instantiate()
		root.add_child(world)
		for i in 40:
			await physics_frame
		var poi: Dictionary = CityBuilder.read_json("res://assets/city/poi.json")
		var anchors := CinematicPlayer.anchors_from_pois(poi.pois, CinematicPlayer.world_ground(world))
		if world.mission != null and world.mission.has_method("cinematic_anchors"):
			anchors.merge(world.mission.cinematic_anchors(), true)
		var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
		for id in ids:
			var d := CinematicPlayer.load_def(id)
			if d.is_empty() or bool(d.get("studio", false)):
				continue
			var cp := CinematicPlayer.new()
			world.add_child(cp)
			cp.def = d
			cp.anchors = anchors.duplicate()
			var bad := []
			for i in (d.shots as Array).size():
				cp._shot = i
				cp._spawn_actors(d.shots[i])
				var acts: Array = cp._actors
				for x in acts.size():
					for y in range(x + 1, acts.size()):
						var pa: Vector3 = (acts[x] as Node3D).global_position
						var pb: Vector3 = (acts[y] as Node3D).global_position
						var dd := Vector2(pa.x - pb.x, pa.z - pb.z).length()
						if dd < MIN_GAP or dd > MAX_GAP:
							bad.append("plan %d : %s et %s à %.2f m" % [i + 1, str(acts[x].get_meta("who", acts[x].name)), str(acts[y].get_meta("who", acts[y].name)), dd])
				checked += 1
			cp._clear_actors()
			cp.queue_free()
			if bad.is_empty():
				print("  ok  ", id)
			else:
				fails += 1
				printerr("ÉCHEC ", id, " : ", "; ".join(bad))
	print("--- cinematic_overlap_audit : %d plans, %d scène(s) en échec" % [checked, fails])
	quit(1 if fails > 0 else 0)
