extends SceneTree
## Mission 25 « Savonnette les Bains » : le but doit être lisible à chaque phase (retour du 06/12 : « on ne sait pas quoi faire, un décompte se fait sans comprendre »).
## Vérifie la consigne affichée (objectif HUD) en phase d'attente, pendant le décompte de départ, pendant la poussée, puis pendant la descente chronométrée,
## et qu'aucune jauge « Temps » ne se vide pendant la poussée (rythme sans chrono).
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/m25_consigne.gd -- --no-companions
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0
var world
var mission
var player


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func has_gauge(id: String) -> bool:
	for g in mission.hud_gauges():
		if str(g.get("id", "")) == id:
			return true
	return false


func _run() -> void:
	create_timer(300.0).timeout.connect(func(): printerr("ÉCHEC délai dépassé"); quit(2))
	root.get_node("Net").mission_id = "m25"
	world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(90)
	mission = world.mission
	player = world.players_root.get_node("1")
	check(mission != null and mission.step == "poussee", "mission 25 démarrée à la poussée")
	# 1. Attente : le joueur est loin de la caisse, la consigne dit où aller et pourquoi.
	var g: Array = mission.data.goal
	mission.data.beat["w"] = true
	mission.data.beat["t"] = -5.0
	player.global_position = Vector3(float(g[0]) + 60.0, mission.ground_y(Vector3(float(g[0]) + 60.0, 0, float(g[1]))) + 0.6, float(g[1]))
	await frames(10)
	check(bool(mission.data.beat.w), "attente : le tempo ne démarre pas tant qu'on n'est pas à la caisse")
	var o: String = mission.objective()
	print("  attente : ", o)
	check(o.contains("caisse") and o.contains("balise"), "attente : on dit d'aller à la caisse (balise jaune)")
	check(not has_gauge("temps"), "attente : aucune jauge « Temps » (rythme sans chrono)")
	# 2. On arrive : décompte de départ explicite.
	player.global_position = Vector3(float(g[0]), mission.ground_y(Vector3(float(g[0]), 0, float(g[1]))) + 0.6, float(g[1]))
	await frames(12)
	o = mission.objective()
	print("  décompte : ", o)
	check(float(mission.data.beat.t) < 0.0 and o.contains("Départ dans 5") and o.contains("TOP") and o.contains("E"), "décompte : « Départ dans N… » + quoi faire (E à chaque TOP)")
	check(not o.contains("{n}"), "décompte : le nombre de secondes est substitué")
	# 3. Poussée : on voit le score à atteindre.
	await frames(400)
	o = mission.objective()
	print("  poussée : ", o)
	check(float(mission.data.beat.t) > 0.0 and o.contains("TOP") and o.contains("/%d" % int(mission.data.need)), "poussée : consigne + score à atteindre")
	check(not has_gauge("temps") and has_gauge("rythme"), "poussée : jauge Tempo oui, jauge Temps non")
	# 4. Descente : le chrono est annoncé avec son but.
	mission._stage_done()
	await frames(10)
	o = mission.objective()
	print("  descente : ", o)
	check(mission.step == "descente" and o.contains("étang") and o.contains("portes") and o.contains("chrono"), "descente : but (étang), portes jaunes et chrono expliqués")
	check(has_gauge("temps"), "descente : la jauge Temps est bien là (chrono réel)")
	check(float(mission.data.t_total) == 50.0, "descente : 50 s")
	# 5. Piste de paille : bottes de chaque côté, et S freine sans jamais faire marche arrière.
	var piste: Node = world.get_node_or_null("BonusDecor/PistePaille")
	check(piste != null and int(piste.get_meta("bales", 0)) > 150, "piste de paille posée (%d bottes)" % (int(piste.get_meta("bales", 0)) if piste else 0))
	var v = mission.van
	mission._eject_driver()
	v.speed = 6.0
	for i in 20:
		v.simulate({"move": Vector2(0, 1), "jump": false}, 1.0 / 60.0)
	check(v.speed < 6.0 and v.speed >= 0.0, "S freine (%.1f m/s)" % v.speed)
	for i in 240:
		v.simulate({"move": Vector2(0, 1), "jump": false}, 1.0 / 60.0)
	check(v.speed >= 0.0, "S maintenu à l'arrêt : pas de marche arrière (%.2f m/s)" % v.speed)
	print("--- m25 consigne : %s" % ("OK" if fails == 0 else "%d ÉCHEC(S)" % fails))
	quit(0 if fails == 0 else 1)
