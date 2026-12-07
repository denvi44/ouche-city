extends SceneTree
## Captures des lignes de vitesse : camionnette (m01) et voiture de balade (m02) au ralenti, puis à fond ; avant (réglage coupé) / après.
## Usage : xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_lignes_vitesse.gd -- --out=DIR --mission=m01

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", "/tmp/lignes_vitesse")
	var mid: String = args.get("mission", "m01")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Net").mission_id = mid
	root.get_node("Settings").cinematics = false
	var world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(60)
	world.day_night.running = false
	world.day_night.hour = 15.0
	world.day_night.apply()
	var van = world.van
	var player = world.players_root.get_node("1")
	van.driver = 1
	van.controller = 1
	player.vehicle = van
	await frames(30)
	van.forced_input = {"move": Vector2(0, -1), "jump": false}
	var settings = root.get_node("Settings")
	var best := 0.0
	for i in 220:
		await physics_frame
		best = maxf(best, van.speed_kmh())
		if i == 150:
			print("[lignes-vitesse] %.0f km/h" % van.speed_kmh())
			var speed_pct := int(args.get("pct", 100))
			var kmh := int(17.0 * 3.6 * speed_pct / 100.0)
			settings.speed_lines = false
			van.forced_input = {"move": Vector2.ZERO, "jump": false}
			for k in 10:
				van.speed = 17.0 * float(speed_pct) / 100.0          # vitesse maintenue pour la capture (la rue est courte)
				await process_frame
			root.get_texture().get_image().save_png(out_dir.path_join("%s_avant_%dkmh.png" % [mid, kmh]))
			settings.speed_lines = true
			for k in 40:
				van.speed = 17.0 * float(speed_pct) / 100.0
				await process_frame
			root.get_texture().get_image().save_png(out_dir.path_join("%s_apres_%dkmh.png" % [mid, kmh]))
			break
	print("[lignes-vitesse] vitesse finale %.0f km/h" % van.speed_kmh())
	quit(0)
