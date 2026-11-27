extends SceneTree
## Test d'intégration de la mission 17 « Le Picogny FC » (en solo headless, sans compagnons) : service au comptoir (allers-retours entre les trois fûts et le comptoir, breuvage commandé),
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


## Aller-retour complet : gobelet pris au fût `ing`, rapporté au comptoir devant la place `i`, service.
func fetch_and_serve(ing: String, i: int) -> void:
	place(mission.local_to_world(M17.FUTS_L[ing]))
	await frames(2)
	mission.interact(1)
	await frames(2)
	place(mission.local_to_world(mission.slot_local(i) - Vector3(0, 0, 2.7)))             # derrière le comptoir, face au client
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
	check(mission.step == "service" and mission.started, "mission démarrée directement à l'étape « service » (plus de préparation)")
	check(player.global_position.distance_to(mission.local_to_world(mission.counter_local())) < 8.0, "le joueur démarre au comptoir de la buvette (%.1f m)" % player.global_position.distance_to(mission.local_to_world(mission.counter_local())))
	for ing in M17.INGREDIENTS:
		var d: float = mission.local_to_world(M17.FUTS_L[ing]).distance_to(mission.local_to_world(mission.counter_local()))
		check(d > 3.0 and d < 8.0, "fût de %s à %.1f m du comptoir, dans la buvette" % [ing, d])
		check(abs(mission.local_to_world(M17.FUTS_L[ing]).y - mission.local_to_world(mission.counter_local()).y) < 0.5 and M17.FUTS_L[ing].z < CityBuilder.STADE_BUVETTE.z, "fût de %s : derrière le comptoir, dans le bar" % ing)
	# --- Gobelet : fût, comptoir ---------------------------------------------------------------------------------------------------------------
	place(mission.local_to_world(M17.FUTS_L.calva))
	await frames(2)
	check(mission.resolve(1, player.global_position).get("kind") == "take", "près d'un fût : on peut remplir un gobelet")
	mission.interact(1)
	await frames(2)
	check((mission.data.carry as Dictionary).get(1) == "calva" and player.carrying, "gobelet de calva en main")
	await tick_until(func(): return not (mission.data.slots[0] as Dictionary).is_empty() or not (mission.data.slots[1] as Dictionary).is_empty())
	var first := 0 if not (mission.data.slots[0] as Dictionary).is_empty() else 1
	var sl: Dictionary = mission.data.slots[first]
	check(str(sl.want) in M17.INGREDIENTS, "le client commande un breuvage (%s)" % str(sl.want))
	check(float(mission.data.power) == 25.0, "avant tout service : breuvage à 25 %")
	await frames(2)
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
				place(mission.local_to_world(mission.slot_local(i) - Vector3(0, 0, 2.7)))
				await frames(1)
				var target: Dictionary = mission.resolve(1, player.global_position)
				if str(s.team) == "pic":
					seen_pic = seen_pic or str(target.get("label", "")).contains("Servir") or str(target.get("label", "")).contains("gobelet")
				await fetch_and_serve(str(s.want), i)
			elif str(s.team) == "asf":
				seen_asf = true
		mission._server_tick(1.0)
		await frames(1)
	check(seen_pic, "au comptoir : « Servir <nom> » (ou « prenez un gobelet ») est proposé pour un joueur du Picogny")
	check(float(mission.data.power) == 100.0 or mission.step != "service", "les trois breuvages servis : 100 %")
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
	await frames(5)
	mission.data.slots[0] = {"id": 99, "team": "ref", "num": 0, "name": "L'arbitre", "ttl": 20.0, "want": "calva"}
	place(mission.local_to_world(mission.slot_local(0) - Vector3(0, 0, 2.7)))
	await frames(2)
	mission.interact(1)
	await frames(2)
	check(int(mission.data.cards) == 0 and not (mission.data.slots[0] as Dictionary).is_empty(), "sans gobelet, on ne peut pas servir (même l'arbitre)")
	(mission.data.carry as Dictionary)[1] = "calva"
	mission.interact(1)
	await frames(2)
	check(int(mission.data.cards) == 1 and mission.step == "service", "l'arbitre servi : carton jaune, la mission continue")
	mission.data.slots[0] = {"id": 98, "team": "ref", "num": 0, "name": "L'arbitre", "ttl": 20.0, "want": "calva"}
	(mission.data.carry as Dictionary)[1] = "calva"
	mission.interact(1)
	await frames(5)
	check(mission.step == "failed" and mission.result == "lose", "deuxième carton : mission échouée")
	world.queue_free()
	await frames(5)
	# --- Piège : mauvais breuvage ----------------------------------------------------------------------------------------------------------
	check(await boot(), "quatrième monde")
	await frames(5)
	mission.data.slots[2] = {"id": 96, "team": "pic", "num": 5, "name": "Rouge n°5", "ttl": 20.0, "want": "prunes"}
	(mission.data.carry as Dictionary)[1] = "sucre"
	place(mission.local_to_world(mission.slot_local(2) - Vector3(0, 0, 2.7)))
	await frames(2)
	mission.interact(1)
	await frames(2)
	check(int(mission.data.served_n) == 0 and not bool(mission.data.served[4]) and (mission.data.carry as Dictionary).has(1), "mauvais breuvage : refusé, le gobelet reste en main")
	world.queue_free()
	await frames(5)
	# --- Piège : un joueur de l'AS Frouch servi ------------------------------------------------------------------------------------------
	check(await boot(), "troisième monde")
	await frames(5)
	mission.data.slots[1] = {"id": 97, "team": "asf", "num": 4, "name": "Bleu n°4", "ttl": 20.0, "want": "sucre"}
	(mission.data.carry as Dictionary)[1] = "sucre"
	place(mission.local_to_world(mission.slot_local(1) - Vector3(0, 0, 2.7)))
	await frames(2)
	mission.interact(1)
	await frames(2)
	check(int(mission.data.asf_sick) == 1 and int(mission.data.served_n) == 0, "un joueur de l'AS Frouch servi : compté, aucun Picogny servi")
	world.queue_free()
	await frames(5)
	print("--- m17_flow : %s" % ("OK" if fails == 0 else "%d échec(s)" % fails))
	quit(1 if fails > 0 else 0)
