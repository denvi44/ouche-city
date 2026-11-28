extends SceneTree
## Circuit boueux de la course de tracteurs (mission 11) : collisions cohérentes et conduite dans la boue, avec la vraie physique.
##  - la piste est construite (maillage tourné vers le ciel, bottes de paille des deux côtés) ;
##  - le tracteur repose SUR la boue (ni dedans ni au-dessus), y compris en franchissant les bosses, et n'en tombe jamais ;
##  - les bottes de paille arrêtent un tracteur lancé droit dessus ;
##  - les rivaux ne traversent jamais le tracteur du joueur (ils freinent ou se déportent) ;
##  - la boue fait glisser (la vitesse réelle s'écarte du cap en virage), une flaque ralentit ;
##  - en descendant du tracteur sur la piste, le joueur se retrouve sur la boue, pas sous la piste.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/m11_circuit.gd -- --mission=m11 --no-companions
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var world
var mission
var player
var van
var mud
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func place(s: float, lat: float, heading: Vector2, v := 0.0) -> void:
	var p: Vector3 = mud.point(s, lat)
	van.global_position = p + Vector3(0, 0.25, 0)
	van.rotation.y = atan2(-heading.x, -heading.y)
	van.velocity = Vector3(heading.x, 0, heading.y) * v
	van.speed = v
	van.reset_prediction()
	await frames(2)


func _run() -> void:
	create_timer(600.0).timeout.connect(func(): printerr("ÉCHEC délai dépassé"); quit(2))
	root.get_node("Net").mission_id = "m11"
	root.get_node("Settings").cinematics = false
	world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(120)
	mission = world.mission
	player = world.players_root.get_node("1")
	van = mission.van
	mud = mission._mud
	print("== circuit boueux m11 ==")
	check(mud != null and MudTrack.current == mud, "circuit construit et enregistré")
	if mud == null:
		quit(1)
		return
	print("  tour de %.0f m, %d bottes de paille" % [mud.length, mud.bales_count])
	check(mud.length > 250.0 and mud.length < 360.0, "boucle de 250 à 360 m (%.0f m)" % mud.length)
	check(mud.bales_count > 2.0 * mud.length / MudTrack.BALE_STEP * 0.85, "bottes de paille continues des deux côtés (%d)" % mud.bales_count)
	var mi := mud.get_node("Boue") as MeshInstance3D
	var arr: Array = mi.mesh.surface_get_arrays(0)
	var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var up := 0
	for nv in normals:
		if nv.y > 0.3:
			up += 1
	check(up > normals.size() * 0.95, "le maillage de la piste regarde le ciel (%d / %d normales)" % [up, normals.size()])
	var faces: PackedVector3Array = mi.mesh.get_faces()
	var fup := 0
	for k in range(0, faces.size(), 3):
		if (faces[k + 1] - faces[k]).cross(faces[k + 2] - faces[k]).y < 0.0:       # horaire vu d'en haut = face avant (convention Godot) : la collision porte par-dessus
			fup += 1
	check(fup > faces.size() / 3 * 0.95, "faces de collision orientées vers le haut (%d / %d)" % [fup, faces.size() / 3])
	# Le joueur monte : la course démarre.
	player.global_position = van.global_position + Vector3(2.5, 0.6, 0)
	await frames(2)
	mission.interact(1)
	await frames(5)
	check(van.driver == 1, "au volant du tracteur")
	var speeds := []
	for r in mission.data.rivals:                      # les rivaux attendent à l'autre bout du circuit pendant les essais de conduite
		speeds.append(float(r.v))
		r.v = 0.0
		r.s = mud.length * 0.5
	# 1. Posé sur la boue, sur les bosses comme au plat.
	var worst := 0.0
	var below := 0.0
	await place(14.0, 1.4, mud.dir_at(14.0), 6.0)
	for i in 300:
		var sl: Vector2 = mud.locate(van.global_position.x, van.global_position.z)
		var d: Vector2 = mud.dir_at(sl.x)
		var err: float = wrapf(atan2(-d.x, -d.y) - van.rotation.y, -PI, PI)
		van.forced_input = {"move": Vector2(clampf(-err * 2.0 + (sl.y - 1.4) * 0.15, -1.0, 1.0), -1.0), "jump": false}
		await physics_frame
		var sy: float = mud.surface_y(van.global_position.x, van.global_position.z)
		if not is_nan(sy):
			worst = maxf(worst, van.global_position.y - sy)
			below = maxf(below, sy - van.global_position.y)
	var s_end: float = mud.locate(van.global_position.x, van.global_position.z).x
	print("  après les bosses : s = %.0f, écart max au-dessus %.2f m, sous la surface %.2f m" % [s_end, worst, below])
	check(below < 0.2, "le tracteur ne s'enfonce jamais dans la piste (%.2f m)" % below)
	check(worst < 0.9, "il ne flotte pas au-dessus (%.2f m)" % worst)
	check(s_end > 45.0, "il a franchi les bosses en roulant (s = %.0f)" % s_end)
	# 2. Les bottes de paille arrêtent un tracteur lancé droit dessus (côté extérieur, ligne droite).
	var n: Vector2 = mud.normal_at(30.0)
	await place(30.0, -1.0, -n, 7.0)
	var max_out := 0.0
	for i in 180:
		van.forced_input = {"move": Vector2(0, -1), "jump": false}
		await physics_frame
		max_out = maxf(max_out, -float(mud.locate(van.global_position.x, van.global_position.z).y))
	print("  contre les bottes : centre du tracteur au plus à %.2f m de l'axe (bottes à %.2f m)" % [max_out, mud.hw + 0.8])
	check(max_out < mud.hw + 0.8, "les bottes de paille arrêtent le tracteur (%.2f m)" % max_out)
	# 3. Glisse dans la boue : en braquant à fond, la vitesse réelle s'écarte du cap.
	await place(20.0, -2.0, mud.dir_at(20.0), 7.5)
	var slip := 0.0
	for i in 60:
		van.forced_input = {"move": Vector2(1.0, -1.0), "jump": false}
		await physics_frame
		var hv := Vector2(van.velocity.x, van.velocity.z)
		var f := Vector2(-sin(van.rotation.y), -cos(van.rotation.y))
		if hv.length() > 2.0 and mud.in_puddle(van.global_position) < 0:
			slip = maxf(slip, absf(rad_to_deg(hv.angle_to(f))))
	check(slip > 4.0 and slip < 25.0, "ça glisse un peu dans la boue : dérive jusqu'à %.0f° (entre 4 et 25°)" % slip)
	# 4. Une flaque ralentit.
	var fl: Array = mud.puddles()[0]
	await place(float(fl[0]) - 1.0, float(fl[1]), mud.dir_at(float(fl[0])), 8.0)
	for i in 40:
		van.forced_input = {"move": Vector2(0, -1), "jump": false}
		await physics_frame
	var in_p: int = mud.in_puddle(van.global_position)
	print("  dans la flaque %d : %.1f m/s (max %.1f)" % [in_p, van.speed, van.max_speed])
	check(van.speed < van.max_speed * 0.8, "la flaque freine le tracteur (%.1f m/s)" % van.speed)
	# 5. Les rivaux ne traversent pas le tracteur arrêté dans leur couloir.
	for k in mission.data.rivals.size():
		mission.data.rivals[k].v = speeds[k]
	var lanes := [-1.4, -4.2, 4.2]                       # Dylan, Josette, M. Lepommier : leurs couloirs de départ
	for k in mission.data.rivals.size():
		var r: Dictionary = mission.data.rivals[k]
		r.s = 2.0 - 0.6 * k
		r.done = false
		r.stalled = 99.0
		r.lat = lanes[k]
		r.lg = lanes[k]
		r.bl = 0.0
	mission.data.race_t = 5.0
	var josette: Dictionary = mission.data.rivals[1]
	await place(14.0, float(josette.lat), mud.dir_at(14.0), 0.0)
	van.hold = true
	var overlap := 0
	var passed := false
	for i in 600:
		van.forced_input = {"move": Vector2.ZERO, "jump": false}
		await physics_frame
		var me: Vector2 = mud.locate(van.global_position.x, van.global_position.z)
		for r in mission.data.rivals:
			var ds: float = mud.delta_s(me.x, mud.wrap_s(float(r.s)))
			if absf(ds) < 3.4 and absf(float(r.lat) - me.y) < 2.2:
				overlap += 1
		if mud.delta_s(me.x, mud.wrap_s(float(josette.s))) > 4.0:
			passed = true
		if i % 30 == 0 and OS.get_environment("M11_TRACE") != "":
			print("    t%d tracteur (%.1f, %.1f) Josette (%.1f, %.1f) Dylan (%.1f, %.1f) Lepommier (%.1f, %.1f)" % [i, me.x, me.y, mud.wrap_s(float(josette.s)), float(josette.lat), mud.wrap_s(float(mission.data.rivals[0].s)), float(mission.data.rivals[0].lat), mud.wrap_s(float(mission.data.rivals[2].s)), float(mission.data.rivals[2].lat)])
	van.hold = false
	print("  Josette : s = %.1f, couloir %.1f (tracteur à s = 14, couloir %.1f)" % [float(josette.s), float(josette.lat), mud.locate(van.global_position.x, van.global_position.z).y])
	check(overlap == 0, "aucun rival ne traverse le tracteur arrêté (%d chevauchements)" % overlap)
	check(passed, "Josette contourne le tracteur arrêté par un couloir libre")
	# 6. Descendre du tracteur sur la piste : sur la boue, pas dessous.
	await place(40.0, 0.0, mud.dir_at(40.0), 0.0)
	await frames(20)
	mission.interact(1)
	await frames(30)
	var py: float = player.global_position.y
	var sy2: float = mud.surface_y(player.global_position.x, player.global_position.z)
	print("  joueur descendu : y %.2f, surface %.2f" % [py, sy2])
	check(van.driver == 0, "descendu du tracteur")
	check(is_nan(sy2) or py > sy2 - 0.15, "le joueur est sur la boue, pas sous la piste")
	print("--- m11_circuit : %s" % ("OK" if fails == 0 else "%d ÉCHEC(S)" % fails))
	quit(0 if fails == 0 else 1)
