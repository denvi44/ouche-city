extends SceneTree
## Revue des comportements des personnages, mission par mission (solo, compagnons actifs) : on laisse vivre la mission ~40 s
## (le joueur attend au départ, puis se poste à l'objectif en cours) et on relève, pour chaque personnage visible (CharacterModel, oie) :
##  - téléportation (> 5 m en 0,2 s hors véhicule) ;            - glissement (se déplace alors que la pose impose l'immobilité ou l'assise) ;
##  - marche à reculons / en crabe (> 1 m/s, dos au mouvement) ; - flotte (> 0,6 m au-dessus du sol sans être en l'air) ;
##  - sous le sol ;                                             - dans un mur (le corps chevauche un décor solide) ;
##  - piétine (beaucoup de pas, presque aucun déplacement : bloqué contre quelque chose).
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/behavior_audit.gd -- [--only=m01,m02] [--sec=40] [--report=chemin.md]
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
const DT := 0.2
var report := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _keys(only: String) -> Array:
	var out: Array = []
	for i in range(1, 10):
		out.append("m%02d" % i)
	out.append_array(MissionRegistry.keys())
	if only != "":
		var keep := only.split(",")
		out = out.filter(func(k): return k in keep)
	return out


func _models(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Node3D and c.has_method("animate") and c.get("pose_override") != null:          # CharacterModel ou GooseModel (sans nommer les classes : script chargé avant les autoloads)
			out.append(c)
		else:
			_models(c, out)


func _who(m: Node) -> String:
	var n := m.get_parent()
	var prev: Node = m
	while n != null and n != current_scene and n.get_parent() != null:
		if n.get("peer_id") != null and n.get("display_name") != null:
			return str(n.display_name)
		if str(n.name) == "VieAmbiante":
			return "Passant de décor (%s)" % prev.name
		if n.get_parent() == current_scene or str(n.get_parent().name) in ["Joueurs", "Mission"]:
			return str(n.name)
		prev = n
		n = n.get_parent()
	return str(m.name)


func _body_of(m: Node) -> CollisionObject3D:
	var n := m.get_parent()
	for i in 6:
		if n == null:
			return null
		if n is CollisionObject3D:
			return n
		n = n.get_parent()
	return null


func _run() -> void:
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var sec := float(args.get("sec", 40.0))
	var net = root.get_node("Net")
	root.get_node("Settings").cinematics = false
	root.get_node("Settings").companions_help = args.has("companions")          # réglage par défaut du jeu : pas de compagnons qui suivent
	load("res://scripts/world/ambient_life.gd").force = true                    # passants et voitures de décor, comme en jeu
	report.append("# Revue des comportements des personnages\n")
	report.append("Chaque mission tourne %d s en solo, %s, avec les passants de décor (le joueur attend au départ puis se poste à l'objectif en cours). Relevés automatiques toutes les 0,2 s.\n" % [int(sec), "avec les compagnons" if args.has("companions") else "réglages par défaut (sans compagnons qui suivent)"])
	for key in _keys(str(args.get("only", ""))):
		net.leave()
		net.mission_id = key
		net.host_solo()
		var world = load(WORLD).instantiate()
		root.add_child(world)
		current_scene = world
		for f in 30:
			await physics_frame
		var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
		var issues := {}                 # "qui|type" -> {n, ex}
		var hist := {}                   # model id -> {p, path: [], pos: []}
		var t := 0.0
		var moved_player := false
		var count := 0
		while t < sec:
			for f in int(DT * 60.0):
				await physics_frame
			t += DT
			if not moved_player and t > sec * 0.4 and world.mission != null:
				moved_player = true
				var fm: Array = world.mission.focus_markers()
				var me = world.players_root.get_node_or_null("1")
				if me and not fm.is_empty() and not me.is_driving():
					var gx: float = fm[0].pos.x + 3.0
					var gz: float = fm[0].pos.z + 3.0
					me.global_position = world.find_free_spawn(Vector3(gx, world.builder.height_at(gx, gz) + 1.0, gz))
					me.velocity = Vector3.ZERO
					hist.clear()
			var models: Array = []
			_models(world, models)
			count = maxi(count, models.size())
			for m in models:
				if not is_instance_valid(m) or not m.is_visible_in_tree():
					continue
				var id: int = m.get_instance_id()
				var p: Vector3 = m.global_position
				var h: Dictionary = hist.get(id, {})
				hist[id] = {"p": p, "path": h.get("path", []), "pos": h.get("pos", [])}
				var who := _who(m)
				var hint := "t=%.0f s, (%.0f, %.0f)" % [t, p.x, p.z]
				var g: float = world.builder.height_at(p.x, p.z)
				# sol réel : rayon vers le bas (décors, scènes, socles)
				var ex: Array = []
				var body := _body_of(m)
				if body:
					ex.append(body.get_rid())
				var ray := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), p + Vector3(0, -4.0, 0), 1)
				ray.exclude = ex
				var hit := space.intersect_ray(ray)
				var floor_y: float = hit.position.y if not hit.is_empty() else g
				var air: bool = bool(m.airborne) or (_goose(m) and bool(m.flying))
				if not air and not bool(m.get("seated")) and p.y - maxf(floor_y, g) > 0.6:
					_add(issues, who, "flotte au-dessus du sol (%.1f m)" % (p.y - maxf(floor_y, g)), hint)
				if p.y < g - 0.35:
					_add(issues, who, "sous le sol (%.1f m)" % (g - p.y), hint)
				# dans un mur : petite capsule au niveau du torse contre les décors solides (couche 1)
				var q := PhysicsShapeQueryParameters3D.new()
				var cap := CapsuleShape3D.new()
				cap.radius = 0.18
				cap.height = 0.9
				q.shape = cap
				q.collision_mask = 1
				q.exclude = ex
				q.transform = Transform3D(Basis(), p + Vector3(0, 1.0, 0))
				var near_vehicle := false
				for v in world.get_tree().get_nodes_in_group("vehicles"):
					if (v as Node3D).global_position.distance_to(p) < 3.0:
						near_vehicle = true
				if not near_vehicle and not air:
					var hits := space.intersect_shape(q, 4)
					for hh in hits:
						var col = hh.get("collider")
						if col is StaticBody3D:
							_add(issues, who, "dans un décor solide (%s)" % _short(col), hint)
							break
				if h.is_empty():
					continue
				var d: Vector3 = p - (h.p as Vector3)
				var hv := Vector2(d.x, d.z).length()
				var spd := hv / DT
				if hv > 5.0 and not near_vehicle:
					_add(issues, who, "téléportation (%.0f m d'un coup)" % hv, hint)
					hist[id] = {"p": p, "path": [], "pos": []}
					continue
				var po: Dictionary = m.pose_override
				if spd > 0.8 and ((po.has("speed") and float(po.speed) < 0.3) or bool(m.get("seated"))):
					_add(issues, who, "glisse sans marcher (%.1f m/s, pose figée)" % spd, hint)
				if spd > 1.0:
					var fwd: Vector3 = m.global_transform.basis.z if _goose(m) else -m.global_transform.basis.z
					var ang := absf(Vector2(fwd.x, fwd.z).angle_to(Vector2(d.x, d.z)))
					if ang > deg_to_rad(110.0):
						_add(issues, who, "avance dos au mouvement (%.0f°)" % rad_to_deg(ang), hint)
				var path: Array = h.path.duplicate()
				var pos: Array = h.pos.duplicate()
				path.append(hv)
				pos.append(p)
				if path.size() > 25:              # fenêtre de 5 s
					path.pop_front()
					pos.pop_front()
					var walked := 0.0
					for x in path:
						walked += float(x)
					var net_d := Vector2((pos[-1] as Vector3).x - (pos[0] as Vector3).x, (pos[-1] as Vector3).z - (pos[0] as Vector3).z).length()
					if walked > 6.0 and net_d < 1.2:
						_add(issues, who, "piétine / tourne en rond (%.0f m parcourus, %.1f m de progrès en 5 s)" % [walked, net_d], hint)
						path.clear()
						pos.clear()
				hist[id] = {"p": p, "path": path, "pos": pos}
		var title: String = MissionRegistry.title(key) if MissionRegistry.has(key) else str(world.mission.title)
		report.append("\n## %s · %s\n" % [key, title])
		report.append("%d personnages suivis." % count)
		if issues.is_empty():
			report.append("Rien d'anormal relevé.")
		else:
			var ks: Array = issues.keys()
			ks.sort()
			for k in ks:
				var parts: PackedStringArray = k.split("|")
				report.append("- **%s** : %s, %d fois (ex. %s)" % [parts[0], parts[1], int(issues[k].n), issues[k].ex])
		print("[revue] %s : %d problème(s)" % [key, issues.size()])
		world.queue_free()
		current_scene = null
		for f in 3:
			await physics_frame
	var out := str(args.get("report", ProjectSettings.globalize_path("res://").path_join("../qa/screenshots/out/revue_comportements.md")))
	var fa := FileAccess.open(out, FileAccess.WRITE)
	fa.store_string("\n".join(report) + "\n")
	fa.close()
	print("[revue] rapport : ", out)
	net.leave()
	quit(0)


static func _goose(m: Node) -> bool:
	return m.get("_neck_g") != null


static func _short(n: Node) -> String:
	var s := str(n.name)
	var p := n.get_parent()
	if p != null:
		s = str(p.name) + "/" + s
	return s


func _add(issues: Dictionary, who: String, what: String, hint: String) -> void:
	# les valeurs chiffrées varient : on regroupe par type (ce qui précède la parenthèse)
	var kind := what.split(" (")[0]
	var k := who + "|" + kind
	if not issues.has(k):
		issues[k] = {"n": 0, "ex": "%s, %s" % [what.split(" (")[1].trim_suffix(")") if " (" in what else "", hint]}
	issues[k].n += 1
