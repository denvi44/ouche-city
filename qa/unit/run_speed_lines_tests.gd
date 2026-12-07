extends SceneTree
## Tests purs des lignes de vitesse en véhicule : seuils, monotonie, réglage d'accessibilité, lissage.
## Usage : godot --headless --path game -s ../qa/unit/run_speed_lines_tests.gd
var fails := 0


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func _initialize() -> void:
	var S = load("res://ui/speed_lines.gd")
	check(S.target_level(0.0) == 0.0 and S.target_level(20.0) == 0.0, "à l'arrêt ou au pas, aucune ligne")
	check(S.target_level(S.START_KMH) == 0.0 and S.target_level(S.START_KMH + 5.0) > 0.0, "les lignes apparaissent juste après le seuil")
	check(S.target_level(S.FULL_KMH) == 1.0 and S.target_level(200.0) == 1.0, "pleine intensité au-delà du seuil haut")
	check(S.target_level(-60.0) == S.target_level(60.0), "la marche arrière rapide compte aussi")
	var up := true
	var prev := 0.0
	for k in range(0, 120, 4):
		var v: float = S.target_level(float(k))
		up = up and v >= prev
		prev = v
	check(up, "intensité croissante avec la vitesse")
	var layer = S.new()
	layer.drive(100.0, 0.1)
	check(layer.level > 0.0 and layer.level < 1.0, "montée lissée (%.2f après 0,1 s)" % layer.level)
	for i in 30:
		layer.drive(100.0, 0.1)
	check(layer.level == 1.0, "atteint 1 à vitesse soutenue")
	for i in 30:
		layer.drive(0.0, 0.1)
	check(layer.level == 0.0, "retombe à 0 à l'arrêt")
	root.get_node("Settings").speed_lines = false
	layer.drive(100.0, 5.0)
	check(layer.level == 0.0, "réglage désactivé : aucune ligne")
	layer.free()
	print("--- lignes de vitesse : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(1 if fails > 0 else 0)
