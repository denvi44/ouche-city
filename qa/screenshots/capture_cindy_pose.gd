extends SceneTree
## Cindy en pied (de face, de trois quarts, de profil) : repos, marche, et pose « inspect » (lunettes relevées, loupe). Sert à vérifier que les bras restent collés au corps.
## Usage : godot --path game -s ../qa/screenshots/capture_cindy_pose.gd -- --out=DIR

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): push_error("[cindy] délai dépassé"); quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", "/tmp/cindy")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(720, 720)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	var world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(60)
	world.day_night.running = false
	world.day_night.hour = 15.0
	world.day_night.apply()
	for c in world.players_root.get_children():
		c.set_physics_process(false)
		c.global_position = Vector3(0, -300, 0)
	for h in world.get_children().filter(func(n): return n is CanvasLayer):
		h.visible = false
	var stage := Node3D.new()
	stage.position = world.spawn_point + Vector3(0, 400.0, 0)
	world.add_child(stage)
	stage.add_child(PropKit.new().add_box(Vector3(60, 1, 60), Vector3(0, -0.5, 0), Color(0.62, 0.6, 0.55)).build(false))
	var cam := Camera3D.new()
	cam.fov = 28.0
	world.add_child(cam)
	cam.make_current()
	var P = load("res://scripts/player/player.gd")
	var o: Dictionary = P.OUTFITS[-6]
	var CM = load("res://scripts/player/character_model.gd")
	var poses := {"repos": {"speed": 0.0}, "marche": {"speed": 2.0}, "course": {"speed": 6.0}, "inspect": {"speed": 0.0, "mood": "inspect"}}
	var views := [["face", Vector3(0, 0.1, -1.0)], ["tq", Vector3(-0.7, 0.1, -0.72)], ["profil", Vector3(-1.0, 0.1, 0.0)]]
	for pn in poses:
		var m: Node3D = CM.make(o.shirt, o.trousers, o.hat, (o.style as Dictionary).duplicate())
		m.pose_override = poses[pn]
		stage.add_child(m)
		await frames(40)
		var c: Vector3 = m.global_position + Vector3(0, 1.0, 0)
		for v in views:
			cam.look_at_from_position(c + (v[1] as Vector3).normalized() * 5.2, c, Vector3.UP)
			await frames(3)
			root.get_texture().get_image().save_png(out_dir.path_join("%s_%s.png" % [pn, v[0]]))
		print("[cindy] ", pn)
		m.queue_free()
		await frames(2)
	quit(0)
