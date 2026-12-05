extends SceneTree
## Tests purs de la mission 21 « Kenavo again ! » : victoire, médailles, cible du barman breton, chemises des supporters.
## Usage : godot --headless --path game -s ../qa/unit/run_m21_tests.gd
var fails := 0


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func _initialize() -> void:
	var M = load("res://scripts/world/missions/mission_m21.gd")
	check(M.is_win(5, 4) and not M.is_win(4, 4) and not M.is_win(3, 9), "victoire : strictement plus de supporters servis que le Breton (égalité = chouchen)")
	check(M.medal_for(17, 6) == "gold" and M.medal_for(15, 6) == "silver", "médaille : or (16 servis et 10 de mieux)")
	check(M.medal_for(16, 9) == "silver", "médaille : argent à 11 servis ou plus sans l'écart")
	check(M.medal_for(8, 6) == "bronze" and M.medal_for(6, 8) == "", "médaille : bronze pour une victoire simple, rien pour une défaite")
	var slots := [{"id": 1}, {}, {"id": 3}]
	check(M.breton_target(slots) == 2, "le Breton vise le client le plus à droite (son côté)")
	check(M.breton_target([{"id": 1}, {}, {}]) == 0 and M.breton_target([{}, {}, {}]) == -1, "il prend ce qui reste, et rien s'il n'y a personne")
	var free5 := [{}, {}, {}, {}, {}]
	check(M.arrival_slot(free5, 0) in [0, 1] and M.arrival_slot(free5, 1) in [3, 4], "arrivées à comptoir vide : un supporter sur deux de chaque côté")
	check(M.arrival_slot([{"id": 1}, {"id": 2}, {}, {}, {}], 2) in [3, 4], "côté Gégé chargé : le suivant va chez le Breton")
	check(M.arrival_slot([{}, {}, {}, {"id": 1}, {"id": 2}], 3) in [0, 1], "côté Breton chargé : le suivant va chez Gégé")
	check(M.arrival_slot([{"id": 1}, {"id": 2}, {}, {"id": 3}, {"id": 4}], 5) == 2 and M.arrival_slot([{"id": 1}, {"id": 2}, {"id": 5}, {"id": 3}, {"id": 4}], 6) == -1, "le milieu quand les côtés sont pleins, rien quand tout est plein")
	check(M.drink_color("calva") != M.drink_color("chouchen"), "deux breuvages, deux couleurs")
	check(M.fan_shirt(0) == M.fan_shirt(6) and M.fan_shirt(0) != M.fan_shirt(1), "chemises des supporters : déterministes")
	print("--- m21 : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(0 if fails == 0 else 1)
