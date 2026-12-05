extends SceneTree
## Mission 22 « Pastèque en piqué » jouée de bout en bout par un joueur idéal : trois pastèques portées à la fronde, puis le tir à la fronde
## (saisir la poche, reculer, viser, lâcher). Vérifie la tension et la visée, la trajectoire décidée au lâcher, les munitions, la recharge par Paulo,
## les réactions de Dylan à chaque touche, la faute sur un tir raté, la poche qui échappe, la fin gagnée ; puis le piège « plus de pastèques ».
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/m22_flow.gd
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


func place(p: Vector2) -> void:
	player.global_position = Vector3(p.x, mission.ground_y(Vector3(p.x, 0, p.y)) + 0.3, p.y)
	player.velocity = Vector3.ZERO


func boot() -> bool:
	root.get_node("Net").mission_id = "m22"
	world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(90)
	mission = world.mission
	player = world.players_root.get_node_or_null("1")
	return mission != null and str(mission.get_script().resource_path).ends_with("mission_m22.gd") and player != null


func ent(k: String) -> Dictionary:
	for e in mission.data.ents:
		if str(e.k) == k:
			return e
	return {}


## Position du tireur (recul et décalage) dont le tir, lâché maintenant, finit sur `want` ("car", "sol"…) ; {} si aucune.
func plan(want: String) -> Dictionary:
	var st: Vector2 = mission._station_xz()
	var face := float(mission.data.sl_face)
	if want == "dylan":          # cible immobile : on vise droit sur elle et on ne cherche que la tension
		var dz: Dictionary = mission.data.dylan
		var pr: Vector3 = mission._pocket_rest()
		var yaw0 := atan2(float(dz.x) - pr.x, float(dz.z) - pr.z)
		for ti in range(4, 31):
			var t0 := float(ti) / 30.0
			var r0: Dictionary = mission.simulate(pr, mission.launch_velocity(t0, yaw0), float(mission.data.used) + 2.0 / 60.0)
			if str(r0.end) == "dylan":
				return {"pos": st - Vector2(sin(yaw0), cos(yaw0)) * (mission.PULL_DEAD + t0 * mission.PULL_MAX), "end": "dylan"}
		return {}
	for ti in range(4, 31):
		var t := float(ti) / 30.0
		for ai in range(-30, 31, 3):
			var yaw := face + deg_to_rad(float(ai))
			var r: Dictionary = mission.simulate(mission._pocket_rest(), mission.launch_velocity(t, yaw), float(mission.data.used) + 2.0 / 60.0)
			if str(r.end) == want:
				var d: float = mission.PULL_DEAD + t * mission.PULL_MAX
				return {"pos": st - Vector2(sin(yaw), cos(yaw)) * d, "end": r.end}
	return {}


## Un tir complet : saisir, se placer, lâcher, attendre la fin du vol. Renvoie la fin prévue ("" si aucun plan trouvé).
func shoot(want: String) -> String:
	var st: Vector2 = mission._station_xz()
	var face := float(mission.data.sl_face)
	place(st - Vector2(sin(face), cos(face)) * 1.0)
	await frames(2)
	mission.interact(1)
	await frames(2)
	for attempt in 120:
		var p := plan(want)
		if not p.is_empty():
			place(p.pos)
			await frames(1)
			mission.interact(1)
			var fly: Dictionary = mission.data.fly
			await create_timer(float(fly.get("T", 0.0)) + 0.3).timeout
			return str(fly.get("end", ""))
		await frames(10)
	return ""


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): printerr("ÉCHEC délai dépassé"); quit(2))
	var M = load("res://scripts/world/missions/mission_m22.gd")
	print("== mission 22 : la fronde ==")
	# --- Fonctions pures ------------------------------------------------------------------------------------------------------------------------
	var ps: Dictionary = M.pull_state(Vector2(0, 0), Vector2(0, -3.0), 0.0)
	check(bool(ps.ok) and absf(float(ps.yaw)) < 0.001 and float(ps.t) > 0.3, "reculer derrière la fronde la tend, dans l'axe (tension %.2f)" % float(ps.t))
	var ps2: Dictionary = M.pull_state(Vector2(0, 0), Vector2(1.5, -3.0), 0.0)
	check(float(ps2.yaw) < 0.0, "se décaler à droite envoie la pastèque à gauche (comme une vraie fronde)")
	check(not bool(M.pull_state(Vector2(0, 0), Vector2(0, 3.0), 0.0).ok), "devant la fronde : pas de tension")
	check(float(M.pull_state(Vector2(0, 0), Vector2(0, -20.0), 0.0).t) == 1.0, "la tension plafonne")
	var v_lo: Vector3 = M.launch_velocity(0.2, 0.0)
	var v_hi: Vector3 = M.launch_velocity(1.0, 0.0)
	check(v_hi.length() > v_lo.length() and v_hi.z > 0.0 and v_hi.y > 0.0, "plus de tension, plus de vitesse ; tir vers l'avant et vers le haut")
	var p0 := Vector3(0, 10, 0)
	check(M.melon_at(p0, Vector3(0, 0, 10), 1.0).y < 10.0 - 4.8 and M.melon_at(p0, Vector3(0, 0, 10), 1.0).z == 10.0, "la pastèque tombe sous l'effet de la gravité")
	var legs: Array = M.panic_legs(7)
	check(legs == M.panic_legs(7) and legs.size() == 8, "le manège de panique de Dylan est déterministe")
	var has_stop := false
	var has_back := false
	for l in legs:
		has_stop = has_stop or float(l[1]) == 0.0
		has_back = has_back or float(l[1]) < 0.0
	check(has_stop and has_back, "en panique, Dylan pile et fait demi-tour")
	check(M.hits_car(Vector3(0.5, 1.0, 1.5), Vector2.ZERO, 0.0, 0.0) and not M.hits_car(Vector3(3.0, 1.0, 0.0), Vector2.ZERO, 0.0, 0.0), "boîte de la voiture : touché sur le capot, raté à côté")
	check(not M.hits_car(Vector3(0.0, 4.0, 0.0), Vector2.ZERO, 0.0, 0.0), "une pastèque qui passe au-dessus ne touche pas")
	check(M.hits_car(Vector3(2.2, 1.0, 0.0), Vector2.ZERO, 0.0, 0.0) and M.hits_car(Vector3(0.0, 1.0, 3.5), Vector2.ZERO, 0.0, 0.0), "zone généreuse : une pastèque qui frôle la carrosserie (≈ 1 m) éclabousse quand même")
	check(not M.hits_car(Vector3(4.0, 1.0, 0.0), Vector2.ZERO, 0.0, 0.0) and not M.hits_car(Vector3(0.0, 1.0, 5.0), Vector2.ZERO, 0.0, 0.0), "la tolérance reste raisonnable : 2 m à côté, c'est raté")
	var sp: Vector3 = M.car_splash(Vector3(2.2, 1.0, 3.5), Vector2.ZERO, 0.0, 0.0)
	check(absf(sp.x) <= M.CAR_HALF.x + 0.001 and absf(sp.z) <= M.CAR_HALF.y + 0.001, "l'éclaboussure se dépose sur la carrosserie, pas dans le vide")
	# --- Partie ---------------------------------------------------------------------------------------------------------------------------------
	if not check(await boot(), "monde de la mission 22 : script de la fronde et joueur présents"):
		quit(1)
		return
	check(mission.step == "pasteques", "première étape : charger la fronde")
	var guard := 0
	while mission.step == "pasteques" and guard < 4000:
		guard += 1
		var goal := Vector2(float(mission.data.goal[0]), float(mission.data.goal[1]))
		if (mission.data.carry as Dictionary).has(1):
			place(goal)
			await frames(2)
			mission.interact(1)
		else:
			for e in mission.data.ents:
				if str(e.k) == "item" and str(e.st) == "on":
					place(Vector2(float(e.x), float(e.z)))
					await frames(2)
					mission.interact(1)
					await frames(3)
					check(player.carry_kind == "pasteque", "modèle porté : pastèque")
					break
		await frames(2)
	check(mission.step == "tir", "les trois pastèques livrées : place au tir")
	check(int(mission.data.ammo) == 3 and int(mission.data.reserve) == 15, "munitions = pastèques livrées (3), 15 à l'étal")
	check(not ent("runner").is_empty() and not ent("sling22").is_empty() and not ent("kr").is_empty() and not ent("etal").is_empty(), "fronde, étal, Paulo et voiture de Dylan en place")
	var c0 := ent("runner")
	var p_a := Vector2(float(c0.x), float(c0.z))
	await frames(30)
	var c1 := ent("runner")
	check(Vector2(float(c1.x), float(c1.z)).distance_to(p_a) > 1.5, "Dylan roule")
	# Saisir, tendre, la poche échappe si on part trop loin.
	var st: Vector2 = mission._station_xz()
	var face := float(mission.data.sl_face)
	var back := Vector2(sin(face), cos(face))
	place(st - back * 1.0)
	await frames(2)
	check(str(mission.resolve(1, player.global_position).get("kind", "")) == "grab", "près de la fronde : « Saisir la poche »")
	mission.interact(1)
	await frames(2)
	check(int(mission.data.sl_holder) == 1, "la poche est en main")
	place(st - back * 4.0)
	await frames(3)
	check(float(mission.data.sl_t) > 0.5, "en reculant, la tension monte (%.2f)" % float(mission.data.sl_t))
	place(st - back * 12.0)
	await frames(3)
	check(int(mission.data.sl_holder) == 0 and int(mission.data.ammo) == 3, "trop loin : la poche échappe, la pastèque reste dedans")
	# Un tir raté : faute.
	var end := await shoot("sol")
	check(end == "sol" and int(mission.data.mist) == 1 and int(mission.data.ammo) == 2, "tir dans le talus : une faute, une pastèque de moins")
	# Trois touches : Dylan change de manège à chaque fois.
	end = await shoot("car")
	check(end == "car" and int(mission.data.hits) == 1 and int(mission.data.car.mode) == 1 and int(ent("runner").get("dmg", 0)) == 1, "1re touche : pare-brise rose, Dylan accélère")
	await frames(240)
	check(int(mission.data.ammo) >= 1 or bool(ent("kr").get("held", false)) or int(mission.data.reserve) < 15, "Paulo recharge la fronde (fronde %d, étal %d)" % [int(mission.data.ammo), int(mission.data.reserve)])
	end = await shoot("car")
	check(end == "car" and int(mission.data.car.mode) == 2 and (mission.data.car.legs as Array).size() == 8, "2e touche : Dylan panique (freins, demi-tours)")
	var guard2 := 0
	while int(mission.data.ammo) <= 0 and guard2 < 1200:
		guard2 += 1
		await frames(1)
	check(mission.data.has("dylan") and not bool(mission.data.dylan.out), "après la 2e touche, la sortie de Dylan est programmée")
	var guard3 := 0
	while not bool((mission.data.get("dylan", {}) as Dictionary).get("out", false)) and guard3 < 2000:
		guard3 += 1
		await frames(5)
	check(int(mission.data.car.mode) == 3 and not ent("dylan").is_empty(), "Dylan cale et descend de sa voiture (entité à pied)")
	var cp0: Dictionary = mission.car_at(float(mission.data.used))
	await frames(60)
	var cp1: Dictionary = mission.car_at(float(mission.data.used))
	check((cp0.pos as Vector2).distance_to(cp1.pos) < 0.01, "la voiture calée ne bouge plus")
	check(not M.hits_car(Vector3(2.4, 1.0, 0.0), Vector2.ZERO, 0.0, 0.0, M.STOP_PAD) and M.hits_car(Vector3(0.5, 1.0, 1.5), Vector2.ZERO, 0.0, 0.0, M.STOP_PAD), "voiture calée : zone serrée, Dylan à côté reste la cible")
	while int(mission.data.ammo) <= 0 and guard2 < 2400:
		guard2 += 1
		await frames(1)
	end = await shoot("dylan")
	check(end == "dylan", "3e tir : en pleine figure de Dylan")
	check(mission.step == "scene" and mission.scene_id == "visage" and int(mission.data.hits) == 3, "la scène « visage » (cinématique) s'ouvre")
	var guard4 := 0
	while mission.step == "scene" and guard4 < 600:
		guard4 += 1
		await frames(1)
	check(mission.step == "done" and mission.result == "win", "mission réussie (étape %s, %d faute(s))" % [mission.step, int(mission.data.mist)])
	check(mission.medal in ["silver", "bronze", "gold"], "médaille : %s" % mission.medal)
	world.queue_free()
	await frames(5)
	# --- Piège : plus de pastèques nulle part = échec -----------------------------------------------------------------------------------------
	check(await boot(), "second monde")
	mission.data.count = 3
	mission.set_step("tir")
	await frames(5)
	mission.data.ammo = 0
	mission.data.reserve = 0
	await frames(10)
	check(mission.step == "failed", "plus une pastèque, ni à la fronde ni à l'étal : mission ratée")
	print("--- m22 : %s" % ("OK" if fails == 0 else "%d ÉCHEC(S)" % fails))
	quit(0 if fails == 0 else 1)
