extends SceneTree
## Joueur coincé : on sort de la buvette du stade (m17, m21) par un passage à chaque bout du comptoir, et la sortie de secours
## (« Me débloquer » / automatique) replace le joueur hors du décor, sur la route la plus proche.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/unstuck_audit.gd -- --mission=m21 --no-companions --save=/tmp/frouch_unstuck.json
var fails := 0
var wp: Array = []
var wi := 0
var pl


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> bool:
	print("  ok  " if cond else "ÉCHEC ", label)
	if not cond:
		fails += 1
	return cond


func steer(_d: float) -> Dictionary:
	if wi >= wp.size():
		return {"move": Vector2.ZERO, "yaw": 0.0, "jump": false, "sprint": false}
	var d: Vector3 = (wp[wi] as Vector3) - pl.global_position
	d.y = 0.0
	if d.length() < 0.5:
		wi += 1
	return {"move": Vector2(0, -1), "yaw": atan2(-d.x, -d.z), "jump": false, "sprint": false}


func _run() -> void:
	create_timer(240.0).timeout.connect(func(): printerr("ÉCHEC délai"); quit(2))
	var world = load("res://scenes/temoin_rue_sainte_foy.tscn").instantiate()
	root.add_child(world)
	for i in 120:
		await physics_frame
	var m = world.mission
	pl = world.players_root.get_node("1")
	var st: Node3D = world.find_children("Stade_*", "Node3D", true, false)[0]
	var spawn: Vector3 = pl.global_position
	m.finish(true)
	world.after.start()
	for side in [1.0, -1.0]:
		pl.global_position = spawn
		pl.velocity = Vector3.ZERO
		await physics_frame
		wp = [st.global_transform * Vector3(40.0 + 6.0 * side, 0, 46.3), st.global_transform * Vector3(40.0 + 6.0 * side, 0, 50.5), st.global_transform * Vector3(40.0 + 6.0 * side, 0, 55.0)]
		wi = 0
		pl.bot_input = steer
		for i in 60 * 8:
			await physics_frame
			if wi >= wp.size():
				break
		var loc: Vector3 = st.global_transform.affine_inverse() * pl.global_position
		check(wi >= wp.size() and loc.z > 52.0, "sortie de la buvette côté %s à pied (z local %.1f)" % ["droit" if side > 0 else "gauche", loc.z])
	pl.bot_input = Callable()
	# Sortie de secours depuis l'intérieur, derrière le comptoir.
	pl.global_position = spawn
	await physics_frame
	var spot: Vector3 = world.unstuck(1)
	await physics_frame
	var loc2: Vector3 = st.global_transform.affine_inverse() * spot
	var inside := absf(loc2.x - 40.0) < 7.2 and loc2.z > 42.0 and loc2.z < 49.0
	check(spot != Vector3.INF and not inside, "« Me débloquer » : replacé hors de la buvette (%s)" % spot.snapped(Vector3.ONE * 0.1))
	print("--- unstuck_audit : %s" % ("OK" if fails == 0 else "%d ÉCHEC(S)" % fails))
	quit(1 if fails > 0 else 0)
