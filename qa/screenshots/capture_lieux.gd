extends SceneTree
## Captures du stade, de l'hôpital et du garage de Kévin : vues fixes + relevé des routes et du relief autour de chaque lieu.
## Usage : xvfb-run -a godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_lieux.gd -- --out=DIR [--prefix=avant] [--only=id1,id2] [--survey=1]
## Vues : [id, œil (x, hauteur au-dessus du sol, z), cible (x, hauteur, z)] ; si l'œil est vertical, le haut de l'image est le nord (-z).
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _views() -> Array:
	var f := FileAccess.open("res://../qa/screenshots/lieux_vues.json", FileAccess.READ)
	return JSON.parse_string(f.get_as_text())


func _survey(b: CityBuilder, name: String, c: Vector2, radius: float) -> void:
	print("[lieux] == ", name, " centre ", c, " h=", snappedf(b.height_at(c.x, c.y), 0.01))
	for r in b.road_lines:
		var pts: PackedVector2Array = r.pts
		var best := 1e9
		var bp := Vector2.ZERO
		for i in pts.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(c, pts[i], pts[i + 1])
			if q.distance_to(c) < best:
				best = q.distance_to(c)
				bp = q
		if best < radius:
			print("[lieux]   route ", r.kind, " larg ", r.width, " à ", snappedf(best, 0.1), " m, point ", bp, " h=", snappedf(b.height_at(bp.x, bp.y), 0.01))
	var s := ""
	for dz in range(-60, 61, 20):
		for dx in range(-60, 61, 20):
			s += "%6.1f" % b.height_at(c.x + dx, c.y + dz)
		s += "\n"
	print("[lieux] relief 20 m (lignes = z croissant, colonnes = x croissant) :\n", s)


func _run() -> void:
	create_timer(3000.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", "/tmp/lieux")
	var prefix: String = str(args.get("prefix", "apres"))
	var only: Array = str(args.get("only", "")).split(",", false)
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	var world = load(WORLD).instantiate()
	root.add_child(world)
	current_scene = world
	await frames(30)
	for n in world.get_children():
		if n is CanvasLayer:
			n.visible = false
	world.day_night.running = false
	world.day_night.hour = 14.5
	world.day_night.apply()
	for c in world.players_root.get_children():
		if c.peer_id < 0:
			c.global_position = Vector3(0, -300, 0)
			c.set_physics_process(false)
	var player = world.players_root.get_node("1")
	player.set_physics_process(false)
	var b: CityBuilder = world.builder
	if str(args.get("survey", "")) != "":
		_survey(b, "stade", Vector2(1604, 2162), 200.0)
		_survey(b, "hopital", Vector2(1485.36, 1982.23), 150.0)
		_survey(b, "garage_kevin", Vector2(1438.47, 1403.4), 80.0)
	var cam := Camera3D.new()
	cam.fov = 65.0
	cam.far = 1500.0
	world.add_child(cam)
	cam.make_current()
	for v in _views():
		if not only.is_empty() and not (v[0] in only):
			continue
		var e := Vector3(v[1][0], v[1][1], v[1][2])
		var t := Vector3(v[2][0], v[2][1], v[2][2])
		var eye := Vector3(e.x, b.height_at(e.x, e.z) + e.y, e.z)
		var look := Vector3(t.x, b.height_at(t.x, t.z) + t.y, t.z)
		player.global_position = Vector3(t.x, b.height_at(t.x, t.z) - 30.0, t.z)
		var up := Vector3.UP
		if absf(e.x - t.x) < 0.5 and absf(e.z - t.z) < 0.5:
			up = Vector3(0, 0, -1)
		cam.look_at_from_position(eye, look, up)
		await frames(int(args.get("wait", "60")))
		root.get_texture().get_image().save_png(out_dir.path_join("%s_%s.png" % [prefix, v[0]]))
		print("[lieux] ", v[0])
	quit(0)
