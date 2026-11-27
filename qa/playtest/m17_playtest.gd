extends SceneTree
## Joueur testeur de la mission 17 : un bot qui MARCHE (vraie physique, vraies collisions, via `Player.bot_input`) et appuie sur « interagir », sans téléportation.
## Il mesure ce qu'un joueur vivrait (durées, trajets, blocages) et signale les anomalies : bloqué plus de 3 s, tombé sous la carte, préparation impossible dans le temps, joueurs jamais servis.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/playtest/m17_playtest.gd -- --mission=m17 --no-companions
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var M17
var world
var mission
var player
var target := Vector3.ZERO
var go_active := false
var stuck_t := 0.0
var stuck_events := 0
var frames_walked := 0
var last_pos := Vector3.ZERO
var notes: Array = []


func _initialize() -> void:
	_run.call_deferred()


func note(s: String) -> void:
	notes.append(s)
	print("  • ", s)


func _bot(delta: float) -> Dictionary:
	if not go_active:
		return {"move": Vector2.ZERO, "yaw": player._last_yaw, "jump": false, "sprint": false}
	var d: Vector3 = target - player.global_position
	d.y = 0.0
	frames_walked += 1
	var v: float = Vector2(player.velocity.x, player.velocity.z).length()
	stuck_t = stuck_t + delta if v < 0.5 else 0.0
	if stuck_t > 3.0:
		stuck_events += 1
		stuck_t = 0.0
		note("bloqué à %.1f, %.1f en allant vers %.1f, %.1f" % [player.global_position.x, player.global_position.z, target.x, target.z])
	if d.length() < 1.0:
		return {"move": Vector2.ZERO, "yaw": atan2(-d.x, -d.z), "jump": false, "sprint": false}
	return {"move": Vector2(0, -1), "yaw": atan2(-d.x, -d.z), "jump": false, "sprint": d.length() > 6.0}


func walk_to(p: Vector3, tol := 1.2, max_s := 40.0) -> bool:
	target = p
	go_active = true
	var t := 0.0
	while t < max_s:
		await physics_frame
		t += 1.0 / 60.0
		var d: Vector3 = p - player.global_position
		d.y = 0.0
		if d.length() < tol:
			go_active = false
			return true
	go_active = false
	note("n'a pas atteint %.1f, %.1f en %d s" % [p.x, p.z, int(max_s)])
	return false


func press_e() -> void:
	mission.request_interact()
	for i in 3:
		await physics_frame


func _run() -> void:
	M17 = load("res://scripts/world/missions/mission_m17.gd")
	create_timer(900.0).timeout.connect(func(): printerr("ÉCHEC délai"); quit(2))
	world = load(WORLD).instantiate()
	root.add_child(world)
	for i in 120:
		await physics_frame
	mission = world.mission
	player = world.players_root.get_node("1")
	player.bot_input = Callable(self, "_bot")
	print("== Joueur testeur : mission 17 ==")
	var t0 := Time.get_ticks_msec()
	var fell := false
	# --- Préparation : 3 allers-retours ---------------------------------------------------------------------------------------------------
	var prep_start: float = mission.elapsed
	for ing in M17.INGREDIENTS:
		var ok1 := await walk_to(mission.local_to_world(M17.CRATES_L[ing]), 1.6)
		await press_e()
		var ok2 := await walk_to(mission.local_to_world(mission.barrel_local()) + Vector3(0, 0, 1.0), 2.4)
		await press_e()
		if player.global_position.y < -50.0:
			fell = true
		if not ok1 or not ok2:
			note("trajet impossible pour %s" % ing)
	var prep_s: float = mission.elapsed - prep_start
	note("préparation : %d ingrédients versés en %.0f s (limite %d s), breuvage %d %%" % [int(mission.data.loaded), prep_s, int(M17.PREP_TIME), int(mission.data.power)])
	if prep_s > M17.PREP_TIME * 0.75:
		note("ATTENTION : la préparation prend plus de 75 %% du temps (%.0f / %.0f s) : trop serré" % [prep_s, M17.PREP_TIME])
	# --- Service : le bot sert les rouges et le soigneur, laisse passer les autres -----------------------------------------------------------
	for i in 3:
		await physics_frame
	var counter_x: float = mission.local_to_world(mission.slot_local(1)).x
	var served_log: Array = []
	var guard := 0
	while mission.step == "service" and guard < 20000:
		guard += 1
		var best := -1
		var best_ttl := 999.0
		for i in 3:
			var s: Dictionary = mission.data.slots[i]
			if not s.is_empty() and (str(s.team) == "pic" or str(s.team) == "medic") and float(s.ttl) < best_ttl:
				best = i
				best_ttl = float(s.ttl)
		if best >= 0:
			var s: Dictionary = mission.data.slots[best]
			var ok := await walk_to(mission.local_to_world(mission.slot_local(best)) + Vector3(0, 0, 1.0), 1.4, 12.0)
			if ok and not (mission.data.slots[best] as Dictionary).is_empty():
				served_log.append("%s (ttl %.0f)" % [str(s.name), best_ttl])
				await press_e()
		else:
			await physics_frame
	var late := 0
	note("service : %d joueurs du Picogny servis sur 11 (%d partis sans boire)" % [int(mission.data.served_n) if int(mission.data.served_n) > 0 else _count(), int(mission.data.left_n)])
	# --- Seconde mi-temps et fin ----------------------------------------------------------------------------------------------------------
	for i in 60 * 40:
		if mission.step in ["done", "failed"]:
			break
		await physics_frame
	note("fin : %s, score %s, médaille « %s », cartons %d, joueurs de l'AS Frouch servis %d" % [mission.result, str(mission.data.final), mission.medal, int(mission.data.cards), int(mission.data.asf_sick)])
	if fell:
		note("ANOMALIE : le joueur est tombé sous la carte")
	var dur := (Time.get_ticks_msec() - t0) / 1000.0
	print("== %d blocages, %d images de marche, durée réelle %.0f s ==" % [stuck_events, frames_walked, dur])
	print("--- playtest m17 : %s" % ("OK" if stuck_events == 0 and not fell and mission.step == "done" else "À REGARDER"))
	quit(0)


func _count() -> int:
	var n := 0
	for b in mission.data.served:
		if bool(b):
			n += 1
	return n
