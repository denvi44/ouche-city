extends SceneTree
## Captures de la balade d'après mission : bandeau sans Entrée, voiture garée, faisceau du rendez-vous, grande carte, oie en vol.
## Usage : godot --path game -s ../qa/screenshots/capture_apres_mission.gd -- --out=DIR   (sans GPU : xvfb-run + --rendering-driver opengl3)
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var out_dir := ""


func frames(n: int) -> void:
	for i in n:
		await process_frame


func shot(name: String) -> void:
	await frames(8)
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("[apres-captures] ", name)


func _initialize() -> void:
	_run.call_deferred()


func _open(key: String):
	var net = root.get_node("Net")
	net.leave()
	net.mission_id = key
	net.host_solo()
	var world = load(WORLD).instantiate()
	root.add_child(world)
	current_scene = world
	await frames(90)
	world.mission.step = "done"
	for f in 260:
		await process_frame
		if world.after.active:
			break
	return world


## Caméra du joueur tournée vers un point (le rendez-vous) : derrière lui, un peu au-dessus.
func aim(world, target: Vector3, dist := 9.0, up := 3.5) -> void:
	var me = world.after.local_player()
	var rig = me.camera_rig
	var d: Vector3 = target - me.global_position
	if rig and rig.get("yaw") != null:
		rig.yaw = atan2(-d.x, -d.z)
	if rig and rig.get("pitch") != null:
		rig.pitch = -0.18


func _run() -> void:
	create_timer(600.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	out_dir = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/apres_mission"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	# m06 gagnée : rendez-vous de la mission 7 à 170 m, voiture garée
	var w = await _open("m06")
	var me = w.after.local_player()
	aim(w, w.after.rdv)
	await frames(30)
	await shot("01_fin_m06_bandeau_et_faisceau")
	var car = w.after._vehicle()
	if car:
		me.global_position = car.global_position + car.global_transform.basis.x * 2.2 + Vector3(0, 0.3, 0)
		await frames(5)
		await shot("02_voiture_garee_invite")
		w.after.interact(1)
		await frames(20)
		await shot("03_au_volant")
	var hud = w.get_node_or_null("Hud")
	if hud == null:
		for c in w.get_children():
			if c.get("_bigmap") != null:
				hud = c
	if hud:
		hud._bigmap.visible = true
		hud._bigmap.reset_view()
		await frames(10)
		await shot("04_grande_carte_rendez_vous")
	w.queue_free()
	await frames(5)
	# m08 gagnée : l'oie doit voler jusqu'au siège des Bretons
	w = await _open("m08")
	await shot("05_oie_bandeau_voler")
	w.after.interact(1)
	var g = w.after.local_player()
	g.facing = atan2(-(w.after.rdv.x - g.global_position.x), -(w.after.rdv.z - g.global_position.z))
	await frames(200)
	aim(w, w.after.rdv)
	await frames(20)
	await shot("06_oie_en_vol")
	# gros plans : l'oie vue de côté puis de face, ailes déployées (deux instants du battement), en montée
	g.bot_input = func(_d): return {"move": Vector2.ZERO, "yaw": 0.0, "jump": true, "sprint": false}
	var cam := Camera3D.new()
	g.add_child(cam)
	var side := Vector3(cos(g.facing), 0.0, -sin(g.facing))
	var fwd := Vector3(-sin(g.facing), 0.0, -cos(g.facing))
	cam.position = side * 4.0 + Vector3(0, 1.2, 0)
	cam.current = true
	cam.look_at(g.global_position + Vector3(0, 0.6, 0))
	await frames(3)
	await shot("07_oie_ailes_cote_a")
	await frames(4)
	await shot("08_oie_ailes_cote_b")
	cam.position = fwd * 4.5 + Vector3(0, 1.0, 0)
	cam.look_at(g.global_position + Vector3(0, 0.6, 0))
	await shot("09_oie_ailes_face")
	root.get_node("Net").leave()
	quit(0)
