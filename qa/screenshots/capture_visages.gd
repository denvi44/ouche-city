extends SceneTree
## Gros plans des visages (agent 09) : chaque personnage de face, de trois quarts, de profil et en contre-plongée,
## en finesse de jeu (detail 1) et de cinématique (detail 2), pour repérer les faces qui se croisent ou les trous (nez, bouche, oreilles).
## Usage : godot --path game -s ../qa/screenshots/capture_visages.gd -- --out=DIR   (Vulkan conseillé)
## Une image par personnage et par angle : <id>_d<detail>_<angle>.png (640 × 640).

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


static func specs() -> Array:
	var P = load("res://scripts/player/player.gd")
	var out := []
	for id in [-1, -2, -3, -4, -5, -6]:
		var o: Dictionary = P.OUTFITS[id]
		out.append([str(id).replace("-", "h"), o.shirt, o.trousers, o.hat, o.get("style", {})])
	out.append(["gendarme", Color(0.3, 0.38, 0.55), Color(0.2, 0.24, 0.38), Color(0.2, 0.26, 0.45), {"headgear": "kepi", "hair": Color(0.2, 0.15, 0.1), "moustache": Color(0.22, 0.16, 0.1)}])
	out.append(["fermier", Color(0.3, 0.4, 0.62), Color(0.35, 0.3, 0.24), Color(0.4, 0.3, 0.2), {"headgear": "straw", "hair": Color(0.6, 0.6, 0.58), "beard": Color(0.7, 0.7, 0.68)}])
	out.append(["inspectrice", Color(0.14, 0.2, 0.4), Color(0.2, 0.2, 0.25), Color(0.2, 0.2, 0.25), {"hair": Color(0.75, 0.75, 0.78), "hair_style": "bun", "headgear": "none", "feminine": true, "glasses": true, "crop": false}])
	out.append(["passant", Color(0.5, 0.3, 0.6), Color(0.22, 0.24, 0.3), Color(0.15, 0.17, 0.25), {"hair": Color(0.3, 0.22, 0.16), "headgear": "none", "hair_style": "bald"}])
	return out


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): push_error("[visages] délai dépassé"); quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/visages"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(640, 640)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	var world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(60)
	world.day_night.running = false
	world.day_night.hour = 15.0
	world.day_night.apply()
	for c in world.players_root.get_children():
		c.set_physics_process(false)
		c.global_position = Vector3(0, -300, 0)
	for h in world.get_children().filter(func(n): return n is CanvasLayer):
		h.visible = false
	var stage := Node3D.new()
	stage.position = world.spawn_point + Vector3(0, 400.0, 0)
	world.add_child(stage)
	stage.add_child(PropKit.new().add_box(Vector3(60, 1, 60), Vector3(0, -0.5, 0), Color(0.62, 0.6, 0.55)).build(false))
	var cam := Camera3D.new()
	cam.fov = 14.0
	world.add_child(cam)
	cam.make_current()
	var CM = load("res://scripts/player/character_model.gd")
	var views := [["face", Vector3(0, 0.0, -1.0)], ["tq", Vector3(-0.7, 0.05, -0.72)], ["profil", Vector3(-1.0, 0.0, 0.0)], ["dessous", Vector3(-0.35, -0.55, -0.76)]]
	for detail in [1, 2]:
		for s in specs():
			var st: Dictionary = (s[4] as Dictionary).duplicate()
			st["detail"] = detail
			var m: Node3D = CM.make(s[1], s[2], s[3], st)
			m.pose_override = {"speed": 0.0}
			stage.add_child(m)
			await frames(12)
			m.set_process(false)          # tête figée (respiration, clignement)
			var hp: Vector3 = (m.get("_head") as Node3D).global_position
			for v in views:
				cam.look_at_from_position(hp + (v[1] as Vector3).normalized() * 2.4, hp, Vector3.UP)
				await frames(4)
				root.get_texture().get_image().save_png(out_dir.path_join("%s_d%d_%s.png" % [s[0], detail, v[0]]))
			print("[visages] ", s[0], " d", detail)
			m.queue_free()
			await frames(2)
	print("[visages] terminé")
	quit(0)
