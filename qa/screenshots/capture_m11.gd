extends SceneTree
## Captures de la mission 11 « Course de tracteurs » : vue d'ensemble du circuit, grille de départ, et (circuit boueux) un virage relevé,
## les bosses, une flaque qui éclabousse. Les vues sont calculées depuis le parcours de la course : le même script sert aux captures avant / après.
## Usage : xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --rendering-driver vulkan --path game -s ../qa/screenshots/capture_m11.gd -- --out=DIR --mission=m11 --no-companions

const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var world
var mission
var cam: Camera3D
var player
var van
var prefix := "m11"


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func shot(out_dir: String, name: String) -> void:
	await frames(8)
	root.get_texture().get_image().save_png(out_dir.path_join("%s_%s.png" % [prefix, name]))
	print("[m11-captures] ", name)


func gy(p: Vector2) -> float:
	return float(mission.ground_y(Vector3(p.x, 0.0, p.y)))


func look(from: Vector3, to: Vector3) -> void:
	from.y = maxf(from.y, gy(Vector2(from.x, from.z)) + 1.6)
	cam.look_at_from_position(from, to, Vector3.UP)


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): push_error("[m11-captures] délai dépassé"); quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var out_dir: String = args.get("out", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/m11"))
	prefix = str(args.get("prefix", "m11"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	root.get_node("Net").mission_id = "m11"
	root.get_node("Settings").cinematics = false
	world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(60)
	world.day_night.running = false
	world.day_night.hour = 15.3
	world.day_night.apply()
	mission = world.mission
	player = world.players_root.get_node("1")
	van = mission.van
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 900.0
	world.add_child(cam)
	cam.make_current()
	var pts: PackedVector2Array = mission._race_pts
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var centre := (lo + hi) * 0.5
	var ext := maxf(hi.x - lo.x, hi.y - lo.y)
	var vp := Vector2(van.global_position.x, van.global_position.z)
	var fwd := Vector2(-sin(van.rotation.y), -cos(van.rotation.y))
	var side := Vector2(-fwd.y, fwd.x)
	player.global_position = van.global_position - Vector3(fwd.x * 3.5, -0.6, fwd.y * 3.5)
	await frames(30)
	# 1. Vue d'ensemble : le terrain de la course, vu de haut et de biais.
	var c3 := Vector3(centre.x, gy(centre), centre.y)
	var away := (centre - vp).normalized() if centre.distance_to(vp) > 5.0 else fwd
	var oside := Vector2(-away.y, away.x)
	look(c3 + Vector3(oside.x, 0, oside.y) * ext * 0.55 - Vector3(away.x, 0, away.y) * ext * 0.35 + Vector3(0, ext * 0.42, 0), c3)
	await shot(out_dir, "1_vue_ensemble")
	# 2. La grille de départ : les quatre tracteurs côte à côte, vus de derrière.
	var vg := Vector3(vp.x, van.global_position.y, vp.y)
	look(vg - Vector3(fwd.x, 0, fwd.y) * 13.0 + Vector3(side.x, 0, side.y) * 4.0 + Vector3(0, 5.5, 0), vg + Vector3(fwd.x, 0, fwd.y) * 14.0)
	await shot(out_dir, "2_grille_depart")
	var mud = mission.get("_mud")
	if mud == null:
		print("[m11-captures] pas de circuit boueux : captures « avant » seulement")
		quit(0)
		return
	# Départ : le joueur monte, la course est lancée, puis on avance le temps pour voir les rivaux sur le circuit.
	mission.interact(1)
	await frames(5)
	# 3. Un virage relevé : le tracteur du joueur posé dans la courbe, un rival derrière.
	var turn: Dictionary = mud.feature("virage")
	await _place_on_track(float(turn.s) - 6.0, -1.5, 6.0)
	var tp: Vector3 = mud.point(float(turn.s), 0.0)
	var tn: Vector2 = mud.normal_at(float(turn.s))
	look(tp - Vector3(tn.x, 0, tn.y) * float(turn.side) * 22.0 + Vector3(0, 8.0, 0), tp + Vector3(0, 0.5, 0))
	await shot(out_dir, "3_virage_releve")
	# 4. Les bosses et les ornières : le tracteur en plein saut de bosse.
	var bumps: Dictionary = mud.feature("bosses")
	await _place_on_track(float(bumps.s) - 6.0, -1.4, 7.5)
	var bp: Vector3 = mud.point(float(bumps.s) + 2.0, 0.0)
	var bn: Vector2 = mud.normal_at(float(bumps.s))
	var bd: Vector2 = mud.dir_at(float(bumps.s))
	look(bp + Vector3(bn.x, 0, bn.y) * 4.5 + Vector3(bd.x, 0, bd.y) * 14.0 + Vector3(0, 2.4, 0), bp + Vector3(0, 0.8, 0) - Vector3(bd.x, 0, bd.y) * 6.0 - Vector3(bn.x, 0, bn.y) * 1.5)
	await shot(out_dir, "4_bosses_ornieres")
	# 5. La flaque : le tracteur la traverse, la boue gicle.
	var fl: Dictionary = mud.feature("flaque")
	await _place_on_track(float(fl.s) - 4.5, float(fl.lat), 7.5, 0.45)
	var fp: Vector3 = mud.point(float(fl.s), float(fl.lat))
	var fd: Vector2 = mud.dir_at(float(fl.s))
	var fnn: Vector2 = mud.normal_at(float(fl.s))
	look(fp + Vector3(fd.x, 0, fd.y) * 4.0 - Vector3(fnn.x, 0, fnn.y) * 7.5 + Vector3(0, 3.4, 0), fp + Vector3(0, 0.3, 0) - Vector3(fd.x, 0, fd.y) * 1.0)
	await shot(out_dir, "5_flaque_eclaboussures")
	# 6. Derrière le tracteur, en pleine course.
	await _place_on_track(30.0, 1.4, 7.0)
	var vq: Vector3 = van.global_position
	var vf := Vector2(-sin(van.rotation.y), -cos(van.rotation.y))
	look(vq - Vector3(vf.x, 0, vf.y) * 9.0 + Vector3(0, 3.6, 0), vq + Vector3(vf.x, 0, vf.y) * 10.0)
	await shot(out_dir, "6_en_course")
	quit(0)


## Pose le tracteur du joueur sur le circuit (abscisse s, décalage lat), dans le sens de la course, lancé à `v` m/s, puis le laisse rouler `t` s.
func _place_on_track(s: float, lat: float, v: float, t := 0.7) -> void:
	var mud = mission._mud
	var p: Vector3 = mud.point(s, lat)
	var d: Vector2 = mud.dir_at(s)
	van.global_position = p + Vector3(0, 0.3, 0)
	van.rotation.y = atan2(-d.x, -d.y)
	van.velocity = Vector3(d.x, 0, d.y) * v
	van.speed = v
	van.forced_input = {"move": Vector2(0, -1), "jump": false}
	var n := int(t * 60.0)
	for i in n:
		await physics_frame
	await frames(2)
