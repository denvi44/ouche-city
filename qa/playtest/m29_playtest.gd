extends SceneTree
## Joueur testeur de la mission 29 « La cave de la carrière » : un bot MARCHE (vraie physique, navigation des piétons) de la cour de la distillerie jusqu'au fût, le prend (E), le porte à travers le village
## jusqu'à la cave au fond de la carrière, et le livre (E). Mesure le temps de la première étape (budget 470 s) et les fautes (contrôleurs) ; échoue sans 20 % de marge.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/playtest/m29_playtest.gd -- --mission=m29 --no-companions
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var world
var mission
var player
var brain
var target := Vector3.ZERO
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): printerr("ÉCHEC délai dépassé"); quit(2))
	root.get_node("Net").mission_id = "m29"
	world = load(WORLD).instantiate()
	root.add_child(world)
	for i in 120:
		await physics_frame
	mission = world.mission
	player = world.players_root.get_node("1")
	var BrainC = load("res://scripts/ai/companion_brain.gd")
	brain = BrainC.new(player, mission, load("res://scripts/ai/road_nav.gd").load_default(), "playtest")
	player.bot_input = func(delta): return brain._walk_to(target, delta)
	print("== playtest m29 : départ ", player.global_position, " ==")
	var item: Dictionary = {}
	for e in mission.data.ents:
		if str(e.k) == "item":
			item = e
	var goal := Vector3(float(mission.data.goal[0]), 0.0, float(mission.data.goal[1]))
	goal.y = mission.ground_y(goal)
	target = Vector3(float(item.x), mission.ground_y(Vector3(float(item.x), 0, float(item.z))), float(item.z))
	var carrying := false
	var t_log := 0.0
	var guard := 0
	while mission.step == "fut" and guard < 60000:
		guard += 1
		var here := Vector2(player.global_position.x, player.global_position.z)
		if not carrying:
			if here.distance_to(Vector2(target.x, target.z)) < 2.0:
				mission.interact(1)
				await physics_frame
				carrying = (mission.data.carry as Dictionary).has(1)
				if carrying:
					print("  fût pris à %.0f s" % float(mission.data.used))
					target = goal
		elif here.distance_to(Vector2(goal.x, goal.z)) < 3.0:
			mission.interact(1)
		if float(mission.data.used) - t_log >= 40.0:
			t_log = float(mission.data.used)
			print("  %.0f s : à %.0f m du but, fautes %d, alerte %d %%" % [t_log, here.distance_to(Vector2(target.x, target.z)), int(mission.data.mist), int(mission.data.alert)])
		await physics_frame
	var used := float(mission.data.used)
	check(mission.step == "inspection", "le fût est livré à la cave (étape suivante : %s)" % mission.step)
	check(used <= 470.0 * 0.8, "trajet en %.0f s sur 470 s (marge 20 %%)" % used)
	print("  fautes : ", int(mission.data.mist))
	print("--- m29_playtest : %s" % ("OK" if fails == 0 else "%d ÉCHEC(S)" % fails))
	quit(0 if fails == 0 else 1)
