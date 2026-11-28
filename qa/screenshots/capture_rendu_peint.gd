extends SceneTree
## Captures du rendu « peint » (agent 03) : pierre de taille de l'église vue de près, clocher, gros plans de visages et de vêtements.
## Sert de comparaison avant / après pour les matériaux peints (toon_pierre, peau, tissu).
## Usage : godot --path game -s ../qa/screenshots/capture_rendu_peint.gd -- --out=DIR   (Vulkan conseillé)

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var world
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func shot(out_dir: String, name: String) -> void:
	await frames(8)
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("[rendu-peint] ", name)


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): push_error("[rendu-peint] délai dépassé"); quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/rendu_peint"))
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
	cam = Camera3D.new()
	cam.fov = 50.0
	world.add_child(cam)
	cam.make_current()
	# Rue Sainte-Foy : densité de la rue (habillage), à hauteur d'homme et depuis un premier étage.
	var street := PackedVector2Array()
	for key in CityBuilder.load_manifest().tiles:
		var td = CityBuilder.read_json("res://assets/city/tiles/%s.json" % key)
		for r in td.roads:
			var nm := str(r.get("name", "")).to_lower().replace("-", " ")
			if nm == "rue sainte foy" and r.points.size() > street.size():
				street = CityBuilder.to_ring(r.points)
	if street.size() >= 3:
		var i0 := mini(4, street.size() - 3)
		var a: Vector2 = street[i0]
		var b: Vector2 = street[mini(i0 + 2, street.size() - 1)]
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		for v in [["rue_oeil", 1.7, 1.2, 40.0], ["rue_etage", 6.0, -2.0, 45.0]]:
			var e: Vector2 = a + side * float(v[2])
			var t: Vector2 = a + dir * float(v[3])
			cam.fov = 65.0
			cam.look_at_from_position(Vector3(e.x, world.builder.height_at(e.x, e.y) + float(v[1]), e.y), Vector3(t.x, world.builder.height_at(t.x, t.y) + 2.5, t.y), Vector3.UP)
			await frames(20)
			await shot(out_dir, v[0])
	cam.fov = 50.0
	# Église : modèle seul, posé sur une dalle au-dessus de la ville (aucune maison ne le masque), vue du portail à hauteur d'homme puis du clocher.
	var stage := Node3D.new()
	stage.position = world.spawn_point + Vector3(0, 400.0, 0)
	world.add_child(stage)
	var dalle := PropKit.new().add_box(Vector3(80, 1, 80), Vector3(0, -0.5, 0), Color(0.45, 0.6, 0.35)).build(false)
	stage.add_child(dalle)
	var eg: Dictionary = Landmarks.build("eglise", 12.0, 30.0)
	stage.add_child(eg.node)
	await frames(10)
	var org: Vector3 = stage.global_position
	for v in [["eglise_portail", Vector3(7.0, 1.7, 26.0), Vector3(0, 6.0, 12.0)], ["eglise_clocher", Vector3(-9.0, 12.0, 26.0), Vector3(0, 16.0, 11.8)], ["eglise_ensemble", Vector3(30.0, 9.0, 34.0), Vector3(0, 8.0, 0)]]:
		cam.look_at_from_position(org + v[1], org + v[2], Vector3.UP)
		await shot(out_dir, v[0])
	eg.node.queue_free()
	# Autres édifices, chacun seul sur la dalle : vue de trois quarts.
	for f in [["mairie", 20.0, 12.0, "Mairie de Frouch City"], ["ecole", 26.0, 12.0, "École primaire des Pommiers"], ["hopital", 20.0, 28.0, "Hôpital de Frouch"], ["usine", 16.0, 30.0, "Distillerie Pommier & Fils"]]:
		var ed: Dictionary = Landmarks.build(f[0], f[1], f[2], f[3])
		stage.add_child(ed.node)
		await frames(10)
		var big: float = maxf(f[1], f[2])
		cam.look_at_from_position(org + Vector3(big * 0.6 + 6.0, 6.0, big * 0.75 + 12.0), org + Vector3(0, 4.0, f[2] * 0.3), Vector3.UP)
		await shot(out_dir, "edifice_" + f[0])
		ed.node.queue_free()
	stage.queue_free()
	# Personnages : Gégé et Ginette, puis Kévin et le gendarme, en gros plan (visages) et en pied (vêtements).
	var P = load("res://scripts/player/player.gd")
	var CM = load("res://scripts/player/character_model.gd")
	var base: Vector3 = world.spawn_point
	var gyb: float = world.builder.height_at(base.x, base.z)
	var models := []
	for id in [-1, -2, -4]:
		var o: Dictionary = P.OUTFITS[id]
		models.append(CM.make(o.shirt, o.trousers, o.hat, o.get("style", {})))
	models.append(CM.make(Color(0.3, 0.38, 0.55), Color(0.2, 0.24, 0.38), Color(0.2, 0.26, 0.45), {"headgear": "kepi", "hair": Color(0.2, 0.15, 0.1), "moustache": Color(0.22, 0.16, 0.1), "belt": Color(0.95, 0.95, 0.95), "scarf": Color(0.9, 0.9, 0.92), "shoes": Color(0.08, 0.08, 0.1)}))
	var gallery := Node3D.new()
	world.add_child(gallery)
	for i in models.size():
		var m: Node3D = models[i]
		m.position = Vector3(base.x + (float(i) - 1.5) * 1.3, gyb, base.z)
		m.pose_override = {"speed": 0.0}
		gallery.add_child(m)
	await frames(20)
	cam.fov = 24.0
	for pair in [[0, 1, "visages_gege_ginette"], [2, 3, "visages_kevin_gendarme"]]:
		var mid: Vector3 = (models[pair[0]].position + models[pair[1]].position) * 0.5 + Vector3(0, 1.45, 0)
		cam.look_at_from_position(mid + Vector3(0.3, 0.1, -2.6), mid, Vector3.UP)
		await shot(out_dir, pair[2])
	cam.fov = 34.0
	var c0: Vector3 = Vector3(base.x, gyb + 1.0, base.z)
	cam.look_at_from_position(c0 + Vector3(1.2, 0.4, -6.5), c0, Vector3.UP)
	await shot(out_dir, "personnages_en_pied")
	print("[rendu-peint] terminé")
	quit(0)
