extends SceneTree
## Captures de l'annexe « Les 100 bouteilles de calva » : compteur et flair, bouteilles cachées, fromagère, transport du fromage (à pied,
## en voiture), malheur, trophée, grande carte sans bouteilles, encart du menu pause.
## Usage : xvfb-run godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_annexes.gd -- --out=DIR
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var out_dir := ""


func frames(n: int) -> void:
	for i in n:
		await process_frame


func shot(name: String) -> void:
	await frames(8)
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("[annexes-captures] ", name)


func _initialize() -> void:
	_run.call_deferred()


func _open(key: String):
	var net = root.get_node("Net")
	net.leave()
	net.mission_id = key
	net.host_solo()
	var world = load(WORLD).instantiate()
	root.add_child(world)
	current_scene = world
	await frames(90)
	world.mission.step = "done"
	for f in 300:
		await process_frame
		if world.after.active:
			break
	await frames(10)
	return world


func hud_of(w):
	for c in w.get_children():
		if c.get("_bigmap") != null:
			return c
	return null


## Caméra du joueur derrière lui, tournée vers `target`.
func aim(me, target: Vector3, pitch := -0.2, dist := -1.0) -> void:
	var rig = me.camera_rig
	var d: Vector3 = target - me.global_position
	if rig and rig.get("yaw") != null:
		rig.yaw = atan2(-d.x, -d.z)
	if rig and rig.get("pitch") != null:
		rig.pitch = pitch
	if dist > 0.0 and rig and rig.get("distance") != null:
		rig.distance = dist


## Pose le joueur à `back` m d'un point, du côté de `from`, face au point.
func stand_near(w, me, at: Vector3, from: Vector3, back: float) -> void:
	var dir := Vector3(from.x - at.x, 0, from.z - at.z).normalized()
	var p: Vector3 = w.find_free_spawn(at + dir * back)
	me.global_position = p
	me.velocity = Vector3.ZERO
	me.facing = atan2(-(at.x - p.x), -(at.z - p.z))


## Direction horizontale dégagée depuis un point (aucun mur sur `dist` m, rayon physique) ; `pref` d'abord.
func clear_dir(w, at: Vector3, dist: float, h: float, pref := Vector3(1, 0, 0.6)) -> Vector3:
	var space = w.get_world_3d().direct_space_state
	var best := pref.normalized()
	for k in 16:
		var d := pref.normalized().rotated(Vector3.UP, TAU * float(k) / 16.0)
		var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.5, 0), at + d * dist + Vector3(0, h, 0))
		if space.intersect_ray(q).is_empty():
			var up := PhysicsRayQueryParameters3D.create(at + d * dist + Vector3(0, h + 40.0, 0), at + d * dist + Vector3(0, h, 0))
			if space.intersect_ray(up).is_empty():
				return d
	return best


func close_cam(at: Vector3, from_dir: Vector3, dist: float, h: float) -> Camera3D:
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.global_position = at + from_dir.normalized() * dist + Vector3(0, h, 0)
	cam.look_at(at + Vector3(0, 0.25, 0))
	cam.fov = 50.0
	cam.current = true
	return cam


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	out_dir = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/annexes"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_size(root.size)
	root.get_node("Settings").cinematics = false
	var progress = root.get_node("Progress")
	progress.persist = false
	progress.set_season(1, false)
	progress.data = progress.fresh()
	progress.annexes = {}
	var w = await _open("m06")
	var c = w.annexes.calva
	var me = c.local_player()
	var dn = w.get_node_or_null("CycleJourNuit")
	if dn:
		dn.hour = 15.0
	# Quelques bouteilles déjà trouvées, pour que le compteur parle.
	for i in 37:
		c.collect(90 - i)
	await frames(10)
	# 1. Le compteur et le flair, près d'une bouteille cachée au pied d'un mur (reflet visible).
	var by_kind := {}
	var data_bottles: Array = c.data.bottles
	for i in data_bottles.size():
		var k := str(data_bottles[i].kind)
		if not c._found.has(i) and not by_kind.has(k):
			by_kind[k] = i
	var mur: Dictionary = c.bottles[int(by_kind.get("mur", 0))]
	var mur_pos := Vector3(float(mur.x), float(mur.y), float(mur.z))
	stand_near(w, me, mur_pos, mur_pos + clear_dir(w, mur_pos, 6.5, 1.0) * 6.0, 5.0)
	await frames(15)
	aim(me, mur_pos, -0.25)
	await frames(20)
	await shot("01_compteur_flair_reflet")
	# 2. Gros plans de cachettes (mur, arbre, champ, cour).
	var n := 2
	for k in ["mur", "arbre", "champ", "cour"]:
		if not by_kind.has(k):
			continue
		var b: Dictionary = c.bottles[int(by_kind[k])]
		var at := Vector3(float(b.x), float(b.y), float(b.z))
		me.global_position = at + Vector3(14, 1, 14)
		var cam := close_cam(at, clear_dir(w, at, 2.8, 1.2), 2.6, 1.2)
		await frames(20)
		await shot("%02d_cachette_%s" % [n, k])
		cam.queue_free()
		n += 1
	await frames(3)
	# 3. La fromagère devant le Comptoir à Fromages (toutes les bouteilles trouvées).
	for i in c.bottles.size():
		c.collect(i)
	await frames(5)
	var npc: Vector3 = c.npc_pos()
	var home: Vector3 = c.home_pos()
	var face: Vector3 = c._npc.global_transform.basis * Vector3(0, 0, -1)
	me.global_position = w.find_free_spawn(npc + face * 2.2)
	me.facing = atan2(-(npc.x - me.global_position.x), -(npc.z - me.global_position.z))
	await frames(10)
	var side := face.cross(Vector3.UP).normalized()
	var cam_f := close_cam(npc.lerp(me.global_position, 0.5) + Vector3(0, 0.6, 0), (face * 1.2 + side).normalized(), 4.6, 0.9)
	await frames(25)
	await shot("06_fromagere_recevoir_le_fromage")
	w.annexes.interact(1)
	await frames(30)
	await shot("07_le_vieux_fetide_remis")
	cam_f.queue_free()
	# 4. À pied, le fromage à bout de bras, nausée à 62 %.
	c.nausea = 62.0
	c.carry_t = 90.0
	var mid := npc.lerp(home, 0.35)
	me.global_position = w.find_free_spawn(Vector3(mid.x, w.builder.height_at(mid.x, mid.z), mid.z))
	await frames(5)
	me.facing = atan2(-(home.x - me.global_position.x), -(home.z - me.global_position.z))
	aim(me, me.global_position + (me.global_position - home).normalized() * 3.0, -0.18, 3.6)          # caméra devant, pour voir le visage et le fromage
	for f in 40:
		c.nausea = 62.0
		await process_frame
	await shot("08_a_pied_nausee_62")
	# 5. Au volant d'une voiture, nausée à 88 % (le voile vert monte).
	var car = w.after._vehicle()
	if car:
		me.global_position = car.global_position + car.global_transform.basis.x * 2.2 + Vector3(0, 0.3, 0)
		await frames(3)
		w.after.interact(1)
		car.forced_input = {"move": Vector2(0.3, -0.6), "jump": false}
		for f in 80:
			c.nausea = 88.0
			await process_frame
		car.forced_input = {}
		await shot("09_en_voiture_nausee_88")
		# 6. Le malheur.
		c.nausea = 99.9
		car.forced_input = {"move": Vector2(0, 1), "jump": true}
		await frames(30)
		car.forced_input = {}
		await frames(10)
		w.after.interact(1)          # on descend voir la flaque
		await frames(10)
		var pud: Node3D = null
		for ch in c.get_children():
			if str(ch.name).begins_with("Flaque"):
				pud = ch
		var cam_p: Camera3D = null
		if pud:
			stand_near(w, me, pud.global_position, pud.global_position + clear_dir(w, pud.global_position, 3.0, 1.0) * 3.0, 1.6)
			await frames(5)
			cam_p = close_cam(pud.global_position, clear_dir(w, pud.global_position, 4.0, 2.5, (me.global_position - pud.global_position).rotated(Vector3.UP, 0.9)), 3.6, 2.6)
		await frames(15)
		await shot("10_bleuargh_flaque")
		if cam_p:
			cam_p.queue_free()
	# 7. Réussite : le trophée devant la maison.
	me.global_position = w.find_free_spawn(npc + face * 2.0)
	await frames(3)
	w.annexes.interact(1)
	await frames(3)
	me.global_position = w.find_free_spawn(home + (npc - home).normalized() * 1.0)
	for f in 20:
		await process_frame
	var tr: Vector3 = c._trophy.global_position
	var mf: Dictionary = c.data.maison
	var out := Vector3(-sin(float(mf.yaw)), 0, -cos(float(mf.yaw)))
	me.global_position = w.find_free_spawn(tr + out * 3.0)
	me.facing = atan2(-(tr.x - me.global_position.x), -(tr.z - me.global_position.z))
	await frames(5)
	var cam_t := close_cam(tr + Vector3(0, 0.5, 0), clear_dir(w, tr, 5.0, 1.6, out.rotated(Vector3.UP, 0.7)), 4.8, 1.4)
	await frames(30)
	await shot("11_trophee_devant_la_maison")
	cam_t.queue_free()
	var cam2 := close_cam(tr, clear_dir(w, tr, 1.8, 0.9, out + Vector3(0.3, 0, 0)), 1.6, 0.9)
	await frames(15)
	await shot("12_trophee_gros_plan")
	cam2.queue_free()
	w.queue_free()
	await frames(5)
	# 8. Grande carte : aucune bouteille, même à 10 de la fin ; 9. menu pause.
	progress.data = progress.fresh()
	progress.annexes = {}
	w = await _open("m03")
	c = w.annexes.calva
	for i in 90:
		c.collect(i * 100 / 90)
	await frames(10)
	var hud = hud_of(w)
	if hud:
		hud._bigmap.visible = true
		hud._bigmap.reset_view()
		await frames(15)
		await shot("13_grande_carte_sans_bouteilles")
		hud._bigmap.visible = false
		hud._toggle_pause()
		await frames(15)
		await shot("14_menu_pause_annexes")
	root.get_node("Net").leave()
	quit(0)
