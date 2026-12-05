extends SceneTree
## Captures de la cinématique d'introduction de la mission 23 (un cliché toutes les 2,5 s de jeu).
## Usage : xvfb-run -a godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_m23_cine.gd -- --out=DIR
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", "/tmp/m23_cine")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = true
	var net = root.get_node("Net")
	net.mission_id = "m23"
	net.host_solo()
	var world = load(WORLD).instantiate()
	root.add_child(world)
	current_scene = world
	for i in 9:
		await frames(150)
		root.get_texture().get_image().save_png(out_dir.path_join("intro_%02d.png" % i))
		print("[m23-cine] ", i)
	net.leave()
	quit(0)
