extends SceneTree
## Captures des repères de checkpoint (traversables, qui disparaissent une fois passés, le suivant esquissé) et du radar de l'essai routier.
##  --mission=m02 : contrôles de l'essai routier, puis le radar (au repos et au flash) ;
##  --mission=m01 : les portiques de la route du calva ;
##  --mission=m11 : la porte en cours et la suivante sur le circuit boueux.
## Le même script sert aux captures avant / après (il ne s'appuie que sur l'état public des missions).
## Usage : xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_checkpoints.gd -- --out=DIR --mission=m02 --no-companions

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var world
var mission
var cam: Camera3D
var mid := "m02"


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func save(out_dir: String, name: String) -> void:
	root.get_texture().get_image().save_png(out_dir.path_join("%s_%s.png" % [mid, name]))
	print("[cp-captures] ", name)


func shot(out_dir: String, name: String) -> void:
	await frames(8)
	save(out_dir, name)


func gy(p: Vector2) -> float:
	return float(world.builder.height_at(p.x, p.y))


func look(from: Vector3, to: Vector3) -> void:
	from.y = maxf(from.y, gy(Vector2(from.x, from.z)) + 1.5)
	cam.look_at_from_position(from, to, Vector3.UP)


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): push_error("[cp-captures] délai dépassé"); quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	mid = str(args.get("mission", "m02"))
	var out_dir: String = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/checkpoints"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Net").mission_id = mid
	root.get_node("Settings").cinematics = false
	world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(60)
	world.day_night.running = false
	world.day_night.hour = 15.3
	world.day_night.apply()
	mission = world.mission
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 900.0
	world.add_child(cam)
	cam.make_current()
	match mid:
		"m02":
			await _m02(out_dir)
		"m01":
			await _m01(out_dir)
		"m11":
			await _m11(out_dir)
	quit(0)


func _m02(out_dir: String) -> void:
	mission.deadline_hour = 99.0
	mission._finish_assembly()
	await frames(10)
	var car = world.van
	var total: float = RoadNav.length_of(mission.td_route)
	var player = world.players_root.get_node("1")
	player.global_position = Vector3(mission.zones.garage.x + 6, gy(Vector2(mission.zones.garage.x + 6, mission.zones.garage.z + 6)) + 0.6, mission.zones.garage.z + 6)
	# 1. Avant le premier contrôle : la voiture arrêtée sur l'itinéraire, la balise en cours devant.
	var d0 := total * 0.25 - 22.0
	var a: Vector2 = mission._route_point(d0)
	var b: Vector2 = mission._route_point(d0 + 4.0)
	var f := (b - a).normalized()
	car.global_position = Vector3(a.x, gy(a) + 0.6, a.y)
	car.rotation.y = atan2(-f.x, -f.y)
	car.velocity = Vector3.ZERO
	car.speed = 0.0
	car.forced_input = {"move": Vector2.ZERO, "jump": true}
	await frames(20)
	var cp0: Vector2 = mission.td_points[0]
	var eye := Vector3(a.x - f.x * 10.0, gy(a) + 5.0, a.y - f.y * 10.0)
	look(eye, Vector3(cp0.x, gy(cp0) + 3.0, cp0.y))
	await shot(out_dir, "1_controle_en_cours")
	# 2. Le même point de vue, une fois le contrôle 1 franchi : la balise a disparu.
	mission.cp_index = 1
	await shot(out_dir, "2_controle_passe")
	# 3. Le radar, au bord de la route.
	var rn: Node3D = world.get_node_or_null("Radar")
	var rp: Vector3
	var fwd := Vector2(0, -1)
	var r2: Vector2 = mission.td_radar
	var total4: float = RoadNav.length_of(mission.td_route) * 0.4
	fwd = (mission._route_point(total4 + 4.0) - mission._route_point(total4 - 4.0)).normalized()
	if rn != null:
		rp = rn.global_position
	else:
		rp = Vector3(r2.x, gy(r2), r2.y)
	var side := Vector2(-fwd.y, fwd.x)
	var cpos := r2 - fwd * 8.0 - side * 1.5           # en arrivant, côté route : le boîtier fait face
	look(Vector3(cpos.x, gy(cpos) + 2.4, cpos.y), rp + Vector3(0, 2.8, 0))
	# La voiture arrive devant le radar.
	var cpv := r2 - fwd * 3.0
	car.global_position = Vector3(cpv.x, gy(cpv) + 0.6, cpv.y)
	car.rotation.y = atan2(-fwd.x, -fwd.y)
	await frames(20)
	await shot(out_dir, "3_radar")
	var wide := r2 - fwd * 16.0 - side * 4.0
	look(Vector3(wide.x, gy(wide) + 4.0, wide.y), rp + Vector3(0, 2.0, 0))
	await shot(out_dir, "4_radar_route")
	# 5. Le flash.
	look(Vector3(cpos.x, gy(cpos) + 2.4, cpos.y), rp + Vector3(0, 2.8, 0))
	await frames(6)
	if mission.get("_flash_t") != null:
		mission._flash_t = 0.0
		await frames(2)
		save(out_dir, "5_radar_flash")


func _m01(out_dir: String) -> void:
	var player = world.players_root.get_node("1")
	for i in 600:
		if not mission.gates.is_empty():
			break
		await frames(1)
	if mission.gates.is_empty():
		push_error("[cp-captures] pas de portiques")
		return
	player.global_position = mission.van.global_position + Vector3(3, 0.6, 0)
	var g: Vector2 = mission.gates[0]
	var d: Vector2 = mission.gate_dirs[0]
	var eye := g - d * 20.0
	look(Vector3(eye.x, gy(eye) + 4.0, eye.y), Vector3(g.x, gy(g) + 2.0, g.y))
	await shot(out_dir, "1_portique_en_cours")
	mission.gate_idx = 1
	await shot(out_dir, "2_portique_passe")
	var g1: Vector2 = mission.gates[1]
	var d1: Vector2 = mission.gate_dirs[1]
	var e1 := g1 - d1 * 20.0
	look(Vector3(e1.x, gy(e1) + 4.0, e1.y), Vector3(g1.x, gy(g1) + 2.0, g1.y))
	await shot(out_dir, "3_portique_suivant")


func _m11(out_dir: String) -> void:
	var player = world.players_root.get_node("1")
	var van = mission.van
	player.global_position = van.global_position + Vector3(2.5, 0.6, 0)
	await frames(10)
	mission.interact(1)
	await frames(20)
	var goal: Array = mission.data.get("goal", [])
	if goal.is_empty():
		push_error("[cp-captures] pas de porte en cours")
		return
	var gp := Vector3(float(goal[0]), 0.0, float(goal[1]))
	gp.y = float(mission.ground_y(gp))
	var vp: Vector3 = van.global_position
	var dirv := Vector3(gp.x - vp.x, 0, gp.z - vp.z).normalized()
	look(vp - dirv * 10.0 + Vector3(0, 6.0, 0), gp + Vector3(0, 2.0, 0))
	await shot(out_dir, "1_porte_en_cours")
