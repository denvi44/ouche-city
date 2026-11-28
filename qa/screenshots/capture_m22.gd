extends SceneTree
## Mission 22 « Pastèque en piqué » : l'étal, la fronde tendue (vue du tireur avec la trajectoire prévue), la pastèque en vol, l'éclaboussure sur la voiture,
## la voiture de Dylan abîmée, le barnum renversé, et une vue d'ensemble de la terrasse au-dessus de la rue des Fontaines.
## Usage : xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_m22.gd -- --out=DIR
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var out_dir := ""
var world
var m
var player
var cam: Camera3D


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func shot(name: String) -> void:
	await frames(3)
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("capture ", name)


func place(p: Vector2) -> void:
	player.global_position = Vector3(p.x, m.ground_y(Vector3(p.x, 0, p.y)) + 0.1, p.y)
	player.velocity = Vector3.ZERO


func look(from: Vector3, to: Vector3) -> void:
	cam.global_position = from
	cam.look_at(to, Vector3.UP)
	cam.make_current()


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	out_dir = args.get("out", "/tmp/m22")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	root.get_node("Net").mission_id = "m22"
	world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(90)
	m = world.mission
	player = world.players_root.get_node("1")
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 1500.0
	world.add_child(cam)
	print("mission ", m.mission_id, " étape ", m.step)
	# 1. L'étal du primeur et les pastèques de la première étape, le joueur en porte une.
	var items: Array = []
	for e in m.data.ents:
		if str(e.k) == "item":
			items.append(e)
	var it: Dictionary = items[0]
	place(Vector2(float(it.x), float(it.z)))
	m.interact(1)
	await frames(30)
	var goal := Vector2(float(m.data.goal[0]), float(m.data.goal[1]))
	var mid := (Vector2(float(it.x), float(it.z)) + goal) * 0.5
	place(mid)
	await frames(20)
	var pp: Vector3 = player.global_position
	look(pp + Vector3(-5.5, 3.0, 5.5), pp + Vector3(2.0, 1.0, 0.0))
	await shot("1_porter_une_pasteque")
	# 2. Étape du tir : la fronde, vue d'ensemble depuis la mairie vers la vallée.
	m.data.count = 3
	m.set_step("tir")
	await frames(30)
	var st: Vector2 = m._station_xz()
	var face := float(m.data.sl_face)
	var fwd := Vector2(sin(face), cos(face))
	var side := Vector2(fwd.y, -fwd.x)
	var gy: float = m.ground_y(Vector3(st.x, 0, st.y))
	look(Vector3(st.x - fwd.x * 12.0 + side.x * 6.0, gy + 7.0, st.y - fwd.y * 12.0 + side.y * 6.0), Vector3(st.x + fwd.x * 40.0, gy - 18.0, st.y + fwd.y * 40.0))
	await frames(60)
	await shot("2_la_fronde_sur_la_terrasse")
	# 3. Le tireur saisit la poche, recule et vise : vue de la caméra du joueur, trajectoire prévue.
	place(st - fwd * 1.0)
	m.interact(1)
	await frames(5)
	place(st - fwd * 4.6 + side * 0.9)
	await frames(40)
	var rig = player.get("camera_rig")
	if rig != null:
		(rig.camera as Camera3D).make_current()
	await frames(30)
	await shot("3_poche_tendue_trajectoire")
	# Vue de côté du tireur et des élastiques.
	pp = player.global_position
	look(pp + Vector3(side.x * 5.0, 2.2, side.y * 5.0) + Vector3(fwd.x, 0, fwd.y) * 1.5, pp + Vector3(fwd.x * 2.0, 1.4, fwd.y * 2.0))
	await shot("4_tireur_et_elastiques")
	# 5. Un tir qui touche : on cherche la bonne tension et le bon cap, comme le testeur.
	var plan: Dictionary = await _find_hit()
	print("plan de tir ", plan)
	if not plan.is_empty():
		place(plan.pos)
		await frames(2)
		m.interact(1)
		var fly: Dictionary = m.data.fly
		var p0 := Vector3(float(fly.p[0]), float(fly.p[1]), float(fly.p[2]))
		var land := Vector3(float(fly.x), float(fly.y), float(fly.z))
		var midp := (p0 + land) * 0.5 + Vector3(0, 6, 0)
		var sidev := Vector3(side.x, 0, side.y)
		await create_timer(float(fly.T) * 0.55).timeout
		look(midp + sidev * 26.0 + Vector3(0, 4, 0), midp - Vector3(0, 3, 0))
		await shot("5_pasteque_en_vol")
		await create_timer(float(fly.T) * 0.45 + 0.05).timeout
		look(land + sidev * 9.0 + Vector3(0, 4.5, 0) - Vector3(fwd.x, 0, fwd.y) * 6.0, land)
		await shot("6_splash_sur_la_voiture")
		await create_timer(1.2).timeout
		var car := _ent("runner")
		var cp := Vector3(float(car.x), m.ground_y(Vector3(float(car.x), 0, float(car.z))), float(car.z))
		var cf := float(car.f)
		look(cp + Vector3(sin(cf) * 5.5, 2.6, cos(cf) * 5.5) + Vector3(cos(cf) * 2.0, 0, -sin(cf) * 2.0), cp + Vector3(0, 1.0, 0))
		await shot("7_pare_brise_rose_essuie_glaces")
	# 8. Le barnum : un élément renversé par un tir direct.
	for e in m.data.ents:
		if str(e.k) == "cible" and int(e.j) == 1:
			e.down = true
			e.t0 = float(m.data.used)
	await frames(60)
	var tg := _ent("cible")
	var tp := Vector3(float(tg.x), m.ground_y(Vector3(float(tg.x), 0, float(tg.z))), float(tg.z))
	look(tp + Vector3(side.x, 0, side.y) * 10.0 + Vector3(fwd.x, 0, fwd.y) * 3.0 + Vector3(0, 3.5, 0), tp + Vector3(0, 0.8, 0))
	await shot("8_barnum_de_dylan")
	quit(0)


func _ent(k: String) -> Dictionary:
	for e in m.data.ents:
		if str(e.k) == k:
			return e
	return {}


## Cherche une position du tireur (recul et décalage) dont le tir touche la voiture ; renvoie {"pos": Vector2} ou {}.
func _find_hit() -> Dictionary:
	var st: Vector2 = m._station_xz()
	var face := float(m.data.sl_face)
	m._ensure_nav()
	for attempt in 40:
		for ti in range(4, 31):
			var t := float(ti) / 30.0
			for ai in range(-24, 25, 2):
				var yaw := face + deg_to_rad(float(ai))
				var r: Dictionary = m.simulate(m._pocket_rest(), m.launch_velocity(t, yaw), float(m.data.used) + 0.05)
				if str(r.end) == "car":
					var d: float = m.PULL_DEAD + t * m.PULL_MAX
					var pos: Vector2 = st - Vector2(sin(yaw), cos(yaw)) * d
					return {"pos": pos, "t": t, "yaw": yaw}
		await create_timer(0.25).timeout
	return {}
