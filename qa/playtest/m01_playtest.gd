extends SceneTree
## Joueur testeur de la mission 1 « Le Calva de Tonton Gégé » : un bot qui MARCHE jusqu'aux caisses, les porte à la camionnette, monte, CONDUIT sur l'itinéraire (vraie physique du véhicule,
## checkpoints franchis dans l'ordre et dans le sens), ralentit pour les nids-de-poule, klaxonne devant les vaches, passe le barrage (détour), puis gagne le stand.
## Il mesure les temps, la cargaison cassée, et signale blocages, chutes et checkpoints ratés.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/playtest/m01_playtest.gd -- --mission=m01 --no-companions
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var world
var mission
var player
var van
var notes: Array = []
var go_active := false
var target := Vector3.ZERO
var walk_stuck := 0.0
var steer_sign := -1.0
const TRACE := false
var _turn_t := 0.0
var _turn_back := false
var _turn_steer := 0.0
var _path: Array = []
var _hazard_wait := 0.0
var _trace_t := 0.0
var _trace_n := 0
var drive_stuck := 0.0
var stuck_events := 0
var max_speed := 0.0


func _initialize() -> void:
	_run.call_deferred()


func note(s: String) -> void:
	notes.append(s)
	print("  • ", s)


func _bot(delta: float) -> Dictionary:
	if not go_active:
		return {"move": Vector2.ZERO, "yaw": player._last_yaw, "jump": false, "sprint": false}
	var inp: Dictionary = _brain._walk_to(target, delta)
	# Déblocage « humain » : coincé contre un obstacle, on pivote d'un côté puis de l'autre pendant une seconde.
	_win_t += delta
	if _win_t >= 0.6:
		_still = _still + 0.6 if player.global_position.distance_to(_win_pos) < 0.3 and Vector2(inp.move).length() > 0.1 else 0.0       # déplacement réel, pas la vitesse (qui glisse contre l'obstacle)
		_win_pos = player.global_position
		_win_t = 0.0
	if _recover > 0.0:
		_recover -= delta
		inp.yaw = float(inp.yaw) + _recover_dir
		inp.move = Vector2(0, -1)
		return inp
	if _still >= 0.6:
		_still = 0.0
		_recover = 1.1
		_recover_idx += 1
		_recover_dir = [1.0, -1.0, 2.0, -2.0, 3.14159][_recover_idx % 5]          # on tente un côté, l'autre, puis demi-tour
	return inp


var _brain
var _still := 0.0
var _recover := 0.0
var _recover_dir := 0.0
var _recover_idx := 0
var _win_t := 0.0
var _win_pos := Vector3.ZERO


## Marche jusqu'à `p` comme le fait un joueur qui prend les rues : le cerveau des compagnons (graphe routier, contournement, déblocage) fournit les entrées.
func walk_to(p: Vector3, tol := 1.8, max_s := 150.0) -> bool:
	target = p
	go_active = true
	var t := 0.0
	var win_pos: Vector3 = player.global_position
	var win_t := 0.0
	while t < max_s:
		await physics_frame
		t += 1.0 / 60.0
		win_t += 1.0 / 60.0
		var d: Vector3 = p - player.global_position
		d.y = 0.0
		if d.length() < tol:
			go_active = false
			return true
		if win_t >= 4.0:
			if player.global_position.distance_to(win_pos) < 0.6:
				stuck_events += 1
				var cols := []
				for ci in player.get_slide_collision_count():
					var cc = player.get_slide_collision(ci).get_collider()
					cols.append("%s/%s" % [cc.get_parent().name if cc.get_parent() else "?", cc.name])
				note("à pied : bloqué à %.1f, %.1f vers %.1f, %.1f (sol %s, v=%s, contacts %s, mask %d)" % [player.global_position.x, player.global_position.z, p.x, p.z, player.is_on_floor(), str(player.velocity), str(cols), player.collision_mask])
				if stuck_events >= 4:
					quit(1)
					return false
			win_pos = player.global_position
			win_t = 0.0
	go_active = false
	note("à pied : %.1f, %.1f non atteint en %d s" % [p.x, p.z, int(max_s)])
	return false


func press_e() -> void:
	mission.request_interact()
	for i in 4:
		await physics_frame


## Un pas du pilote : suit `pts` (polyligne 2D) en visant un point 10 m devant ; vitesse cible `vt` (m/s). Retourne la distance restante au dernier point.
func drive_step(pts: PackedVector2Array, vt: float) -> float:
	var vp := Vector2(van.global_position.x, van.global_position.z)
	var best := 0
	var bd := INF
	for i in pts.size():
		var d := vp.distance_to(pts[i])
		if d < bd:
			bd = d
			best = i
	var look := best
	var acc := 0.0
	while look < pts.size() - 1 and acc < 10.0:
		acc += pts[look].distance_to(pts[look + 1])
		look += 1
	var tgt := pts[look]
	var f: Vector3 = van.forward()
	var d3 := Vector3(tgt.x - vp.x, 0, tgt.y - vp.y)
	var ang := f.signed_angle_to(d3, Vector3.UP)
	var spd: float = van.speed
	max_speed = maxf(max_speed, absf(spd))
	var steer := clampf(steer_sign * ang * 1.6, -1.0, 1.0)
	var throttle := -1.0 if spd < vt else (0.0 if spd < vt + 1.5 else 1.0)
	# Demi-tour en plusieurs manœuvres : si la route part derrière nous et qu'on roule lentement, on recule 1,6 s en braquant du côté opposé à la cible
	# (le nez pivote vers elle), puis on repart en avant avec la loi de braquage normale ; on recommence si besoin.
	if _turn_t > 0.0:
		_turn_t -= 1.0 / 60.0
		if _turn_back:
			throttle = 1.0 if spd > -2.5 else 0.0
			steer = _turn_steer
		if _turn_t <= 0.0 and _turn_back:
			_turn_back = false
			_turn_t = 1.8                           # puis 1,8 s en marche avant
	elif absf(ang) > 1.9 and absf(spd) < 1.5:
		_turn_back = true
		_turn_steer = 1.0 if ang > 0.0 else -1.0
		_turn_t = 1.6
	van.forced_input = {"move": Vector2(steer, throttle), "jump": false}
	_trace_t += 1.0 / 60.0
	if TRACE and _trace_t >= 0.5 and _trace_n < 40:
		_trace_t = 0.0
		_trace_n += 1
		print("    t=%d pos=(%.1f, %.1f) cap=%.0f° v=%.1f ang=%.0f° steer=%.2f -> point(%.1f, %.1f)" % [_trace_n, vp.x, vp.y, rad_to_deg(van.rotation.y), spd, rad_to_deg(ang), steer, tgt.x, tgt.y])
	return vp.distance_to(pts[pts.size() - 1])


func slow_zone() -> float:
	## Vitesse cible selon les dangers proches : nid-de-poule (4 m/s), tracteur (suivi à vitesse du tracteur), vaches (klaxon).
	var vp := Vector2(van.global_position.x, van.global_position.z)
	var vt := 9.0
	for pp in mission.potholes:
		if vp.distance_to(pp) < 14.0:
			vt = minf(vt, 3.0)
	if mission.tractor != null and is_instance_valid(mission.tractor):
		var tp := Vector2(mission.tractor.global_position.x, mission.tractor.global_position.z)
		if vp.distance_to(tp) < 14.0 and mission.tractor_active:
			vt = minf(vt, 2.4)
	return vt


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): printerr("ÉCHEC délai"); quit(2))
	world = load(WORLD).instantiate()
	root.add_child(world)
	for i in 150:
		await physics_frame
	mission = world.mission
	player = world.players_root.get_node("1")
	van = world.van
	var BrainC = load("res://scripts/ai/companion_brain.gd")
	_brain = BrainC.new(player, mission, load("res://scripts/ai/road_nav.gd").load_default(), "playtest")
	player.collision_mask = 1                  # comme l'audit de faisabilité : le bot ne contourne pas le mobilier de rue (un humain le fait)
	player.bot_input = Callable(self, "_bot")
	print("== Joueur testeur : mission 1 ==")
	var t_start: float = mission.elapsed
	# --- Caisses ----------------------------------------------------------------------------------------------------------------------------
	for id in mission.CRATE_ORDER:
		var c: Dictionary = mission.crates[id]
		var ok := await walk_to(c.pos, 1.6)
		await press_e()
		var okv := await walk_to(van.global_position, 2.8)
		await press_e()
		note("caisse « %s » : %s (état %s)" % [id, "ok" if ok and okv else "problème", mission.crates[id].state])
	var crates_t: float = mission.elapsed - t_start
	note("caisses chargées en %.0f s ; étape : %s" % [crates_t, mission.step])
	# --- Monter ---------------------------------------------------------------------------------------------------------------------------
	for i in 6:
		if van.driver == 1:
			break
		await walk_to(van.global_position, 2.4, 10.0)
		await press_e()
	if van.driver != 1:
		note("ANOMALIE : impossible de monter dans la camionnette")
		quit(1)
		return
	player.bot_input = Callable()
	# --- Route jusqu'au barrage -------------------------------------------------------------------------------------------------------
	var route: PackedVector2Array = mission.route
	if route.size() < 4:
		note("ANOMALIE : pas d'itinéraire")
		quit(1)
		return
	# La camionnette démarre dos à l'itinéraire, dans une rue étroite : un humain fait demi-tour, mais le bot n'y arrive pas sans casser de bouteilles
	# (constat du test). Pour tester la suite (route, checkpoints, barrage, stand), on l'oriente vers le début de la route.
	var rd: Vector2 = route[min(3, route.size() - 1)] - route[0]
	var fwd_now := Vector2(van.forward().x, van.forward().z)
	if fwd_now.dot(rd.normalized()) < 0.0:
		note("constat : la camionnette démarre à contre-sens de l'itinéraire (cap·route = %.2f) : orientée vers la route pour la suite du test" % fwd_now.dot(rd.normalized()))
		van.rotation.y = atan2(-rd.x, -rd.y)
	var drive_start: float = mission.elapsed
	var flips := 0
	var err_hist: Array = []
	var guard := 0
	while mission.step in ["road"] and guard < 60 * 400:
		guard += 1
		var left := drive_step(route, slow_zone())
		if guard % 30 == 0:
			_path.append([van.global_position, van.forward()])
		# klaxon devant les vaches
		if guard % 120 == 0:
			for cw in mission.cows:
				if cw.active and cw.global_position.distance_to(van.global_position) < 55.0:
					mission.request_horn()
		# blocage ?
		var v: float = absf(van.speed)
		var hazard := false                       # vaches ou tracteur devant : attendre (et klaxonner) est le bon comportement, pas un blocage
		for cw in mission.cows:
			if cw.active and cw.global_position.distance_to(van.global_position) < 30.0:
				hazard = true
		if mission.tractor != null and is_instance_valid(mission.tractor) and mission.tractor_active and mission.tractor.global_position.distance_to(van.global_position) < 16.0:
			hazard = true
		drive_stuck = drive_stuck + 1.0 / 60.0 if (v < 0.3 and not hazard) else 0.0
		if hazard and v < 0.3:
			_hazard_wait += 1.0 / 60.0
		if drive_stuck > 8.0:
			stuck_events += 1
			drive_stuck = 0.0
			var vc := []
			for ci in van.get_slide_collision_count():
				var cc = van.get_slide_collision(ci).get_collider()
				vc.append("%s/%s (couche %d)" % [cc.get_parent().name if cc.get_parent() else "?", cc.name, cc.collision_layer])
			var nearest := 0
			var bdist := INF
			for ri in route.size():
				var dd := Vector2(van.global_position.x, van.global_position.z).distance_to(route[ri])
				if dd < bdist:
					bdist = dd
					nearest = ri
			note("au volant : arrêté depuis 8 s à %.1f, %.1f (checkpoint %d/3, point %d/%d de la route à %.1f m, cap %.0f°, contacts %s)" % [van.global_position.x, van.global_position.z, mission.gate_idx, nearest, route.size(), bdist, rad_to_deg(van.rotation.y), str(vc)])
			steer_sign = -steer_sign          # peut-être un mauvais sens de braquage : on inverse
			flips += 1
			if flips > 3:
				break
		await physics_frame
	var road_t: float = mission.elapsed - drive_start
	note("attente derrière vaches/tracteur : %.0f s au total" % _hazard_wait)
	note("route : %.0f s, vitesse max %.1f m/s, checkpoints %d/3, cargaison %d/%d (cassées %d)" % [road_t, max_speed, mission.gate_idx, mission.cargo, mission.bottles_total, mission.broken])
	for gi in mission.gates.size():
		var g: Vector2 = mission.gates[gi]
		var gd: Vector2 = mission.gate_dirs[gi]
		var md := INF
		var dotv := 0.0
		for e in _path:
			var q := Vector2(e[0].x, e[0].z)
			if q.distance_to(g) < md:
				md = q.distance_to(g)
				dotv = Vector2(e[1].x, e[1].z).dot(gd)
		note("checkpoint %d en (%.0f, %.0f) : passage le plus proche à %.1f m, cap·sens = %.2f (rayon %.1f, sens > 0,2)" % [gi + 1, g.x, g.y, md, dotv, mission.GATE_RADIUS])
	if mission.gate_idx < 3:
		note("ANOMALIE : checkpoints non franchis (%d/3) : le bot a suivi la route, un joueur humain aussi !" % mission.gate_idx)
	# --- Barrage -----------------------------------------------------------------------------------------------------------------------
	van.forced_input = {"move": Vector2(0, 1), "jump": false}
	for i in 90:
		await physics_frame
	if mission.step == "checkpoint":
		note("barrage atteint à %.0f s : choix « détour »" % mission.elapsed)
		mission.choose("detour")
		for i in 60:
			await physics_frame
	else:
		note("ANOMALIE : le barrage n'a pas démarré (étape %s)" % mission.step)
	# --- Stand ---------------------------------------------------------------------------------------------------------------------------
	if mission.step == "fair":
		var nav := RoadNav.load_default(true)
		var path: PackedVector2Array = nav.find_path(Vector2(van.global_position.x, van.global_position.z), Vector2(mission.zones.stand.x, mission.zones.stand.z))
		var g2 := 0
		while mission.step == "fair" and g2 < 60 * 200:
			g2 += 1
			var left2 := drive_step(path, 7.0)
			if left2 < 9.0:
				van.forced_input = {"move": Vector2(0, 1), "jump": false}          # on freine : il faut moins de 12 km/h au stand
			await physics_frame
	await physics_frame
	note("fin : étape %s, médaille « %s », cargaison %d, argent %d, temps %.0f / %.0f s" % [mission.step, mission.medal, mission.cargo, mission.money, mission.elapsed, mission.time_limit])
	print("== %d blocages ==" % stuck_events)
	print("--- playtest m01 : %s" % ("OK" if mission.step == "done" and stuck_events == 0 and mission.gate_idx >= 3 else "À REGARDER"))
	quit(0)
