extends SceneTree
## Doublage calé : lance la mission 1 comme un joueur (cinématiques actives, rendu requis), et journalise chaque réplique du jeu
## et chaque plan de cinématique avec l'heure de jeu. Vérifie qu'aucune réplique du jeu ne démarre pendant une scène et que
## l'introduction de Gégé est dite après la scène d'ouverture.
## Usage : xvfb-run godot --path game --fixed-fps 30 -s ../qa/integration/voix_synchro.gd
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(2400.0).timeout.connect(func(): printerr("ÉCHEC délai"); quit(2))
	root.get_node("Net").mission_id = "m01"
	var world = load(WORLD).instantiate()
	root.add_child(world)
	var frames := 0
	var during_cine: Array = []
	var lines: Array = []
	var saw_cine := false
	var dlg: DialoguePlayer = null
	var last_shot := -2
	while frames < 30 * 150:
		await process_frame
		frames += 1
		if dlg == null:
			dlg = world.get_node_or_null("Dialogues") as DialoguePlayer
			if dlg:
				dlg.line_started.connect(func(sp, _tx, id, sec, _tg):
					lines.append(id)
					print("[voix] %.1f s  réplique %s (%s, %.1f s)%s" % [frames / 30.0, id, sp, sec, "  PENDANT UNE SCÈNE" if DialoguePlayer.held() else ""])
					if DialoguePlayer.held():
						during_cine.append(id))
		if CinematicPlayer.active:
			saw_cine = true
			if CinematicPlayer.shot_index != last_shot:
				last_shot = CinematicPlayer.shot_index
				print("[voix] %.1f s  plan %d de la scène" % [frames / 30.0, last_shot])
		if saw_cine and not DialoguePlayer.held() and lines.has("m01_intro_05"):
			break
	check(saw_cine, "la scène d'ouverture a été jouée")
	check(during_cine.is_empty(), "aucune réplique du jeu pendant une scène (%s)" % str(during_cine))
	check(lines.has("m01_intro_01") and lines.has("m01_intro_05"), "l'introduction de Gégé et Kévin est dite en entier après la scène (%s)" % str(lines))
	print("%d échec(s)" % fails)
	quit(1 if fails > 0 else 0)
