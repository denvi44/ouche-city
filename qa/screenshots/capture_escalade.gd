extends SceneTree
## Captures de l'escalade : un mur de 2,6 m (moins de 2 × la taille du joueur) posé devant lui ; il marche dessus et se hisse.
## Usage : xvfb-run godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_escalade.gd -- --out=DIR
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var out_dir := ""


func frames(n: int) -> void:
	for i in n:
		await process_frame


func shot(name: String) -> void:
	await frames(2)
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("[escalade] ", name)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	root.get_node("Progress").persist = false
	var net = root.get_node("Net")
	net.leave()
	net.mission_id = "m01"
	net.host_solo()
	var world = load(WORLD).instantiate()
	root.add_child(world)
	current_scene = world
	await frames(240)
	var me = world.players_root.get_node("1")
	var p: Vector3 = me.global_position
	var fwd := Vector3(-sin(me.facing), 0, -cos(me.facing))
	var h := 2.6
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(8, h, 4)
	cs.shape = bs
	wall.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bs.size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.62, 0.5)
	mi.material_override = mat
	wall.add_child(mi)
	wall.global_position = Vector3(p.x, p.y + h / 2.0, p.z) + fwd * 3.2
	world.add_child(wall)
	await frames(20)
	var yaw: float = me.facing
	me.camera_rig.yaw = yaw + 0.5
	me.camera_rig.pitch = -0.15
	var seen := 0
	var shots := ["1_devant_le_mur", "2_se_hisse", "3_au_sommet"]
	await shot(shots[0])
	for i in 400:
		me.simulate({"move": Vector2(0, -1), "yaw": yaw, "sprint": false, "jump": false}, 1.0 / 60.0)
		await physics_frame
		if me.mantling and seen == 0:
			await frames(14)
			await shot(shots[1])
			seen = 1
		elif seen == 1 and not me.mantling:
			await frames(25)
			await shot(shots[2])
			seen = 2
			break
	print("hauteur finale ", me.global_position.y - p.y)
	quit()
