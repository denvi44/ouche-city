extends SceneTree
## Enquête de la Cindy (m20) : désigner la bonne coupable (Mémé Odette) doit gagner l'étape, mais seulement une fois assez d'indices réunis.
## Rejoue une partie gagnante « raccourcie » : accusation trop tôt (message, ni erreur ni victoire), puis cinq indices, puis l'accusation qui boucle l'enquête.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/m20_flow.gd -- --mission=m20 --no-companions
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0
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


func place(x: float, z: float) -> void:
	player.global_position = Vector3(x, mission.ground_y(Vector3(x, 0, z)) + 0.6, z)
	player.velocity = Vector3.ZERO


## Le joueur se place sur l'étendoir, l'examine (E) et rend son verdict.
func judge(e: Dictionary, guilty: bool) -> void:
	place(float(e.x), float(e.z))
	mission.interact(1)
	await frames(2)
	mission._verdict(1, guilty)
	await frames(2)


func _run() -> void:
	create_timer(300.0).timeout.connect(func(): printerr("ÉCHEC délai dépassé"); quit(2))
	world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(90)
	mission = world.mission
	player = world.players_root.get_node_or_null("1")
	if not check(mission != null and str(mission.mission_id).begins_with("m20_") and player != null, "mission m20 chargée"):
		quit(1)
		return
	var odette := {}
	var autres := []
	for e in mission.data.ents:
		if str(e.k) == "item" and bool(e.get("guilty", false)):
			odette = e
		elif str(e.k) == "item":
			autres.append(e)
	check(not odette.is_empty() and autres.size() == 7, "Odette et sept autres étendoirs présents")
	var sp: Vector3 = mission.spawn_hint()
	var dist := Vector2(float(odette.x) - sp.x, float(odette.z) - sp.z).length()
	check(dist > 110.0, "l'étendoir d'Odette est loin du départ (%.0f m)" % dist)
	# 1. Accusation trop tôt : ni victoire, ni erreur, un message clair, et Odette reste à examiner.
	var m0 := int(mission.data.mist)
	await judge(odette, true)
	check(mission.step == "indices" and int(mission.data.mist) == m0, "accusation prématurée : pas de victoire, pas d'erreur")
	check(not mission._ent(int(odette.id)).is_empty(), "Odette reste à accuser quand on aura plus d'indices")
	var logs := " ".join(mission.messages)
	check("encore 5 indice" in logs, "un message dit combien d'indices manquent")
	# 2. Cinq indices examinés correctement.
	for i in 5:
		await judge(autres[i], false)
	check(int(mission.data.count) == 5 and int(mission.data.mist) == m0, "cinq innocents désignés sans erreur")
	# 3. Bonne accusation : l'étape suivante s'ouvre, même s'il reste deux indices non examinés.
	await judge(odette, true)
	await frames(10)
	check(mission.step == "vers_odette", "Odette désignée coupable : l'enquête avance vers la révélation (étape %s)" % mission.step)
	print("--- m20 victoire : %s" % ("OK" if fails == 0 else "%d ÉCHEC(S)" % fails))
	quit(0 if fails == 0 else 1)
