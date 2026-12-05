extends SceneTree
## Captures du style BD pop-art : HUD en jeu, onomatopées, menu pause, menu principal.
## Usage : godot --path game -s ../qa/screenshots/capture_hud_bd.gd -- --out=DIR   (Vulkan : xvfb + lavapipe)

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func frames(n: int) -> void:
	for i in n:
		await process_frame


func shot(out_dir: String, name: String) -> void:
	await frames(8)
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("[hud-bd] ", name)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", "/tmp/hud_bd")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	var world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(60)
	world.day_night.running = false
	world.day_night.hour = 15.0
	world.day_night.apply()
	var hud: CanvasLayer = null
	for c in world.get_children():
		if c is CanvasLayer and str(c.get_script().resource_path).ends_with("ui/hud.gd"):
			hud = c
	await shot(out_dir, "1_hud_en_jeu")
	var ono: OnomaLayer = world.get_node("Onomatopees")
	var base: Vector3 = world.spawn_point
	var gy: float = world.builder.height_at(base.x, base.z)
	Engine.time_scale = 0.08
	for pair in [["POUET POUET !", "loud", -3.0, 2.8], ["MEUUUH !", "soft", 3.2, 3.2], ["DING !", "good", -1.0, 4.4], ["CRAAAC !", "bad", 1.4, 4.6]]:
		ono.spawn(pair[0], Vector3(base.x + pair[2], gy + pair[3], base.z + 0.5), pair[1])
	await frames(6)
	await shot(out_dir, "2_onomatopees")
	Engine.time_scale = 1.0
	if hud:
		hud._toggle_pause()
		await frames(10)
		await shot(out_dir, "3_menu_pause")
		hud._toggle_pause()
	world.queue_free()
	await frames(5)
	var menu = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
	await frames(90)
	await shot(out_dir, "4_menu_principal")
	quit(0)
