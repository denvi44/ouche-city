extends SceneTree
## Recale les caméras des cinématiques des missions bonus (m10 et suivantes) sur des plans dégagés d'après la vraie physique du monde : caméra hors des murs et du relief,
## sujet visible (même critère que qa/integration/cinematic_audit.gd). Écrit dans narrative/cinematics/ ; lancer ensuite `make city`.
## Usage : godot --headless --fixed-fps 60 --path game -s ../tools/fit_cameras.gd
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func _initialize() -> void:
	_run.call_deferred()


func _bad(shot: Dictionary, anchors: Dictionary, space: PhysicsDirectSpaceState3D) -> bool:
	var st = CinematicPlayer.shot_state(shot, 0.0, anchors)
	if st == null:
		return true
	var cam: Vector3 = st.cam
	var look: Vector3 = st.look
	var q := PhysicsPointQueryParameters3D.new()
	q.position = cam
	if not space.intersect_point(q, 1).is_empty():
		return true
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam, look))
	return not hit.is_empty() and hit.collider is StaticBody3D and (hit.collider.collision_layer & 1) != 0 and hit.collider.get_parent().name != "Socle" and cam.distance_to(hit.position) < 0.8 * cam.distance_to(look)


func _run() -> void:
	create_timer(600.0).timeout.connect(func(): quit(2))
	var world = load(WORLD).instantiate()
	root.add_child(world)
	for i in 60:
		await physics_frame
	var poi: Dictionary = CityBuilder.read_json("res://assets/city/poi.json")
	var anchors := CinematicPlayer.anchors_from_pois(poi.pois, world.builder.height_at)
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var dir := DirAccess.open("res://../narrative/cinematics")
	var fixed := 0
	var failed := 0
	for f in dir.get_files():
		if not f.ends_with(".json") or int(f.substr(1, 2)) < 10 or f.begins_with("m17"):
			continue
		var path := "res://../narrative/cinematics/" + f
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var changed := false
		for shot in d.shots:
			if not _bad(shot, anchors, space):
				continue
			var found := false
			var looks: Array = [shot.look.off]
			for r in [5.0, 9.0, 13.0, 18.0]:
				for k in 8:
					var a := TAU * k / 8.0
					looks.append([shot.look.off[0] + cos(a) * r, shot.look.off[1], shot.look.off[2] + sin(a) * r])
			for lk in looks:
				for h in [9.0, 14.0, 20.0, 30.0]:
					for r in [16.0, 22.0, 30.0]:
						for k in 12:
							var a := TAU * k / 12.0
							var cand := {"cam": {"at": shot.cam.at, "off": [lk[0] + cos(a) * r, h, lk[2] + sin(a) * r]}, "look": {"at": shot.look.at, "off": lk}, "dur": shot.dur, "fov": shot.fov}
							if not _bad(cand, anchors, space):
								shot.cam.off = [snappedf(cand.cam.off[0], 0.1), h, snappedf(cand.cam.off[2], 0.1)]
								shot.look.off = [snappedf(lk[0], 0.1), lk[1], snappedf(lk[2], 0.1)]
								found = true
								break
						if found:
							break
					if found:
						break
				if found:
					break
			changed = changed or found
			if found:
				fixed += 1
			else:
				failed += 1
				printerr("aucun plan dégagé : ", f, " ", shot.cam.at)
		if changed:
			var out := FileAccess.open(path, FileAccess.WRITE)
			out.store_string(JSON.stringify(d, "  ", false) + "\n")
	print("caméras recalées : %d, sans solution : %d" % [fixed, failed])
	quit(0 if failed == 0 else 1)
