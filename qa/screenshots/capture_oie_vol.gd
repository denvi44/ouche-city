extends SceneTree
## Planche de l'oie de profil : au sol, cri (HONK), en vol (deux instants du battement), en montée, en descente.
## Usage : godot --path game -s ../qa/screenshots/capture_oie_vol.gd -- --out=DIR
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/oie_vol"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 600)
	DisplayServer.window_set_size(root.size)
	var scene := Node3D.new()
	root.add_child(scene)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.78, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.7
	scene.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	scene.add_child(sun)
	var poses := [["au sol", {}], ["cri", {"honk": true}], ["vol a", {"fly": true}], ["vol b", {"fly": true, "t": 0.18}], ["montée", {"fly": true, "climb": 1.0}], ["descente", {"fly": true, "climb": -1.0}]]
	var geese := []
	for i in poses.size():
		var g := GooseModel.make_goose(0)
		g.position = Vector3(-6.25 + i * 2.5, 0, 0)
		g.rotation.y = PI + PI * 0.5          # le joueur avance vers −Z ; ici, de profil, bec vers la droite de l'image (+X)
		scene.add_child(g)
		var o: Dictionary = poses[i][1]
		if o.has("honk"):
			g.honk()
		if o.has("fly"):
			g.flying = true
			g.airborne = true
			g.position.y = 0.6
		g.climb = float(o.get("climb", 0.0))
		g.pose_override = {"speed": 0.0, "airborne": bool(o.has("fly"))}
		geese.append(g)
		var l := Label3D.new()
		l.text = poses[i][0]
		l.position = g.position + Vector3(0, -0.4, 0)
		l.font_size = 48
		l.pixel_size = 0.006
		l.modulate = Color.BLACK
		scene.add_child(l)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 5.2
	cam.position = Vector3(0, 0.9, 10)
	scene.add_child(cam)
	cam.current = true
	for f in 20:
		await process_frame
	geese[1].honk()
	for f in 8:
		await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join("oie_profil.png"))
	print("[oie] planche")
	quit(0)
