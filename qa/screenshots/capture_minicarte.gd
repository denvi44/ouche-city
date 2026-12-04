extends SceneTree
## Captures de la minicarte orientée « cap en haut » : le joueur tourne sur place (0°, 90°, 180°, 270°), la carte tourne avec lui
## et sa flèche reste pointée vers le haut ; la pastille N indique le nord. Une planche par cap (écran entier + zoom de la minicarte).
## Usage : xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_minicarte.gd -- --out=DIR --mission=m02 --no-companions

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): push_error("[minicarte] délai dépassé"); quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var mid := str(args.get("mission", "m02"))
	var out_dir: String = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/minicarte"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Net").mission_id = mid
	root.get_node("Settings").cinematics = false
	var world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(90)
	world.day_night.running = false
	world.day_night.hour = 15.3
	world.day_night.apply()
	var me = world.players_root.get_node_or_null(str(root.multiplayer.get_unique_id()))
	if me == null:
		push_error("[minicarte] pas de joueur local")
		quit(1)
		return
	for deg in [0, 90, 180, 270]:
		var yaw := deg_to_rad(float(deg))
		for i in 40:
			me.velocity = Vector3.ZERO
			me.facing = yaw
			if me.camera_rig:
				me.camera_rig.yaw = yaw
			await process_frame
		var img := root.get_texture().get_image()
		img.save_png(out_dir.path_join("minicarte_cap_%03d.png" % deg))
		var hud = null
		for ch in world.get_children():
			if ch.get("_minimap") != null:
				hud = ch
		var mm = hud.get("_minimap") if hud else null
		print("[minicarte] cap ", deg, " carte=", mm.player_yaw if mm else "?")
	# Grande carte (touche C) : elle tourne aussi, flèche en haut, rose des vents.
	var hud2 = null
	for ch in world.get_children():
		if ch.get("_bigmap") != null:
			hud2 = ch
	if hud2:
		hud2._bigmap.visible = true
		for deg in [0, 120]:
			for zm in [1.0, 4.0]:
				hud2._bigmap.zoom = zm
				hud2._bigmap.follow = true
				for i in 30:
					me.velocity = Vector3.ZERO
					me.facing = deg_to_rad(float(deg))
					await process_frame
				hud2._bigmap.queue_redraw()
				await frames(3)
				root.get_texture().get_image().save_png(out_dir.path_join("grande_carte_cap_%03d_zoom%d.png" % [deg, int(zm)]))
				print("[minicarte] grande carte ", deg, " zoom ", zm)
		hud2._bigmap.visible = false
		hud2._bigmap.zoom = 1.0
	# Au volant : la carte suit le cap du véhicule.
	var car = me.vehicle if me.vehicle != null else world.get("van")
	if car != null and car.has_method("forward"):
		car.driver = me.peer_id
		me.vehicle = car
		for deg in [45, 225]:
			for i in 40:
				car.rotation.y = deg_to_rad(float(deg))
				await process_frame
			root.get_texture().get_image().save_png(out_dir.path_join("minicarte_volant_%03d.png" % deg))
			print("[minicarte] volant ", deg, " driving=", me.is_driving())
	quit(0)
