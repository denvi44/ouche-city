extends SceneTree
## Test d'intégration de la mission 24 « Ta mère la caissière » (solo headless, sans compagnons) : le magasin est plein de clients ; les honnêtes font la queue, paient et
## sortent (jamais derrière les caisses) ; les voleurs empochent un camembert puis filent à la porte sans passer en caisse. On ne scanne rien et on n'alerte plus à la main :
## on VISE un voleur qui a empoché, sa jauge de flair se remplit, pleine la gendarmerie l'arrête. Aucune erreur possible sur un client honnête.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/m24_flow.gd -- --mission=m24 --no-companions
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var G
var fails := 0
var world
var mission
var player
var test_yaw := 0.0          # cap de la caméra du joueur testeur (envoyé au serveur par bot_input)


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


## Tourne la caméra (et le cap envoyé au serveur) vers un point du plan.
func face(x: float, z: float) -> void:
	var yaw := atan2(-(x - player.global_position.x), -(z - player.global_position.z))
	test_yaw = yaw


func boot() -> bool:
	world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(90)
	mission = world.mission
	player = world.players_root.get_node_or_null("1")
	if player != null:
		player.bot_input = func(_d): return {"move": Vector2.ZERO, "yaw": test_yaw, "jump": false, "sprint": false}
	return mission != null and player != null and str(mission.mission_id).begins_with("m24_")


func pests(role := "") -> Array:
	var out := []
	for e in mission.data.ents:
		if str(e.k) == "pest" and (role == "" or str(e.get("role", "")) == role):
			out.append(e)
	return out


func looted_thief() -> Dictionary:
	for e in pests("thief"):
		if bool(e.get("loot", false)):
			return e
	return {}


func gauge_ids() -> Array:
	var out := []
	for g in mission.hud_gauges():
		out.append(str(g.id))
	return out


func _run() -> void:
	G = load("res://scripts/world/missions/mission_generic.gd")
	create_timer(800.0).timeout.connect(func(): printerr("ÉCHEC délai dépassé"); quit(2))
	# --- Fonctions pures -------------------------------------------------------------------------------------------------------------
	check(G.queue_pos([], 5) == 0 and G.queue_pos([3, 7], 5) == 1 and G.queue_pos([1, 2, 3], 9) == 3, "file : le rang est le nombre de clients arrivés avant")
	check(G.aims_at(Vector2.ZERO, 0.0, Vector2(0, -4), 6.0, 40.0), "visée : devant la caméra, à 4 m")
	check(not G.aims_at(Vector2.ZERO, 0.0, Vector2(0, 4), 6.0, 40.0), "visée : pas derrière la caméra")
	check(not G.aims_at(Vector2.ZERO, 0.0, Vector2(0, -9), 6.0, 40.0), "visée : pas au-delà de 6 m")
	check(not G.aims_at(Vector2.ZERO, 0.0, Vector2(4, -3), 6.0, 40.0), "visée : pas hors du cône (53°)")
	check(G.aims_at(Vector2.ZERO, PI / 2.0, Vector2(-4, 0), 6.0, 40.0), "visée : le cap tourne avec la caméra")
	check(is_equal_approx(G.flair_step(0.0, true, 0.8, 1.6), 0.5) and G.flair_step(0.9, true, 1.0, 1.6) == 1.0, "flair : monte en visant, plafonné à 1")
	check(G.flair_step(0.5, false, 0.2, 1.6) < 0.5 and G.flair_step(0.1, false, 5.0, 1.6) == 0.0, "flair : retombe quand on ne vise plus, jamais sous 0")
	# --- Cas 1 : la foule est là, aucune étape de scan ------------------------------------------------------------------------------
	if not check(await boot(), "monde de la mission 24 : mission et joueur présents"):
		quit(1)
		return
	await frames(10)
	check(mission.step == "vol" and mission.steps_order.size() == 1, "une seule étape : plus de scan des clients")
	var crowd := pests("honest")
	check(crowd.size() >= 6, "la foule est là dès le début (%d clients honnêtes)" % crowd.size())
	check(pests("thief").is_empty(), "pas de voleur avant 10 s")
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
	check(checked >= 6 and sunk == 0, "les clients marchent sur le plancher, pas dedans (%d vérifiés, %d enfoncés)" % [checked, sunk])
	# --- Cas 2 : aucune erreur possible sur un client honnête -------------------------------------------------------------------------
	var victim: Dictionary = crowd[0]
	place(float(victim.x) + 1.0, float(victim.z))
	face(float(victim.x), float(victim.z))
	await frames(5)
	check(str(mission.resolve(1, player.global_position).get("kind", "")) != "repel", "près d'un client, le HUD ne propose aucune alerte")
	mission.interact(1)
	await frames(120)
	check(int(mission.data.mist) == 0 and int(mission.data.hits) == 0 and not gauge_ids().has("flair"), "E et deux secondes de visée sur un client honnête : aucune erreur, aucune jauge")
	world.queue_free()
	await frames(5)
	# --- Cas 3 : le joueur ne fait rien ----------------------------------------------------------------------------------------------
	check(await boot(), "second monde")
	await frames(5)
	var paid := {}
	var looted := {}
	var thief_ids := {}
	var guard := 0
	var behind := 0
	var max_thieves := 0
	var poi: Dictionary = mission.poi("supermarche")
	var orig := Vector2(float(poi.position[0]), float(poi.position[1]))
	var fac := float(poi.get("facing", 0.0))
	var fv := Basis(Vector3.UP, fac) * Vector3(11.0, 0, -7.5)
	var far := orig + Vector2(fv.x, fv.z)
	while mission.step == "vol" and guard < 14000:
		guard += 1
		place(far.x, far.y)          # au fond du magasin, loin de tous les trajets : rien n'est visé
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
			max_thieves = maxi(max_thieves, pests("thief").size())
			mission.hud_lines()
			mission.hud_gauges()
			mission.hud_markers()
		await frames(1)
	check(paid.size() >= 6, "des clients passent en caisse et paient (%d avant l'échec)" % paid.size())
	check(thief_ids.size() >= 3 and looted.size() == thief_ids.size(), "tous les voleurs empochent avant de filer (%d / %d)" % [looted.size(), thief_ids.size()])
	check(mission.step == "failed" and int(mission.data.leaks) > 2, "sans visée : trop de passages, mission ratée (%d passages)" % int(mission.data.leaks))
	check(behind == 0, "aucun client ne passe derrière les caisses (%d relevés derrière les comptoirs)" % behind)
	check(int(mission.data.mist) == 0, "aucune erreur, jamais")
	check(max_thieves <= 2, "jamais plus de deux voleurs en même temps (%d)" % max_thieves)
	world.queue_free()
	await frames(5)
	# --- Cas 4 : visée de dos, puis de face ----------------------------------------------------------------------------------------------
	check(await boot(), "troisième monde")
	guard = 0
	while looted_thief().is_empty() and guard < 3000:
		guard += 1
		place(mission.spawn_hint().x, mission.spawn_hint().z)
		await frames(1)
	var th := looted_thief()
	if check(not th.is_empty(), "un voleur empoche un camembert"):
		place(float(th.x) + 2.5, float(th.z))
		face(2.0 * player.global_position.x - float(th.x), 2.0 * player.global_position.z - float(th.z))          # on lui tourne le dos
		await frames(90)
		check(float(mission.data.get("flair", 0.0)) == 0.0, "de dos, la jauge de flair reste vide")
		face(float(th.x), float(th.z))
		await frames(40)
		check(gauge_ids().has("flair") and float(mission.data.flair) > 0.2, "en le visant, la jauge de flair monte (%.2f)" % float(mission.data.get("flair", 0.0)))
	# --- Cas 5 : le joueur vise chaque voleur dès qu'il a empoché ---------------------------------------------------------------------
	guard = 0
	while mission.step == "vol" and guard < 14000:
		guard += 1
		var t := looted_thief()
		if t.is_empty():
			place(mission.spawn_hint().x, mission.spawn_hint().z)
		else:
			place(float(t.x) + 2.5, float(t.z))
			face(float(t.x), float(t.z))
		await frames(1)
	check(mission.step == "done" and mission.result == "win", "voleurs démasqués au flair : mission réussie (étape %s, %.0f s)" % [mission.step, float(mission.data.used)])
	check(int(mission.data.mist) == 0 and int(mission.data.leaks) <= 2, "aucune erreur")
	check(mission.medal == "gold", "médaille : %s" % mission.medal)
	print("--- m24 : %s" % ("OK" if fails == 0 else "%d ÉCHEC(S)" % fails))
	quit(0 if fails == 0 else 1)
