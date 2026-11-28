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
	# Tir de slip : la victime a un radar sans « sixième sens » (near = 0) et ne se laisse saisir que par derrière.
	check(not G.sees(Vector2.ZERO, 0.0, Vector2(0.3, -0.8), 6.0, deg_to_rad(80), 0.0), "victime : ne sent pas le farceur collé dans son dos")
	check(G.sees(Vector2.ZERO, 0.0, Vector2(0.3, 0.8), 6.0, deg_to_rad(80), 0.0), "victime : voit qui arrive de face, même tout près")
	check(G.from_behind(Vector2.ZERO, 0.0, Vector2(0, -1.2)), "victime : saisie possible pile dans son dos")
	check(G.from_behind(Vector2.ZERO, 0.0, Vector2(0.8, -1.0)), "victime : saisie possible de trois quarts arrière (39°)")
	check(not G.from_behind(Vector2.ZERO, 0.0, Vector2(1.2, 0.0)), "victime : pas de saisie de côté")
	check(not G.from_behind(Vector2.ZERO, 0.0, Vector2(0, 1.2)), "victime : pas de saisie de face")
	check(G.from_behind(Vector2.ZERO, PI * 0.5, Vector2(-1.2, 0.0)) and not G.from_behind(Vector2.ZERO, PI * 0.5, Vector2(1.2, 0.0)), "victime tournée vers +X : son dos est côté -X")
	check(not G.from_behind(Vector2.ZERO, 0.0, Vector2.ZERO), "victime : pas de saisie depuis sa propre position")
	var h0: float = G.victim_heading(1.0, deg_to_rad(100), 8.0, 0.0)
	var h2: float = G.victim_heading(1.0, deg_to_rad(100), 8.0, 2.0)
	var hmax := 0.0
	for i in 80:
		hmax = maxf(hmax, absf(angle_difference(1.0, G.victim_heading(1.0, deg_to_rad(100), 8.0, float(i) * 0.1))))
	check(absf(h0 - 1.0) < 0.001 and absf(h2 - (1.0 + deg_to_rad(50))) < 0.001 and hmax <= deg_to_rad(50) + 0.001, "victime : balaie du regard ±50° autour de son cap")
	var hop_max := 0.0
	for i in 600:
		hop_max = maxf(hop_max, G.victim_hop(float(i) * 0.01))
	check(G.victim_hop(0.0) < 0.01 and G.victim_hop(0.31) > 0.9 and hop_max <= 1.2 and G.victim_hop(5.0) < 0.1, "victime : saute haut (%.2f m au plus), retombe, ne s'envole pas" % hop_max)
	var path := [Vector2(0, 0), Vector2(10, 0)]
	check(G.along(path, 5.0).pos.distance_to(Vector2(5, 0)) < 0.01, "chemin : milieu à l'aller")
	check(G.along(path, 15.0).pos.distance_to(Vector2(5, 0)) < 0.01 and G.along(path, 15.0).dir.x < 0.0, "chemin : milieu au retour, sens inversé")
	check(G.along(path, 20.0).pos.distance_to(Vector2(0, 0)) < 0.01, "chemin : retour au départ")
	print("%d tests, %d échec(s)" % [n, fails])
	quit(0 if fails == 0 else 1)
