extends SceneTree
## Captures de la mission 23 (sanglier, aire d'autoroute) : vues d'ensemble, pneus crevés, pique-nique saccagé, Parigots en fuite, vue du joueur.
## Usage : xvfb-run -a godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_m23.gd -- --out=DIR
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var world
var mission
var player
var cam: Camera3D
var out_dir := ""


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func shot(name: String, at: Vector2, h: float, look: Vector2, lh := 0.8, wait := 10) -> void:
	var a: Vector2 = mission._anchor()
	var p := a + at
	var l := a + look
	cam.global_position = Vector3(p.x, mission.ground_y(Vector3(p.x, 0, p.y)) + h, p.y)
	cam.look_at(Vector3(l.x, mission.ground_y(Vector3(l.x, 0, l.y)) + lh, l.y))
	cam.make_current()
	await frames(wait)
	root.get_texture().get_image().save_png(out_dir.path_join("%s.png" % name))
	print("[m23] ", name)


func _run() -> void:
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	out_dir = args.get("out", "/tmp/m23_caps")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	var net = root.get_node("Net")
	net.mission_id = "m23"
	net.host_solo()
	world = load(WORLD).instantiate()
	root.add_child(world)
	current_scene = world
	await frames(150)
	mission = world.mission
	player = world.players_root.get_node_or_null("1")
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 800.0
	root.add_child(cam)
	var only := str(args.get("only", ""))
	# 1. Départ, vue du joueur (caméra du jeu).
	player.global_position = Vector3(mission._anchor().x, mission.ground_y(Vector3(mission._anchor().x, 0, mission._anchor().y + 43.0)) + 0.3, mission._anchor().y + 43.0)
	await frames(60)
	root.get_texture().get_image().save_png(out_dir.path_join("01_joueur_depart.png"))
	print("[m23] 01_joueur_depart")
	await shot("02_vue_ensemble", Vector2(-62, 34), 20.0, Vector2(0, 22), 0.0)
	await shot("03_autoroute_bretelles", Vector2(-70, 14), 12.0, Vector2(-30, -8), 0.0)
	await shot("04_parking_cars", Vector2(-10, 30), 6.0, Vector2(-6, 10), 1.0)
	await shot("05_pique_nique", Vector2(-4, 44), 3.5, Vector2(-14, 31), 0.8)
	# 2. Pneus : on en crève trois sur la citadine rouge et deux sur le car.
	for e in mission.data.ents:
		if str(e.k) == "veh" and str(e.shp) in ["citadine", "car"]:
			var n := 3 if str(e.shp) == "citadine" else 2
			for i in n:
				mission._a_puncture(e, i)
	await frames(30)
	await shot("06_pneus_crevés_citadine", Vector2(-44, 22), 2.2, Vector2(-40, 9.5), 0.6, 20)
	await shot("07_pneus_crevés_car", Vector2(18, 24), 3.0, Vector2(30, 14.5), 1.2, 20)
	# 3. Pique-nique saccagé : tables cassées, denrées piquées.
	for e in mission.data.ents.duplicate():
		if str(e.k) == "prop" and str(e.shp) in ["table", "parasol", "pliant"] and e.x < mission._anchor().x:
			mission._a_damage(e)
			mission._a_damage(e)
		if str(e.k) == "food" and e.x < mission._anchor().x - 20.0:
			mission._a_eat(e)
	await frames(30)
	await shot("08_pique_nique_saccage", Vector2(-4, 44), 3.5, Vector2(-14, 31), 0.8, 20)
	# 4. Parigots en panique.
	for e in mission.data.ents:
		if str(e.k) == "runner":
			mission._a_panic(e)
	await frames(45)
	await shot("09_parigots_paniquent", Vector2(0, 46), 4.0, Vector2(0, 30), 1.0, 5)
	# 5. HUD et sanglier en charge (caméra du joueur, HUD).
	player.camera_rig.camera.make_current()
	player.global_position = Vector3(mission._anchor().x + 14.0, mission.ground_y(Vector3(mission._anchor().x + 14.0, 0, mission._anchor().y + 36.0)) + 0.3, mission._anchor().y + 36.0)
	await frames(40)
	root.get_texture().get_image().save_png(out_dir.path_join("10_hud_sanglier.png"))
	print("[m23] 10_hud_sanglier")
	net.leave()
	quit(0)
