extends SceneTree
## Missions annexes (balade d'après-mission, saison 1) : « Les 100 bouteilles de calva » puis le fromage à rapporter sans vomir.
## - fermées pendant la mission, ouvertes dans la balade, dans les trois saisons, avec UN SEUL compteur pour tout le jeu (annexes.json) ;
## - aucune bouteille sur la carte, même quand il en reste peu ;
## - on ramasse une bouteille en marchant dessus (à pied) et en roulant dessus (au volant) ; la sauvegarde la retient ;
## - à 100, la fromagère offre le fromage ; à pied, en marchant, on arrive chez soi sous la barre ; en courant, on vomit ; au volant,
##   des coups de frein et d'accélérateur font vomir, une conduite douce non ;
## - les 30 missions ne voient aucune bouteille (annexes inactives pendant une mission).
## Usage : godot --headless --fixed-fps 60 --path game -s ../qa/integration/annexes_audit.gd
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
var C
var fails := 0


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok  ", label)
	else:
		fails += 1
		printerr("ÉCHEC ", label)


func _initialize() -> void:
	_run.call_deferred()


func _open(key: String):
	var net = root.get_node("Net")
	net.leave()
	net.mission_id = key
	net.host_solo()
	var world = load(WORLD).instantiate()
	root.add_child(world)
	for f in 60:
		await physics_frame
	return world


func _roam(world) -> void:
	world.mission.step = "done"
	for f in 300:
		await physics_frame
		if world.after.active:
			break
	for f in 3:
		await physics_frame


func _close(world) -> void:
	world.queue_free()
	for f in 3:
		await physics_frame


func _walk_to(me, target: Vector3, sprint: bool, max_frames := 12000, c = null) -> bool:
	## Marche par les rues (itinéraire RoadNav) au rythme d'un marcheur chargé (ou d'un coureur), par petits pas posés au sol :
	## mesure la nausée sur la vraie durée du trajet.
	var speed: float = (7.5 if sprint else 4.2) * 0.7
	var nav = load("res://scripts/ai/road_nav.gd").load_default()
	var a = nav.closest_vertex(Vector2(me.global_position.x, me.global_position.z))
	var b = nav.closest_vertex(Vector2(target.x, target.z))
	var pts: Array = Array(nav.find_path(a, b))
	pts.append(Vector2(target.x, target.z))
	var wb = me.get_parent().get_parent().builder
	var k := 0
	for f in max_frames:
		if k >= pts.size():
			return true
		var p2: Vector2 = pts[k]
		var d := Vector2(p2.x - me.global_position.x, p2.y - me.global_position.z)
		if d.length() < 0.3:
			k += 1
			continue
		var stp := d.normalized() * minf(speed / 60.0, d.length())
		var nx: float = me.global_position.x + stp.x
		var nz: float = me.global_position.z + stp.y
		me.velocity = Vector3.ZERO
		me.global_position = Vector3(nx, wb.height_at(nx, nz) + 0.1, nz)
		await physics_frame
		if c and f % 600 == 0:
			print("    trajet %d s : point %d/%d, nausée %.0f" % [f / 60, k, pts.size(), c.nausea])
		if c and not c.carrying():
			return c.cheese() == "home"
	return false


## Décor de bourg (HomeDressing) : aucun objet (haie, muret, poubelle, voiture garée, tronc…) posé sur une bouteille, sur la fromagère ni devant la maison.
func _decor_clash(w, c) -> Array:
	var tiles: Array = []
	var manifest = CityBuilder.read_json("res://assets/city/manifest.json")
	for key in manifest.tiles:
		tiles.append(CityBuilder.read_json("res://assets/city/tiles/%s.json" % key))
	var pois: Array = (CityBuilder.read_json("res://assets/city/poi.json") as Dictionary).get("pois", [])
	var hd = load("res://scripts/world/home_dressing.gd").plan(tiles, pois, w.builder)
	var items: Array = []           # [genre, centre XZ, rayon]
	for kind in hd.out:
		var bb: AABB = StreetFurniture.kit(kind).mesh().get_aabb()
		var trunk: bool = kind in ["tree_lime", "thuja", "tree_apple"]
		for xf in hd.out[kind]:
			var cc: Vector3 = xf * (Vector3.ZERO if trunk else bb.get_center())
			var r := 0.3 if trunk else maxf(bb.size.x * xf.basis.get_scale().x, bb.size.z * xf.basis.get_scale().z) * 0.5 * 0.85
			items.append([kind, Vector2(cc.x, cc.z), r])
	for cx in hd.car_xfs:
		var o: Vector3 = cx[0].origin
		items.append(["voiture", Vector2(o.x, o.z), 2.2])
	var spots: Array = []
	for b in c.bottles:
		spots.append(["bouteille %d" % int(b.id), Vector2(float(b.x), float(b.z)), 0.3])
	spots.append(["fromagère", Vector2(float(c.data.fromagere.x), float(c.data.fromagere.z)), 0.6])
	spots.append(["maison", Vector2(float(c.data.maison.x), float(c.data.maison.z)), 0.6])
	var bad: Array = []
	for s in spots:
		for it in items:
			if (s[1] as Vector2).distance_to(it[1]) < float(s[2]) + float(it[2]):
				bad.append("%s sous %s (%.1f m, objet en %s)" % [s[0], it[0], (s[1] as Vector2).distance_to(it[1]), str(it[1])])
				break
	return bad


func _run() -> void:
	create_timer(900.0).timeout.connect(func(): printerr("ÉCHEC délai"); quit(2))
	C = load("res://scripts/world/annexes/annexe_calva.gd")
	var progress = root.get_node("Progress")
	progress.persist = false
	progress.set_season(1, false)
	progress.data = progress.fresh()
	progress.annexes = {}
	var w = await _open("m01")
	var ax = w.annexes
	var c = ax.calva
	check(c.total() == 100, "100 bouteilles chargées (%d)" % c.total())
	var clash: Array = _decor_clash(w, c)
	check(clash.is_empty(), "décor de bourg : rien posé sur les bouteilles, la fromagère ni la maison %s" % str(clash.slice(0, 12)))
	var folk = load("res://scripts/world/trade_folk.gd").new()
	w.add_child(folk)
	folk.setup(w, w.builder, (CityBuilder.read_json("res://assets/city/poi.json") as Dictionary).get("pois", []))
	var fp := Vector3(float(c.data.fromagere.x), 0.0, float(c.data.fromagere.z))
	var near_folk: Array = folk.spots.filter(func(sp): return Vector2(sp.pos.x - fp.x, sp.pos.z - fp.z).length() < 6.0)
	check(not folk.spots.is_empty() and near_folk.is_empty(), "pas de commerçant du décor sur le pas de porte de la fromagère (%d commerçants, %d trop près)" % [folk.spots.size(), near_folk.size()])
	folk.queue_free()
	await physics_frame
	check(not c.active, "pendant la mission : annexe fermée")
	await _roam(w)
	check(c.active, "balade : annexe ouverte")
	var me = c.local_player()
	# Ramassage à pied.
	var b: Dictionary = c.bottles[10]
	me.global_position = Vector3(float(b.x) + 6.0, float(b.y) + 0.5, float(b.z))
	for f in 10:
		await physics_frame
	check(c.flair() > 0.7, "flair près d'une bouteille (%.2f)" % c.flair())
	me.global_position = Vector3(float(b.x), float(b.y) + 0.3, float(b.z))
	for f in 12:
		await physics_frame
	check(c.found_count() == 1, "bouteille ramassée à pied (%d)" % c.found_count())
	check((progress.annexe_state("calva_100").found as Array).has(int(b.id)), "sauvegarde : bouteille %d retenue" % int(b.id))
	# Ramassage au volant (camionnette de la mission 1).
	var v = w.van
	if v:
		var b2: Dictionary = c.bottles[50]
		me.vehicle = v
		v.driver = 1
		v.controller = 1
		v.global_position = Vector3(float(b2.x) + 1.0, float(b2.y) + 0.6, float(b2.z))
		for f in 12:
			await physics_frame
		check(c.found_count() == 2, "bouteille ramassée au volant (%d)" % c.found_count())
		v.driver = 0
		v.controller = 0
		me.global_position = Vector3(float(b2.x) + 4.0, float(b2.y) + 0.5, float(b2.z) + 4.0)
		await physics_frame
	# Les autres d'un coup (la carte ne montre jamais de bouteille), puis la fromagère.
	for i in c.bottles.size() - 3:
		c.collect(i)
	check(ax.markers().filter(func(m): return str(m.get("label", "")) == "Calva").is_empty() and ax.markers().is_empty(), "plus que 3 bouteilles : aucune sur la carte")
	for i in c.bottles.size():
		c.collect(i)
	check(c.found_count() == 100 and c.cheese() == "offered", "100 bouteilles : le fromage est offert (%s)" % c.cheese())
	var npc: Vector3 = c.npc_pos()
	me.global_position = npc + Vector3(0.0, 0.3, 0.0) + (c.home_pos() - npc).normalized() * 1.5
	await physics_frame
	var r: Dictionary = ax.resolve(1, me.global_position)
	check(str(r.get("kind", "")) == "cheese", "fromagère : « %s »" % r.get("label", "—"))
	ax.interact(1)
	check(c.carrying() and me.carrying and me.carry_kind == "fromage_pourri", "on porte le Vieux Fétide")
	var markers: Array = ax.markers()
	check(markers.size() == 1 and str(markers[0].label) == "Chez vous", "balise : chez vous")
	# En courant : on vomit avant d'arriver (≈ 400 m).
	var home: Vector3 = c.home_pos()
	await _walk_to(me, home, true, 12000, c)
	check(c.cheese() == "offered" and not c.carrying(), "en courant tout le trajet : vomi (fromage de nouveau chez la fromagère)")
	var flaques: Array = c.get_children().filter(func(n): return str(n.name).begins_with("Flaque"))
	check(not flaques.is_empty(), "une flaque verte au sol")
	if not flaques.is_empty():
		var fy: float = flaques[0].global_position.y
		check(absf(fy - me.global_position.y) < 0.6, "la flaque est posée sur le sol, aux pieds du joueur (flaque %.2f, pieds %.2f)" % [fy, me.global_position.y])
	# En marchant : on arrive.
	me.global_position = npc + Vector3(0.0, 0.3, 0.0) + (home - npc).normalized() * 1.5
	await physics_frame
	ax.interact(1)
	check(c.carrying(), "second fromage")
	var ok: bool = await _walk_to(me, home, false, 12000, c)
	var st: Dictionary = progress.annexe_state("calva_100")
	check(ok and c.cheese() == "home", "en marchant : arrivé chez soi (nausée à l'arrivée %s %%)" % str(st.get("best_nausea")))
	check(int(st.tries) == 2 and progress.money() >= C.REWARD_MONEY, "deux essais, récompense versée (%d €)" % progress.money())
	# Au volant pour de vrai (camionnette de la mission 1) : la même minute de route, en douceur puis à la brute.
	if v:
		var results := []
		for style in ["douce", "brutale"]:
			st.cheese = "offered"
			me.global_position = npc + Vector3(0.0, 0.3, 0.0) + (home - npc).normalized() * 1.5
			await physics_frame
			ax.interact(1)
			me.vehicle = v
			v.driver = 1
			v.controller = 1
			var start: Vector3 = w.find_free_spawn(npc)
			v.global_position = start + Vector3(0, 0.5, 0)
			for f in 20:
				await physics_frame
			for f in 1800:
				var phase := f % 150
				if style == "douce":
					v.forced_input = {"move": Vector2(0.0, -0.35 if phase < 100 else 0.0), "jump": false}
				else:
					v.forced_input = {"move": Vector2(0.9 if phase < 50 else -0.9, -1.0 if phase < 110 else 1.0), "jump": phase >= 130}
				await physics_frame
				if not c.carrying():
					break
			v.forced_input = {}
			results.append(c.nausea if c.carrying() else 100.0)
			print("    conduite %s : nausée %.0f (vitesse finale %.0f km/h)" % [style, results[-1], v.speed_kmh()])
			c._drop_cheese(false)
			v.driver = 0
			v.controller = 0
			me.global_position = npc + Vector3(2, 0.5, 0)
			for f in 10:
				await physics_frame
		check(results[0] < 45.0, "camionnette, conduite douce 30 s : %.0f %%" % results[0])
		check(results[1] > results[0] + 25.0, "camionnette, conduite brutale 30 s : %.0f %% (bien plus)" % results[1])
	await _close(w)
	# Nausée au volant (fonction pure) : conduite douce contre conduite brutale sur 60 s.
	var soft := 0.0
	var hard := 0.0
	for i in 600:
		var t := i * 0.1
		soft = C.nausea_step(soft, 0.1, {"driving": true, "accel": 1.5, "kmh": 35.0, "bump": 2.0, "t": t})
		hard = C.nausea_step(hard, 0.1, {"driving": true, "accel": 9.0 if i % 30 < 10 else 2.0, "kmh": 60.0, "bump": 6.0, "t": t})
	check(soft < 40.0, "conduite douce 60 s : nausée %.0f" % soft)
	check(hard >= 100.0, "conduite brutale 60 s : vomi (%.0f)" % hard)
	check(C.nausea_step(50.0, 1.0, {"driving": true, "impact": 8.0, "t": 0.0}) > 70.0, "un choc à 8 m/s fait bondir la nausée")
	# Saisons 2 et 3 : la même chasse continue (un seul compteur pour tout le jeu).
	progress.annexes = {"calva_100": {"found": range(37), "cheese": "none", "tries": 0, "best_nausea": null}}
	var expect := 37
	for s in [[2, "m10"], [3, "m20"]]:
		progress.set_season(s[0], false)
		progress.data = progress.fresh()
		w = await _open(s[1])
		await _roam(w)
		var cs = w.annexes.calva
		check(cs.active and int(w.annexes.hud_state().get("total", 0)) == 100 and cs.found_count() == expect, "saison %d : chasse ouverte, le compteur continue (%d / 100, attendu %d)" % [s[0], cs.found_count(), expect])
		cs.collect(60 + s[0])
		expect += 1
		await _close(w)
	# Fichier commun : écrit puis relu ; fusion des anciennes progressions rangées dans chaque saison.
	progress.persist = true
	progress._custom = "/tmp/frouch_annexes_audit.json"
	DirAccess.remove_absolute("/tmp/frouch_annexes_audit_annexes.json")
	var before: Array = (progress.annexe_state("calva_100").found as Array).duplicate()
	progress.save_annexes()
	progress.annexes = {}
	progress.load_annexes()
	check(progress.annexe_state("calva_100").found == before and FileAccess.file_exists("/tmp/frouch_annexes_audit_annexes.json"), "annexes.json : écrit et relu (%d bouteilles)" % before.size())
	DirAccess.remove_absolute("/tmp/frouch_annexes_audit_annexes.json")
	progress.persist = false
	progress._custom = ""
	var merged: Dictionary = progress.merge_annexes([{"calva_100": {"found": [1, 2], "cheese": "none", "tries": 1, "best_nausea": 80}},
		{"calva_100": {"found": [2, 3], "cheese": "carrying", "tries": 2, "best_nausea": 60}}, {}])
	var mc: Dictionary = merged.get("calva_100", {})
	check(mc.get("found") == [1, 2, 3] and mc.get("cheese") == "offered" and int(mc.get("tries")) == 3 and int(mc.get("best_nausea")) == 60, "anciennes sauvegardes par saison fusionnées : %s" % str(mc))
	progress.set_season(1, false)
	root.get_node("Net").leave()
	print("annexes_audit : %s (%d échec(s))" % ["OK" if fails == 0 else "ÉCHEC", fails])
	quit(0 if fails == 0 else 1)
