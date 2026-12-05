extends SceneTree
## Aucun PNJ d'une mission bonus ne traverse un mur : pour chaque étape qui anime des PNJ (nuisibles, gardes, fuyards, cible de tir), on entre dans l'étape avec le joueur immobile au lieu d'arrivée
## et on laisse 40 s de jeu s'écouler ; à chaque pas, chaque PNJ doit être hors de tout bâtiment (contours de la carte), et aucun pas ne doit enjamber un mur.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/npc_walls_audit.gd -- --mission=m10 --no-companions
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
const SECONDS := 80
var fails := 0
var key := ""


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mission="):
			key = a.substr(10)
	create_timer(900.0).timeout.connect(func(): printerr("ÉCHEC délai dépassé"); quit(2))
	root.get_node("Net").mission_id = key
	var world = load(WORLD).instantiate()
	root.add_child(world)
	for i in 90:
		await physics_frame
	var m = world.mission
	m._ensure_nav()
	var pl = world.players_root.get_node("1")
	print("== murs et PNJ : ", key, " ==")
	for i in m._stages.size():
		var st: Dictionary = m._stages[i]
		var moving: bool = st.has("pests") or str(st.kind) in ["stealth", "chase", "shoot", "defend"]
		if not moving:
			continue
		m.set_step(str(m.steps_order[i]))
		await physics_frame
		await physics_frame
		m.data.t_left = 99999.0
		m.data.t_total = 99999.0
		# Le joueur reste successivement à chacun des points utiles (objets, arrivée, départ) : les PNJ doivent le rejoindre en contournant les murs.
		var spots: Array = []
		for e in m.data.ents:
			if str(e.k) in ["item", "npc"] and spots.size() < 3:
				spots.append(Vector2(float(e.x), float(e.z)))
		if (m.data.goal as Array).size() == 2:
			spots.append(Vector2(float(m.data.goal[0]), float(m.data.goal[1])))
		var sp: Vector3 = m.spawn_hint()
		spots.append(Vector2(sp.x, sp.z))
		var inside := 0
		var jumps := 0
		var samples := 0
		var last := {}
		var per_spot: int = SECONDS * 60 / spots.size()
		for spot in spots:
			pl.global_position = Vector3(spot.x, m.ground_y(Vector3(spot.x, 0, spot.y)) + 0.8, spot.y)
			for f in per_spot:
				await physics_frame
				pl.global_position = Vector3(spot.x, m.ground_y(Vector3(spot.x, 0, spot.y)) + 0.8, spot.y)
				if m.step in ["done", "failed"]:
					break
				if f % 3 != 0:
					continue
				for e in m.data.ents:
					if not (str(e.k) in ["pest", "guard", "runner", "npc"]):
						continue
					var p := Vector2(float(e.x), float(e.z))
					samples += 1
					if m._walls._inside(p) or m._occupied(p):
						inside += 1
						if inside <= 3:
							printerr("  ", e.lab, " dans un mur en ", snappedf(p.x, 0.1), ", ", snappedf(p.y, 0.1))
					var id := int(e.id)
					if last.has(id):
						var q: Vector2 = last[id]
						if q.distance_to(p) > 0.05 and m._walls.crosses(q, p) and not m._walls._inside(q):
							jumps += 1
					last[id] = p
		check(inside == 0 and jumps == 0, "étape « %s » (%s) : %d relevés, %d dans un mur, %d traversées" % [str(st.id), str(st.kind), samples, inside, jumps])
	walk_tests(m)
	print("--- npc_walls %s : %s" % [key, "OK" if fails == 0 else "%d ÉCHEC(S)" % fails])
	quit(0 if fails == 0 else 1)


## Marche des nuisibles : depuis chacun de leurs points de départ vers des lieux du village (rues, places, lotissements), 5000 pas de 0,25 m (1 250 m) avec la vraie fonction de déplacement
## de la mission. Aucun pas ne doit finir dans un bâtiment ou un obstacle du monde, et le PNJ doit s'approcher de sa cible (pas collé à un mur dès le départ).
func walk_tests(m) -> void:
	var froms: Array = []
	for st in m._stages:
		for sp in st.get("pests", []):
			froms.append(m._xz(m.place_pos(sp.from, false)))
	if froms.is_empty():
		return
	var spots: Array = []
	for id in ["mairie", "supermarche", "camp_pommiers", "cave_gege", "garage_kevin", "eglise", "place_fete", "spawn_rue_sainte_foy", "fete_pomme", "van_gege"]:
		var poi: Dictionary = m.poi(id)
		if not poi.is_empty():
			spots.append(Vector2(float(poi.position[0]), float(poi.position[1])))
	var own: Array = []
	_places(m.gp, m, own)
	var sp0: Vector3 = m.spawn_hint()
	own.append(Vector2(sp0.x, sp0.z))
	var bad := 0
	var stuck := 0
	var stuck_own := 0
	var runs := 0
	var n := 0
	for f in froms:
		for goal in spots:
			n += 1
			var e := {"id": 99000 + n, "x": f.x, "z": f.y, "f": 0.0}
			m._rt[99000 + n] = {}
			var start: float = f.distance_to(goal)
			for i in 5000:
				m._walk(e, goal, 2.5, 0.1)
				var p := Vector2(float(e.x), float(e.z))
				if m._walls._inside(p) or m._occupied(p):
					bad += 1
					if bad <= 3:
						printerr("  pas dans un mur en ", snappedf(p.x, 0.1), ", ", snappedf(p.y, 0.1), " (de ", f, " vers ", goal, ")")
					break
				if p.distance_to(goal) < 2.0:
					break
			runs += 1
			if Vector2(float(e.x), float(e.z)).distance_to(goal) > start * 0.5 and start > 20.0:
				stuck += 1
				print("  collé : de ", f, " vers ", goal, " arrêté en ", Vector2(float(e.x), float(e.z)).snapped(Vector2(0.1, 0.1)))
	# Le parcours réel : de chaque départ de nuisible vers chaque lieu de la mission (objets, arrivées, repères) ; le PNJ doit s'en approcher (la moitié du chemin), sans rester collé à un mur.
	for f in froms:
		for goal in own:
			var e2 := {"id": 98000 + stuck_own + runs, "x": f.x, "z": f.y, "f": 0.0}
			m._rt[int(e2.id)] = {}
			var start2: float = f.distance_to(goal)
			if start2 < 20.0:
				continue
			if m._walls.grid_path(f, goal, 70.0, true).size() < 2:
				continue                                  # but enfermé (clôture, décor) : aucun chemin n'existe, personne ne peut s'en approcher
			for i in 5000:
				m._walk(e2, goal, 2.5, 0.1)
				var q := Vector2(float(e2.x), float(e2.z))
				if m._walls._inside(q) or m._occupied(q):
					bad += 1
					break
				if q.distance_to(goal) < 2.0:
					break
			runs += 1
			if Vector2(float(e2.x), float(e2.z)).distance_to(goal) > start2 * 0.5:
				stuck_own += 1
				print("  collé (lieu de la mission) : de ", f, " vers ", goal, " arrêté en ", Vector2(float(e2.x), float(e2.z)).snapped(Vector2(0.1, 0.1)))
	check(stuck_own == 0, "marche : aucun nuisible collé à un mur sur les lieux de la mission (%d)" % stuck_own)
	check(bad == 0, "marche : %d trajets, aucun pas dans un mur (%d)" % [runs, bad])
	print("  (trajets restés collés à un mur sans avoir fait la moitié du chemin : %d / %d)" % [stuck, runs])


## Tous les lieux {poi, off} d'un fragment de gameplay, en coordonnées monde (x, z).
func _places(node, m, out: Array) -> void:
	if node is Dictionary:
		if node.has("poi") and node.has("off"):
			out.append(m._place_xz(node))
		for k in node:
			_places(node[k], m, out)
	elif node is Array:
		for v in node:
			_places(v, m, out)
