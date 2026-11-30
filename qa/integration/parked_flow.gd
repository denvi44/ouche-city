extends SceneTree
## Véhicules garés : ils existent, on monte dans un véhicule vide, on roule, on descend ; un véhicule occupé reste interdit.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/parked_flow.gd
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> bool:
	print("  ok  " if cond else "ÉCHEC ", label)
	if not cond:
		fails += 1
	return cond


func _run() -> void:
	create_timer(300.0).timeout.connect(func(): printerr("ÉCHEC délai"); quit(2))
	var world = load(WORLD).instantiate()
	root.add_child(world)
	for i in 90:
		await physics_frame
	var pv = world.parked
	var kinds := {}
	for v in pv.rides:
		kinds[v.kind] = int(kinds.get(v.kind, 0)) + 1
	check(pv.rides.size() >= 6, "véhicules garés en ville : %d %s" % [pv.rides.size(), kinds])
	check(kinds.has("voiture") and kinds.has("velo") and kinds.has("moto"), "voitures, vélos et mobylettes")
	var ok_ground := true
	for v in pv.rides:
		ok_ground = ok_ground and absf(v.global_position.y - world.builder.height_at(v.global_position.x, v.global_position.z)) < 1.5
	check(ok_ground, "posés au sol")
	print("joueurs ", world.players_root.get_children())
	var pl = world.players_root.get_node_or_null("1")
	var v = pv.rides[0]
	pl.global_position = v.global_position + v.global_transform.basis.x * 2.0
	await physics_frame
	var r: Dictionary = pv.resolve(1, pl.global_position)
	check(str(r.get("kind", "")) == "ride_enter", "à côté d'un véhicule vide : « %s »" % str(r.get("label", "")))
	pv._interact(1)
	await physics_frame
	check(v.driver == 1 and pl.is_driving() and pl.vehicle == v, "monté dans %s" % v.vehicle_name)
	var start: Vector3 = v.global_position
	v.forced_input = {"move": Vector2(0, -1), "jump": false}
	for i in 120:
		await physics_frame
	check(v.global_position.distance_to(start) > 5.0, "il roule (%.0f m)" % v.global_position.distance_to(start))
	v.forced_input = {}
	check(str(pv.resolve(1, pl.global_position).get("kind", "")) == "ride_exit", "descendre possible")
	pv._interact(1)
	await physics_frame
	check(v.driver == 0 and not pl.is_driving(), "descendu")
	# Occupé : un autre conducteur (pair 99) est dedans, le joueur ne peut pas le lui prendre.
	pv._set_driver(1, 99)
	var v2 = pv.rides[1]
	pl.global_position = v2.global_position + v2.global_transform.basis.x * 1.5
	await physics_frame
	check(str(pv.resolve(1, pl.global_position).get("kind", "")) == "none", "véhicule occupé : pas de vol")
	pv._interact(1)
	check(v2.driver == 99, "le conducteur reste au volant")
	print("--- parked_flow : %s" % ("OK" if fails == 0 else "%d ÉCHEC(S)" % fails))
	quit(1 if fails > 0 else 0)
