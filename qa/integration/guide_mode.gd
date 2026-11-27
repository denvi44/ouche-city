extends SceneTree
## Pas de compagnons IA qui suivent le joueur par défaut (ils n'ont de sens que dans les dialogues de cinématique) : en solo, sans le réglage « compagnons qui aident »,
## aucun personnage IA n'apparaît dans la partie, quelle que soit la mission ; avec le réglage ils reviennent.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/guide_mode.gd
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0


func check(cond: bool, label: String) -> bool:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)
	return cond


func _initialize() -> void:
	_run.call_deferred()


func _ia(world) -> int:
	var n := 0
	for c in world.players_root.get_children():
		if c.peer_id < 0:
			n += 1
	return n


func _run() -> void:
	create_timer(400.0).timeout.connect(func(): printerr("ÉCHEC délai"); quit(2))
	var world = null
	for reglage in [false, true]:
		root.get_node("Settings").companions_help = reglage
		for m in ["m01", "m03", "m04"]:
			if world:
				world.queue_free()
				await physics_frame
				await physics_frame
			root.get_node("Net").mission_id = m
			world = load(WORLD).instantiate()
			root.add_child(world)
			for i in 80:
				await physics_frame
			var n := _ia(world)
			if reglage:
				check(n >= 2, "%s : avec le réglage, %d compagnons" % [m, n])
			else:
				check(n == 0, "%s : par défaut aucun compagnon ne suit le joueur (%d)" % [m, n])
	print("--- guide_mode : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(1 if fails > 0 else 0)
