extends SceneTree
## Audit visuel des personnages (agent 09) : chaque modèle sous plusieurs angles (face, trois quarts, profil, dos) et dans plusieurs poses
## (repos, marche, course, portage, assis) pour repérer les défauts : pièces qui flottent, interpénétrations, contours cassés.
## Usage : godot --path game -s ../qa/screenshots/capture_personnages_audit.gd -- --out=DIR   (Vulkan conseillé)

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var world
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): push_error("[audit-perso] délai dépassé"); quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/audit_personnages"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	world = load(WORLD).instantiate()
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
	cam = Camera3D.new()
	cam.fov = 30.0
	world.add_child(cam)
	cam.make_current()
	var P = load("res://scripts/player/player.gd")
	var CM = load("res://scripts/player/character_model.gd")
	var specs := []
	for id in [-1, -2, -3, -4]:
		var o: Dictionary = P.OUTFITS[id]
		specs.append([str(id), o.shirt, o.trousers, o.hat, o.get("style", {})])
	specs.append(["gendarme", Color(0.3, 0.38, 0.55), Color(0.2, 0.24, 0.38), Color(0.2, 0.26, 0.45), {"headgear": "kepi", "hair": Color(0.2, 0.15, 0.1), "moustache": Color(0.22, 0.16, 0.1), "belt": Color(0.95, 0.95, 0.95), "scarf": Color(0.9, 0.9, 0.92), "shoes": Color(0.08, 0.08, 0.1)}])
	specs.append(["fermier", Color(0.3, 0.4, 0.62), Color(0.35, 0.3, 0.24), Color(0.4, 0.3, 0.2), {"headgear": "straw", "hair": Color(0.6, 0.6, 0.58), "beard": Color(0.7, 0.7, 0.68), "vest": Color(0.45, 0.35, 0.22)}])
	var org: Vector3 = stage.global_position
	# 1) Angles : une rangée de modèles au repos, vue de face, de trois quarts, de profil, de dos.
	var models := []
	for i in specs.size():
		var s: Array = specs[i]
		var m: Node3D = CM.make(s[1], s[2], s[3], s[4])
		m.position = Vector3((float(i) - 2.5) * 1.3, 0, 0)
		m.pose_override = {"speed": 0.0}
		stage.add_child(m)
		models.append(m)
	await frames(20)
	for v in [["angle_face", Vector3(0, 1.4, -11.0)], ["angle_trois_quarts", Vector3(-7.5, 1.6, -8.0)], ["angle_profil", Vector3(-11.0, 1.3, 0.0)], ["angle_dos", Vector3(0, 1.5, 11.0)]]:
		cam.look_at_from_position(org + v[1], org + Vector3(0, 1.0, 0), Vector3.UP)
		await frames(8)
		root.get_texture().get_image().save_png(out_dir.path_join(v[0] + ".png"))
		print("[audit-perso] ", v[0])
	# 2) Poses : marche, course, portage, saut (trois quarts, plus près).
	for pose in [["pose_marche", {"speed": 1.6}], ["pose_course", {"speed": 6.0}], ["pose_portage", {"speed": 1.2, "carrying": true}], ["pose_saut", {"speed": 3.0, "airborne": true}]]:
		for m in models:
			m.pose_override = pose[1]
		await frames(23)
		cam.look_at_from_position(org + Vector3(-6.5, 1.6, -7.0), org + Vector3(0, 1.0, 0), Vector3.UP)
		await frames(4)
		root.get_texture().get_image().save_png(out_dir.path_join(pose[0] + ".png"))
		print("[audit-perso] ", pose[0])
	# 3) Gros plans de profil des têtes (couvre-chefs, cheveux, lunettes, barbe).
	for m in models:
		m.pose_override = {"speed": 0.0}
	await frames(10)
	for i in [0, 1, 2, 3]:
		var hp: Vector3 = models[i].global_position + Vector3(0, 1.62, 0)
		cam.fov = 18.0
		cam.look_at_from_position(hp + Vector3(-2.2, 0.15, -1.2), hp, Vector3.UP)
		await frames(6)
		root.get_texture().get_image().save_png(out_dir.path_join("tete_%d.png" % i))
		print("[audit-perso] tete_", i)
	print("[audit-perso] terminé")
	quit(0)
