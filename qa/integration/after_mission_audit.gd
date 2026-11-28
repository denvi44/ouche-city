extends SceneTree
## Balade d'après mission (solo) : on monte dans le véhicule de la mission (m01) ou dans la voiture garée (missions à pied), on roule,
## on descend ; l'oie (m08) s'envole avec E, suit le relief en vol et se pose ; finir la mission sur le rendez-vous ne lance rien tout seul (E).
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/after_mission_audit.gd
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func _initialize() -> void:
	_run.call_deferred()


func _open(key: String):
	var net = root.get_node("Net")
	net.leave()
	net.mission_id = key
	net.host_solo()
	var world = load(WORLD).instantiate()
	root.add_child(world)
	for f in 60:
		await physics_frame
	world.mission.step = "done"
	for f in 240:
		await physics_frame
		if world.after.active:
			break
	check(world.after.active, "%s : balade ouverte" % key)
	return world


func _close(world) -> void:
	world.queue_free()
	for f in 3:
		await physics_frame


func _drive(world, key: String) -> void:
	var after = world.after
	var me = after.local_player()
	var v = after._vehicle()
	check(v != null, "%s : véhicule disponible (%s)" % [key, v.name if v else "aucun"])
	if v == null:
		return
	me.global_position = v.global_position + v.global_transform.basis.x * 2.2 + Vector3(0, 0.3, 0)
	await physics_frame
	var r: Dictionary = after.resolve(1, me.global_position)
	check(str(r.get("kind", "")) == "enter", "%s : invite « %s »" % [key, r.get("label", "—")])
	after.interact(1)
	check(me.is_driving(), "%s : au volant" % key)
	var from: Vector3 = v.global_position
	v.forced_input = {"move": Vector2(0, -1), "jump": false}
	for f in 120:
		await physics_frame
	v.forced_input = {"move": Vector2.ZERO, "jump": true}
	for f in 60:
		await physics_frame
	v.forced_input = {}
	var moved: float = from.distance_to(v.global_position)
	check(moved > 5.0, "%s : la voiture roule (%.1f m en 2 s)" % [key, moved])
	after.interact(1)
	await physics_frame
	check(not me.is_driving() and me.global_position.distance_to(v.global_position) < 6.0, "%s : on descend à côté" % key)


func _run() -> void:
	create_timer(600.0).timeout.connect(func(): printerr("ÉCHEC délai"); quit(2))
	# m01 : la camionnette de la mission reste à disposition
	var w = await _open("m01")
	await _drive(w, "m01")
	await _close(w)
	# m03 : à pied, une voiture est garée près du joueur
	w = await _open("m03")
	check(w.after.car != null, "m03 : voiture garée")
	await _drive(w, "m03")
	# fini sur le rendez-vous (m03 → m04, même départ) : pas de lancement automatique, E propose de commencer
	var me = w.after.local_player()
	me.global_position = w.after.rdv + Vector3(0, 1, 0)
	w.after._armed = false
	for f in 20:
		await physics_frame
	check(root.get_node("Net").mission_id == "m03", "m03 : rien ne se lance tout seul sur le rendez-vous")
	check(str(w.after.resolve(1, me.global_position).get("kind", "")) == "start", "m03 : E propose de commencer la mission 4")
	await _close(w)
	# m08 : l'oie vole
	w = await _open("m08")
	var g = w.after.local_player()
	check(g.avatar == "oie" and w.after.car == null, "m08 : oie, pas de voiture")
	check(str(w.after.resolve(1, g.global_position).get("kind", "")) == "fly", "m08 : E propose de s'envoler")
	w.after.interact(1)
	var y0: float = g.global_position.y
	for f in 180:
		await physics_frame
	var ground: float = w.builder.height_at(g.global_position.x, g.global_position.z)
	check(g.flying and g.global_position.y > ground + 8.0, "m08 : en vol à %.1f m du sol (départ %.1f)" % [g.global_position.y - ground, y0])
	w.after.interact(1)
	for f in 240:
		await physics_frame
	ground = w.builder.height_at(g.global_position.x, g.global_position.z)
	check(not g.flying and absf(g.global_position.y - ground) < 3.0, "m08 : posée (%.1f m du sol)" % (g.global_position.y - ground))
	await _close(w)
	root.get_node("Net").leave()
	print("--- after_mission_audit : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(1 if fails > 0 else 0)
