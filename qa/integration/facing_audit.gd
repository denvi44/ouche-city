extends SceneTree
## Les personnages marchent la tête (le visage) vers l'avant : pour chaque `CharacterModel` en mouvement (joueurs, compagnons, PNJ de mission, passants), le visage (-Z du modèle) doit
## regarder dans le sens du déplacement. Mesure sur SECONDS secondes de jeu ; échec si un personnage qui se déplace regarde de dos ou de côté plus de 30 % du temps (le joueur qui longe un mur glisse de côté un peu plus d'un quart du temps : seuil à 30 % pour laisser de la marge entre macOS et Linux).
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/facing_audit.gd -- --mission=m10 [--sec=70]
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0
var key := ""
var seconds := 70


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mission="):
			key = a.substr(10)
		elif a.begins_with("--sec="):
			seconds = int(a.substr(6))
	create_timer(float(seconds) + 600.0).timeout.connect(func(): printerr("ÉCHEC délai dépassé"); quit(2))
	root.get_node("Net").mission_id = key
	var world = load(WORLD).instantiate()
	root.add_child(world)
	for i in 120:
		await physics_frame
	# Le joueur marche en décrivant de grands cercles (ni mur ni arrêt), puis sprinte : son modèle doit lui aussi avoir le visage devant.
	var pl = world.players_root.get_node_or_null("1")
	var yaw := [0.0]
	var frame := [0]          # temps de simulation (et non l'horloge murale : sous charge, le sprint tombait à des moments différents et le ratio de pas de côté flottait autour du seuil)
	if pl != null:
		pl.bot_input = func(delta):
			yaw[0] += 0.3 * delta
			return {"move": Vector2(0, -1), "yaw": yaw[0], "jump": false, "sprint": int(frame[0] / 480) % 2 == 1}
	var last := {}
	var stats := {}          # chemin -> [bien, de dos, de côté]
	for f in seconds * 60:
		await physics_frame
		frame[0] = f
		if f % 4 != 0:
			continue
		for m in world.find_children("*", "CharacterModel", true, false):
			var node := m as CharacterModel
			if not node.is_visible_in_tree():
				continue
			var id := node.get_instance_id()
			var pos := node.global_position
			if last.has(id):
				var d: Vector3 = pos - last[id]
				d.y = 0.0
				var sp := d.length() / (4.0 / 60.0)
				if sp > 1.2 and d.length() < 1.5:
					var fwd := node.global_transform.basis.z if node is GooseModel else -node.global_transform.basis.z          # le modèle d'oie est modelé tête vers +Z
					fwd.y = 0.0
					var dot := fwd.normalized().dot(d.normalized())
					var name := str(world.get_path_to(node)).replace("Joueurs/", "").replace("/Visuel/Modele", "").replace("/Modele", "")
					if name.begins_with("@") or name.length() > 40:
						name = "PNJ " + str(node.get_parent().name)
					var s: Array = stats.get(name, [0, 0, 0])
					if dot > 0.5:
						s[0] += 1
					elif dot < -0.5:
						s[1] += 1
					else:
						s[2] += 1
					stats[name] = s
			last[id] = pos
	print("== sens de marche : ", key, " (", seconds, " s) ==")
	var checked := 0
	for name in stats:
		var s: Array = stats[name]
		var total: int = s[0] + s[1] + s[2]
		if total < 15:
			continue
		checked += 1
		var ok: bool = float(s[0]) / float(total) >= 0.70
		print("  %s %-40s visage devant %d, de dos %d, de côté %d" % ["ok " if ok else "ÉCHEC", name, s[0], s[1], s[2]])
		if not ok:
			fails += 1
	if checked == 0:
		print("  (aucun personnage ne s'est déplacé assez longtemps)")
	print("--- facing %s : %s" % [key, "OK" if fails == 0 else "%d ÉCHEC(S)" % fails])
	quit(0 if fails == 0 else 1)
