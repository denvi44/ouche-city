extends SceneTree
## Mission 23 « Les sangliers contre-attaquent » jouée de bout en bout : le joueur est un sanglier (avatar, modèle), l'aire d'autoroute est construite, chaque
## objet destructible réagit (pneus, denrées, objets cassables, Parigots), le score en euros et le combo montent, les quotas terminent la mission avec une prime
## de temps et une médaille ; le chrono écoulé la rate.
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/m23_flow.gd
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var fails := 0
var world
var mission
var player


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> bool:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)
	return cond


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func place(p: Vector2) -> void:
	player.global_position = Vector3(p.x, mission.ground_y(Vector3(p.x, 0, p.y)) + 0.3, p.y)
	player.velocity = Vector3.ZERO


## Le sanglier traverse `a` → `b` à `speed` m/s (positions imposées à chaque image : la mission mesure la vitesse).
func run_to(a: Vector2, b: Vector2, speed: float) -> void:
	place(a)
	await frames(2)
	var n := maxi(int(a.distance_to(b) / (speed / 60.0)), 1)
	for i in n:
		var q := a.lerp(b, float(i + 1) / float(n))
		player.global_position = Vector3(q.x, mission.ground_y(Vector3(q.x, 0, q.y)) + 0.3, q.y)
		player.velocity = Vector3.ZERO
		await frames(1)


func boot() -> bool:
	root.get_node("Net").mission_id = "m23"
	world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(90)
	mission = world.mission
	player = world.players_root.get_node_or_null("1")
	return mission != null and str(mission.get_script().resource_path).ends_with("mission_m23.gd") and player != null


func ents(k: String) -> Array:
	var out := []
	for e in mission.data.ents:
		if str(e.k) == k:
			out.append(e)
	return out


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): printerr("ÉCHEC délai dépassé"); quit(2))
	var M = load("res://scripts/world/missions/mission_m23.gd")
	print("== mission 23 : les sangliers ==")
	# --- Fonctions pures ----------------------------------------------------------------------------------------------------------------------
	check(M.combo_mult(0) == 1 and M.combo_mult(2) == 1 and M.combo_mult(3) == 2 and M.combo_mult(6) == 3 and M.combo_mult(40) == M.COMBO_MAX, "le combo : ×1, ×2 après 3 casses, ×3 après 6, plafonné")
	var rules := {"gold": {"score": 5200}, "silver": {"score": 3400}, "bronze": {"win": true}}
	check(M.medal_for_score(rules, 6000) == "gold" and M.medal_for_score(rules, 4000) == "silver" and M.medal_for_score(rules, 100) == "bronze", "médailles d'après les dégâts")
	check(M.wheels("citadine").size() == 4 and M.wheels("car").size() == 6, "4 roues pour une voiture, 6 pour le car")
	var w0: Vector2 = M.wheel_world("citadine", Vector2(100, 100), 0.0, 0)
	var w1: Vector2 = M.wheel_world("citadine", Vector2(100, 100), PI, 0)
	check(absf(w0.x - 99.13) < 0.01 and absf(w0.y - 101.22) < 0.01 and absf(w1.x - 100.87) < 0.01 and absf(w1.y - 98.78) < 0.01, "les roues suivent le cap du véhicule")
	check(M.fmt_eur(1234567) == "1 234 567" and M.fmt_eur(80) == "80", "montants en euros lisibles")
	check(M.flee_dir(Vector2(5, 0), Vector2(0, 0), Vector2(0, 20)).is_equal_approx(Vector2(1, 0)), "un Parigot fuit à l'opposé du sanglier")
	check(M.vehicles().size() == 6 and M.parigots().size() == 8 and M.food_spots().size() == 14 and M.props().size() >= 20, "de quoi tout casser sur l'aire")
	# --- Partie -------------------------------------------------------------------------------------------------------------------------------
	if not check(await boot(), "monde de la mission 23 : script, joueur"):
		quit(1)
		return
	check(player.avatar == "sanglier" and player.model is BoarModel, "le joueur est un sanglier (pas Tonton Gégé)")
	check(world.hero_id == 0, "aucun héros humain imposé")
	check(mission.step == "aire", "étape unique : l'aire (étape %s)" % mission.step)
	check(ents("veh").size() == 6 and ents("runner").size() == 8 and ents("food").size() == 14, "véhicules, Parigots et denrées en place")
	var anchor: Vector2 = mission._anchor()
	check(is_equal_approx(anchor.x, 1120.0) and is_equal_approx(anchor.y, 2070.0), "l'aire est sur le POI aire_autoroute")
	check(mission.get_parent().has_node("AireAutoroute"), "décor de l'aire construit (autoroute, bretelles, parking)")
	check(player.global_position.distance_to(Vector3(anchor.x, player.global_position.y, anchor.y + 43.0)) < 6.0, "le sanglier apparaît dans le bosquet, au sud de l'aire")
	# Pneus : on traverse une roue au galop.
	var car: Dictionary = ents("veh")[0]
	var xz0 := Vector2(car.x, car.z)
	var wp: Vector2 = M.wheel_world(str(car.shp), xz0, float(car.f), 0)
	var s0 := int(mission.data.score)
	var out := Vector2(signf(wp.x - xz0.x), 0.0) * 4.0          # on aborde la roue par le flanc : les autres roues restent hors de portée
	await run_to(wp + out, wp, 7.0)
	await frames(3)
	var car1: Dictionary = ents("veh")[0]
	check(int(car1.tires[0]) == 1 and int(mission.data.tires) >= 1, "une roue crevée au contact")
	check(int(mission.data.score) >= s0 + M.TIRE_VAL, "dégâts : +%d € (score %d)" % [M.TIRE_VAL, int(mission.data.score)])
	var t_before := int(mission.data.tires)
	await run_to(wp + out, wp, 7.0)
	await frames(3)
	check(int(mission.data.tires) == t_before, "une roue déjà à plat ne rapporte rien de plus")
	# Les trois autres roues : véhicule immobilisé, prime.
	for i in range(1, 4):
		var wq: Vector2 = M.wheel_world(str(car.shp), xz0, float(car.f), i)
		await run_to(wq + Vector2(signf(wq.x - xz0.x), 0.0) * 4.0, wq, 7.0)
		await frames(5)
	var car2: Dictionary = ents("veh")[0]
	check(bool(car2.imm) and int(mission.data.tires) >= 4, "quatre pneus à plat : véhicule immobilisé (prime)")
	check(int(mission.data.score) >= 4 * M.TIRE_VAL + M.TIRE_ALL, "la prime d'immobilisation est comptée (score %d)" % int(mission.data.score))
	# Combo : les casses enchaînées valent plus.
	check(int(mission.data.combo) >= 1, "le combo monte")
	# Denrées : un sanglier qui court dessus les pique.
	var f0: Dictionary = ents("food")[0]
	var nf := ents("food").size()
	await run_to(Vector2(f0.x, f0.z) + Vector2(0.0, 3.0), Vector2(f0.x, f0.z), 3.0)
	await frames(3)
	check(ents("food").size() < nf and int(mission.data.food) >= 1, "une denrée piquée (%d/%d)" % [int(mission.data.food), int(mission.data.need_f)])
	# Objet cassable : trop lent = rien ; en charge = casse (table : 2 coups).
	var tb: Dictionary = {}
	for e in ents("prop"):
		if str(e.shp) == "table":
			tb = e
			break
	var tx := Vector2(tb.x, tb.z)
	await run_to(tx + Vector2(0.0, 6.0), tx + Vector2(0.0, 1.8), 2.5)
	await frames(30)
	check(int(tb.hp) == 2 and not bool(tb.wr), "marcher doucement ne casse rien")
	var before := int(mission.data.score)
	for k in 2:
		await run_to(tx + Vector2(0.0, 7.0), tx + Vector2(0.0, 1.2), 8.0)
		await frames(40)
	check(bool(tb.wr) and int(mission.data.wrecked) >= 1, "la table de pique-nique cède au bout de deux charges")
	check(int(mission.data.score) >= before + int(tb.val), "dégâts de la table : +%d €" % int(tb.val))
	# Coup de défenses (E) : denrées et roues devant le groin.
	var f1: Dictionary = ents("food")[0]
	place(Vector2(f1.x, f1.z) + Vector2(0.0, -1.0))
	player.model.rotation.y = 0.0          # tête (+Z du modèle) vers +Z du monde
	await frames(3)
	var nf2 := ents("food").size()
	mission._a_gore(1)
	await frames(2)
	check(ents("food").size() < nf2, "le coup de défenses pique ce qui est devant")
	check(float(mission._a_cd.get(1, 0.0)) > 0.0, "recharge du coup de défenses")
	# Parigots : un sanglier qui charge les fait paniquer et fuir ; la panique se propage.
	var pg: Dictionary = ents("runner")[0]
	var pxz := Vector2(pg.x, pg.z)
	await run_to(pxz + Vector2(0.0, 8.0), pxz + Vector2(0.0, 4.0), 7.0)
	await frames(3)
	check(bool(pg.pan), "un Parigot panique devant un sanglier qui charge")
	var panicked := 0
	for e in ents("runner"):
		if bool(e.pan):
			panicked += 1
	check(panicked >= 1, "%d Parigot(s) en panique" % panicked)
	place(anchor + Vector2(0.0, 60.0))
	await frames(60 * 9)
	check(int(mission.data.fled) >= 1, "les Parigots paniqués quittent l'aire (%d partis)" % int(mission.data.fled))
	# Tout le reste pour finir : on force les quotas par les mêmes voies que le jeu.
	var score_mid := int(mission.data.score)
	var left_mid := float(mission.data.t_left)
	var guard := 0
	while mission.step == "aire" and guard < 12:
		guard += 1
		for e in ents("veh"):
			for i in (e.tires as Array).size():
				if int(e.tires[i]) == 0 and int(mission.data.tires) < int(mission.data.need_t):
					mission._a_puncture(e, i)
		for e in ents("food"):
			if int(mission.data.food) < int(mission.data.need_f):
				mission._a_eat(e)
		for e in ents("runner"):
			if int(mission.data.fled) < int(mission.data.need_p):
				mission._a_panic(e)
		place(anchor + Vector2(0.0, 60.0))
		await frames(60 * 8)
	check(mission.step == "done" and mission.result == "win", "quotas remplis : mission réussie (étape %s)" % mission.step)
	check(int(mission.data.final.bonus) > 0 and int(mission.data.score) > score_mid, "prime de temps : +%d € (reste %d s)" % [int(mission.data.final.bonus), int(float(mission.data.final.left))])
	check(mission.medal in ["bronze", "silver", "gold"], "médaille : %s, %s € de dégâts" % [mission.medal, M.fmt_eur(int(mission.data.score))])
	check(mission.result_text().contains("dégâts"), "texte de résultat : %s" % mission.result_text())
	world.queue_free()
	await frames(5)
	# --- Le chrono écoulé rate la mission ----------------------------------------------------------------------------------------------------
	check(await boot(), "second monde")
	mission.data.t_left = 0.5
	await frames(60)
	check(mission.step == "failed", "chrono écoulé sans les quotas : mission ratée")
	world.queue_free()
	await frames(5)
	print("--- m23 : %s" % ("OK" if fails == 0 else "%d ÉCHEC(S)" % fails))
	quit(0 if fails == 0 else 1)
