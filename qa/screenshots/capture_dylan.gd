extends SceneTree
## Missions de Dylan : m15 (les pièces volées dans sa cour, chacune reconnaissable) et m16 (Marguerite sur sa remorque dans l'axe de la route,
## jet de bouse sur un voleur, voleur crotté qui s'enfuit).
## Usage : xvfb-run -a godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_dylan.gd -- --out=DIR [--only=m15|m16] [--hour=21]
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var world
var cam: Camera3D
var out_dir := ""


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func shot(name: String) -> void:
	await frames(3)
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("[capture-dylan] ", name)


func _open(key: String, hour: float) -> void:
	var net = root.get_node("Net")
	net.leave()
	net.mission_id = key
	net.host_solo()
	world = load(WORLD).instantiate()
	root.add_child(world)
	current_scene = world
	await frames(150)
	world.day_night.running = false
	world.day_night.hour = hour
	for c in world.get_children():
		if c is CanvasLayer:
			c.visible = false
	cam = Camera3D.new()
	cam.fov = 50.0
	world.add_child(cam)
	cam.make_current()


func _close() -> void:
	world.queue_free()
	current_scene = null
	await frames(5)


func _run() -> void:
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	out_dir = args.get("out", "/tmp/dylan")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	var hour := float(args.get("hour", "21.0"))
	var only := str(args.get("only", "m15,m16"))
	if only.contains("m16"):
		await _m16(hour)
	if only.contains("m15"):
		await _m15(hour)
	root.get_node("Net").leave()
	quit(0)


func _m16(hour: float) -> void:
	await _open("m16", hour)
	var m = world.mission
	if m == null or not m.data.has("cow"):
		print("[capture-dylan] m16 : pas de vache")
		await _close()
		return
	var c: Array = m.data.cow
	var cp := Vector3(float(c[0]), 0.0, float(c[1]))
	cp.y = m.ground_y(cp)
	var fwd := Vector3(sin(float(c[2])), 0.0, cos(float(c[2])))          # +Z du nœud : la tête de Marguerite ; la croupe regarde les voleurs (-fwd)
	var side := Vector3(fwd.z, 0.0, -fwd.x)
	print("[capture-dylan] vache ", cp, " cap ", float(c[2]))
	cam.look_at_from_position(cp + side * 16.0 + fwd * 6.0 + Vector3(0, 20, 0), cp, Vector3.UP)
	await frames(30)
	await shot("m16_vache_route")
	cam.look_at_from_position(cp + fwd * 9.0 + Vector3(0, 4.5, 0), cp - fwd * 6.0 + Vector3(0, 1.0, 0), Vector3.UP)
	await shot("m16_vache_derriere")
	# Un voleur arrive dans le dos de Marguerite : le joueur lève la queue.
	var me = world.players_root.get_node_or_null("1")
	if me:
		me.global_position = cp + side * 2.6 + Vector3(0, 0.3, 0)
		me.velocity = Vector3.ZERO
	var lateral := str(OS.get_cmdline_user_args()).contains("--lateral")          # voleur sur le côté (côté garage), pas dans l'axe de la route
	var tx := cp - fwd * 9.0 + side * 1.0
	if lateral:
		tx = cp - fwd * 2.5 + side * 7.0
	var e: Dictionary = m._add_ent("pest", Vector2(tx.x, tx.z), "Voleur de Dylan", "#8e44ad", {"spec": 0})
	e["f"] = atan2(fwd.x, fwd.z)
	m._mark()
	await frames(20)
	var top := cp + (side * 4.0 + fwd * 2.0 + Vector3(0, 11.0, 0)) * (1.8 if lateral else 1.0)
	cam.look_at_from_position(top, cp - fwd * 3.0 + side * (3.0 if lateral else 0.0), Vector3.UP)
	await shot("m16_voleur_arrive")
	m._on_interact(1)
	if lateral:
		# Vue de profil sur la ligne vache -> voleur : le jet doit aller droit sur lui.
		var mid := (cp + tx) * 0.5 + Vector3(0, 1.6, 0)
		var dirv := (tx - cp).normalized()
		var perp := Vector3(dirv.z, 0.0, -dirv.x)
		cam.look_at_from_position(mid + perp * 11.0 + Vector3(0, 3.0, 0), mid, Vector3.UP)
		await frames(4)
		await shot("m16_jet_profil_1")
		await frames(8)
		await shot("m16_jet_profil_2")
		await frames(10)
		await shot("m16_jet_profil_3")
		cam.look_at_from_position(cp + Vector3(0, 28.0, 0) + dirv * 0.1, cp + dirv * 3.0, Vector3.UP)
		await shot("m16_jet_dessus")
		await frames(50)
		await shot("m16_jet_profil_4")
	await frames(10)
	await shot("m16_jet")
	await frames(10)
	await shot("m16_jet_b")
	await frames(50)
	for f in m.data.ents:
		if str(f.k) == "flee":
			var fp := Vector3(float(f.x), 0.0, float(f.z))
			fp.y = m.ground_y(fp)
			var away := (fp - cp).normalized()
			cam.look_at_from_position(fp + Vector3(away.z, 0, -away.x) * 3.2 + away * 2.0 + Vector3(0, 1.8, 0), fp + Vector3(0, 1.0, 0), Vector3.UP)
			await shot("m16_voleur_crotte")
			break
	await _close()


func _m15(hour: float) -> void:
	await _open("m15", hour)
	var m = world.mission
	var items: Array = []
	for e in m.data.ents:
		if str(e.k) == "item":
			items.append(e)
	if items.is_empty():
		print("[capture-dylan] m15 : pas de pièces")
		await _close()
		return
	var mid := Vector3.ZERO
	for e in items:
		mid += Vector3(float(e.x), 0.0, float(e.z))
	mid /= float(items.size())
	mid.y = m.ground_y(mid)
	cam.look_at_from_position(mid + Vector3(10, 16, 14), mid, Vector3.UP)
	await frames(30)
	await shot("m15_cour_pieces")
	var i := 0
	for e in items:
		var p := Vector3(float(e.x), 0.0, float(e.z))
		p.y = m.ground_y(p)
		var d := (p - mid).normalized() if p.distance_to(mid) > 0.5 else Vector3(0, 0, 1)
		cam.look_at_from_position(p + d * 3.2 + Vector3(d.z, 0, -d.x) * 1.0 + Vector3(0, 2.0, 0), p + Vector3(0, 0.5, 0), Vector3.UP)
		await shot("m15_piece_%d" % i)
		i += 1
	await _close()
