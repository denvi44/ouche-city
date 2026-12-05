extends SceneTree
## Mission 22 : l'étal garni (12 pastèques visibles), Dylan descendu de sa voiture calée, puis la scène « visage » (cinématique) : la pastèque en pleine figure.
## Usage : xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_m22_visage.gd -- --out=DIR
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var out_dir := ""
var world
var m
var player
var cam: Camera3D


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func shot(name: String) -> void:
	await frames(3)
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("capture ", name)


func look(from: Vector3, to: Vector3) -> void:
	cam.global_position = from
	cam.look_at(to, Vector3.UP)
	cam.make_current()


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	out_dir = args.get("out", "/tmp/m22v")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	root.get_node("Net").mission_id = "m22"
	world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(90)
	m = world.mission
	player = world.players_root.get_node("1")
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 1500.0
	world.add_child(cam)
	m.data.count = 3
	m.set_step("tir")
	await frames(30)
	# 1. L'étal garni
	var et := Vector3(float(m.data.sl_etal[0]), 0, float(m.data.sl_etal[1]))
	et.y = m.ground_y(et)
	look(et + Vector3(-1.5, 2.4, 4.0), et + Vector3(0, 1.2, 0))
	await shot("1_etal_garni")
	# 2. Dylan descend de sa voiture calée
	m._car_mode(2)
	m._plan_dylan()
	m.data.dylan.t = float(m.data.used) + 0.2
	await frames(40)
	var d: Dictionary = m.data.dylan
	var dp := Vector3(float(d.x), m.ground_y(Vector3(float(d.x), 0, float(d.z))), float(d.z))
	var fwd := Vector3(sin(float(d.f)), 0, cos(float(d.f)))
	look(dp + fwd * 6.0 + Vector3(0, 2.2, 0) + fwd.cross(Vector3.UP) * 2.5, dp + Vector3(0, 1.0, 0))
	await shot("2_dylan_descend_de_sa_voiture")
	look(dp - fwd * 9.0 + Vector3(0, 3.5, 0), dp + Vector3(0, 1.0, 0))
	await shot("3_dylan_vu_de_la_fronde")
	# 3. La scène « visage » : cinématique jouée telle quelle, trois images.
	var p := CinematicPlayer.new()
	world.add_child(p)
	p.live_anchors = Callable(m, "cinematic_anchors")
	var poi: Variant = CityBuilder.read_json("res://assets/city/poi.json")
	p.start(CinematicPlayer.load_def("m22_scene_visage"), CinematicPlayer.anchors_from_pois((poi as Dictionary).get("pois", []), CinematicPlayer.world_ground(world)))
	await frames(40)
	await shot("4_scene_visage_plan_1")
	await frames(240)
	await shot("5_scene_visage_plan_2")
	await frames(120)
	await shot("6_scene_visage_plan_3")
	quit(0)
