extends SceneTree
## Gros plans des cas relevés par qa/integration/behavior_audit.gd : clients de la m06 dans le décor, joueur de la m26 perché au départ.
## Usage : godot --path game -s ../qa/screenshots/capture_revue_details.gd -- --out=DIR
func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _open(key: String):
	var net = root.get_node("Net")
	net.leave()
	net.mission_id = key
	net.host_solo()
	var world = load("res://scenes/temoin_rue_sainte_foy.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await frames(150)
	return world


func _shot(world, at: Vector3, look: Vector3, path: String) -> void:
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.global_position = at
	cam.look_at(look)
	cam.current = true
	await frames(10)
	root.get_texture().get_image().save_png(path)
	print("[details] ", path)
	cam.queue_free()


func _run() -> void:
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out: String = args.get("out", "/tmp")
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	var w = await _open("m06")
	var c = w.find_child("Client_1", true, false)
	if c:
		var p: Vector3 = c.global_position
		await _shot(w, p + Vector3(3.0, 1.8, 3.0), p + Vector3(0, 0.9, 0), out.path_join("m06_client_dans_le_rayon.png"))
	w.queue_free()
	await frames(5)
	w = await _open("m26")
	var me = w.players_root.get_node("1")
	var q: Vector3 = me.global_position
	await _shot(w, q + Vector3(4.0, 1.0, 4.0), q + Vector3(0, -0.5, 0), out.path_join("m26_joueur_perche_au_depart.png"))
	root.get_node("Net").leave()
	quit(0)
