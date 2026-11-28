extends SceneTree
## Tir de slip (mission 14) : vue d'ensemble des radars (cônes jaunes des victimes, rouges des témoins), puis le gros plan du tirage
## (le farceur, derrière sa victime, tire l'élastique du slip vers le haut) à plusieurs instants.
## Usage : xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_m14_tirage.gd -- --out=DIR
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func shot(out_dir: String, name: String) -> void:
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("capture ", name)


func _run() -> void:
	create_timer(600.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", "/tmp/m14")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	root.get_node("Net").mission_id = "m14"
	var world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(120)
	var m = world.mission
	for c in world.players_root.get_children():
		if c.peer_id < 0:
			c.global_position = Vector3(0, -300, 0)
			c.set_physics_process(false)
	var player = world.players_root.get_node("1")
	var victim: Dictionary = {}
	for e in m.data.ents:
		if str(e.k) == "npc" and str(e.lab) == str(args.get("who", "Josette")):
			victim = e
	if victim.is_empty():
		printerr("victime introuvable")
		quit(1)
		return
	# 1) Vue d'ensemble : les radars au sol.
	var cam := Camera3D.new()
	world.add_child(cam)
	var c := Vector3(float(victim.x), m.ground_y(Vector3(float(victim.x), 0, float(victim.z))), float(victim.z))
	cam.global_position = c + Vector3(-7.0, 9.0, 9.0)
	cam.look_at(c + Vector3(0, 0.5, 0))
	cam.fov = 60.0
	cam.make_current()
	player.global_position = c + Vector3(-12, 0.6, 12)
	await frames(30)
	shot(out_dir, "m14_radars")
	cam.queue_free()
	# 2) Le tirage : le farceur se glisse dans le dos de la victime et appuie sur E.
	var f := float(victim.f)
	var back := -Vector2(sin(f), cos(f))
	var p := Vector2(float(victim.x), float(victim.z)) + back * float(args.get("dist", "1.4"))
	player.global_position = Vector3(p.x, m.ground_y(Vector3(p.x, 0, p.y)) + 0.05, p.y)
	player.velocity = Vector3.ZERO
	player.facing = atan2(back.x, back.y)          # tourné vers le dos de la victime (l'avant du joueur est -Z)
	await frames(10)
	m.interact(1)
	# Avec --fixed-fps 60, chaque image avance le jeu d'un pas fixe (au ralenti ×0,4 en solo) : les instants sont reproductibles.
	var marks := [8, 20, 34, 50, 70, 110]
	var done := 0
	for k in marks.size():
		await frames(int(marks[k]) - done)
		done = int(marks[k])
		var vm = null
		for e in m.data.ents:
			if int(e.id) == int(victim.id):
				vm = (m._ent_nodes.get(int(e.id)) as Node3D).get_meta("model", null)
		print("  victime en tirage : ", vm != null and vm.is_wedgie_playing(), " ; farceur tire : ", player.model.pull_amount(), " ; élastiques : ", m._elastics.size())
		shot(out_dir, "m14_tirage_%d" % (k + 1))
	quit(0)
