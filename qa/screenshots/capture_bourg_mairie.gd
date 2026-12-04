extends SceneTree
## Captures autour de la mairie (passage vers chez Kévin, talus sur la chaussée) et de poteaux/décors à tester : vues fixes, avant / après.
## Usage : godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_bourg_mairie.gd -- --out=DIR [--only=id1,id2] [--wait=N]
## Chaque vue : [id, œil (x, hauteur au-dessus du sol, z), cible (x, hauteur au-dessus du sol, z)].

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
const VIEWS := [
	["mairie_dessus", Vector3(1462, 55, 1440), Vector3(1455, 0, 1420)],
	["mairie_vers_kevin", Vector3(1468, 1.7, 1420), Vector3(1440, 1.2, 1408)],
	["mairie_facade", Vector3(1485, 4.0, 1424), Vector3(1458, 2.0, 1431)],
	["mairie_route_nord", Vector3(1478, 3.0, 1405), Vector3(1462, 0.5, 1425)],
	["mairie_route_sud", Vector3(1480, 3.0, 1455), Vector3(1468, 0.5, 1432)],
]


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(3000.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/bourg_mairie"))
	var only: Array = str(args.get("only", "")).split(",", false)
	var wait := int(args.get("wait", "90"))
	DirAccess.make_dir_recursive_absolute(out_dir)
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
			c.set_physics_process(false)
	var player = world.players_root.get_node("1")
	player.set_physics_process(false)
	var b: CityBuilder = world.builder
	var cam := Camera3D.new()
	cam.fov = 65.0
	cam.far = 1500.0
	world.add_child(cam)
	cam.make_current()
	for v in VIEWS:
		if not only.is_empty() and not (v[0] in only):
			continue
		var e: Vector3 = v[1]
		var t: Vector3 = v[2]
		var eye := Vector3(e.x, b.height_at(e.x, e.z) + e.y, e.z)
		var look := Vector3(t.x, b.height_at(t.x, t.z) + t.y, t.z)
		player.global_position = Vector3(t.x, b.height_at(t.x, t.z) - 30.0, t.z)
		cam.look_at_from_position(eye, look, Vector3.UP)
		await frames(wait)
		root.get_texture().get_image().save_png(out_dir.path_join("%s.png" % v[0]))
		print("[bourg] ", v[0])
	quit(0)
