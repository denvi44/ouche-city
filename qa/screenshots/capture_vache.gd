extends SceneTree
## Planche de la vache : Cow (m01), PropKit.cow normale et Marguerite, vues 3/4 avant, profil, 3/4 arrière, dessus.
## Usage : godot --path game -s ../qa/screenshots/capture_vache.gd -- --out=DIR --tag=avant   (Vulkan requis)

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
const VUES := {"face": 0.0, "trois_quarts": 0.6, "profil": 1.5708, "arriere": 3.1416, "arriere_34": 2.5}


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", "/tmp/vache")
	var tag: String = args.get("tag", "apres")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	root.get_node("Settings").ambient_life = false
	var world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(30)
	for n in world.get_children():
		if n is CanvasLayer:
			n.visible = false
	world.day_night.running = false
	world.day_night.hour = 15.0
	world.day_night.apply()
	for c in world.players_root.get_children():
		c.visible = false
		c.set_physics_process(false)
	var base := Vector3(world.spawn_point.x, 400.0, world.spawn_point.z)
	var stage := Node3D.new()
	world.add_child(stage)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 40)
	floor_mi.mesh = pm
	floor_mi.material_override = PropKit.material_for(Color(0.5, 0.68, 0.36))
	floor_mi.position = base
	stage.add_child(floor_mi)
	var cam := Camera3D.new()
	cam.fov = 38.0
	world.add_child(cam)
	cam.make_current()
	var cows: Array = []
	var c1 = load("res://scripts/world/cow.gd").new()
	stage.add_child(c1)
	c1.set_physics_process(false)
	c1.visible = true
	c1.position = base + Vector3(-3.6, 0, 0)
	cows.append([c1, 0.0])                         # le visuel de Cow regarde -Z
	for i in 2:
		var n := PropKit.cow(i).build()
		n.position = base + Vector3(0.0 + i * 3.6, 0, 0)
		stage.add_child(n)
		cows.append([n, PI])                       # l'avant de PropKit est +Z
	if args.get("marche", "") != "":
		pass
	for vue in VUES:
		var yaw: float = VUES[vue]
		for e in cows:
			(e[0] as Node3D).rotation.y = float(e[1]) + yaw
		cam.look_at_from_position(base + Vector3(0, 2.6, -11.5), base + Vector3(0, 0.8, 0), Vector3.UP)
		await frames(12)
		root.get_texture().get_image().save_png(out_dir.path_join("%s_%s.png" % [tag, vue]))
		print("[vache] ", vue)
	# Gros plan de la tête, trois quarts avant.
	for e in cows:
		(e[0] as Node3D).rotation.y = float(e[1]) + 0.55
	cam.fov = 28.0
	cam.look_at_from_position(base + Vector3(0, 2.0, -8.0), base + Vector3(0, 1.0, 0), Vector3.UP)
	await frames(12)
	root.get_texture().get_image().save_png(out_dir.path_join("%s_tete.png" % tag))
	quit(0)
