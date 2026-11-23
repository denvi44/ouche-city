extends SceneTree
## La scène de sono de la mission 3 : depuis la rue (devant), de côté et de derrière, le joueur marche vers le repère et finit « sur scène ».
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/stage_walk_audit.gd

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0
var player
var inp := {"move": Vector2.ZERO, "yaw": 0.0, "jump": false, "sprint": false}


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func bot(_d := 0.0) -> Dictionary:
	return inp


func _run() -> void:
	create_timer(120.0).timeout.connect(func(): printerr("ÉCHEC délai"); quit(2))
	root.get_node("Net").mission_id = "m03"
	var world = load(WORLD).instantiate()
	root.add_child(world)
	for i in 100:
		await physics_frame
	var mission = world.mission
	player = world.players_root.get_node("1")
	player.bot_input = Callable(self, "bot")
	var camp: Vector3 = mission.zones.camp
	var face: float = mission.facings.camp
	for spec in [["devant", Vector3(0, 0, 9)], ["côté", Vector3(9, 0, 0)], ["derrière", Vector3(0, 0, -9)], ["coin", Vector3(7, 0, 7)]]:
		var start: Vector3 = camp + Basis(Vector3.UP, face) * spec[1]
		var y: float = world.builder.height_at(start.x, start.z)
		player.global_position = Vector3(start.x, y + 0.9, start.z)
		player.velocity = Vector3.ZERO
		for i in 20:
			await physics_frame
		var d: Vector3 = camp - player.global_position
		inp = {"move": Vector2(0, -1), "yaw": atan2(-d.x, -d.z), "jump": false, "sprint": false}
		var ok := false
		for i in 60 * 6:
			await physics_frame
			if mission.on_stage():
				ok = true
				break
		var dd := Vector2(player.global_position.x - camp.x, player.global_position.z - camp.z).length()
		check(ok, "marche vers la scène depuis « %s » : sur scène (distance %.1f m, hauteur %.2f m)" % [spec[0], dd, player.global_position.y - y])
		inp = {"move": Vector2.ZERO, "yaw": 0.0, "jump": false, "sprint": false}
	print("--- stage_walk_audit : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(1 if fails > 0 else 0)
