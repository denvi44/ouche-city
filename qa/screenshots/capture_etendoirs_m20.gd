extends SceneTree
## Enquête de la Cindy (m20) : chaque étendoir et tancarville en gros plan, plus le grand étendoir d'Odette (décor). Sert à vérifier que tous sont
## pleins ou portent leur soutif rose, sauf ceux de Mémé Odette (une place vide, une pince seule).
## Usage : godot --fixed-fps 60 --path game -s ../qa/screenshots/capture_etendoirs_m20.gd -- --mission=m20 --no-companions --out=DIR

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func shoot(cam: Camera3D, n: Node3D, dist: float, h: float, yaw_off: float, path: String, look_h: float) -> void:
	var b := n.global_transform.basis
	var dir := (b * Vector3(sin(yaw_off), 0.0, cos(yaw_off))).normalized()
	var c := n.global_position + Vector3(0, look_h, 0)
	cam.look_at_from_position(c + dir * dist + Vector3(0, h, 0), c, Vector3.UP)
	await frames(4)
	root.get_texture().get_image().save_png(path)
	print("[etendoirs] ", path)


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): push_error("[etendoirs] délai dépassé"); quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", "/tmp/etendoirs")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(960, 720)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	var world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(90)
	world.day_night.running = false
	world.day_night.hour = 11.0
	world.day_night.apply()
	for c in world.players_root.get_children():
		c.set_physics_process(false)
		c.global_position = Vector3(0, -300, 0)
	for h in world.get_children().filter(func(nd): return nd is CanvasLayer):
		h.visible = false
	var mission = world.mission
	mission.set_physics_process(false)
	var cam := Camera3D.new()
	cam.fov = 40.0
	world.add_child(cam)
	cam.make_current()
	var i := 0
	for e in mission.data.ents:
		if str(e.k) != "item":
			continue
		var n: Node3D = mission._ent_nodes.get(int(e.id))
		if n == null:
			continue
		i += 1
		# Le monde charge les tuiles autour du joueur : on l'amène sur place avant de photographier.
		for pl in world.players_root.get_children():
			pl.global_position = Vector3(float(e.x) + 8.0, mission.ground_y(Vector3(float(e.x), 0, float(e.z))) + 1.0, float(e.z) + 8.0)
		await frames(45)
		var tanc := str(e.get("shp", "")).begins_with("tancarville")
		var nom := str(e.lab).to_lower().replace(" ", "_").replace("'", "_").replace("é", "e").replace("è", "e")
		# Quatre angles par étendoir : un bâtiment ou un arbre peut boucher une vue, on garde la meilleure à l'œil.
		for k in 4:
			await shoot(cam, n, 2.8 if tanc else 4.8, 1.0, 0.35 + PI * 0.5 * k, out_dir.path_join("%02d_%s_v%d.png" % [i, nom, k]), 0.6 if tanc else 1.4)
	var deco: Node3D = world.find_child("Etendoir", true, false)
	if deco != null:
		for pl in world.players_root.get_children():
			pl.global_position = deco.global_position + Vector3(8, 1.5, 8)
		await frames(45)
		await shoot(cam, deco, 4.6, 0.3, 0.3, out_dir.path_join("%02d_grand_etendoir_odette.png" % (i + 1)), 1.5)
		await shoot(cam, deco, 4.6, 0.3, PI + 0.3, out_dir.path_join("%02d_grand_etendoir_odette_dos.png" % (i + 1)), 1.5)
	quit(0)
