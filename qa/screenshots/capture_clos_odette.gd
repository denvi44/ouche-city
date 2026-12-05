extends SceneTree
## Clôture du clos de Mémé Odette (m05) sur sa pente : vues d'en haut, d'en bas et de côté + relevé des hauteurs du terrain.
## Usage : xvfb-run -a godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_clos_odette.gd -- --out=DIR [--prefix=avant]
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", "/tmp/clos")
	var prefix: String = str(args.get("prefix", "apres"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	root.get_node("Net").mission_id = "m05"
	var world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(120)
	world.day_night.running = false
	world.day_night.hour = 14.0
	world.day_night.apply()
	var c: Vector3 = world.mission.zones.pen
	var f: float = world.mission.facing_pen
	var b = world.builder
	# Relevé : hauteur du terrain aux quatre coins (repère de l'enclos : x = droite, y = devant).
	for l in [Vector2(-6, -6), Vector2(6, -6), Vector2(-6, 6), Vector2(6, 6), Vector2(0, 0)]:
		var w := Vector2(c.x, c.z) + Vector2(l.x * cos(f) + l.y * sin(f), -l.x * sin(f) + l.y * cos(f))
		print("[clos] coin ", l, " h=", snappedf(b.height_at(w.x, w.y), 0.01))
	var me = world.players_root.get_node_or_null("1")
	if me:
		me.global_position = Vector3(c.x + 40, c.y + 60, c.z + 40)   # le joueur hors champ
	var cam := Camera3D.new()
	cam.fov = 60.0
	world.add_child(cam)
	# Poses : [nom, décalage local (x, y, z) dans le repère de l'enclos, cible locale]
	var poses := {
		"haut": [Vector3(0, 5.0, -16.0), Vector3(0, 0.5, 4.0)],      # derrière le fond (côté amont ou aval selon la pente), regarde vers la porte
		"bas": [Vector3(0, 5.0, 16.0), Vector3(0, 0.5, -4.0)],       # devant la porte, regarde vers le fond
		"gauche": [Vector3(-16.0, 4.0, 0), Vector3(0, 0.5, 0)],
		"droite": [Vector3(16.0, 4.0, 0), Vector3(0, 0.5, 0)],
		"dessus": [Vector3(0, 22.0, 10.0), Vector3(0, 0, 0)],
	}
	for k in poses:
		var o: Vector3 = poses[k][0]
		var t: Vector3 = poses[k][1]
		var basis := Basis(Vector3.UP, f)
		var pos: Vector3 = c + basis * o
		pos.y = maxf(pos.y, b.height_at(pos.x, pos.z) + o.y) if k != "dessus" else c.y + o.y
		cam.global_position = pos
		cam.look_at(c + basis * t + Vector3(0, 0.5, 0), Vector3.UP)
		cam.current = true
		await frames(30)
		root.get_texture().get_image().save_png(out_dir.path_join("%s_%s.png" % [prefix, k]))
		print("[clos] ", k)
	quit(0)
