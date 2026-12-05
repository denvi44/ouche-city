extends SceneTree
## Capture des joueurs de Picogny FC en short de foot (m17), avant/après style `shorts`.
## Usage : xvfb-run -a godot --fixed-fps 60 --path game -s ../qa/screenshots/capture_shorts_foot.gd -- --out=DIR
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var out := "/tmp/shorts"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.75, 0.55)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	w.add_child(sun)
	var rows := [[Color(0.8, 0.15, 0.15), Color(0.12, 0.12, 0.14)], [Color(0.18, 0.4, 0.8), Color(0.95, 0.95, 0.95)]]
	for r in 2:
		for avant in [true, false]:
			var shirt: Color = rows[r][0]
			var sh: Color = rows[r][1]
			var st := {"hair": Color(0.3, 0.2, 0.1), "shoes": Color(0.1, 0.1, 0.12), "headgear": "none"}
			if not avant:
				st["shorts"] = sh
				st["socks"] = shirt
			var m := CharacterModel.make(shirt, sh, shirt, st)
			m.position = Vector3((0 if avant else 1.6) + r * 4.0, 0, 0)
			m.rotation.y = PI
			w.add_child(m)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.position = Vector3(2.8, 1.1, -5.5)
	cam.look_at(Vector3(2.8, 0.9, 0))
	cam.rotation.y = 0
	cam.look_at(Vector3(2.8, 0.9, 0), Vector3.UP)
	for i in 8:
		await process_frame
	root.get_texture().get_image().save_png(out + "/shorts_avant_apres.png")
	quit()
