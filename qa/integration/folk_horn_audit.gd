extends SceneTree
## Commerçants du décor jamais sur la chaussée, et klaxon (touche H) au volant d'un véhicule garé comme de la camionnette.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/folk_horn_audit.gd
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
	var net = root.get_node("Net")
	net.leave()
	net.mission_id = "m01"
	net.host_solo()
	var w = load(WORLD).instantiate()
	root.add_child(w)
	for i in 60:
		await physics_frame
	var folk = load("res://scripts/world/trade_folk.gd").new()
	w.add_child(folk)
	folk.setup(w, w.builder, (CityBuilder.read_json("res://assets/city/poi.json") as Dictionary).get("pois", []))
	var bad: Array = []
	for s in folk.spots:
		var g := TradeFolk.road_gap(w.builder.road_lines, Vector2(s.pos.x, s.pos.z))
		if g < 0.3:
			bad.append("%s %.1f m" % [s.trade, g])
	check(not folk.spots.is_empty() and bad.is_empty(), "%d commerçants, aucun sur la chaussée : %s" % [folk.spots.size(), str(bad.slice(0, 10))])
	# Klaxon au volant d'un véhicule garé.
	var pv = w.parked
	var pl = w.players_root.get_node("1")
	var v = pv.rides[0]
	pl.global_position = v.global_position + v.global_transform.basis.x * 2.0
	await physics_frame
	pv._interact(1)
	await physics_frame
	check(v.driver == 1, "au volant d'un véhicule garé")
	var ev := InputEventAction.new()
	ev.action = "horn"
	ev.pressed = true
	w._unhandled_input(ev)
	await physics_frame
	check(pv._horn_t > 0.0, "H au volant d'un véhicule garé : le klaxon part")
	check(pv.horn_sound_for("voiture") == "klaxon" and pv.horn_sound_for("velo") == "beep", "voiture = klaxon, vélo = timbre")
	w.queue_free()
	print("FIN, échecs : ", fails)
	quit(1 if fails > 0 else 0)
