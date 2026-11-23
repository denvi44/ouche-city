extends SceneTree
## Tests purs des sens d'infiltration (StealthSenses) : cône de vision, lumière, bruit, ouïe, jauge de détection, états d'alerte.
## Usage : godot --headless --path game -s ../qa/unit/run_stealth_tests.gd
var fails := 0


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func _initialize() -> void:
	var S = load("res://scripts/ai/stealth_senses.gd")
	# Cône de vision : 70° / 12 m
	var g := Vector2.ZERO
	var f := Vector2(1, 0)
	check(S.in_cone(g, f, Vector2(8, 0), 70.0, 12.0), "cône : devant, à 8 m : vu")
	check(not S.in_cone(g, f, Vector2(13, 0), 70.0, 12.0), "cône : devant mais au-delà de la portée : pas vu")
	check(not S.in_cone(g, f, Vector2(-5, 0), 70.0, 12.0), "cône : dans le dos : pas vu")
	check(S.in_cone(g, f, Vector2(6, 3), 70.0, 12.0) and not S.in_cone(g, f, Vector2(6, 6), 70.0, 12.0), "cône : 27° dans le cône, 45° hors cône de 70°")
	check(S.in_cone(g, f, Vector2(0.2, 0.1), 70.0, 12.0), "cône : collé au gardien : toujours vu")
	# Lumière
	check(is_equal_approx(S.light_exposure(1.0, false, false), 1.0) and is_equal_approx(S.light_exposure(1.0, true, false), 0.5) and is_equal_approx(S.light_exposure(1.0, true, true), 0.125), "lumière : plein phare 1, accroupi 0,5, accroupi derrière un couvert 0,125")
	check(is_equal_approx(S.light_exposure(2.0, false, false), 1.0) and S.light_exposure(-1.0, false, false) == 0.0, "lumière : bornée entre 0 et 1")
	# Bruit
	check(S.step_noise(S.Gait.RUN, "tole", true) > S.step_noise(S.Gait.WALK, "tole", true) and S.step_noise(S.Gait.WALK, "herbe", true) < S.step_noise(S.Gait.WALK, "gravier", true), "bruit : course > marche, herbe < gravier")
	check(S.step_noise(S.Gait.RUN, "gravier", false) == 0.0 and is_equal_approx(S.step_noise(S.Gait.CROUCH, "herbe", true), 0.075), "bruit : immobile = silence ; accroupi sur l'herbe = 0,075")
	# Ouïe
	check(S.heard(Vector2(0, 0), 1.0, Vector2(10, 0), 14.0, false) and not S.heard(Vector2(0, 0), 0.3, Vector2(10, 0), 14.0, false), "ouïe : un pas de course est entendu à 10 m, un pas d'herbe accroupi non")
	check(not S.heard(Vector2(0, 0), 1.0, Vector2(10, 0), 14.0, true) and S.heard(Vector2(0, 0), 1.0, Vector2(6, 0), 14.0, true), "ouïe : un mur divise la portée par deux")
	check(not S.heard(Vector2.ZERO, 0.0, Vector2(1, 0), 14.0, false), "ouïe : silence = rien à entendre")
	# Détection
	var near: float = S.detection_rate(2.0, 12.0, 1.0, 0.6)
	var far: float = S.detection_rate(11.0, 12.0, 1.0, 0.6)
	check(near > far and far > 0.0, "détection : plus vite de près que de loin (%.2f > %.2f)" % [near, far])
	check(S.detection_rate(5.0, 12.0, 0.0, 0.6) == 0.0 and S.detection_rate(20.0, 12.0, 1.0, 0.6) == 0.0, "détection : dans le noir ou hors portée : 0")
	check(S.detection_rate(5.0, 12.0, 1.0, 0.4) > S.detection_rate(5.0, 12.0, 1.0, 1.2), "détection : un gardien rapide à reconnaître détecte plus vite")
	var v: float = 0.0
	for i in 60:
		v = S.update_detection(v, 0.5, true, 1.0 / 30.0)
	check(is_equal_approx(v, 1.0), "jauge : pleine après quelques secondes vu")
	for i in 60:
		v = S.update_detection(v, 0.5, false, 1.0 / 30.0)
	check(v < 0.6 and v > 0.0, "jauge : redescend lentement dans l'ombre (%.2f)" % v)
	# États d'alerte
	var a = S.Alert
	check(S.next_alert(a.CALM, 0.0, false, 99.0, 0.0) == a.CALM, "alerte : rien ne se passe → calme")
	check(S.next_alert(a.CALM, 0.0, true, 0.0, 0.0) == a.INTRIGUED, "alerte : un bruit rend intrigué")
	check(S.next_alert(a.CALM, 0.4, false, 0.0, 0.0) == a.INTRIGUED, "alerte : jauge à 0,4 → intrigué")
	check(S.next_alert(a.INTRIGUED, 0.75, false, 0.0, 1.0) == a.SEARCH, "alerte : jauge à 0,75 → recherche")
	check(S.next_alert(a.SEARCH, 1.0, false, 0.0, 1.0) == a.ALARM and S.next_alert(a.CALM, 1.0, false, 0.0, 0.0) == a.ALARM, "alerte : jauge pleine → alarme (même depuis le calme)")
	check(S.next_alert(a.SEARCH, 0.2, false, 25.0, 25.0) == a.INTRIGUED and S.next_alert(a.INTRIGUED, 0.1, false, 8.0, 8.0) == a.CALM, "alerte : 20 s sans contact → intrigué ; 6 s de plus → calme")
	check(S.next_alert(a.ALARM, 0.5, false, 50.0, 50.0) == a.SEARCH and S.next_alert(a.ALARM, 0.5, false, 10.0, 10.0) == a.ALARM, "alerte : l'alarme ne retombe qu'après 45 s sans contact, vers « recherche »")
	check(S.alert_name(a.ALARM) == "alerte générale" and S.alert_name(a.CALM) == "calme", "alerte : libellés pour le HUD")
	print("--- stealth : ", "OK" if fails == 0 else "%d échec(s)" % fails)
	quit(1 if fails > 0 else 0)
