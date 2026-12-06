extends SceneTree
## Test d'intégration de la mission 24 « Ta mère la caissière » (solo headless, sans compagnons) : le magasin est plein de clients ; les honnêtes font la queue,
## paient et sortent ; les voleurs empochent un fromage puis filent à la porte sans passer en caisse ; seul un voleur qui a empoché se fait alerter.
## Cas 1 : la foule est là dès le début de l'étape et la file existe. Cas 2 : alerter un client honnête ou un futur voleur = une erreur (une seule par pause).
## Cas 3 : le joueur ne fait rien : les clients paient et sortent sans faute, les voleurs empochent d'abord (loot) puis sortent sans payer (passages) jusqu'à l'échec.
## Cas 4 : le joueur alerte chaque voleur dès qu'il a empoché : étape gagnée sans erreur.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/m24_flow.gd -- --mission=m24 --no-companions
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var G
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


func boot() -> bool:
	world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(90)
	mission = world.mission
	player = world.players_root.get_node_or_null("1")
	return mission != null and player != null and str(mission.mission_id).begins_with("m24_")


func pests(role := "") -> Array:
	var out := []
	for e in mission.data.ents:
		if str(e.k) == "pest" and (role == "" or str(e.get("role", "")) == role):
			out.append(e)
	return out


## Passe à l'étape « vol » et rend la main au joueur loin de la foule.
func to_vol() -> void:
	mission._stage_done()
	await frames(3)
	place(mission.spawn_hint().x, mission.spawn_hint().z)


func _run() -> void:
	G = load("res://scripts/world/missions/mission_generic.gd")
	create_timer(800.0).timeout.connect(func(): printerr("ÉCHEC délai dépassé"); quit(2))
	# --- Fonctions pures -------------------------------------------------------------------------------------------------------------
	check(G.shopper_verdict("honest", false) == "honest" and G.shopper_verdict("honest", true) == "honest", "verdict : un client honnête reste honnête")
	check(G.shopper_verdict("thief", false) == "early", "verdict : un voleur qui n'a rien pris n'est pas alertable")
	check(G.shopper_verdict("thief", true) == "thief", "verdict : un voleur qui a empoché est alertable")
	check(G.queue_pos([], 5) == 0 and G.queue_pos([3, 7], 5) == 1 and G.queue_pos([1, 2, 3], 9) == 3, "file : le rang est le nombre de clients arrivés avant")
	# --- Cas 1 : la foule est là, la file existe ---------------------------------------------------------------------------------------
	if not check(await boot(), "monde de la mission 24 : mission et joueur présents"):
		quit(1)
		return
	await frames(10)
	check(mission.step == "caisse" and pests().size() >= 5, "étape caisse : déjà %d clients dans le magasin" % pests().size())
	check(str(mission._stage().kind) == "rhythm" and mission.resolve(1, player.global_position).get("kind", "") != "repel", "pendant le scan, E ne sert pas à alerter")
	await to_vol()
	await frames(5)
	var crowd := pests("honest")
	check(crowd.size() >= 6, "étape vol : la foule est là dès le début (%d clients honnêtes)" % crowd.size())
	check(pests("thief").is_empty(), "pas de voleur avant 5 s")
	var queued := 0
	for e in crowd:
		if e.has("qid"):
			queued += 1
	check(queued >= 2, "des clients font déjà la queue à la caisse (%d)" % queued)
	await frames(30)
	var sunk := 0
	var checked := 0
	var space = world.get_world_3d().direct_space_state
	for id in mission._ent_nodes:
		var n: Node3D = mission._ent_nodes[id]
		if not n.visible or n.get_node_or_null("Panier") == null:
			continue
		var q := PhysicsRayQueryParameters3D.create(n.global_position + Vector3(0, 1.0, 0), n.global_position - Vector3(0, 2.0, 0), 1)
		var h = space.intersect_ray(q)
		checked += 1
		if not h.is_empty() and h.position.y > n.global_position.y + 0.06:
			sunk += 1
			printerr("  client enfoncé de ", snappedf(h.position.y - n.global_position.y, 0.01), " m")
	check(checked >= 6 and sunk == 0, "les clients marchent sur le plancher, pas dedans (%d vérifiés, %d enfoncés)" % [checked, sunk])
	# --- Cas 2 : fausses alertes -----------------------------------------------------------------------------------------------------
	var victim: Dictionary = crowd[0]
	place(float(victim.x) + 0.8, float(victim.z))
	check(str(mission.resolve(1, player.global_position).get("kind", "")) == "repel", "près d'un client, le HUD propose d'alerter")
	var m0 := int(mission.data.mist)
	var h0 := int(mission.data.hits)
	mission.interact(1)
	check(int(mission.data.mist) == m0 + 1 and int(mission.data.hits) == h0, "alerter un client honnête : une erreur, pas un voleur arrêté")
	mission.interact(1)
	check(int(mission.data.mist) == m0 + 1, "pas de seconde erreur pour le même client pendant la pause")
	check(pests("honest").size() >= crowd.size() - 1, "le client alerté à tort n'est pas emmené")
	world.queue_free()
	await frames(5)
	# --- Cas 3 : le joueur ne fait rien ----------------------------------------------------------------------------------------------
	check(await boot(), "second monde")
	await to_vol()
	var paid := {}
	var looted := {}
	var thief_ids := {}
	var guard := 0
	var early_leak := false
	var behind := 0
	var poi: Dictionary = mission.poi("supermarche")
	var orig := Vector2(float(poi.position[0]), float(poi.position[1]))
	var fac := float(poi.get("facing", 0.0))
	var max_thieves := 0
	var marked := false
	while mission.step == "vol" and guard < 14000:
		guard += 1
		place(mission.spawn_hint().x, mission.spawn_hint().z)          # au fond, derrière la caisse : personne n'est alerté
		for e in mission.data.ents:
			if str(e.k) != "pest":
				continue
			var lv := Basis(Vector3.UP, -fac) * Vector3(float(e.x) - orig.x, 0, float(e.z) - orig.y)
			if lv.x > 3.0 and lv.x < 10.2 and lv.z > 6.3 and lv.z < 8.4:          # côté caissière, derrière les deux comptoirs
				behind += 1
			if bool(e.get("paid", false)):
				paid[int(e.id)] = true
			if bool(e.get("loot", false)):
				looted[int(e.id)] = true
			if str(e.get("role", "")) == "thief":
				thief_ids[int(e.id)] = true
		if guard % 6 == 0:
			var alive := pests("thief").size()
			max_thieves = maxi(max_thieves, alive)
			if not looted.is_empty() and not marked:
				for m in mission.hud_markers():
					if str(m.label) == "Part sans payer !":
						marked = true
			mission.hud_lines()
			mission.hud_gauges()
			mission.hud_markers()
		await frames(1)
	check(paid.size() >= 6, "des clients passent en caisse et paient (%d avant l échec)" % paid.size())
	check(thief_ids.size() >= 3 and looted.size() == thief_ids.size(), "tous les voleurs empochent avant de filer (%d / %d)" % [looted.size(), thief_ids.size()])
	check(mission.step == "failed" and int(mission.data.leaks) > 2, "sans aucune alerte : trop de passages, mission ratée (%d passages)" % int(mission.data.leaks))
	check(int(mission.data.leaks) <= thief_ids.size(), "seuls les voleurs comptent comme passages (%d passages, %d voleurs)" % [int(mission.data.leaks), thief_ids.size()])
	check(behind == 0, "aucun client ne passe derrière les caisses (%d relevés derrière les comptoirs)" % behind)
	check(int(mission.data.mist) == 0, "aucune erreur sans aucune alerte")
	check(max_thieves <= 2, "jamais plus de deux voleurs en même temps (%d)" % max_thieves)
	check(marked, "un voleur qui a empoché est signalé par une balise « Part sans payer ! »")
	check(str(mission.gp.stages[1].intro_log).contains("appuyez sur E"), "la consigne dit quoi faire (E) dès le début de l'étape")
	world.queue_free()
	await frames(5)
	# --- Cas 4 : le joueur alerte chaque voleur qui a empoché ---------------------------------------------------------------------
	check(await boot(), "troisième monde")
	await to_vol()
	guard = 0
	while mission.step == "vol" and guard < 14000:
		guard += 1
		var target := {}
		for e in pests("thief"):
			if bool(e.get("loot", false)):
				target = e
				break
		if target.is_empty():
			place(mission.spawn_hint().x, mission.spawn_hint().z)
		else:
			place(float(target.x) + 0.8, float(target.z))
			mission.interact(1)
		await frames(1)
	check(mission.step == "done" and mission.result == "win", "voleurs alertés dès qu'ils empochent : mission réussie (étape %s, %.0f s)" % [mission.step, float(mission.data.used)])
	check(int(mission.data.mist) == 0, "aucune erreur")
	check(mission.medal == "gold", "médaille : %s" % mission.medal)
	print("--- m24 : %s" % ("OK" if fails == 0 else "%d ÉCHEC(S)" % fails))
	quit(0 if fails == 0 else 1)
