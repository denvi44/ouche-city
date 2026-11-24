extends SceneTree
## Enchaînement des missions en solo : Entrée après une victoire lance la mission suivante (de la 1 à la 30), après un échec rejoue la même, sans repasser par le menu.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/chain_audit.gd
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


func _run() -> void:
	create_timer(300.0).timeout.connect(func(): printerr("ÉCHEC délai"); quit(2))
	var net = root.get_node("Net")
	for i in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 16, 17, 28, 29, 30]:       # 1 à 9 : scripts dédiés ; 10, 16, 17, 28, 29, 30 : moteur générique et mission 17 (stade)
		var key := "m%02d" % i
		net.leave()
		net.mission_id = key
		check(net.host_solo() == OK, "%s : serveur solo lancé" % key)
		var world = load(WORLD).instantiate()
		root.add_child(world)
		for f in 60:
			await physics_frame
		var hud = load("res://ui/hud.gd").new()          # absent en headless : on le crée pour tester sa logique
		world.add_child(hud)
		await physics_frame
		check(hud != null and world.mission != null, "%s : monde et interface présents" % key)
		world.mission.step = "done"
		var want := "m%02d" % (i + 1) if i < 30 else ""
		check(hud._next_key(world.mission) == want, "%s gagnée : suite = %s" % [key, want if want != "" else "aucune (dernière mission)"])
		world.mission.step = "failed"
		check(hud._next_key(world.mission) == key, "%s ratée : on rejoue %s" % [key, key])
		world.mission.step = "defend" if i == 9 else "parts"
		check(hud._next_key(world.mission) == "", "%s en cours : pas de raccourci" % key)
		if want != "":
			world.mission.step = "done"
			var ev := InputEventKey.new()
			ev.keycode = KEY_ENTER
			ev.pressed = true
			hud._unhandled_input(ev)
			for f in 10:
				await physics_frame
			check(net.mission_id == want, "%s : Entrée charge %s (mission_id = %s)" % [key, want, net.mission_id])
		world.queue_free()
		await physics_frame
	print("--- chain_audit : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(1 if fails > 0 else 0)
