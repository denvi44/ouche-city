extends SceneTree
## Écran titre et sauvegarde : le menu se construit, « Continuer » vise la bonne mission, la sauvegarde fait l'aller-retour
## disque (écriture, relecture), une sauvegarde corrompue est refusée sans planter, « Nouvelle partie » efface tout.
## Usage : godot --headless --path game -s ../qa/integration/menu_save_audit.gd -- --save=/tmp/frouch_menu_test.json
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> bool:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)
	return cond


func Net_online() -> bool:
	return bool(load("res://scripts/net/network_manager.gd").ONLINE_ENABLED)


func _run() -> void:
	var prog = root.get_node("Progress")
	var Menu = load("res://ui/main_menu.gd")
	for s in [1, 2, 3]:                              # restes d'une exécution précédente (builder : /tmp persistant) : le test part d'une table rase
		DirAccess.remove_absolute(prog.path_for(s))
	prog.reset()
	check(Menu.next_mission_key() == "m01", "sans sauvegarde : on commence à la mission 1")
	check(prog.season_open(1) and not prog.season_open(2) and not prog.season_open(3), "sans sauvegarde : seule la saison 1 est ouverte")
	prog.complete("m01_calva_gege", "silver", {}, ["m02_tuning_samedi"])
	prog.add_money(150)
	prog.save()
	check(Menu.next_mission_key() == "m02", "après la mission 1 : « Continuer » mène à la mission 2")
	for id in ["m02_tuning_samedi", "m03_battle_sono", "m04_mechoui_saint_jean", "m05_vaches_en_goguette", "m06_courses_de_8h"]:
		prog.complete(id, "gold")
	check(Menu.next_mission_key() == "m07", "après la mission 6 : mission 7")
	prog.complete("m07_jus_de_pomme", "bronze")
	check(Menu.next_mission_key() == "m08", "après la mission 7 : mission 8")
	prog.complete("m08_oies_en_greve", "silver")
	check(Menu.next_mission_key() == "m09", "après la mission 8 : mission 9 (le siège des Bretons)")
	prog.complete("m09_siege_des_bretons", "gold")
	check(Menu.next_mission_key() == "m09", "saison 1 finie : « Continuer » rejoue la mission 9, pas de mission 10 dans cette saison")
	check(prog.season_open(2) and not prog.season_open(3), "saison 1 finie : la saison 2 s'ouvre, pas la 3")
	var money: int = prog.money()
	# Saison 2 : sa propre sauvegarde, elle s'ouvre sur la mission 10 sans exiger la saison 1
	var path1: String = prog.path
	prog.set_season(2, false)
	check(prog.season == 2 and prog.path != path1, "saison 2 : autre fichier de sauvegarde (%s)" % prog.path)
	prog.reset()
	check(prog.money() == 0 and not prog.is_done("m09_siege_des_bretons"), "saison 2 : argent et missions de la saison 1 absents")
	check(Menu.next_mission_key() == "m10", "saison 2 : on commence à la mission 10")
	var reg = load("res://scripts/world/mission_registry.gd")
	for n in range(10, 17):
		prog.complete(reg.mission_id("m%02d" % n), "bronze")
	check(Menu.next_mission_key() == "m17", "saison 2 : après la 16, la 17 (le Picogny FC)")
	check(reg.requires("m17") == "m16_dylan_veut_ses_pieces" and reg.requires("m10") == "" and reg.requires("m20") == "", "registre : chaque saison est une suite simple")
	for n in range(17, 20):
		prog.complete(reg.mission_id("m%02d" % n), "bronze")
	check(Menu.next_mission_key() == "m19", "saison 2 finie : « Continuer » rejoue la 19")
	check(prog.season_open(3), "saison 2 finie : la saison 3 s'ouvre")
	prog.set_season(3, false)
	prog.reset()
	check(Menu.next_mission_key() == "m20", "saison 3 : on commence à la mission 20")
	for n in range(20, 31):
		prog.complete(reg.mission_id("m%02d" % n), "bronze")
	check(Menu.next_mission_key() == "m30", "tout terminé : on peut rejouer la dernière (30)")
	prog.set_season(1, false)
	check(prog.season_open(3) and prog.season_finished(2), "depuis la saison 1 : la sauvegarde de la saison 2 est lue sur disque")
	# Aller-retour disque
	check(prog.money() == money and prog.is_done("m03_battle_sono") and prog.medal_of("m01_calva_gege") == "silver" and not prog.is_done("m10_foire_aux_fromages"), "relecture de la saison 1 : argent, missions et médailles conservés, rien des autres saisons")
	# Meilleure médaille conservée
	prog.complete("m01_calva_gege", "bronze")
	check(prog.medal_of("m01_calva_gege") == "silver", "une médaille moins bonne n'écrase pas la meilleure")
	# Menu : instanciation sans erreur
	var menu = Menu.new()
	root.add_child(menu)
	await process_frame
	var buttons := 0
	var stack: Array = [menu]
	var texts: Array = []
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button:
			buttons += 1
			texts.append((n as Button).text)
		stack.append_array(n.get_children())
	check(buttons >= 10, "le menu construit ses boutons (%d)" % buttons)
	check(texts.any(func(t): return t.begins_with("Continuer")), "bouton « Continuer »")
	check(Net_online() or not texts.any(func(t): return t in ["Héberger une partie", "Rejoindre"]), "jeu en ligne masqué : ni « Héberger » ni « Rejoindre »")
	check(texts.any(func(t): return t.begins_with("Nouvelle partie (efface")), "bouton « Nouvelle partie » avec confirmation")
	check(Menu.SOLO_MISSIONS.size() == Menu.CHAIN.size(), "menu : une entrée de mission par maillon de la chaîne")
	var mth: Theme = load("res://ui/theme_util.gd").make_material_theme()
	check(mth.has_stylebox("panel", "Card") and mth.has_stylebox("normal", "FilledButton") and mth.has_stylebox("focus", "TonalButton") and mth.has_stylebox("panel", "Chip"), "thème Material : carte, puce, boutons plein et tonal avec focus")
	check(texts.any(func(t): return str(t).begins_with("Jouer en solo (mission 1")), "menu : la mission 1 est toujours proposée")
	# Sauvegarde corrompue
	if prog.persist:
		var f := FileAccess.open(prog.path, FileAccess.WRITE)
		f.store_string("{pas du json")
		f.close()
		prog.load_save()
		check(prog.money() == 0 and not prog.is_done("m01_calva_gege"), "sauvegarde corrompue : nouvelle partie, pas de plantage")
	prog.reset()
	check(prog.money() == 0 and Menu.next_mission_key() == "m01", "nouvelle partie : tout est effacé")
	check(not prog.season_open(2) and Menu.season_lock_text(2).begins_with("Saison 2 : terminez d'abord la saison 1"), "saison 1 effacée : la saison 2 se referme")
	print("--- menu_save_audit : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(1 if fails > 0 else 0)
