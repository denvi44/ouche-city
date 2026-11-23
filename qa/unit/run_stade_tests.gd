extends SceneTree
## Tests purs du stade et de la seconde mi-temps (mission 17) : calendrier des pets, formation, bruits, bâtiments du stade.
## Usage : godot --headless --path game -s ../qa/unit/run_stade_tests.gd
var fails := 0


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func _initialize() -> void:
	var M = load("res://scripts/world/stade_match.gd")
	var F = load("res://scripts/world/fart_fx.gd")
	var weak: Array = M.fart_schedule(0.0, 0)
	var strong: Array = M.fart_schedule(100.0, 0)
	check(weak.size() == 3 and strong.size() == 7, "calendrier : 3 pets à puissance 0, 7 à puissance 100 (%d, %d)" % [weak.size(), strong.size()])
	var up := true
	for i in range(1, strong.size()):
		up = up and float(strong[i].s) > float(strong[i - 1].s)
	check(up and is_equal_approx(float(strong[0].s), 0.15) and is_equal_approx(float(strong[strong.size() - 1].s), 1.0), "calendrier : la force monte de 0,15 à 1")
	var d0 := float(strong[1].t) - float(strong[0].t)
	var dn := float(strong[strong.size() - 1].t) - float(strong[strong.size() - 2].t)
	check(dn < d0 and dn < 1.0, "calendrier : les intervalles raccourcissent (%.1f s → %.1f s)" % [d0, dn])
	check(float(M.fart_schedule(50.0, 3)[0].t) > float(M.fart_schedule(50.0, 0)[0].t), "calendrier : chaque joueur démarre à son rythme (décalage selon son numéro)")
	check(M.run_time(100.0, 0) > float(strong[strong.size() - 1].t) and M.run_time(100.0, 0) - float(strong[strong.size() - 1].t) == 1.0, "il court aux toilettes 1 s après son dernier pet")
	check(M.formation(1.0).size() == 11 and M.formation(-1.0).size() == 11, "formation : 11 joueurs par équipe (4-4-2 + gardien)")
	var gk1: Vector2 = M.formation(1.0)[0]
	var gk2: Vector2 = M.formation(-1.0)[0]
	check(gk1.x * gk2.x < 0.0 and absf(gk1.x) > 40.0, "formation : les gardiens sont dans leurs buts, chacun de son côté")
	check(F.sound_for(0.2) == "toot" and F.sound_for(0.9) == "toot_big" and F.life_for(1.0) > F.life_for(0.0), "bruit : petit pet court, gros pet long")
	var k = load("res://scripts/world/prop_kit.gd")
	check(k.stade().part_count() > 150 and k.buvette().part_count() > 60 and k.toilettes_seches().part_count() >= 15, "décors : stade, buvette et toilettes modélisés (%d, %d, %d pièces)" % [k.stade().part_count(), k.buvette().part_count(), k.toilettes_seches().part_count()])
	print("--- stade : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(1 if fails > 0 else 0)
