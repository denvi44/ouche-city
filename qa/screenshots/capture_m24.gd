extends SceneTree
## Captures de la mission 24 « Ta mère la caissière » : le magasin plein, la file à la caisse, un voleur qui empoche, qui file vers la porte, une fausse alerte, un voleur arrêté.
## Usage : xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_m24.gd -- --out=DIR
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var world
var mission
var player
var cam: Camera3D
var out_dir := ""
var origin := Vector2.ZERO
var facing := 0.0


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


## Point du magasin (repère local : x le long de la façade, z vers la porte) en repère monde.
func w(lx: float, lz: float) -> Vector2:
	var v := Basis(Vector3.UP, facing) * Vector3(lx, 0, lz)
	return origin + Vector2(v.x, v.z)


func shot_at(name: String, pos: Vector3, look: Vector3, wait := 8) -> void:
	cam.global_position = pos
	cam.look_at(look)
	cam.make_current()
	Engine.time_scale = 1.0
	await frames(wait)
	root.get_texture().get_image().save_png(out_dir.path_join("%s.png" % name))
	print("[m24] ", name)


func shot(name: String, from_l: Vector2, h: float, look_l: Vector2, lh := 0.9, wait := 8) -> void:
	var a := w(from_l.x, from_l.y)
	var b := w(look_l.x, look_l.y)
	await shot_at(name, Vector3(a.x, mission.ground_y(Vector3(a.x, 0, a.y)) + h, a.y), Vector3(b.x, mission.ground_y(Vector3(b.x, 0, b.y)) + lh, b.y), wait)


## Fait avancer la partie plus vite (le rendu logiciel est lent) jusqu'à ce que `cond` soit vrai.
func advance(cond: Callable, max_frames := 900) -> bool:
	Engine.time_scale = 6.0
	var i := 0
	while i < max_frames and not cond.call():
		i += 1
		await process_frame
	Engine.time_scale = 1.0
	return cond.call()


func _any_paid() -> bool:
	for e in mission.data.ents:
		if str(e.k) == "pest" and bool(e.get("paid", false)):
			return true
	return false


func find_thief(loot: bool) -> Dictionary:
	for e in mission.data.ents:
		if str(e.k) == "pest" and str(e.get("role", "")) == "thief" and bool(e.get("loot", false)) == loot:
			return e
	return {}


func ent_pos(e: Dictionary) -> Vector3:
	return Vector3(float(e.x), mission.ground_y(Vector3(float(e.x), 0, float(e.z))), float(e.z))


func _run() -> void:
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	out_dir = args.get("out", "/tmp/m24_caps")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	var net = root.get_node("Net")
	net.mission_id = "m24"
	net.host_solo()
	world = load(WORLD).instantiate()
	root.add_child(world)
	current_scene = world
	await frames(150)
	mission = world.mission
	player = world.players_root.get_node_or_null("1")
	var poi: Dictionary = mission.poi("supermarche")
	origin = Vector2(float(poi.position[0]), float(poi.position[1]))
	facing = float(poi.get("facing", 0.0))
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 800.0
	root.add_child(cam)
	# Étape du scan : la file derrière la caisse 3, vue du côté caissière.
	await shot("01_scan_file_a_la_caisse", Vector2(3.0, 7.6), 2.0, Vector2(2.5, 3.8), 1.0, 12)
	mission._stage_done()
	await frames(20)
	player.global_position = Vector3(w(3.0, 7.2).x, mission.ground_y(Vector3(w(3.0, 7.2).x, 0, w(3.0, 7.2).y)) + 0.4, w(3.0, 7.2).y)
	await frames(10)
	root.get_texture().get_image().save_png(out_dir.path_join("01b_consigne_etape_vol.png"))
	print("[m24] 01b_consigne_etape_vol")
	# Le magasin plein, du dessus puis de biais.
	await shot("02_magasin_plein_dessus", Vector2(0.0, 1.0), 21.0, Vector2(0.0, 1.2), 0.0, 10)
	await shot("03_magasin_plein_biais", Vector2(-3.0, -15.5), 11.0, Vector2(1.0, 2.5), 0.5, 10)
	await shot("04_file_et_caisses", Vector2(-4.0, 1.5), 4.2, Vector2(5.0, 5.2), 0.9, 10)
	# Les clients repartent de la caisse par le côté client et ne passent jamais derrière les comptoirs : vue du dessus de la zone des caisses.
	await advance(func(): return _any_paid(), 1500)
	await shot("04b_sortie_cote_client_dessus", Vector2(5.0, 5.5), 13.0, Vector2(5.0, 5.6), 0.0, 6)
	await shot("04c_sortie_cote_client_biais", Vector2(-3.0, 1.0), 6.5, Vector2(4.0, 6.0), 0.5, 6)
	# Un voleur arrive à son rayon et empoche : le fromage dépasse de sa manche.
	var got := await advance(func(): return not find_thief(true).is_empty(), 1500)
	print("[m24] voleur qui a empoché : ", got)
	var th := find_thief(true)
	if not th.is_empty():
		player.camera_rig.camera.make_current()
		player.global_position = ent_pos(th) + Vector3(2.4, 0.5, 2.4)
		await frames(40)
		root.get_texture().get_image().save_png(out_dir.path_join("05a_consigne_et_balise_voleur.png"))
		print("[m24] 05a_consigne_et_balise_voleur")
		var p := ent_pos(th)
		var back := Vector3(sin(float(th.f)), 0, cos(float(th.f)))
		await shot_at("05_voleur_empoche_fromage", p + back * 2.6 + Vector3(0, 1.5, 0) + Vector3(back.z, 0, -back.x) * 0.6, p + Vector3(0, 1.1, 0), 6)
		await shot("06_voleur_vu_du_dessus", Vector2(0.0, 2.0), 20.0, Vector2(0.0, 2.2), 0.0, 4)
		# Il file vers la sortie sans passer en caisse : on le suit d'en haut.
		await advance(func(): return find_thief(true).is_empty() or Vector2(float(find_thief(true).x), float(find_thief(true).z)).distance_to(w(-10.6, 3.0)) < 3.0, 900)
		th = find_thief(true)
		if not th.is_empty():
			var q := ent_pos(th)
			await shot_at("07_voleur_file_vers_la_sortie", q + Vector3(3.0, 8.0, 4.0), q + Vector3(0, 0.6, 0), 6)
	# Fausse alerte : un client honnête à la caisse, on appuie sur E : erreur.
	var honest := {}
	for e in mission.data.ents:
		if str(e.k) == "pest" and str(e.get("role", "")) == "honest" and e.has("qid"):
			honest = e
			break
	if not honest.is_empty():
		var hp := ent_pos(honest)
		player.global_position = hp + Vector3(0.9, 0.5, 0.0)
		await frames(10)
		mission.interact(1)
		await shot("08_fausse_alerte_client_honnete", Vector2(1.6, 3.3), 2.3, Vector2(4.4, 4.6), 1.0, 30)
	# Voleur alerté à temps : on attend qu'il soit seul dans le couloir.
	await advance(func(): return not find_thief(true).is_empty(), 1500)
	await advance(func(): return find_thief(true).is_empty() or Vector2(float(find_thief(true).x), float(find_thief(true).z)).distance_to(w(-10.6, 1.0)) < 2.0, 900)
	th = find_thief(true)
	if not th.is_empty():
		var tp := ent_pos(th)
		player.global_position = tp + Vector3(0.8, 0.5, 0.0)
		await frames(10)
		mission.interact(1)
		await shot_at("09_voleur_alerte", tp + Vector3(2.5, 3.5, 3.0), tp + Vector3(0, 1.0, 0), 25)
	net.leave()
	quit(0)
