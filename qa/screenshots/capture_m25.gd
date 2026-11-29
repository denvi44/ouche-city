extends SceneTree
## Captures de la mission 25 « Savonnette les Bains » : la caisse à savon de Kévin au départ (rampe, pousseur derrière), puis en pleine descente
## de la rue des Fontaines, Kévin assis dedans.
## Usage : xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_m25.gd -- --out=DIR --mission=m25 --no-companions

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var world
var mission
var cam: Camera3D
var player
var van


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func shot(out_dir: String, name: String) -> void:
	await frames(8)
	root.get_texture().get_image().save_png(out_dir.path_join("m25_%s.png" % name))
	print("[m25-captures] ", name)


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): push_error("[m25-captures] délai dépassé"); quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/m25"))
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
	van = mission.van
	cam = Camera3D.new()
	cam.fov = 55.0
	cam.far = 900.0
	world.add_child(cam)
	cam.make_current()
	await frames(30)
	var f: Vector3 = van.forward()
	var side := Vector3(-f.z, 0, f.x)
	# 1. Au départ : la caisse, nez vers la pente, le pousseur derrière.
	cam.look_at_from_position(van.global_position + f * 4.5 - side * 1.2 + Vector3(0, 2.4, 0), van.global_position + Vector3(0, 0.5, 0), Vector3.UP)
	await shot(out_dir, "1_depart")
	# 2. En descente : Kévin dans la caisse, la pente fait le travail.
	mission._enter_vehicle(1)
	van.forced_input = {"move": Vector2(0, -1), "jump": false}
	for i in 150:
		await physics_frame
	van.forced_input = {}
	f = van.forward()
	side = Vector3(-f.z, 0, f.x)
	var p: Vector3 = van.global_position
	cam.look_at_from_position(p + f * 5.5 - side * 0.8 + Vector3(0, 2.2, 0), p + Vector3(0, 0.6, 0), Vector3.UP)
	await shot(out_dir, "2_descente")
	print("[m25-captures] vitesse %.1f m/s" % van.speed)
	quit(0)
