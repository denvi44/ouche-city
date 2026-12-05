extends SceneTree
## Balises de mission : l'objectif vu de loin (250 m), à l'approche (70 m), et une cinématique jouée près de lui.
## Usage : xvfb-run -a godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_balises.gd -- --out=DIR [--only=m01,m12]
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	create_timer(1200.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", "/tmp/balises")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	var keys := str(args.get("only", "m01,m12")).split(",")
	for key in keys:
		root.get_node("Net").mission_id = key
		var world = load(WORLD).instantiate()
		root.add_child(world)
		await frames(120)
		world.day_night.running = false
		world.day_night.hour = 14.0
		world.day_night.apply()
		var me = world.players_root.get_node_or_null("1")
		var fm: Array = world.mission.focus_markers()
		if me == null or fm.is_empty():
			printerr("pas de balise : ", key)
			world.queue_free()
			await frames(3)
			continue
		var target: Vector3 = fm[0].pos
		for dist in [250.0, 70.0]:
			var d := Vector2(me.global_position.x - target.x, me.global_position.z - target.z)
			if d.length() < 1.0:
				d = Vector2(0, 1)
			var at: Vector2 = Vector2(target.x, target.z) + d.normalized() * dist
			me.global_position = world.find_free_spawn(Vector3(at.x, world.builder.height_at(at.x, at.y) + 1.0, at.y))
			me.velocity = Vector3.ZERO
			var look: Vector2 = Vector2(target.x - me.global_position.x, target.z - me.global_position.z)
			if me.camera_rig:
				me.camera_rig.yaw = atan2(-look.x, -look.y)
				me.camera_rig.pitch = -0.12
			await frames(90)
			root.get_texture().get_image().save_png(out_dir.path_join("%s_%dm.png" % [key, int(dist)]))
			print("[balises] ", key, " ", dist)
		# Cinématique tournée sur place : le joueur est à 70 m de la balise, le plan montre le lieu.
		var id := "%s_intro" % key
		var cd := CinematicPlayer.load_def(id)
		if not cd.is_empty():
			var poi: Dictionary = CityBuilder.read_json("res://assets/city/poi.json")
			var anchors := CinematicPlayer.anchors_from_pois(poi.pois, world.builder.height_at)
			var p := CinematicPlayer.new()
			world.add_child(p)
			p.start(cd, anchors)
			paused = false
			p._shot = -1
			p._next_shot()
			p._t = 2.0
			p._shot_t = float(cd.shots[0].dur) * 0.5
			p._apply(0.5)
			await frames(6)
			p._shot_t = float(cd.shots[0].dur) * 0.5
			root.get_texture().get_image().save_png(out_dir.path_join("%s_cinematique.png" % key))
			print("[balises] cinématique ", id)
			p.skip()
			await frames(2)
		world.queue_free()
		await frames(5)
	quit(0)
