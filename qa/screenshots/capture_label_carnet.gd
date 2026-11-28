extends SceneTree
## Fil rouge du Label : la scène de l'inspectrice (mNN_label) et le carnet d'épreuves qui reçoit son tampon, sur de vraies missions.
## Usage : godot --fixed-fps 60 --path game -s ../qa/screenshots/capture_label_carnet.gd -- --out=DIR [--only=m06,m08]   (fenêtre réelle : Vulkan)
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func _initialize() -> void:
	_run.call_deferred()


func _shot(out: String, name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("capture : ", name)


func _run() -> void:
	create_timer(1500.0).timeout.connect(func(): printerr("délai dépassé"); quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out: String = str(args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/label_carnet")))
	var only: PackedStringArray = str(args.get("only", "m06,m08")).split(",", false)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)
	var world = null
	for m in only:
		if world:
			world.queue_free()
			await process_frame
		root.get_node("Net").mission_id = m
		world = load(WORLD).instantiate()
		root.add_child(world)
		for i in 60:
			await physics_frame
		for n in world.find_children("*", "CinematicPlayer", true, false):
			n.skip()
		await process_frame
		world.day_night.running = false
		world.day_night.hour = 17.0
		world.day_night.apply()
		var poi: Dictionary = CityBuilder.read_json("res://assets/city/poi.json")
		var anchors := CinematicPlayer.anchors_from_pois(poi.pois, world.builder.height_at)
		# 1. L'inspectrice passe : une capture par plan.
		var def := CinematicPlayer.load_def(m + "_label")
		var p := CinematicPlayer.new()
		world.add_child(p)
		p.start(def, anchors)
		var shots: Array = def.get("shots", [])
		var taken := {}
		var fin := [false]
		p.finished.connect(func(_id): fin[0] = true)
		var guard := 0
		while not fin[0] and guard < 3000:
			guard += 1
			await process_frame
			if not is_instance_valid(p):
				break
			var s: int = p._shot
			for frac in [0.3, 0.75]:            # deux instants par plan : on voit si le personnage bouge bizarrement
				var key := "%d_%s" % [s, frac]
				if s >= 0 and s < shots.size() and not taken.has(key) and p._shot_t >= float(shots[s].dur) * p._pace * frac:
					taken[key] = true
					await _shot(out, "%s_inspectrice_%d%s" % [m, s + 1, "a" if frac < 0.5 else "b"])
		if is_instance_valid(p) and not fin[0]:
			p.skip()
		await process_frame
		# 2. Le carnet : les missions précédentes sont tamponnées, celle-ci reçoit son tampon.
		var missions := {}
		for k in LabelCarnet.MISSIONS:
			if k < m:
				missions[k] = {"state": "done"}
		var c := LabelCarnet.new()
		world.add_child(c)
		c.open(m, missions)
		var waits := [[LabelCarnet.DROP_AT + 0.6, "tamponne"]] if args.has("lite") else [[0.8, "avant_tampon"], [LabelCarnet.DROP_AT + 0.06, "chtak"], [LabelCarnet.DROP_AT + 0.6, "tamponne"]]
		if m == "m08":
			waits.append([LabelCarnet.DROP_AT + 1.6, "label_obtenu"])
		for w in waits:
			while is_instance_valid(c) and c._t < float(w[0]):
				await process_frame
			if is_instance_valid(c):
				await _shot(out, "%s_carnet_%s" % [m, w[1]])
		if is_instance_valid(c):
			c._end()
		await process_frame
	quit(0)
