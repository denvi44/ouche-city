extends SceneTree
## Test d'intégration de la mission 17 « Le Picogny FC » (en solo headless, sans compagnons) : préparation (ingrédients versés dans le fût), service à la buvette (choix des joueurs),
## seconde mi-temps, score, médaille ; puis les pièges : carton de l'arbitre (échec), joueur de l'AS Frouch servi par erreur.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/m17_flow.gd -- --mission=m17 --no-companions
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0
var M17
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
	return mission != null and mission.get_script() == M17 and player != null


func prep_done() -> void:
	for ing in M17.INGREDIENTS:
		place(mission.local_to_world(M17.CRATES_L[ing]))
		await frames(2)
		mission.interact(1)
		await frames(2)
		place(mission.local_to_world(mission.barrel_local()))
		await frames(2)
		mission.interact(1)
		await frames(2)


## Fait avancer le service d'une seconde à la fois jusqu'à ce que `cond` soit vraie (ou 400 s).
func tick_until(cond: Callable) -> void:
	for i in 400:
		if cond.call():
			return
		mission._server_tick(1.0)
		await frames(1)


func _run() -> void:
	M17 = load("res://scripts/world/missions/mission_m17.gd")
	create_timer(500.0).timeout.connect(func(): printerr("ÉCHEC délai dépassé"); quit(2))
	if not check(await boot(), "monde de la mission 17 : mission, stade et joueur présents"):
		quit(1)
		return
	check(world.find_child("Stade_stade_communal", true, false) != null, "le stade municipal est dans le monde")
	check(mission.get_node_or_null("../Stades") == null and mission._match != null and mission._match.home.size() == 11 and mission._match.away.size() == 11, "22 joueurs sur la pelouse (11 + 11)")
	check(mission.step == "prep" and mission.started, "mission démarrée à l'étape « prep »")
	check(player.global_position.distance_to(mission.spawn_hint()) < 12.0, "le joueur démarre près du stade (%.1f m)" % player.global_position.distance_to(mission.spawn_hint()))
	# --- Préparation -------------------------------------------------------------------------------------------------------------------------
	place(mission.local_to_world(M17.CRATES_L.prunes))
	await frames(2)
	check(mission.resolve(1, player.global_position).get("kind") == "take", "près des prunes : on peut les prendre")
	mission.interact(1)
	await frames(2)
	check((mission.data.carry as Dictionary).has(1) and player.carrying, "ingrédient pris : le joueur le porte")
	check(mission.resolve(1, player.global_position).get("kind") == "none", "loin du fût : « portez-le au fût »")
	place(mission.local_to_world(mission.barrel_local()))
	await frames(2)
	check(mission.resolve(1, player.global_position).get("kind") == "load", "au fût : on peut verser")
	mission.interact(1)
	await frames(2)
	check(int(mission.data.loaded) == 1 and float(mission.data.power) == 50.0 and not player.carrying, "premier ingrédient versé : breuvage à 50 %")
	for ing in ["calva", "sucre"]:
		place(mission.local_to_world(M17.CRATES_L[ing]))
		await frames(2)
		mission.interact(1)
		await frames(2)
		place(mission.local_to_world(mission.barrel_local()))
		await frames(2)
		mission.interact(1)
		await frames(2)
	await frames(10)
	check(float(mission.data.power) == 100.0 and mission.step == "service", "trois ingrédients : breuvage à 100 %, le service commence")
	# --- Service -----------------------------------------------------------------------------------------------------------------------------
	await tick_until(func(): return not (mission.data.slots[0] as Dictionary).is_empty() or not (mission.data.slots[1] as Dictionary).is_empty())
	var seen_asf := false
	var seen_pic := false
	var guard := 0
	while mission.step == "service" and guard < 600:
		guard += 1
		for i in 3:
			var s: Dictionary = mission.data.slots[i]
			if s.is_empty():
				continue
			if str(s.team) == "pic" or str(s.team) == "medic":
				place(mission.local_to_world(mission.slot_local(i)) + Vector3(0, 0, 0.8))
				await frames(1)
				var target: Dictionary = mission.resolve(1, player.global_position)
				if str(s.team) == "pic":
					seen_pic = seen_pic or str(target.get("label", "")).contains("Servir")
				mission.interact(1)
			elif str(s.team) == "asf":
				seen_asf = true
		mission._server_tick(1.0)
		await frames(1)
	check(seen_pic, "à la buvette : « Servir <nom> » est proposé pour un joueur du Picogny")
	check(seen_asf, "des joueurs de l'AS Frouch se présentent aussi (il faut les laisser passer)")
	await frames(10)
	check(mission.step == "scene" or mission.step == "done", "tous les joueurs sont passés : seconde mi-temps")
	check(int(mission.data.served_n) == 11 and bool(mission.data.gk), "11 joueurs du Picogny servis, gardien compris")
	check(int(mission.data.cards) == 0 and int(mission.data.asf_sick) == 0, "aucun carton, aucun joueur de l'AS Frouch servi")
	await frames(60)
	check(mission.step == "done" and mission.result == "win", "le match est renversé : mission réussie")
	check(mission.medal == "gold" and int(mission.data.final[0]) > int(mission.data.final[1]), "médaille d'or (score %s)" % str(mission.data.final))
	check(root.get_node("Progress").mission_state("m17_picogny_fc") == "done", "progression : mission 17 terminée")
	check(mission.result_text().contains("Picogny"), "texte de fin : score affiché")
	world.queue_free()
	await frames(5)
	# --- Piège : l'arbitre servi deux fois = échec --------------------------------------------------------------------------------------
	check(await boot(), "second monde")
	await prep_done()
	await frames(5)
	mission.data.slots[0] = {"id": 99, "team": "ref", "num": 0, "name": "L'arbitre", "ttl": 20.0}
	place(mission.local_to_world(mission.slot_local(0)) + Vector3(0, 0, 0.8))
	await frames(2)
	mission.interact(1)
	await frames(2)
	check(int(mission.data.cards) == 1 and mission.step == "service", "l'arbitre servi : carton jaune, la mission continue")
	mission.data.slots[0] = {"id": 98, "team": "ref", "num": 0, "name": "L'arbitre", "ttl": 20.0}
	mission.interact(1)
	await frames(5)
	check(mission.step == "failed" and mission.result == "lose", "deuxième carton : mission échouée")
	world.queue_free()
	await frames(5)
	# --- Piège : un joueur de l'AS Frouch servi ------------------------------------------------------------------------------------------
	check(await boot(), "troisième monde")
	await prep_done()
	await frames(5)
	mission.data.slots[1] = {"id": 97, "team": "asf", "num": 4, "name": "Bleu n°4", "ttl": 20.0}
	place(mission.local_to_world(mission.slot_local(1)) + Vector3(0, 0, 0.8))
	await frames(2)
	mission.interact(1)
	await frames(2)
	check(int(mission.data.asf_sick) == 1 and int(mission.data.served_n) == 0, "un joueur de l'AS Frouch servi : compté, aucun Picogny servi")
	world.queue_free()
	await frames(5)
	print("--- m17_flow : %s" % ("OK" if fails == 0 else "%d échec(s)" % fails))
	quit(1 if fails > 0 else 0)
