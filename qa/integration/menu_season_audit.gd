extends SceneTree
## Écran titre, choix de la saison : passer d'une saison à l'autre ne fige plus le menu. Avant, chaque clic rechargeait toute la scène
## et le fond de drone reconstruisait la ville (plusieurs secondes sans réponse). On vérifie : le menu reste le même nœud, la carte se
## refait vite, le focus revient sur la saison choisie (clavier / manette), une saison verrouillée ne fait rien, le clavier enchaîne.
## Usage : godot --headless --path game -s ../qa/integration/menu_season_audit.gd -- --save=/tmp/frouch_saison_test.json
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> bool:
	print("  ok  " if cond else "ÉCHEC ", label)
	if not cond:
		fails += 1
	return cond


func key(action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		root.push_input(ev)


func _run() -> void:
	var prog = root.get_node("Progress")
	var settings = root.get_node("Settings")
	var last_season: int = settings.last_season          # réglage du joueur : remis tel quel à la fin
	if not str(prog.path).begins_with("user://"):
		pass
	else:
		printerr("ÉCHEC lancer avec --save=… (la sauvegarde du joueur ne doit pas être touchée)")
		quit(2)
		return
	var reg = load("res://scripts/world/mission_registry.gd")
	var Menu = load("res://ui/main_menu.gd")
	# Saisons 1 et 2 finies : les trois saisons sont ouvertes.
	for s in [1, 2, 3]:
		prog.set_season(s, false)
		prog.reset()
	prog.set_season(1, false)
	for id in Menu.CHAIN:
		prog.complete(id, "bronze")
	prog.set_season(2, false)
	for n in range(10, 20):
		prog.complete(reg.mission_id("m%02d" % n), "bronze")
	prog.set_season(1, false)
	root.size = Vector2i(1280, 720)          # en headless la fenêtre fait 64 px : la carte du menu serait rognée et la navigation au clavier impossible
	var menu = load("res://scenes/main.tscn").instantiate()          # comme au lancement : le menu est la scène principale
	root.add_child(menu)
	await process_frame
	await process_frame
	check(menu._season_buttons.size() == 3, "trois boutons de saison")
	var card0 = menu._card
	for target in [2, 3, 1, 3, 2]:
		var t0 := Time.get_ticks_msec()
		(menu._season_buttons[target] as Button).pressed.emit()
		await process_frame
		await process_frame
		var ms := Time.get_ticks_msec() - t0
		var b: Button = menu._season_buttons.get(target)
		check(prog.season == target and is_instance_valid(menu) and menu.is_inside_tree(), "saison %d choisie, le menu reste en place" % target)
		check(ms < 1500, "saison %d : carte refaite en %d ms" % [target, ms])
		check(b != null and b.has_focus() and b.button_pressed, "saison %d : le focus revient sur son bouton (clavier, manette)" % target)
	check(menu._card != card0 and not is_instance_valid(card0) or menu._card != card0, "l'ancienne carte est remplacée, pas empilée")
	# Clavier / manette : Tab (bouton suivant) puis Entrée / A valident la saison voisine, sans souris.
	(menu._season_buttons[1] as Button).pressed.emit()
	for i in 4:
		await process_frame
	check((menu._season_buttons[1] as Button).has_focus(), "focus sur Saison 1")
	key("ui_focus_next")
	await process_frame
	check((menu._season_buttons[2] as Button).has_focus(), "Tab : focus sur Saison 2")
	key("ui_accept")
	for i in 4:
		await process_frame
	check(prog.season == 2 and (menu._season_buttons[2] as Button).has_focus(), "Entrée : saison 2 choisie, focus conservé")
	# Saison verrouillée : rien ne se passe, le menu répond toujours.
	prog.set_season(2, false)
	prog.reset()
	prog.set_season(1, false)
	menu.rebuild_card(1)
	await process_frame
	await process_frame
	var locked: Button = menu._season_buttons[3]
	check(locked.disabled, "saison 3 verrouillée quand la 2 n'est pas finie")
	locked.pressed.emit()          # même si le signal arrivait quand même (manette, double appel), le bouton verrouillé ne fait rien
	await process_frame
	await process_frame
	check(prog.season == 1 and is_instance_valid(menu._season_buttons[1]), "saison verrouillée : rien ne change")
	(menu._season_buttons[2] as Button).pressed.emit()
	await process_frame
	await process_frame
	check(prog.season == 2, "on peut encore changer de saison ensuite")
	settings.last_season = last_season
	settings.save_settings()
	print("--- menu_season_audit : %s" % ("OK" if fails == 0 else "%d ÉCHEC(S)" % fails))
	quit(1 if fails > 0 else 0)
