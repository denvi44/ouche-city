extends SceneTree
## Captures de la mission 18 (Miss Patelin 2027) : un portrait de chaque Miss du calendrier, puis une planche des douze.
## Usage : xvfb-run -a godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_m18.gd -- --out=DIR
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(1500.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/m18"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	root.get_node("Net").mission_id = "m18"
	var world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(120)
	world.day_night.running = false
	world.day_night.hour = 14.5
	for c in world.get_children():
		if c is CanvasLayer:
			c.visible = false
	var m = world.mission
	for c in world.players_root.get_children():
		c.global_position = Vector3(0, -300, 0)
		c.set_physics_process(false)
	var cam := Camera3D.new()
	cam.fov = 50.0
	world.add_child(cam)
	cam.make_current()
	var shots: Array[Image] = []
	var i := 0
	for e in m.data.ents:
		if str(e.k) != "npc":
			continue
		var n: Node3D = m._ent_nodes.get(int(e.id))
		if n == null:
			continue
		# Contrôle des collisions du décor : chaque corps solide doit bloquer un point de son centre (le décor ne se traverse pas).
		var solids := 0
		var blocked := 0
		var sp: PhysicsDirectSpaceState3D = n.get_world_3d().direct_space_state
		for ch in n.get_children():
			if ch is StaticBody3D:
				solids += 1
				var pq := PhysicsPointQueryParameters3D.new()
				pq.position = (ch as Node3D).global_position
				if not sp.intersect_point(pq, 1).is_empty():
					blocked += 1
		print("%s : %d solides, %d bloquants, pose %s" % [str(e.lab), solids, blocked, str(e.get("pose", ""))])
		var fwd: Vector3 = n.global_transform.basis.z.normalized()
		var right: Vector3 = n.global_transform.basis.x.normalized()
		var pose := str(e.get("pose", ""))
		var c: Vector3 = n.global_position + Vector3(0, 1.05 if pose == "saut" else 0.6, 0)      # la sauteuse : on vise plus haut, la tête reste dans le cadre
		# Objectif devant la Miss, de trois quarts ; si un mur coupe la vue, on essaie d'autres angles.
		var space: PhysicsDirectSpaceState3D = cam.get_world_3d().direct_space_state
		var best := c + fwd * 4.2 + right * 1.4 + Vector3(0, 0.9, 0)
		for ang in [0.32, -0.32, 0.9, -0.9, 1.5, -1.5]:
			var dir: Vector3 = (fwd * cos(ang) + right * sin(ang)).normalized()
			var cand := c + dir * (6.2 if pose == "saut" else 5.6) + Vector3(0, 1.1, 0)
			var q := PhysicsRayQueryParameters3D.create(c + dir * 0.9, cand)
			if space.intersect_ray(q).is_empty():
				best = cand
				break
		cam.global_position = best
		cam.look_at(c, Vector3.UP)
		await frames(12)
		var img := root.get_texture().get_image()
		i += 1
		img.save_png(out_dir.path_join("miss_%02d.png" % i))
		img.resize(400, 225, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
	# Planche : 4 colonnes × 3 rangées.
	var sheet := Image.create(1600, 675, false, shots[0].get_format() if shots.size() > 0 else Image.FORMAT_RGB8)
	for k in shots.size():
		sheet.blit_rect(shots[k], Rect2i(0, 0, 400, 225), Vector2i((k % 4) * 400, (k / 4) * 225))
	sheet.save_png(out_dir.path_join("planche_miss.png"))
	quit(0)
