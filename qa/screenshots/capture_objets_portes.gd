extends SceneTree
## Objets portés à bout de bras, un par genre (PropKit.carried) : chaque mission montre ce qu'on porte vraiment (plus de camembert par défaut).
## Usage : xvfb-run -a godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_objets_portes.gd -- --out=DIR
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
const KINDS := [["camembert", "m09, m10"], ["caisse_calva", "m01"], ["pasteque", "m22"], ["assiette", "m04"], ["gobelet", "m17, m21"], ["fut", "m29"], ["serviette", "m26"], ["jantes", "m15"], ["aileron", "m15"], ["pot", "m15"], ["neons", "m15"]]
var world


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", "/tmp/objets")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(25)
	world.day_night.running = false
	if world.mission:
		world.mission.process_mode = Node.PROCESS_MODE_DISABLED   # la mission en cours imposerait son propre objet porté
	world.day_night.hour = 11.0
	for c in world.get_children():
		if c is CanvasLayer:
			c.visible = false
	var base: Vector3 = world.spawn_point
	var cam := Camera3D.new()
	cam.fov = 50.0
	world.add_child(cam)
	cam.make_current()
	for p in world.players_root.get_children():
		if p.name == "1":
			p.queue_free()
	for i in KINDS.size():
		var pos: Vector3 = base + Vector3((float(i) - (float(KINDS.size()) - 1.0) * 0.5) * 1.25, 0.05, 0)
		var fig = world._spawn(300 + i, str(KINDS[i][0]), pos)
		fig.rotation.y = PI
		fig.carry_kind = str(KINDS[i][0])
		fig.carrying = true
		fig.model.pose_override = {"speed": 0.0, "carrying": true}
		var lab := Label3D.new()
		lab.text = "%s\n(%s)" % [KINDS[i][0], KINDS[i][1]]
		lab.font_size = 40
		lab.pixel_size = 0.005
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.position = pos + Vector3(0, 2.55, 0)
		world.add_child(lab)
	await frames(60)
	cam.look_at_from_position(base + Vector3(0, 1.6, 9.5), base + Vector3(0, 1.25, 0), Vector3.UP)
	await frames(10)
	root.get_texture().get_image().save_png(out_dir.path_join("objets_portes.png"))
	print("capture objets_portes")
	quit(0)
