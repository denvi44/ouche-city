extends SceneTree
## Captures du décor de bourg (audit de densité, avant / après) : plusieurs rues et places, une vue à hauteur d'homme et une vue plongeante.
## Usage : godot --path game -s ../qa/screenshots/capture_decor.gd -- --out=DIR [--only=id1,id2] [--wait=N]   (Vulkan requis)
## Le joueur est posé au point de vue : la vie ambiante (passants, PNJ de métier) naît autour de lui pendant `wait` images.

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
## [id, rue, fraction de la rue où se place l'œil, hauteur de l'œil, recul (m), regard devant (m)]
const SPOTS := [
	["sainte_foy", "Rue Sainte Foy", 0.35, 1.7, 0.0, 35.0],
	["sainte_foy_haut", "Rue Sainte Foy", 0.35, 14.0, 22.0, 30.0],
	["mendes_france", "Rue Pierre Mendes France", 0.5, 1.7, 0.0, 35.0],
	["mendes_france_haut", "Rue Pierre Mendes France", 0.5, 16.0, 25.0, 30.0],
	["orme", "Rue de l'Orme", 0.5, 1.7, 0.0, 35.0],
	["orme_haut", "Rue de l'Orme", 0.5, 16.0, 25.0, 30.0],
	["chirac", "Avenue Jacques Chirac", 0.4, 1.7, 0.0, 40.0],
	["fontaines_haut", "Rue des Fontaines", 0.5, 16.0, 25.0, 30.0],
	["carnot", "Place Carnot", 0.5, 1.7, 0.0, 30.0],
	["carnot_haut", "Place Carnot", 0.5, 18.0, 28.0, 25.0],
	["gaulle_haut", "Place du Général de Gaulle", 0.5, 18.0, 28.0, 25.0],
	["willy_brandt_haut", "Rue Willy Brandt", 0.5, 16.0, 25.0, 30.0],
]


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(3000.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/decor"))
	var only: Array = str(args.get("only", "")).split(",", false)
	var wait := int(args.get("wait", "240"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	var world = load(WORLD).instantiate()
	root.add_child(world)
	current_scene = world
	await frames(30)
	for n in world.get_children():          # captures sans interface (bandeau de mission, mini-carte, sous-titres)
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
	var cam := Camera3D.new()
	cam.fov = 65.0
	cam.far = 1500.0
	world.add_child(cam)
	cam.make_current()
	for s in SPOTS:
		if not only.is_empty() and not (s[0] in only):
			continue
		var pts := _road_points(s[1])
		if pts.size() < 2:
			print("[decor] %s : rue introuvable" % s[0])
			continue
		var total := 0.0
		for i in pts.size() - 1:
			total += pts[i].distance_to(pts[i + 1])
		var sm: Array = AmbientLife.sample(pts, total * float(s[2]))
		var p: Vector2 = sm[0]
		var d: Vector2 = sm[1]
		var eye2: Vector2 = p - d * float(s[4])
		var look2: Vector2 = p + d * float(s[5])
		player.global_position = Vector3(p.x, b.height_at(p.x, p.y) + 0.1, p.y) + Vector3(0, -60, 0)
		var eye := Vector3(eye2.x, b.height_at(eye2.x, eye2.y) + float(s[3]), eye2.y)
		var look := Vector3(look2.x, b.height_at(look2.x, look2.y) + 1.2, look2.y)
		cam.look_at_from_position(eye, look, Vector3.UP)
		# Le « joueur » (foyer de la vie ambiante) est sous le sol à l'aplomb du point : les figurants naissent autour.
		player.global_position = Vector3(p.x, b.height_at(p.x, p.y) - 30.0, p.y)
		await frames(wait)
		root.get_texture().get_image().save_png(out_dir.path_join("%s.png" % s[0]))
		print("[decor] %s : %d appels de rendu, %d k triangles" % [s[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	quit(0)


func _road_points(name: String) -> PackedVector2Array:
	var want := _norm(name)
	var best := PackedVector2Array()
	var manifest := CityBuilder.load_manifest()
	for key in manifest.get("tiles", []):
		var t = CityBuilder.read_json("res://assets/city/tiles/%s.json" % key)
		for r in t.roads:
			if r.name != null and _norm(r.name) == want and r.points.size() > best.size():
				best = CityBuilder.to_ring(r.points)
	return best


static func _norm(s: String) -> String:
	return s.to_lower().replace("-", " ").replace("é", "e").replace("è", "e").strip_edges()
