extends SceneTree
## Joueur testeur « logique » des missions bonus pilotées par les données (m10 à m28 sauf m17) : boot du monde, puis un joueur idéal enchaîne les étapes en se plaçant
## sur les objets / PNJ / balises et en pressant E (au bon tempo pour le rythme). Vérifie : démarrage près du lieu prévu, HUD sans erreur, fin victorieuse avec médaille,
## puis le piège « ne rien faire » (le temps écoulé = échec). Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/bonus_flow.gd -- --mission=m10 --no-companions
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0
var world
var mission
var player
var key := ""
var _tick := 0
var wall_hits := 0            # PNJ trouvés dans un bâtiment pendant la mission
var wall_samples := 0
var aim_yaw := 0.0            # cap de la caméra du joueur testeur (étape à flair, m24)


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
	if player != null and key == "m24":          # seule la mission à flair a besoin d'un cap de caméra
		player.bot_input = func(_d): return {"move": Vector2.ZERO, "yaw": aim_yaw, "jump": false, "sprint": false}
	return mission != null and str(mission.get_script().resource_path).ends_with("mission_generic.gd") and player != null


func ents(kind: String) -> Array:
	var out := []
	for e in mission.data.ents:
		if str(e.k) == kind:
			out.append(e)
	return out


## Un geste du joueur idéal ; faux si rien à faire pour l'instant.
var _judge_tried := false
var _front_tried := false
var _far_tried := false
var drive_top := 0.0          # vitesse maximale atteinte au volant (étape à conduire)
var drive_t0 := -1.0


## Au volant (caisse à savon de m25) : on braque vers la balise, on pousse avec les pieds, la pente fait le reste.
func drive_to_goal() -> void:
	var v = mission.van
	var g := Vector2(float(mission.data.goal[0]), float(mission.data.goal[1]))
	var p := Vector2(v.global_position.x, v.global_position.z)
	var piste: Node = world.get_node_or_null("BonusDecor/PistePaille")
	if piste != null:
		# Piste de paille (m25) : le pilote suit la ligne médiane (visée 7 m devant le point le plus proche), comme un joueur qui prend les virages.
		var axe: PackedVector2Array = piste.get_meta("axe")
		var bi := 0
		var bd := INF
		for i in axe.size():
			if axe[i].distance_to(p) < bd:
				bd = axe[i].distance_to(p)
				bi = i
		var tgt := axe[mini(bi + 14, axe.size() - 1)]
		if bi + 14 >= axe.size():
			tgt = g
		g = tgt
	var f: Vector3 = v.forward()
	var ang := Vector2(f.x, f.z).angle_to(g - p)
	v.forced_input = {"move": Vector2(clampf(ang * 2.5, -1.0, 1.0), -1.0), "jump": false}
	drive_top = maxf(drive_top, absf(v.speed))
	if drive_t0 < 0.0:
		drive_t0 = float(mission.data.used)


func act() -> void:
	var st: Dictionary = mission._stage()
	_tick += 1
	match str(st.kind):
		"takeoff":
			if not bool(mission.data.flying) and (mission.data.goal as Array).size() == 2:
				place(float(mission.data.goal[0]), float(mission.data.goal[1]))
				mission.interact(1)
		"bombing":
			if bool(mission.data.flying):
				place(float(mission.data.goal[0]), float(mission.data.goal[1]))       # le chef survole la cible ; la formation se range derrière lui
				var settled := true                  # on lâche quand la formation a rejoint son chef (comme un joueur qui attend ses ailières)
				for g in mission.data.flock:
					if Vector2(float(g.x) - player.global_position.x, float(g.z) - player.global_position.z).length() > 20.0:
						settled = false
				if _tick % 60 == 0 and settled:
					mission.interact(1)
		"collect", "stealth":
			var goal := Vector2(INF, INF)
			if (mission.data.goal as Array).size() == 2:
				goal = Vector2(float(mission.data.goal[0]), float(mission.data.goal[1]))
			if (mission.data.carry as Dictionary).has(1):
				place(goal.x, goal.y)
				mission.interact(1)
				return
			if int(mission.data.count) >= int(mission.data.need):
				place(goal.x, goal.y)
				return
			if mission.data.has("judge"):
				# Enquête (m20) : une fois l'étendoir examiné, le testeur tranche. Un premier mauvais verdict vérifie qu'il coûte une erreur.
				var je: Dictionary = mission._ent(int(mission.data.judge.id))
				if not _judge_tried:
					_judge_tried = true
					var m0 := int(mission.data.mist)
					mission._verdict(1, not bool(je.guilty))
					check(int(mission.data.mist) == m0 + 1, "enquête : un mauvais verdict coûte une erreur")
					return
				mission.interact(1)
				mission._verdict(1, bool(je.guilty))
				return
			var best := {}
			var bd := INF
			for e in mission.data.ents:
				if (str(e.k) == "item" or str(e.k) == "npc") and str(e.st) == "on":
					var d := Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(float(e.x), float(e.z)))
					if d < bd:
						bd = d
						best = e
			if not best.is_empty():
				if best.has("cone") and str(best.k) == "npc":
					# Tir de slip : une victime a un radar et ne se laisse saisir que par derrière. Une fois, on tente de face (refus attendu), puis on passe dans son dos.
					var fwd := Vector2(sin(float(best.f)), cos(float(best.f)))
					if not _front_tried:
						_front_tried = true
						var c0 := int(mission.data.count)
						place(float(best.x) + fwd.x * 1.4, float(best.z) + fwd.y * 1.4)
						mission.interact(1)
						check(int(mission.data.count) == c0 and str(best.st) == "on", "tir de slip : de face, %s se méfie et rien ne se passe" % str(best.lab))
						mission.data.alert = 0.0
						return
					place(float(best.x) - fwd.x * 1.4, float(best.z) - fwd.y * 1.4)
					mission.interact(1)
					return
				place(float(best.x), float(best.z))
				mission.interact(1)
		"goto":
			if mission.has_lure() and not ents("pest").is_empty():
				# Titine (m19) : on s'approche, on brandit le drapeau, puis on la mène en restant 7 m devant elle vers le point en cours.
				var c: Dictionary = ents("pest")[0]
				var cp := Vector2(float(c.x), float(c.z))
				var g := Vector2(float(mission.data.goal[0]), float(mission.data.goal[1]))
				if int(c.get("lock", 0)) == 0:
					place(cp.x + 20.0, cp.y)
					mission._wave(1)
				else:
					var lead := cp + (g - cp).limit_length(1.0).normalized() * 7.0 if cp.distance_to(g) > 1.0 else g
					var last := int(mission.data.points_done) >= (st.points as Array).size() - 1
					var ahead := g if not last and cp.distance_to(g) < 7.0 else lead
					place(ahead.x, ahead.y)
			elif bool(st.get("drive", false)) and player.is_driving():
				drive_to_goal()
			elif (mission.data.goal as Array).size() == 2:
				place(float(mission.data.goal[0]), float(mission.data.goal[1]))
		"rhythm":
			if (mission.data.goal as Array).size() == 2:
				place(float(mission.data.goal[0]), float(mission.data.goal[1]) + 6.0)
			var b: Dictionary = mission.data.beat
			var period := float(st.get("period", 0.9))
			if int(b.n) < int(b.k) and absf(float(b.t) - float(int(b.n)) * period) < 0.04:
				mission.interact(1)
		"defend":
			var pests := ents("pest")
			if bool(st.get("cow", false)) and mission.data.has("cow"):
				# Marguerite (m16) : c'est elle qui lève la queue. Loin d'elle, rien ne se passe ; à côté d'elle, on riposte quand un voleur passe à portée de sa remorque.
				var cx := float(mission.data.cow[0])
				var cz := float(mission.data.cow[1])
				if not _far_tried and not pests.is_empty():
					_far_tried = true
					var h0 := int(mission.data.hits)
					place(float(pests[0].x) + 0.8, float(pests[0].z))
					mission.interact(1)
					check(int(mission.data.hits) == h0 and str(mission.resolve(1, player.global_position).get("kind", "")) == "none", "loin de Marguerite : pas de riposte, le HUD dit de la rejoindre")
				place(cx + 1.5, cz)
				var cp := Vector3(cx, player.global_position.y, cz)
				if mission._pest_near(cp, mission._pest_reach()) >= 0:
					mission.interact(1)
				return
			var targets := []
			for pe in pests:
				if str(pe.get("role", "thief")) == "thief" and bool(pe.get("loot", true)):          # m24 : seul un voleur qui a empoché se démasque
					targets.append(pe)
			if not targets.is_empty():
				var p: Dictionary = targets[0]
				if st.has("flair"):
					place(float(p.x) + 2.5, float(p.z))          # on le vise de près : la jauge de flair se remplit
					aim_yaw = atan2(-(float(p.x) - player.global_position.x), -(float(p.z) - player.global_position.z))
				else:
					place(float(p.x) + 0.8, float(p.z))
					mission.interact(1)
			elif not pests.is_empty():
				place(float(mission.data.goal[0]) + 3.0, float(mission.data.goal[1]))
			elif (mission.data.goal as Array).size() == 2:
				place(float(mission.data.goal[0]) + 3.0, float(mission.data.goal[1]))
		"chase":
			var rs := ents("runner")
			if not rs.is_empty():
				place(float(rs[0].x) + 1.2, float(rs[0].z))
				mission.interact(1)
		"shoot":
			if mission.data.has("station"):
				place(float(mission.data.station[0]) + 1.5, float(mission.data.station[1]))      # on tire depuis la fronde
			var rn := ents("runner")
			if not rn.is_empty() and Vector2(float(rn[0].x), float(rn[0].z)).distance_to(Vector2(float(mission.data.goal[0]), float(mission.data.goal[1]))) < float(st.get("radius", 3.2)) * 0.6:
				mission.interact(1)


func smoke() -> void:
	mission.hud_lines()
	mission.hud_gauges()
	mission.hud_markers()
	mission.resolve(1, player.global_position)
	mission.objective()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mission="):
			key = a.substr(10)
	create_timer(900.0).timeout.connect(func(): printerr("ÉCHEC délai dépassé"); quit(2))
	print("== mission bonus ", key, " ==")
	if not check(await boot(), "monde de la mission %s : mission pilotée par les données et joueur présents" % key):
		quit(1)
		return
	check(mission.mission_id.begins_with(key + "_") and _count_stages() >= 1, "%d étape(s) chargée(s) depuis le JSON" % _count_stages())
	check(mission.started and mission.step == mission.steps_order[0], "mission démarrée à l'étape « %s »" % mission.steps_order[0])
	var sp: Vector3 = mission.spawn_hint()
	check(Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(sp.x, sp.z)) < 40.0, "le joueur démarre près du lieu prévu (%.1f m)" % Vector2(player.global_position.x - sp.x, player.global_position.z - sp.z).length())
	if mission.gp.has("decor"):
		var n := 0
		for c in world.get_node("BonusDecor").get_children():
			n += 1
		check(n == (mission.gp.decor as Array).size(), "décor construit (%d)" % n)
	if mission.gp.has("vehicle") and bool((mission._stages[0] as Dictionary).get("drive", false)):
		await check_vehicle()
	elif mission.gp.has("vehicle"):
		check(mission.van != null and world.van == mission.van, "véhicule de la mission prêt pour une étape suivante")
	var seen_steps := []
	var guard := 0
	while mission.step != "done" and mission.step != "failed" and guard < 40000:
		guard += 1
		if not seen_steps.has(mission.step):
			seen_steps.append(mission.step)
			print("  étape : ", mission.step, " — ", mission.objective())
		if mission.step != "scene":
			act()
		if guard % 30 == 0:
			smoke()
		if guard % 6 == 0 and mission._walls != null:
			for e in mission.data.ents:
				if str(e.k) in ["pest", "guard", "runner", "npc"]:
					wall_samples += 1
					if mission._walls._inside(Vector2(float(e.x), float(e.z))):
						wall_hits += 1
						printerr("  PNJ dans un mur : ", e.lab, " (", snappedf(float(e.x), 0.1), ", ", snappedf(float(e.z), 0.1), ")")
		await frames(1)
	check(wall_hits == 0, "aucun PNJ dans un mur (%d relevés)" % wall_samples)
	check(mission.step == "done" and mission.result == "win", "mission réussie (étape %s, %d erreur(s), temps %.0f s)" % [mission.step, int(mission.data.mist), mission.data.used])
	check(seen_steps.size() == mission.steps_order.size(), "toutes les étapes ont été jouées : %s" % str(seen_steps))
	if drive_t0 >= 0.0:
		print("  au volant : vitesse maximale %.1f m/s, étape bouclée en %.0f s" % [drive_top, float(mission.data.used) - drive_t0])
	check(mission.medal in ["gold", "silver", "bronze"], "médaille : %s" % mission.medal)
	check(root.get_node("Progress").mission_state(mission.mission_id) == "done", "progression : mission terminée")
	check(mission.result_text().contains("accomplie"), "texte de fin affiché")
	world.queue_free()
	await frames(5)
	# --- Piège : ne rien faire jusqu'à la fin du temps = échec -----------------------------------------------------------------------
	check(await boot(), "second monde")
	await frames(30)
	mission.data.t_left = 0.05
	await frames(30)
	check(mission.step == "failed" and mission.result == "lose", "temps écoulé sans rien faire : mission ratée")
	print("--- bonus %s : %s" % [key, "OK" if fails == 0 else "%d ÉCHEC(S)" % fails])
	quit(0 if fails == 0 else 1)


## Le véhicule de la mission : le monde l'adopte, on peut monter (E), le HUD propose « Descendre », on descend, et le changement d'étape fait descendre.
func check_vehicle() -> void:
	var v = mission.van
	check(v != null and world.van == v and player.vehicle == v, "le véhicule de la mission est celui du joueur")
	place(v.global_position.x + 2.5, v.global_position.z)
	check(str(mission.resolve(1, player.global_position).get("kind", "")) == "enter", "le HUD propose « Monter » près du véhicule")
	mission.interact(1)
	await frames(3)
	check(v.driver == 1 and int(mission.data.driver) == 1 and player.is_driving(), "au volant : conducteur répliqué (%d)" % v.driver)
	check(mission.objective().find("Montez") < 0 and str(mission.resolve(1, player.global_position).get("kind", "")) == "exit", "au volant : le HUD propose « Descendre »")
	v.forced_input = {"move": Vector2(0, -1), "jump": false}
	await frames(60)
	check(v.speed > 1.5, "le tracteur avance (%.1f m/s)" % v.speed)
	v.forced_input = {}
	mission.interact(1)
	await frames(3)
	check(v.driver == 0 and int(mission.data.driver) == 0 and not player.is_driving(), "descendu : plus de conducteur")
	mission.interact(1)           # remonte, puis un changement d'étape fait descendre
	await frames(3)
	mission._eject_driver()
	await frames(3)
	check(v.driver == 0 and not player.is_driving(), "fin d'étape à conduire : on descend")


func _count_stages() -> int:
	return mission.steps_order.size()
