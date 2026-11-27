extends SceneTree
## Tests purs de la mission 17 « Le Picogny FC » : ordre d'arrivée, puissance, score, médailles, effets des services.
## Usage : godot --headless --path game -s ../qa/unit/run_m17_tests.gd
var fails := 0


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func _initialize() -> void:
	var M = load("res://scripts/world/missions/mission_m17.gd")
	var r: Array = M.roster()
	var teams := {}
	for e in r:
		teams[e.team] = int(teams.get(e.team, 0)) + 1
	check(r.size() == 15 and teams.pic == 11 and teams.asf == 2 and teams.ref == 1 and teams.medic == 1, "arrivées : 11 du Picogny, 2 de l'AS Frouch, l'arbitre et le soigneur")
	var nums := {}
	for e in r:
		if e.team == "pic":
			nums[e.num] = true
	check(nums.size() == 11 and nums.has(1) and nums.has(11), "arrivées : les onze numéros du Picogny, gardien compris")
	check(str(r) == str(M.roster()), "arrivées : l'ordre est déterministe (identique chez tous les pairs)")
	check(M.power_for(0) == 25.0 and M.power_for(3) == 100.0 and M.power_for(9) == 100.0 and M.power_for(-1) == 25.0, "puissance : 25 de base, +25 par ingrédient, plafonnée à 100")
	var s_full: Vector2i = M.final_score(11, 100.0, 0, true)
	var s_weak: Vector2i = M.final_score(2, 40.0, 0, false)
	check(s_full == Vector2i(10, 2) and M.is_win(s_full), "score : tous servis à fond (%s) : victoire écrasante" % str(s_full))
	check(s_weak.y == 3 and not M.is_win(s_weak), "score : peu de monde et peu de breuvage (%s) : le Picogny en marque un de plus" % str(s_weak))
	check(M.final_score(6, 60.0, 0, false) == Vector2i(3, 2) and M.is_win(Vector2i(3, 2)), "score : 6 servis à 60 % : 3-2")
	check(M.final_score(6, 60.0, 4, false).x == 1, "score : deux joueurs de l'AS Frouch servis par erreur retirent un but chacun (4 erreurs → -2)")
	check(not M.is_win(Vector2i(2, 2)), "score : une égalité n'est pas une victoire")
	check(M.medal_for(Vector2i(10, 2), 11, 100.0, 0) == "gold", "médaille : or (9+ servis, 80 %+, sans carton, 3 buts d'écart)")
	check(M.medal_for(Vector2i(10, 2), 11, 100.0, 1) == "silver", "médaille : un carton fait perdre l'or")
	check(M.medal_for(Vector2i(3, 2), 6, 60.0, 0) == "silver" and M.medal_for(Vector2i(3, 2), 5, 60.0, 0) == "bronze", "médaille : argent à 6 servis, bronze sinon")
	check(M.medal_for(Vector2i(1, 3), 11, 100.0, 0) == "", "médaille : aucune en cas de défaite")
	check(M.serve_effect("pic").served == 1 and M.serve_effect("asf").sick == 1 and M.serve_effect("ref").card == 1 and float(M.serve_effect("medic").bonus) == 15.0, "services : effets selon l'équipe")
	print("--- m17 : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(1 if fails > 0 else 0)
