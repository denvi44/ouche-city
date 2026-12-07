extends SceneTree
## Planche des expressions de visage (neutre + 7) sur 3 personnages. Usage : godot --path game -s ../qa/screenshots/capture_expressions_planche.gd -- --out=DIR
var out_dir := "/tmp/expr"

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()

func _run() -> void:
	var P = load("res://scripts/player/player.gd")
	root.size = Vector2i(2400, 1500)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.78, 0.84, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.9, 0.9)
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, -20, 0)
	root.add_child(sun)
	var exprs := ["", "joie", "panique", "haine", "surprise", "degout", "grincheux", "dragueur"]
	var who := [-1, -2, -4]
	var models := []
	for r in who.size():
		var o: Dictionary = P.OUTFITS[who[r]]
		var st: Dictionary = (o.get("style", {}) as Dictionary).duplicate()
		st["detail"] = 2
		for c in exprs.size():
			var m: CharacterModel = CharacterModel.make(o.shirt, o.trousers, o.hat, st)
			m.pose_override = {"speed": 0.0, "mood": "normal", "expression": exprs[c]}
			root.add_child(m)
			m.position = Vector3((c - 3.5) * 0.62, -r * 1.9, 0)
			m.rotation.y = 0.0
			models.append(m)
	var cam := Camera3D.new()
	cam.fov = 40
	root.add_child(cam)
	cam.position = Vector3(0, -0.4, -9.0)
	cam.look_at(Vector3(0, -0.4, 0))
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(out_dir + "/planche_expressions.png")
	quit()
