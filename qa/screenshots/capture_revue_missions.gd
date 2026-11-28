extends SceneTree
## Une capture par mission, en cours de jeu (sans cinématique) : le joueur posté près de l'objectif en cours, caméra tournée vers lui, PNJ et passants vivants.
## Usage : godot --path game -s ../qa/screenshots/capture_revue_missions.gd -- --out=DIR [--only=m01,m02]   (sans GPU : xvfb-run + --rendering-driver opengl3)
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/revue_missions"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	var net = root.get_node("Net")
	var keys: Array = []
	for i in range(1, 10):
		keys.append("m%02d" % i)
	keys.append_array(MissionRegistry.keys())
	if args.has("only"):
		var keep := str(args.only).split(",")
		keys = keys.filter(func(k): return k in keep)
	for key in keys:
		net.leave()
		net.mission_id = key
		net.host_solo()
		var world = load(WORLD).instantiate()
		root.add_child(world)
		current_scene = world
		await frames(150)
		var me = world.players_root.get_node_or_null("1")
		var fm: Array = world.mission.focus_markers() if world.mission else []
		if me and not fm.is_empty():
			var target: Vector3 = fm[0].pos
			var d := Vector2(target.x - me.global_position.x, target.z - me.global_position.z)
			if d.length() > 25.0 and not me.is_driving():          # on s'approche à 12 m de l'objectif
				var at := Vector2(target.x, target.z) - d.normalized() * 12.0
				me.global_position = world.find_free_spawn(Vector3(at.x, world.builder.height_at(at.x, at.y) + 1.0, at.y))
				me.velocity = Vector3.ZERO
				d = Vector2(target.x - me.global_position.x, target.z - me.global_position.z)
			if me.camera_rig:
				me.camera_rig.yaw = atan2(-d.x, -d.y)
				me.camera_rig.pitch = -0.22
		await frames(120)
		root.get_texture().get_image().save_png(out_dir.path_join("%s.png" % key))
		print("[revue-captures] ", key)
		world.queue_free()
		current_scene = null
		await frames(5)
	net.leave()
	quit(0)
