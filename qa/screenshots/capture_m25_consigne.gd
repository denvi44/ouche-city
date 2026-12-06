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
	# 5. En pleine descente : la caisse suit la piste de paille (le pilote vise la ligne médiane).
	var piste: Node = world.get_node_or_null("BonusDecor/PistePaille")
	var v = mission.van
	if piste != null and v != null:
		var axe: PackedVector2Array = piste.get_meta("axe")
		var t := 0.0
		var snapped_virage := false
		while t < 12.0 and mission.step == "descente":
			var p := Vector2(v.global_position.x, v.global_position.z)
			var bi := 0
			var bd := INF
			for i in axe.size():
				if axe[i].distance_to(p) < bd:
					bd = axe[i].distance_to(p)
					bi = i
			var tgt := axe[mini(bi + 14, axe.size() - 1)]
			var f: Vector3 = v.forward()
			var ang := Vector2(f.x, f.z).angle_to(tgt - p)
			v.forced_input = {"move": Vector2(clampf(ang * 2.5, -1.0, 1.0), -1.0), "jump": false}
			await frames(3)
			t += 3.0 / 60.0
			if not snapped_virage and int(mission.data.points_done) >= 2:
				snapped_virage = true
				await shot(out_dir, prefix, "5_virage")
		# 6. Vue du ciel de la piste.
		if piste != null:
			var mid: Vector2 = axe[axe.size() / 2]
			var cam := Camera3D.new()
			cam.fov = 60.0
			cam.far = 900.0
			world.add_child(cam)
			cam.make_current()
			var gy: float = mission.ground_y(Vector3(mid.x, 0, mid.y))
			cam.look_at_from_position(Vector3(mid.x - 20.0, gy + 95.0, mid.y + 40.0), Vector3(mid.x, gy, mid.y), Vector3.UP)
			await shot(out_dir, prefix, "6_piste_vue_du_ciel")
	quit(0)
