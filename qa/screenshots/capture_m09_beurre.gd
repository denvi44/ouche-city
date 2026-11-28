extends SceneTree
## Mission 9 : le beurre lancé sur le joueur. Un bloc en vol (vraie trajectoire) avec l'anneau d'impact qui se resserre, puis la flaque née à l'impact.
## Usage : xvfb-run -a godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_m09_beurre.gd -- --out=DIR
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(600.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", "/tmp/m9beurre")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	root.get_node("Net").mission_id = "m09"
	var world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(90)
	var m = world.mission
	for c in world.players_root.get_children():
		if c.peer_id < 0:
			c.global_position = Vector3(0, -300, 0)
			c.set_physics_process(false)
	var player = world.players_root.get_node("1")
	var stock: Vector3 = m.stocks[0]
	var cat: Vector3 = m.zones.catapult
	var spot := stock.lerp(cat, 0.5)
	player.global_position = spot + Vector3(0, 0.5, 0)
	m.elapsed = 120.0                       # les Bretons ont avancé
	m.time_left = m.time_limit - 120.0
	m._next_k = m.last_shot(120.0, m.butter_every) + 1
	await frames(5)
	var cam := Camera3D.new()
	cam.fov = 62.0
	world.add_child(cam)
	# Un tir : on attend le milieu du vol.
	m._throw(m._next_k + 50)
	var sh: Dictionary = m.bshots[m.bshots.size() - 1]
	sh.t0 = m.elapsed
	var T := float(sh.T)
	var p0: Vector3 = m._v3(sh.p)
	var land: Vector3 = m.butter_at(p0, m._v3(sh.v), T)
	await create_timer(T * 0.6).timeout
	var midp: Vector3 = m.butter_at(p0, m._v3(sh.v), T * 0.6)
	var side := (land - p0).cross(Vector3.UP).normalized()
	cam.look_at_from_position(land + side * 9.0 + Vector3(0, 4.0, 0) - (land - p0).normalized() * 6.0, (land + midp) * 0.5, Vector3.UP)
	cam.make_current()
	await frames(3)
	root.get_texture().get_image().save_png(out_dir.path_join("1_beurre_en_vol_anneau.png"))
	print("capture 1")
	await create_timer(T * 0.4 + 0.8).timeout
	(player.camera_rig.camera as Camera3D).make_current()
	player.global_position = Vector3(land.x, player.global_position.y, land.z) - side * 4.0
	await frames(30)
	root.get_texture().get_image().save_png(out_dir.path_join("2_flaque_a_l_impact.png"))
	print("capture 2 adhérence ", player.traction, " flaques ", m.slicks.size())
	quit(0)
