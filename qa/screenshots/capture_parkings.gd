extends SceneTree
## Captures du stationnement (avant / après) : chaque plan d'eau, une place marquée, une allée et une place de bord de rue, vus de dessus en oblique.
## Les cibles sont lues dans un fichier JSON (--targets=FICHIER : [{"id", "x", "z"}]) pour que « avant » et « après » regardent exactement les mêmes endroits.
## Usage : godot --path game -s ../qa/screenshots/capture_parkings.gd -- --out=DIR --targets=FICHIER [--wait=N]   (Vulkan requis)
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(3000.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", "/tmp/parkings")
	var wait := int(args.get("wait", "60"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	var targets: Array = JSON.parse_string(FileAccess.get_file_as_string(str(args.targets)))
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	var world = load(WORLD).instantiate()
	root.add_child(world)
	current_scene = world
	await frames(30)
	for n in world.get_children():
		if n is CanvasLayer:
			n.visible = false
	world.day_night.running = false
	world.day_night.hour = 14.5
	world.day_night.apply()
	for c in world.players_root.get_children():
		if c.peer_id < 0:
			c.global_position = Vector3(0, -300, 0)
	var player = world.players_root.get_node("1")
	player.set_physics_process(false)
	var b: CityBuilder = world.builder
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 1500.0
	world.add_child(cam)
	cam.make_current()
	for t in targets:
		var x := float(t.x)
		var z := float(t.z)
		var y := b.height_at(x, z)
		player.global_position = Vector3(x, y - 30.0, z)
		cam.look_at_from_position(Vector3(x - 10.0, y + float(t.get("h", 13.0)), z + float(t.get("back", 16.0))), Vector3(x, y, z), Vector3.UP)
		await frames(wait)
		root.get_texture().get_image().save_png(out_dir.path_join("%s.png" % t.id))
		print("[parkings] %s" % t.id)
	quit(0)
