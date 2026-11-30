extends SceneTree
## Test d'intégration de la mission 21 « Kenavo again ! » (solo headless, sans compagnons) : deux barmans à la buvette du stade (Gégé = calva, un Breton = chouchen),
## les supporters boivent ce qu'on leur tend en premier ; le plus de supporters servis gagne. Cas 1 : le joueur sert tout. Cas 2 : il ne fait rien, le Breton gagne.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/m21_flow.gd -- --mission=m21 --no-companions
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0
var M21
var world
var mission
var player


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> bool:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)
	return cond


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func place(pos: Vector3) -> void:
	player.global_position = pos + Vector3(0, 0.6, 0)
	player.velocity = Vector3.ZERO


func boot() -> bool:
	world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(90)
	mission = world.mission
	player = world.players_root.get_node_or_null("1")
	return mission != null and mission.get_script() == M21 and player != null


func fetch_and_serve(i: int) -> void:
	place(mission.local_to_world(M21.CALVA_L))
	await frames(2)
	mission.interact(1)
	await frames(2)
	place(mission.local_to_world(mission.slot_local(i) - Vector3(0, 0, 2.7)))
	await frames(2)
	mission.interact(1)
	await frames(2)


func _run() -> void:
	M21 = load("res://scripts/world/missions/mission_m21.gd")
	create_timer(500.0).timeout.connect(func(): printerr("ÉCHEC délai dépassé"); quit(2))
	if not check(await boot(), "monde de la mission 21 : mission, stade et joueur présents"):
		quit(1)
		return
	check(mission.step == "buvette" and mission.started, "mission démarrée à l'étape « buvette »")
	check(world.find_child("BartenderBreton", true, false) != null, "le barman breton est dans la buvette")
	check(world.find_child("Fut_calva", true, false) != null and world.find_child("Fut_chouchen", true, false) != null, "deux fûts : calva (Gégé) et chouchen (Breton)")
	var dc: float = mission.local_to_world(M21.CALVA_L).distance_to(mission.local_to_world(M21.CHOUCHEN_L))
	check(dc > 7.0 and M21.CALVA_L.z < CityBuilder.STADE_BUVETTE.z and M21.CHOUCHEN_L.z < CityBuilder.STADE_BUVETTE.z, "les fûts sont aux deux bouts du bar, DANS la buvette (%.1f m)" % dc)
	check(player.global_position.distance_to(mission.local_to_world(mission.counter_local())) < 8.0, "le joueur démarre derrière le comptoir")
	# Pas de gobelet : rien à servir
	for i in 60:
		mission._server_tick(0.5)
		if not (mission.data.slots[0] as Dictionary).is_empty() or not (mission.data.slots[1] as Dictionary).is_empty():
			break
	var first := 0 if not (mission.data.slots[0] as Dictionary).is_empty() else 1
	check(not (mission.data.slots[first] as Dictionary).is_empty(), "un supporter arrive au comptoir")
	place(mission.local_to_world(mission.slot_local(first) - Vector3(0, 0, 2.7)))
	await frames(2)
	mission.interact(1)
	check(int(mission.data.g) == 0 and not (mission.data.slots[first] as Dictionary).is_empty(), "sans gobelet, on ne sert pas")
	# Le Breton sert un client si on ne bouge pas
	for i in 200:
		mission._server_tick(0.5)
		if int(mission.data.b) > 0:
			break
	check(int(mission.data.b) >= 1, "le Breton sert tout seul un supporter (chouchen)")
	# Cas 1 : le joueur est le plus rapide
	var guard := 0
	while mission.step == "buvette" and guard < 900:
		guard += 1
		for i in (mission.data.slots as Array).size():
			if not (mission.data.slots[i] as Dictionary).is_empty():
				await fetch_and_serve(i)
		mission._server_tick(0.5)
		await frames(1)
	check(mission.step == "done" and mission.result == "win", "en servant vite, Gégé gagne (%d – %d)" % [int(mission.data.g), int(mission.data.b)])
	check(int(mission.data.g) > int(mission.data.b), "plus de calva que de chouchen servis")
	check(mission.medal != "", "une médaille est attribuée (%s)" % mission.medal)
	check(mission.result_text().contains("Calva"), "texte de fin : score affiché")
	world.queue_free()
	await frames(5)
	# Cas 2 : le joueur ne fait rien
	check(await boot(), "second monde")
	await frames(5)
	for i in 700:
		if mission.step != "buvette":
			break
		mission._server_tick(0.5)
	check(mission.step == "failed" and mission.result == "lose", "sans rien faire, le chouchen gagne (%d – %d)" % [int(mission.data.g), int(mission.data.b)])
	check(int(mission.data.b) >= 8, "le Breton a servi une bonne dizaine de supporters")
	world.queue_free()
	await frames(5)
	print("--- m21 : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(0 if fails == 0 else 1)
