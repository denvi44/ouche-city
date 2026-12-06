extends SceneTree
## Captures HUD de la mission 25 : consigne affichée à chaque phase (attente, décompte, poussée, descente).
## Usage : xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_m25_consigne.gd -- --out=DIR --prefix=apres

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var world
var mission
var player


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func shot(out_dir: String, prefix: String, name: String) -> void:
	await frames(6)
	root.get_texture().get_image().save_png(out_dir.path_join("%s_%s.png" % [prefix, name]))
	print("[m25-consigne] ", name, " : ", mission.objective())


func put(x: float, z: float) -> void:
	player.global_position = Vector3(x, mission.ground_y(Vector3(x, 0, z)) + 0.6, z)
	player.velocity = Vector3.ZERO


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): push_error("délai dépassé"); quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", "/tmp/m25_consigne")
	var prefix: String = args.get("prefix", "apres")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Net").mission_id = "m25"
	root.get_node("Settings").cinematics = false
	world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(60)
	world.day_night.running = false
	world.day_night.hour = 15.3
	world.day_night.apply()
	mission = world.mission
	player = world.players_root.get_node("1")
	var g: Array = mission.data.goal
	# 1. Loin de la caisse : la balise jaune attend.
	mission.data.beat["w"] = true
	mission.data.beat["t"] = -float(mission._stage().get("lead", 2.5))
	put(float(g[0]) - 22.0, float(g[1]) + 6.0)
	await frames(40)
	await shot(out_dir, prefix, "1_attente")
	# 2. Arrivé : décompte de départ.
	put(float(g[0]) - 1.5, float(g[1]))
	await frames(70)
	await shot(out_dir, prefix, "2_decompte")
	# 3. En pleine poussée.
	while float(mission.data.beat.t) < 1.2 and mission.step == "poussee":
		await frames(5)
	mission.interact(1)
	await frames(10)
	await shot(out_dir, prefix, "3_poussee")
	# 4. Descente : au volant, chrono lancé.
	mission._stage_done()
	await frames(90)
	await shot(out_dir, prefix, "4_descente")
	quit(0)
