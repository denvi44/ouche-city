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
	# on rend la voiture à la mission suivante : on la gare près du rendez-vous, on part, elle est là au chargement
	var af = w.after
	var net = root.get_node("Net")
	af.car.global_position = af.rdv + Vector3(8, 0.5, 0)
	var want: Vector3 = af.car.global_position
	var snap: Dictionary = af.snapshot_vehicle()
	check(not snap.is_empty(), "m03 : voiture mémorisée au rendez-vous")
	await _close(w)
	var AM = load("res://scripts/world/after_mission.gd")          # pas de référence directe à la classe : elle ne compile pas avant les autoloads en mode -s
	AM.carried = snap
	w = await _open("m04")
	for f in 5:
		await physics_frame
	var back = w.after.car
	check(back != null and is_instance_valid(back), "m04 : la voiture est rendue après le changement de mission")
	check(back != null and Vector2(back.global_position.x - want.x, back.global_position.z - want.z).length() < 5.0, "m04 : elle est restée où on l'avait laissée")
	check(AM.carried.is_empty(), "m04 : mémoire vidée après usage")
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
	check(g.flying and g.global_position.y > ground + 6.0, "m08 : décollage à %.1f m du sol (départ %.1f)" % [g.global_position.y - ground, y0])
	var alt0: float = g.fly_alt
	g.bot_input = func(_d): return {"move": Vector2(0.6, 0), "yaw": 0.0, "jump": true, "sprint": false}
	for f in 120:
		await physics_frame
	check(g.fly_alt > alt0 + 8.0 and g.model.climb > 0.5, "m08 : saut maintenu = monter (%.1f → %.1f m)" % [alt0, g.fly_alt])
	var f0: float = g.facing
	g.bot_input = func(_d): return {"move": Vector2(0.6, 0), "yaw": 0.0, "jump": false, "sprint": false}
	for f in 60:
		await physics_frame
	check(absf(angle_difference(f0, g.facing)) > 0.3, "m08 : gauche/droite = tourner (%.2f rad)" % angle_difference(f0, g.facing))
	check(g.model._span_l.visible and not g.model._fold_l.visible, "m08 : ailes déployées en vol")
	var r1: float = g.model._span_l.rotation.z
	await physics_frame
	await process_frame
	await process_frame
	check(absf(g.model._span_l.rotation.z - r1) > 0.01, "m08 : les ailes battent")
	g.bot_input = func(_d): return {"move": Vector2.ZERO, "yaw": 0.0, "jump": false, "sprint": true}
	for f in 600:
		await physics_frame
		if not g.flying:
			break
	g.bot_input = Callable()
	for f in 60:
		await physics_frame
	ground = w.builder.height_at(g.global_position.x, g.global_position.z)
	check(not g.flying and absf(g.global_position.y - ground) < 3.0, "m08 : course maintenue = descendre jusqu'au sol, elle se pose (%.1f m du sol)" % (g.global_position.y - ground))
	check(not g.model._span_l.visible, "m08 : ailes repliées au sol")
	w.after.interact(1)
	check(g.flying, "m08 : E redécolle")
	w.after.interact(1)
	check(not g.flying, "m08 : E se pose")
	await _close(w)
	root.get_node("Net").leave()
	print("--- after_mission_audit : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(1 if fails > 0 else 0)
