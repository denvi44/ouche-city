extends SceneTree
## Fonctions pures du moteur des missions bonus (MissionGeneric) : médailles, cône de vision des gardes, déplacement le long d'un chemin.
## Usage : godot --headless --path game -s ../qa/unit/run_generic_tests.gd
var fails := 0
var n := 0


func check(cond: bool, label: String) -> void:
	n += 1
	if not cond:
		fails += 1
		printerr("ÉCHEC ", label)


func _initialize() -> void:
	var G = load("res://scripts/world/missions/mission_generic.gd")
	var rules := {"gold": {"mistakes": 0, "time": 0.65}, "silver": {"mistakes": 2}}
	check(G.medal_for(rules, 0, 0.5) == "gold", "or : sans faute et rapide")
	check(G.medal_for(rules, 0, 0.8) == "silver", "argent : sans faute mais lent")
	check(G.medal_for(rules, 2, 0.3) == "silver", "argent : deux fautes")
	check(G.medal_for(rules, 3, 0.3) == "bronze", "bronze : trois fautes")
	var course := {"gold": {"mistakes": 0, "time": 0.65, "place": 1}, "silver": {"mistakes": 2, "place": 3}}
	check(G.medal_for(course, 0, 0.5, 1) == "gold", "course : or en tête")
	check(G.medal_for(course, 0, 0.5, 2) == "silver", "course : deuxième = argent même sans faute")
	check(G.medal_for(course, 0, 0.5, 4) == "bronze", "course : dernier = bronze")
	check(G.medal_for(course, 0, 0.5, 0) == "gold", "sans course : le rang est ignoré")
	check(G.sees(Vector2.ZERO, 0.0, Vector2(0, 5), 9.0, deg_to_rad(70)), "garde : voit droit devant")
	check(not G.sees(Vector2.ZERO, 0.0, Vector2(0, -5), 9.0, deg_to_rad(70)), "garde : ne voit pas derrière")
	check(not G.sees(Vector2.ZERO, 0.0, Vector2(0, 12), 9.0, deg_to_rad(70)), "garde : ne voit pas au-delà de sa portée")
	check(not G.sees(Vector2.ZERO, 0.0, Vector2(5, 3), 9.0, deg_to_rad(70)), "garde : ne voit pas hors du cône (59°)")
	check(G.sees(Vector2.ZERO, 0.0, Vector2(0.5, -0.5), 9.0, deg_to_rad(70)), "garde : sent qui est collé à lui")
	var path := [Vector2(0, 0), Vector2(10, 0)]
	check(G.along(path, 5.0).pos.distance_to(Vector2(5, 0)) < 0.01, "chemin : milieu à l'aller")
	check(G.along(path, 15.0).pos.distance_to(Vector2(5, 0)) < 0.01 and G.along(path, 15.0).dir.x < 0.0, "chemin : milieu au retour, sens inversé")
	check(G.along(path, 20.0).pos.distance_to(Vector2(0, 0)) < 0.01, "chemin : retour au départ")
	print("%d tests, %d échec(s)" % [n, fails])
	quit(0 if fails == 0 else 1)
