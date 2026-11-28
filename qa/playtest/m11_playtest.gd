extends SceneTree
## Joueur testeur de la mission 11 « Course de tracteurs » : monte dans le tracteur (E) puis CONDUIT vers chaque balise avec la vraie physique du véhicule (braquage
## proportionnel au cap, marche arrière si coincé). Mesure le temps par balise, les blocages et les fautes ; échoue si les deux tours du circuit boueux ne sont pas bouclés avec 25 % de marge, ou si un rival gagne.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/playtest/m11_playtest.gd -- --mission=m11 --no-companions
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var world
var mission
var player
var van
var stuck_events := 0
var back_t := 0.0
var back_dir := 1.0
var _chk_pos := Vector3.ZERO
var _chk_t := 0.0
var fails := 0
var legs: Array = []
var path: Array = []
var path_i := 0
var path_goal := Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func _drive(delta: float) -> Dictionary:
	var g: Array = mission.data.goal
	if g.size() != 2:
		return {"move": Vector2.ZERO, "jump": false}
	var goal := Vector2(float(g[0]), float(g[1]))
	var here := Vector2(van.global_position.x, van.global_position.z)
	if goal != path_goal:                   # nouvelle balise : trajectoire le long du circuit
		path_goal = goal
		path = legs[clampi(int(mission.data.points_done), 0, legs.size() - 1)]
		path_i = 0
	while path_i < path.size() - 1 and here.distance_to(Vector2(path[path_i][0], path[path_i][1])) < 4.5:
		path_i += 1
	var tgt := Vector2(path[path_i][0], path[path_i][1]) if path.size() > 0 else goal
	var dx: float = tgt.x - here.x
	var dz: float = tgt.y - here.y
	var err: float = wrapf(atan2(-dx, -dz) - van.rotation.y, -PI, PI)
	_chk_t += delta
	if _chk_t >= 1.5:
		if van.global_position.distance_to(_chk_pos) < 0.5 and back_t <= 0.0:
			back_t = 1.3
			back_dir = 1.0 if err > 0.0 else -1.0
			stuck_events += 1
			var hits := []
			for i in van.get_slide_collision_count():
				var c = van.get_slide_collision(i)
				hits.append("%s@%.1f,%.1f" % [str(c.get_collider().name), c.get_position().x, c.get_position().z])
			print("  contacts : ", hits)
			print("  blocage %d en (%.1f, %.1f) cap %.2f, vers (%.1f, %.1f), balise %d" % [stuck_events, here.x, here.y, van.rotation.y, tgt.x, tgt.y, int(mission.data.points_done)])
		_chk_pos = van.global_position
		_chk_t = 0.0
	if back_t > 0.0:
		back_t -= delta
		return {"move": Vector2(-back_dir * 0.8, 1.0), "jump": false}      # marche arrière, roues braquées du côté voulu
	# Un conducteur lève le pied dans les virages : le braquage diminue avec la vitesse (rayon de 10 m à fond, 4 m à mi-vitesse).
	var wanted := 7.0 if absf(err) < 0.25 else (4.0 if absf(err) < 0.7 else 2.5)
	var throttle := -1.0 if van.speed < wanted else 0.6
	return {"move": Vector2(clampf(-err * 2.0, -1.0, 1.0), throttle), "jump": false}


func _run() -> void:
	create_timer(600.0).timeout.connect(func(): printerr("ÉCHEC délai dépassé"); quit(2))
	root.get_node("Net").mission_id = "m11"
	world = load(WORLD).instantiate()
	root.add_child(world)
	for i in 120:
		await physics_frame
	mission = world.mission
	player = world.players_root.get_node("1")
	van = mission.van
	var rt = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://../qa/playtest/m11_route.json")))
	legs = rt.legs
	print("  trajectoire sur le circuit : %d m, %d tronçons" % [int(rt.longueur_m), legs.size()])
	print("== playtest m11 : tracteur à ", van.global_position, " ==")
	player.global_position = van.global_position + Vector3(2.5, 0.6, 0)
	await physics_frame
	mission.interact(1)
	for i in 5:
		await physics_frame
	check(van.driver == 1, "au volant du tracteur")
	var t0: float = mission.data.used
	var budget: float = float(mission._stage().get("time", 220.0))
	var gates: int = (mission._stage().points as Array).size() if mission._stage().has("points") else 4
	var last_done := 0
	var times: Array = []
	var guard := 0
	while mission.step == "course" and guard < 40000:
		guard += 1
		van.forced_input = _drive(1.0 / 60.0)
		await physics_frame
		var pd := int(mission.data.points_done)
		if pd != last_done:
			last_done = pd
			times.append(snappedf(float(mission.data.used) - t0, 0.1))
			print("  balise %d franchie à %.1f s (blocages : %d, fautes : %d)" % [pd, times[-1], stuck_events, int(mission.data.mist)])
	var total: float = times[-1] if times.size() == gates else 9999.0
	check(times.size() == gates, "les %d portes sont franchies au volant (%d)" % [gates, times.size()])
	check(total <= budget * 0.75, "course en %.0f s sur %.0f s (marge 25 %%)" % [total, budget])
	print("  blocages : ", stuck_events, " ; fautes : ", int(mission.data.mist), " ; vitesse max ", snappedf(van.max_speed, 0.1), " ; place ", int(mission.data.place), " ; médaille ", mission.medal)
	check(int(mission.data.place) == 1, "le tracteur du joueur gagne la course (place %d)" % int(mission.data.place))
	print("--- m11_playtest : %s" % ("OK" if fails == 0 else "%d ÉCHEC(S)" % fails))
	quit(0 if fails == 0 else 1)
