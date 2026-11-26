extends SceneTree
## Une capture par plan de CHAQUE cinématique (m01 à m30 : intro, done, failed, bridge, epilogue, scènes, barrage…), via le vrai CinematicPlayer, en accéléré.
## Usage : godot --path game -s ../qa/screenshots/capture_cinematiques_toutes.gd -- --out=DIR [--only=m01,m05] [--scale=6]   (fenêtre réelle : Vulkan)
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(3000.0).timeout.connect(func(): printerr("délai dépassé"); quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out: String = str(args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/cinematiques")))
	var only: PackedStringArray = str(args.get("only", "")).split(",", false)
	var scale := float(args.get("scale", 6.0))
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	var ids := {}
	for f in DirAccess.get_files_at("res://assets/cinematics/"):
		if f.ends_with(".json"):
			var d := CinematicPlayer.load_def(f.get_basename())
			var m := str(d.get("mission", ""))
			if only.is_empty() or m in only:
				if not ids.has(m):
					ids[m] = []
				ids[m].append(f.get_basename())
	var world = null
	var mkeys := ids.keys()
	mkeys.sort()
	for m in mkeys:
		if world:
			world.queue_free()
			await process_frame
		root.get_node("Net").mission_id = m
		world = load(WORLD).instantiate()
		root.add_child(world)
		for i in 40:
			await physics_frame
		for n in world.find_children("*", "CinematicPlayer", true, false):
			n.skip()                      # l'introduction automatique de la mission : on la rejoue nous-mêmes
		await process_frame
		var poi: Dictionary = CityBuilder.read_json("res://assets/city/poi.json")
		var anchors := CinematicPlayer.anchors_from_pois(poi.pois, world.builder.height_at)
		if world.mission.has_method("cinematic_anchors"):
			world.mission.step = "launch"
			world.mission.launch_t = 4.0
			anchors.merge(world.mission.cinematic_anchors(), true)
		world.day_night.running = false
		for cid in ids[m]:
			var def := CinematicPlayer.load_def(cid)
			var hour := 12.0
			world.day_night.hour = hour
			world.day_night.apply()
			var p := CinematicPlayer.new()
			world.add_child(p)
			p.start(def, anchors)
			Engine.time_scale = scale
			var shots: Array = def.get("shots", [])
			var taken := {}
			var guard := 0
			var fin := [false]
			p.finished.connect(func(_id): fin[0] = true)
			while not fin[0] and guard < 6000:
				guard += 1
				await process_frame
				if not is_instance_valid(p):
					break
				var s: int = p._shot
				if s >= 0 and s < shots.size() and not taken.has(s):
					var dur: float = float(shots[s].dur) * p._pace
					if p._shot_t >= dur * (0.85 if s == 0 else 0.65):
						taken[s] = true
						Engine.time_scale = 1.0
						await process_frame
						await process_frame
						root.get_texture().get_image().save_png(out.path_join("%s_%02d.png" % [cid, s + 1]))
						Engine.time_scale = scale
			Engine.time_scale = 1.0
			if is_instance_valid(p) and not fin[0]:
				p.skip()
			await process_frame
			print("[cine] ", cid, " : ", taken.size(), "/", shots.size(), " plans")
	quit()
