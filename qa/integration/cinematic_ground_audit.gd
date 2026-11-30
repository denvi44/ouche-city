extends SceneTree
## Cinématiques des 30 missions : aucun orateur ni interlocuteur enterré. Pour chaque plan de chaque scène, on pose les marionnettes comme le lecteur
## et on vérifie qu'aucun sol (terrain ou socle surélevé : terrain de foot, place du méchoui…) ne passe au-dessus de leurs pieds.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/cinematic_ground_audit.gd [-- --only=m17]
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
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
				for act in cp._actors:
					var feet: Vector3 = (act as Node3D).global_position
					var rq := PhysicsRayQueryParameters3D.create(feet + Vector3(0, 3.0, 0), feet - Vector3(0, 0.2, 0))
					rq.exclude = cp._player_rids()          # les joueurs (masqués pendant la scène) ne sont pas un sol
					var r := space.intersect_ray(rq)
					if not r.is_empty() and (r.normal as Vector3).y > 0.7 and float(r.position.y) > feet.y + 0.25:
						bad.append("plan %d : %s %.1f m sous le sol (%s)" % [i + 1, str(act.get_meta("who", act.name)), float(r.position.y) - feet.y, (r.collider as Node).get_parent().name])
				checked += 1
			cp._clear_actors()
			cp.queue_free()
			if bad.is_empty():
				print("  ok  ", id)
			else:
				fails += 1
				printerr("ÉCHEC ", id, " : ", "; ".join(bad))
	print("--- cinematic_ground_audit : %d plans, %d scène(s) en échec" % [checked, fails])
	quit(1 if fails > 0 else 0)
