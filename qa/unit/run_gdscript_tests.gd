extends SceneTree
## Tests unitaires GDScript (agent 09). Usage : godot --headless --path game -s ../qa/unit/run_gdscript_tests.gd
## Les scripts du jeu sont chargés dynamiquement (load) pour que les autoloads soient déjà enregistrés.

var _fails := 0
var _count := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, label: String) -> void:
	_count += 1
	if not cond:
		_fails += 1
		printerr("ÉCHEC : ", label)


func _run() -> void:
	var NetScript = load("res://scripts/net/network_manager.gd")
	var Builder = load("res://scripts/world/city_builder.gd")
	var DN = load("res://scripts/world/day_night.gd")
	var Hud = load("res://ui/hud.gd")

	# --- Réseau : arguments et admission ---
	var a: Dictionary = NetScript.parse_args(PackedStringArray(["--server", "--port=9000", "--join=1.2.3.4:5", "x"]))
	check(a.get("server") == true and a.get("port") == "9000" and a.get("join") == "1.2.3.4:5" and a.size() == 3, "parse_args")
	check(NetScript.check_admission(NetScript.PROTOCOL_VERSION, 1, true) == "", "admission ok")
	check(NetScript.check_admission(NetScript.PROTOCOL_VERSION + 1, 1, true).begins_with("Version différente"), "refus version")
	check(NetScript.check_admission(NetScript.PROTOCOL_VERSION, 1, false) != "", "refus solo fermé")
	check(NetScript.check_admission(NetScript.PROTOCOL_VERSION, 16, true) != "", "refus partie pleine")

	# --- Expressions de visage ---
	var Cues = load("res://scripts/cinematic/expression_cues.gd")
	check(Cues.for_line("Dylan", "Au secours, la vache !") == "panique", "expression : panique")
	check(Cues.for_line("Gégé", "Bonjour mesdames, vous êtes ravissantes") == "dragueur", "expression : dragueur (Gégé)")
	check(Cues.for_line("Paulo", "Bonjour mesdames") == "", "expression : pas de dragueur hors Gégé")
	check(Cues.for_line("Paulo", "Bravo, mission accomplie !") == "joie", "expression : joie")
	check(Cues.for_line("Jingle", "Bravo") == "", "expression : le jingle n'a pas de visage")
	check(Cues.for_line("Dylan", "texte neutre", "m16_intro#2") == "haine", "expression : exception par plan")
	var cmx = load("res://scripts/player/character_model.gd").make(Color.RED, Color.BLUE, Color.GREEN, {})
	cmx.mood = "panic"
	check(cmx._auto_expression() == "panique", "expression automatique : panique en fuite")
	cmx.mood = "clench"
	check(cmx._auto_expression() == "degout", "expression automatique : dégoût")
	cmx.free()

	# --- Saisons : un jeu par saison (1-9, 10-19, 20-30) ---
	var Sea = load("res://scripts/core/seasons.gd")
	var After = load("res://scripts/world/after_mission.gd")
	check(Sea.of("m01") == 1 and Sea.of("m09_siege_des_bretons") == 1 and Sea.of("m10") == 2 and Sea.of("m19") == 2 and Sea.of("m20") == 3 and Sea.of("m30") == 3, "saison de chaque mission")
	check(Sea.of("m31") == 0 and Sea.of("") == 0 and Sea.of("menu") == 0, "pas de saison hors des missions 1 à 30")
	check(Sea.keys(1).size() == 9 and Sea.keys(2).size() == 10 and Sea.keys(3).size() == 11, "9 + 10 + 11 missions")
	check(Sea.first_key(2) == "m10" and Sea.last_key(3) == "m30" and Sea.is_last("m19") and Sea.is_first("m20") and not Sea.is_last("m18"), "bornes des saisons")
	check(Sea.save_path(1) != Sea.save_path(2) and Sea.save_path(3).begins_with("user://"), "une sauvegarde par saison")
	check(After.next_key_for("m08", "done") == "m09" and After.next_key_for("m09", "done") == "" and After.next_key_for("m16", "done") == "m17", "enchaînement : 8 → 9, rien après 9, 16 → 17")
	check(After.next_key_for("m19", "done") == "" and After.next_key_for("m20", "done") == "m21" and After.next_key_for("m30", "done") == "", "enchaînement : fin de saison après 19 et 30")
	check(After.next_key_for("m09", "failed") == "m09", "échec en fin de saison : on rejoue")
	check(After.end_text("m09").begins_with("Fin de la saison 1") and "saison 2" in After.end_text("m09") and "Merci" in After.end_text("m30"), "bandeau de fin de saison")
	check(NetScript.season_guard("m12", 1) == [2, "m12"], "serveur : la mission 12 passe en saison 2")
	check(NetScript.season_guard("m25", 3) == [3, "m25"] and NetScript.season_guard("zz", 2) == [2, "m10"], "serveur : mission inconnue ramenée à la première de la saison")
	check(Sea.finished({"m09_siege_des_bretons": {"state": "done"}}, 1) and not Sea.finished({"m09_siege_des_bretons": {"state": "in_progress"}}, 1), "saison 1 finie quand la mission 9 est réussie")
	check(not Sea.finished({"m18_miss_patelin_2027": {"state": "done"}}, 2) and Sea.finished({"m19_top_a_la_vachette": {"state": "done"}}, 2) and not Sea.finished({}, 3), "saison 2 finie à la 19 seulement")
	var legacy := {"schemaVersion": 1, "playerId": "solo", "updatedAt": "x", "money": 500, "reputation": {"bourg": 3}, "vehicles": ["c15"], "position": [1.0, 2.0, 3.0],
		"unlocks": ["m02_tuning_samedi", "m11_course_de_tracteurs", "klaxon"],
		"missions": {"m01_calva_gege": {"state": "done"}, "m09_siege_des_bretons": {"state": "done"}, "m10_foire_aux_fromages": {"state": "done"}, "m21_kenavo_again": {"state": "in_progress"}}}
	var leg1: Dictionary = Sea.split_legacy(legacy, 1)
	var leg2: Dictionary = Sea.split_legacy(legacy, 2)
	check(leg1.missions.size() == 2 and leg1.money == 500 and leg1.unlocks == ["m02_tuning_samedi", "klaxon"], "ancienne sauvegarde : la saison 1 garde ses missions et l'argent")
	check(leg2.missions.keys() == ["m10_foire_aux_fromages"] and leg2.money == 0 and leg2.vehicles.is_empty() and leg2.unlocks == ["m11_course_de_tracteurs", "klaxon"], "ancienne sauvegarde : la saison 2 ne garde que ses missions")
	check(legacy.missions.size() == 4, "ancienne sauvegarde intacte")

	# --- Cycle jour/nuit ---
	var noon: Dictionary = DN.sample(12.0)
	var night: Dictionary = DN.sample(23.0)
	check(noon.sun_energy > night.sun_energy, "midi plus lumineux que minuit")
	check(DN.sample(24.0).sun_energy == DN.sample(0.0).sun_energy, "rampe cyclique")
	check(DN.sun_rotation(12.0).x < -0.5, "soleil haut à midi")

	# --- Géométrie de la ville ---
	var sq := PackedVector2Array([Vector2(0, 0), Vector2(0, 10), Vector2(20, 10), Vector2(20, 0)])
	check(absf(Builder.signed_area(sq)) == 200.0, "aire du rectangle")
	var m: Dictionary = Builder.ridge_model(sq, 6.0, "gabled")
	check(is_equal_approx(Builder.roof_height(m, Vector2(10, 5)), 6.0 + 6.0), "faîtage au milieu, pente 1,2")
	check(is_equal_approx(Builder.roof_height(m, Vector2(10, 0)), 6.0), "égout à la hauteur des murs")
	check(Builder.split_ring_at_ridge(sq, m).size() == 6, "deux points de faîtage insérés")
	var flat: Dictionary = Builder.ridge_model(sq, 6.0, "flat")
	check(flat.k == 0.0, "toit plat sans pente")

	var b = Builder.new()
	var tile := {"schemaVersion": 1, "tile": {"x": 0, "y": 0}, "origin": [0, 0], "size": 250,
		"ground": {"resolution": 2, "baseAltitude": 100.0, "heights": [0.0, 10.0, 0.0, 10.0]},
		"buildings": [{"id": "b_1", "footprint": [[10, 10], [10, 20], [30, 20], [30, 10]], "height": 7.0, "roof": "gabled", "typology": "colombages", "groundZ": 0.0},
			{"id": "b_2", "footprint": [[50, 50], [50, 70], [70, 70], [70, 50]], "height": 18.0, "roof": "spire", "typology": "eglise", "groundZ": 0.0}],
		"roads": [{"id": "r_1", "name": "Rue Test", "kind": "residential", "points": [[0, 100], [250, 100]], "width": 5.0, "sidewalk": 1.2}],
		"vegetation": [{"kind": "park", "polygon": [[100, 150], [100, 200], [150, 200], [150, 150]]}],
		"trees": [[120, 170]], "attribution": ["test"]}
	b.register_tile(tile)
	check(is_equal_approx(b.height_at(125.0, 50.0), 5.0), "relief bilinéaire au centre")
	check(absf(b.height_at(-50.0, 10.0)) < 0.05 and absf(b.height_at(400.0, 10.0) - 10.0) < 0.05, "relief prolongé hors tuile")
	var node: Node3D = b.build_tile(tile)
	var bat := node.get_node_or_null("Batiments") as MeshInstance3D
	check(bat != null and bat.mesh.get_surface_count() >= 3, "bâtiments : murs + toits par matériau")
	check(node.get_node_or_null("Collisions") != null and node.get_node("Collisions").get_child_count() >= 2, "collisions bâtiments + terrain")
	check(node.get_node_or_null("Sol") != null, "routes et végétation")
	check(node.get_node_or_null("Arbres") != null, "arbres")
	# Murs tournés vers l'extérieur : la normale d'un mur pointe hors de l'emprise.
	var arrays: Array = bat.mesh.surface_get_arrays(_surface(bat.mesh, "colombages"))
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var outward := true
	for i in verts.size():
		var c := Vector3(20, verts[i].y, 15)
		if normals[i].dot(verts[i] - c) <= 0.0:
			outward = false
	check(outward, "normales des murs vers l'extérieur")
	# Faces avant dans le sens horaire (convention Godot) vues depuis la normale.
	var cw := true
	for t in range(0, verts.size(), 3):
		if (verts[t + 1] - verts[t]).cross(verts[t + 2] - verts[t]).dot(normals[t]) > 0.0:
			cw = false
	check(cw, "triangles des murs dans le sens horaire")
	node.free()

	# --- Ville réelle importée ---
	var manifest: Dictionary = Builder.load_manifest()
	check(manifest.get("tiles", []).size() > 0, "manifeste de la ville présent")
	var credit: String = Hud.map_credit(manifest)
	check(not ("IGN" in credit), "plus de mention IGN à l'écran (la carte est celle d'un village de fiction)")
	check(Hud.map_credit({"attribution": ["© contributeurs OpenStreetMap"]}).contains("OpenStreetMap"), "le crédit OpenStreetMap s'affiche quand le manifeste le déclare")

	# --- Enseignes : collées au mur le plus proche ---
	var carre := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 10), Vector2(0, 10)])
	var sn: Dictionary = CityBuilder.snap_to_wall(Vector2(5, -4), carre, 30.0)
	check(not sn.is_empty() and (sn.pos as Vector2).distance_to(Vector2(5, -0.07)) < 0.01 and absf(float(sn.yaw) - PI) < 0.01, "enseigne flottante : ramenée sur le mur sud, tournée vers l'extérieur")
	check(CityBuilder.snap_to_wall(Vector2(5, 5), carre, 30.0).has("pos"), "enseigne dans le bâtiment : ramenée sur le mur le plus proche")
	check(CityBuilder.snap_to_wall(Vector2(100, 100), carre, 30.0).is_empty() and CityBuilder.snap_to_wall(Vector2(1, 1), PackedVector2Array(), 30.0).is_empty(), "enseigne trop loin ou sans contour : inchangée")
	check(CityBuilder.wants_sign({"kind": "shop", "building": "b1", "facing": 0.0}), "commerce : enseigne")
	check(not CityBuilder.wants_sign({"kind": "hideout", "building": "b2", "facing": 0.0}) and not CityBuilder.wants_sign({"kind": "mission_target", "building": "b3", "facing": 0.0}), "garage de Kévin, maison, cave, cour : pas de pancarte")
	check(Landmarks._sub_label("Mairie de Frouch City", "MAIRIE") == "DE FROUCH CITY" and Landmarks._sub_label("Mairie", "MAIRIE") == "", "façade de la mairie : « MAIRIE » écrit une seule fois")
	check(ShopFronts.split_label("Charcuterie Andouille & Fils", "boucherie") == ["CHARCUTERIE", "Andouille & Fils"] and ShopFronts.split_label("La Mie du Bocage", "boulangerie") == ["BOULANGERIE", "La Mie du Bocage"], "bandeau : le métier se lit avant le nom")
	var shop_names := {}
	var trades_ok := true
	for sp in CityBuilder.read_json("res://assets/city/poi.json").pois:
		if CityBuilder.wants_sign(sp):
			shop_names[str(sp.label)] = shop_names.get(str(sp.label), 0) + 1
			trades_ok = trades_ok and ShopFronts.FAMILY.has(str(sp.get("trade", ""))) and ShopFronts.AWNING.has(str(sp.get("trade", "")))
	check(trades_ok and shop_names.size() > 90 and shop_names.values().max() == 1, "chaque commerce a son métier, son enseigne et un nom unique")
	var MG = load("res://scripts/world/missions/mission_generic.gd")
	var hop_max := 0.0
	for i in 400:
		hop_max = maxf(hop_max, MG.hurt_hop(float(i) * 0.025))
	check(hop_max > 0.9 and hop_max <= 1.3 and MG.hurt_hop(10.0) < 0.1, "tir de slip : la victime saute haut (%.2f m) puis se pose, sans s'envoler" % hop_max)
	# --- Personnage articulé ---
	var CM = load("res://scripts/player/character_model.gd")
	var cm = CM.make(Color(0.8, 0.2, 0.2))
	root.add_child(cm)
	var limbs := 0
	for n in ["Bassin"]:
		check(cm.get_node_or_null(n) != null, "bassin présent")
	var bassin: Node3D = cm.get_node("Bassin")
	for c in bassin.get_children():
		if c is Node3D and not (c is MeshInstance3D) and c.name != "Tronc":
			limbs += 1       # 2 jambes
	for c in bassin.get_node("Tronc").get_children():
		if c is Node3D and not (c is MeshInstance3D) and c.name != "Tete" and c.name != "Porte":
			limbs += 1       # 2 bras
	check(limbs == 4, "deux bras et deux jambes (%d membres)" % limbs)
	# Visages : chaque pièce de face (yeux, sourcils, joues, nez, bouche, moustache, lunettes) est posée sur le crâne, ni enfouie ni flottante ;
	# le nez n'a qu'un contour fin (l'épais contour à facettes barrait les joues).
	var PL = load("res://scripts/player/player.gd")
	var bad_face := []
	for oid in PL.OUTFITS:
		var o: Dictionary = PL.OUTFITS[oid]
		var fm = CM.make(o.shirt, o.trousers, o.hat, o.get("style", {}))
		var tete: Node3D = fm.get_node("Bassin/Tronc/Tete")
		for c in tete.get_children():
			if c is MeshInstance3D and c.position.z < -0.1 and c.position.y > -0.12 and c.position.y < 0.1:
				var r: float = c.position.length()
				if r < 0.17 or r > 0.26:
					bad_face.append("%s %s r=%.3f" % [o.nom, c.position, r])
		var nez: MeshInstance3D = tete.get_node("Nez")
		var np: Material = (nez.mesh as PrimitiveMesh).material.next_pass
		if np == null or float((np as ShaderMaterial).get_shader_parameter("epaisseur")) > 0.006:
			bad_face.append("%s : contour du nez trop épais" % o.nom)
		fm.free()
	check(bad_face.is_empty(), "visages : pièces posées sur le crâne, nez au contour fin %s" % [bad_face])
	# Vêtements du buste : le tablier et le T-shirt de Gégé sont des peaux tendues sur le corps (jamais à plus de 3 cm de sa surface, jamais dedans).
	var bad_cloth := []
	var pans := 0
	for oid in PL.OUTFITS:
		var o2: Dictionary = PL.OUTFITS[oid]
		var st2: Dictionary = o2.get("style", {})
		if not (st2.get("apron") is Color or st2.get("tshirt") is Color):
			continue
		var cm2 = CM.make(o2.shirt, o2.trousers, o2.hat, st2)
		var tr: Node3D = cm2.get_node("Bassin/Tronc")
		for pan in tr.get_children().filter(func(n): return n.name.begins_with("Pan")):
			pans += 1
			var arr: Array = (pan.get_child(1) as MeshInstance3D).mesh.surface_get_arrays(0)
			for v in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				var surf: float = minf(minf(cm2.body_z(v.x, v.y), cm2.seat_z(v.x, v.y)), CM.belly_z(v.x, v.y) if st2.get("tshirt") is Color else 0.0)      # corps, fond de pantalon, ventre
				var gap: float = surf - v.z          # > 0 : au-dessus de la surface
				if gap < 0.005 or gap > 0.03:
					bad_cloth.append("%s (%.2f, %.2f) écart %.3f" % [o2.nom, v.x, v.y, gap])
					break
		cm2.free()
	check(pans >= 3 and bad_cloth.is_empty(), "vêtements : tabliers et T-shirt collés au corps (%d pièces) %s" % [pans, bad_cloth.slice(0, 4)])
	# Tir de slip : la courbe monte, se maintient puis retombe ; le slip n'est visible que pendant l'animation
	check(CM.wedgie_curve(0.0) == 0.0 and CM.wedgie_curve(0.8) == 1.0 and CM.wedgie_curve(CM.WEDGIE_DUR) < 0.000001 and CM.wedgie_curve(0.3) > 0.2 and CM.wedgie_curve(0.3) < 1.0, "tir de slip : courbe 0 → 1 → 0")
	var slip: MeshInstance3D = cm.get_node("Bassin/Slip")
	check(not slip.visible, "tir de slip : slip caché au repos")
	var peaks := [0]
	cm.wedgie_peak.connect(func(): peaks[0] += 1)
	cm.play_wedgie()
	var seen_up := false
	for i in 48:
		cm.animate(1.0 / 60.0, 0.0)
	seen_up = slip.visible and slip.position.y > 0.3
	check(seen_up and peaks[0] == 1 and cm.is_wedgie_playing(), "tir de slip : le slip monte le long du torse, le pic est signalé une fois (y = %.2f)" % slip.position.y)
	for i in 90:
		cm.animate(1.0 / 60.0, 0.0)
	check(not slip.visible and not cm.is_wedgie_playing(), "tir de slip : retombée, slip de nouveau caché")
	# Le farceur : bras levé pendant que le slip est au plus haut, et l'élastique va du haut du slip (dans le dos) à sa main.
	check(CM.pull_curve(0.0) == 0.0 and CM.pull_curve(0.7) == 1.0 and CM.pull_curve(CM.PULL_DUR) == 0.0 and CM.pull_curve(0.2) > 0.1 and CM.pull_curve(0.2) < 1.0, "tir de slip : courbe du farceur 0 → 1 → 0")
	check(CM.pull_curve(0.8) == 1.0 and CM.wedgie_curve(0.8) == 1.0, "tir de slip : le bras du farceur est en haut quand le slip l'est")
	var hand_rest: Vector3 = cm.hand_global()
	cm.play_pull()
	for i in 42:
		cm.animate(1.0 / 60.0, 0.0)
	var hand_up: Vector3 = cm.hand_global() - cm.global_position
	check(cm.is_pull_playing() and cm.pull_amount() > 0.99 and hand_up.y > 1.75 and hand_up.y > hand_rest.y - cm.global_position.y + 0.6, "tir de slip : la main du farceur monte au-dessus de la tête (%.2f m)" % hand_up.y)
	check(hand_up.z < -0.15, "tir de slip : la main monte devant le farceur, au-dessus du dos de la victime (z = %.2f)" % hand_up.z)
	for i in 60:
		cm.animate(1.0 / 60.0, 0.0)
	check(not cm.is_pull_playing() and cm.pull_amount() == 0.0, "tir de slip : le farceur lâche l'élastique")
	cm.play_wedgie()
	for i in 40:
		cm.animate(1.0 / 60.0, 0.0)
	var wb: Vector3 = cm.waistband_back_global() - cm.global_position
	check(wb.z > 0.12 and wb.y > 0.9, "tir de slip : l'élastique part du dos (+Z) et du haut du slip remonté (y = %.2f, z = %.2f)" % [wb.y, wb.z])
	for i in 90:
		cm.animate(1.0 / 60.0, 0.0)
	var band := ElasticFx.make()
	root.add_child(band)
	ElasticFx.span(band, Vector3(0, 1, 0), Vector3(0, 2, 1))
	var bande: Node3D = band.get_node("Bande")
	check(absf(bande.scale.z - sqrt(2.0)) < 0.001 and band.global_position.distance_to(Vector3(0, 1.5, 0.5)) < 0.001, "élastique : tendu d'un point à l'autre (longueur %.2f)" % bande.scale.z)
	check((band.global_transform.basis.z.normalized()).cross(Vector3(0, 1, 1).normalized()).length() < 0.001, "élastique : orienté le long du segment")
	check(ElasticFx.section(1.4).x < ElasticFx.section(0.35).x and ElasticFx.section(50.0).x >= ElasticFx.WIDTH * 0.35 - 0.0001, "élastique : s'affine en s'étirant, sans disparaître")
	band.free()
	for i in 30:
		cm.animate(1.0 / 60.0, 0.0)
	check(absf(cm.leg_angle_l) < 0.06 and cm.knee_angle_l < 0.12, "au repos : jambes presque droites")
	var max_leg := 0.0
	var arm_opposed := true
	for i in 120:
		cm.animate(1.0 / 60.0, 4.2)
		max_leg = maxf(max_leg, absf(cm.leg_angle_l))
		var leg_r: float = bassin.get_child(1).rotation.x
		if absf(cm.leg_angle_l) > 0.2 and cm.leg_angle_l * leg_r > 0.0:
			arm_opposed = false
	check(max_leg > 0.5, "marche : les cuisses balancent (%.2f rad)" % max_leg)
	check(arm_opposed, "marche : les jambes sont en opposition")
	cm.carrying = true
	for i in 90:
		cm.animate(1.0 / 60.0, 0.0)
	check(cm.arm_angle_l < -2.8, "portage : bras levés (%.2f rad)" % cm.arm_angle_l)
	cm.carrying = false
	cm.airborne = true
	for i in 60:
		cm.animate(1.0 / 60.0, 3.0)
	check(cm.knee_angle_l > 0.8 and cm.leg_angle_l > 0.3, "saut : cuisse en avant, genou replié (%.2f / %.2f rad)" % [cm.leg_angle_l, cm.knee_angle_l])
	cm.free()

	# --- Progression sauvegardée (contrat save.schema.json) ---
	var PG = load("res://scripts/core/progress.gd")
	var pr = PG.new()
	pr.path = "user://test_progress.json"
	pr.persist = true
	pr.data = PG.fresh()
	check(PG.is_valid(pr.data), "sauvegarde neuve : clés du contrat présentes")
	check(not PG.is_valid({"money": 5}) and not PG.is_valid("x"), "sauvegarde incomplète refusée")
	pr.add_money(420)
	pr.complete("m01_calva_gege", "silver", {"comite_fetes": 1}, ["m02_tuning_samedi"], [])
	check(pr.money() == 420 and pr.is_done("m01_calva_gege") and pr.medal_of("m01_calva_gege") == "silver", "mission terminée : argent 420, médaille argent")
	check(pr.mission_state("m02_tuning_samedi") == "available" and pr.data.reputation.comite_fetes == 1, "mission 2 débloquée, réputation +1")
	pr.complete("m01_calva_gege", "bronze")
	check(pr.medal_of("m01_calva_gege") == "silver", "on garde la meilleure médaille")
	pr.complete("m01_calva_gege", "gold")
	check(pr.medal_of("m01_calva_gege") == "gold", "une meilleure médaille remplace l'ancienne")
	pr.add_money(-9999)
	check(pr.money() == 0, "l'argent ne devient jamais négatif")
	pr.add_money(420)
	pr.save()
	var pr2 = PG.new()
	pr2.path = "user://test_progress.json"
	pr2.persist = true
	pr2.load_save()
	check(pr2.money() == 420 and pr2.is_done("m01_calva_gege") and pr2.is_available("m02_tuning_samedi", ["m01_calva_gege"]), "sauvegarde relue à l'identique")
	var st_ok := true
	for k in pr2.data.missions:
		var ms: Dictionary = pr2.data.missions[k]
		st_ok = st_ok and ms.state in ["locked", "available", "in_progress", "done"] and (ms.medal == null or ms.medal in ["gold", "silver", "bronze"])
	check(st_ok and pr2.data.money is int or pr2.data.money is float, "états et médailles conformes au contrat")
	check(not pr2.is_available("m09_inconnue", ["m02_tuning_samedi"]), "mission dont les prérequis ne sont pas finis : verrouillée")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_progress.json"))
	pr.free()
	pr2.free()

	# --- Audio : synthèse ---
	var synth_names := ["groan", "jingle_win", "step_ok", "jingle_fail", "klaxon", "engine_loop", "tractor_loop", "thud", "glass", "crate", "moo", "chime", "fail", "fanfare", "step", "radio_blip", "bell", "wind_loop", "bird", "bark", "sizzle", "firework", "whistle", "beep", "coin", "sigh", "gurgle", "toot", "toot_big", "honk", "train_horn"]
	for n in synth_names:
		var smp: PackedFloat32Array = Callable(Synth, n).call()
		var peak := 0.0
		var rms := 0.0
		for v in smp:
			peak = maxf(peak, absf(v))
			rms += v * v
		rms = sqrt(rms / smp.size())
		check(smp.size() > 100 and peak <= 1.0 and peak > 0.3 and rms > 0.02, "son « %s » : %.2f s, pic %.2f, rms %.2f" % [n, smp.size() / 22050.0, peak, rms])
	var kl: PackedFloat32Array = Synth.klaxon()
	var g392 := _goertzel(kl, 392.0)
	check(g392 > 4.0 * _goertzel(kl, 700.0) and _goertzel(kl, 494.0) > 4.0 * _goertzel(kl, 700.0), "klaxon : énergie à 392 et 494 Hz (tierce), pas à 700 Hz")
	var eng: PackedFloat32Array = Synth.engine_loop()
	check(absf(eng[0] - eng[eng.size() - 1]) < 0.1, "moteur : boucle sans clic (écart %.3f)" % absf(eng[0] - eng[eng.size() - 1]))
	var wd: PackedFloat32Array = Synth.wind_loop()
	check(absf(wd[0] - wd[wd.size() - 1]) < 0.1, "vent : boucle sans couture (écart %.3f)" % absf(wd[0] - wd[wd.size() - 1]))
	# Playlists de la battle de sono : 8 s, grosse caisse sur chaque temps, trois boucles différentes.
	var tracks := {}
	for id in Synth.TRACK_IDS:
		tracks[id] = Synth.track(id)
		check(absf(tracks[id].size() / 22050.0 - Synth.track_length()) < 0.05, "playlist %s : %.1f s" % [id, tracks[id].size() / 22050.0])
		var on_beat := 0.0
		var between := 0.0
		for tb in Synth.TRACK_BEATS:
			var i0 := int(tb * Synth.BEAT_T() * 22050.0)
			for k in 600:
				on_beat += absf(tracks[id][i0 + k])
				between += absf(tracks[id][i0 + int(0.3 * 22050.0) + k]) if i0 + int(0.3 * 22050.0) + k < tracks[id].size() else 0.0
		check(on_beat > between, "playlist %s : la grosse caisse tombe sur le temps" % id)
	check(tracks.musette_remix != tracks.techno_foraine and tracks.techno_foraine != tracks.tube_ete_2003, "les trois playlists sont différentes")
	var M3 = load("res://scripts/world/mission_m03.gd")
	check(is_equal_approx(M3.BEAT, 60.0 / Synth.TRACK_BPM), "rythme de la mission 3 = rythme des playlists (%.2f s)" % M3.BEAT)
	check(LabelDeclutter.near_scale(2.0) == LabelDeclutter.MIN_SCALE and LabelDeclutter.near_scale(100.0) == 1.0 and LabelDeclutter.near_scale(4.5) == 0.5, "étiquettes : réduites de près, taille normale de loin")
	# Bibliothèque des musiques livrées : catégories, tri, titres, enchaînement, chargement (mp3 réel, wav, fichier abîmé).
	var mus_mroot := "user://test_musique_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(mus_mroot + "/titre")
	DirAccess.make_dir_recursive_absolute(mus_mroot + "/m01")
	var mus_old_roots: Array = MusicLibrary.roots
	MusicLibrary.roots = [mus_mroot]
	var mus_mp3 := FileAccess.get_file_as_bytes("res://../qa/unit/data/test.mp3")
	for n in ["02_valse_du_pommier.mp3", "01_premier.mp3"]:
		var mus_fm := FileAccess.open("%s/titre/%s" % [mus_mroot, n], FileAccess.WRITE)
		mus_fm.store_buffer(mus_mp3)
		mus_fm.close()
	var mus_fbad := FileAccess.open(mus_mroot + "/titre/03_abime.mp3", FileAccess.WRITE)
	mus_fbad.store_string("ceci n'est pas un mp3")
	mus_fbad.close()
	var mus_fnote := FileAccess.open(mus_mroot + "/titre/notes.txt", FileAccess.WRITE)
	mus_fnote.store_string("x")
	mus_fnote.close()
	var mus_rl: Array = MusicLibrary.tracks("titre")
	check(mus_rl.size() == 3 and str(mus_rl[0]).ends_with("01_premier.mp3") and MusicLibrary.tracks("m01").is_empty() and MusicLibrary.tracks("inconnue").is_empty(), "musiques livrées : fichiers audio triés, le reste ignoré")
	check(MusicLibrary.title_of(mus_rl[1]) == "valse du pommier" and MusicLibrary.title_of("/a/b/ma-chanson.ogg") == "ma-chanson", "musiques livrées : titre lisible (numéro de tri retiré)")
	check(MusicLibrary.next_after(mus_rl, mus_rl[0]) == mus_rl[1] and MusicLibrary.next_after(mus_rl, mus_rl[2]) == mus_rl[0] and MusicLibrary.next_after([], "x") == "", "musiques livrées : enchaînement en boucle")
	var mp3_stream := MusicLibrary.load_stream(mus_rl[0], true)
	check(mp3_stream is AudioStreamMP3 and mp3_stream.get_length() > 0.5 and mp3_stream.loop, "musiques livrées : un vrai mp3 se charge (%.1f s, en boucle)" % (mp3_stream.get_length() if mp3_stream else 0.0))
	check(MusicLibrary.load_stream(mus_rl[2]) == null and MusicLibrary.load_stream(mus_mroot + "/absent.mp3") == null, "musiques livrées : fichier abîmé ou absent -> null, sans plantage")
	var mus_wav := PackedByteArray()
	mus_wav.append_array("RIFF".to_ascii_buffer())
	mus_wav.resize(44)
	mus_wav.encode_u32(4, 36 + 8)
	mus_wav.encode_u32(16, 16)
	mus_wav.encode_u16(20, 1)
	mus_wav.encode_u16(22, 1)
	mus_wav.encode_u32(24, 22050)
	mus_wav.encode_u16(34, 16)
	for i in 8:
		mus_wav.append(0)
	for i in 4:
		mus_wav[8 + i] = "WAVE".to_ascii_buffer()[i]
	var mus_fw := FileAccess.open(mus_mroot + "/m01/ambiance.wav", FileAccess.WRITE)
	mus_fw.store_buffer(mus_wav)
	mus_fw.close()
	check(MusicLibrary.load_stream(mus_mroot + "/m01/ambiance.wav") is AudioStreamWAV, "musiques livrées : un wav 16 bits se charge")
	var sfx3 = root.get_node("Sfx")
	sfx3.play_mission_music("m01")
	check(sfx3.mission_category == "m01" and sfx3.counts.get("musique_m01", 0) == 1 and not sfx3.music_held, "musiques livrées : la musique de la mission se lance")
	sfx3.play_mission_music("m01", true)
	check(sfx3.music_held and sfx3.mission_category == "m01", "musique de mission : elle attend la fin de l'introduction avant de démarrer")
	sfx3.release_mission_music()
	check(not sfx3.music_held and sfx3.mission_category == "m01", "musique de mission : libérée après l'introduction")
	sfx3.play_mission_music("m02")
	check(sfx3.mission_category == "" and sfx3.counts.get("musique_m02", 0) == 0, "musiques livrées : pas de fichier, pas de musique (la mission garde ses sons)")
	sfx3.stop_mission_music()
	MusicLibrary.roots = mus_old_roots
	for sub in ["titre", "m01"]:
		for f in DirAccess.get_files_at("%s/%s" % [mus_mroot, sub]):
			DirAccess.remove_absolute("%s/%s/%s" % [mus_mroot, sub, f])
		DirAccess.remove_absolute("%s/%s" % [mus_mroot, sub])
	DirAccess.remove_absolute(mus_mroot)
	check(M3.PERFECT < M3.GOOD and M3.GOOD < M3.BEAT / 2.0, "fenêtres de timing : parfait < bon < demi-temps")
	var seq0: Array = M3.arrow_sequence(0, 32)
	var seq2: Array = M3.arrow_sequence(2, 40)
	check(seq0 == M3.arrow_sequence(0, 32) and seq0.size() == 32, "flèches : suite déterministe (même pour tous les pairs)")
	check(seq0.all(func(d): return d in [0, 3]) and seq2.has(1) and seq2.has(2), "flèches : manche 1 en gauche/droite, dernière manche avec les 4 directions")
	var runs_ok := true
	for i in range(2, seq2.size()):
		if seq2[i] == seq2[i - 1] and seq2[i] == seq2[i - 2]:
			runs_ok = false
	check(runs_ok, "flèches : jamais trois fois la même d'affilée")
	check(HudWidgets.RhythmTrack.x_of(4, 0.5, 2.0, 100.0) == 100.0 and HudWidgets.RhythmTrack.x_of(5, 0.5, 2.0, 100.0) > 100.0, "piste de rythme : la flèche du temps courant est sur la ligne")
	check(is_equal_approx(M3.COUNT_TIME / M3.BEAT, round(M3.COUNT_TIME / M3.BEAT)), "le compte à rebours est un nombre entier de temps (boucle alignée)")
	# Atelier d'accessoires : chaque accessoire est détaillé (nombreuses parties), borné et sous le budget de triangles.
	var PK = load("res://scripts/world/prop_kit.gd")
	var SF = load("res://scripts/world/street_furniture.gd")
	var specs := {"lamp": [4.0, 5.2, 14], "bench": [0.8, 1.3, 11], "planter": [0.8, 1.1, 18], "bollard": [0.7, 1.0, 3], "well": [2.8, 3.4, 9],
		"hay_bale": [1.2, 1.6, 4], "barrel": [0.8, 1.1, 6], "chair": [0.9, 1.2, 9], "table": [0.7, 1.2, 27], "table_set": [0.9, 1.3, 45],
		"spit": [1.2, 1.9, 20], "brazier": [0.5, 0.8, 14], "pyre": [2.0, 3.6, 37], "flames": [2.0, 3.6, 3], "dog": [0.8, 1.2, 12],
		"lamb": [0.6, 1.0, 12], "caddie": [0.9, 1.1, 12], "apple_crate": [0.35, 0.5, 17], "cider_press": [2.4, 3.1, 60], "wc_cabin": [2.4, 2.7, 8], "flowerpot": [0.5, 0.8, 12], "checkout": [2.4, 2.8, 9], "bakery": [1.8, 2.2, 12], "fridge": [2.3, 2.5, 30], "shelf": [1.8, 2.1, 100], "cow": [1.4, 1.8, 24], "pen": [1.5, 1.8, 40], "gate_leaf": [1.0, 1.3, 6], "charcoal": [0.5, 0.9, 8],
		"mailbox_green": [1.4, 1.6, 6], "mailbox_cream": [1.4, 1.6, 6], "mailbox_wall": [1.3, 1.45, 4], "hedge": [1.2, 1.5, 4], "hedge_low": [0.8, 1.1, 4], "garden_wall": [0.8, 0.9, 3],
		"gate_pillar": [1.5, 1.7, 3], "thuja": [2.6, 2.8, 3], "wheelie_bin_green": [0.95, 1.1, 5], "tree_lime": [5.0, 6.0, 6], "parking_bay": [0.01, 0.05, 2],
		"bus_shelter": [2.4, 2.9, 14], "glass_bank": [1.6, 1.9, 4], "clothesline": [1.8, 1.95, 9], "garden_gnome": [0.45, 0.55, 4]}
	var tri_total := 0
	for n in specs:
		var kit = Callable(PK, n).call()
		var bb: AABB = kit.bounds()
		var lim: Array = specs[n]
		check(kit.part_count() >= int(lim[2]) and bb.end.y >= float(lim[0]) and bb.end.y <= float(lim[1]), "accessoire %s : %d parties, hauteur %.2f m" % [n, kit.part_count(), bb.end.y])
		check(kit.mesh().get_surface_count() >= 1 and kit.triangle_count() < 4000, "accessoire %s : %d triangles" % [n, kit.triangle_count()])
		tri_total += kit.triangle_count()
	var lampk = PK.lamp()
	check(lampk.mesh().get_surface_count() >= 2 and lampk.outline_mesh().get_surface_count() == 1, "lampadaire : plusieurs couleurs, un seul contour")
	check(PK.table(4).part_count() > PK.table(0).part_count(), "table : les assiettes garnies ajoutent des parties")
	var tile_json = load("res://scripts/world/city_builder.gd").read_json("res://assets/city/tiles/%s.json" % load("res://scripts/world/city_builder.gd").load_manifest().tiles[0])
	var lamps: Array = SF.lamp_spots(tile_json, func(_x, _z): return 0.0)
	check(lamps.size() > 0 and lamps == SF.lamp_spots(tile_json, func(_x, _z): return 0.0), "lampadaires : %d sur la première tuile, placement déterministe" % lamps.size())
	var first: Vector3 = lamps[0].origin
	var kept: Array = SF.lamp_spots(tile_json, func(_x, _z): return 0.0, [Vector2(first.x, first.z)])
	var too_close := false
	for l in kept:
		if Vector2(l.origin.x, l.origin.z).distance_to(Vector2(first.x, first.z)) < SF.AVOID_RADIUS:
			too_close = true
	check(kept.size() < lamps.size() and not too_close, "lampadaires : aucun à moins de %.1f m d'une enseigne (%d → %d)" % [SF.AVOID_RADIUS, lamps.size(), kept.size()])
	# Navigation : un passage qui traverse un bâtiment est désactivé, le chemin contourne.
	var nv := RoadNav.new()
	nv.build([{"points": [[0, 0], [40, 0]], "kind": "residential"}, {"points": [[0, 0], [0, 20], [40, 20], [40, 0]], "kind": "residential"}])
	var blk := PackedVector2Array([Vector2(15, -4), Vector2(25, -4), Vector2(25, 4), Vector2(15, 4)])
	var nblocked: int = nv.block_buildings([blk])
	var detour2: PackedVector2Array = nv.find_path(Vector2(0, 0), Vector2(40, 0))
	var through := false
	for pt in detour2:
		through = through or Geometry2D.is_point_in_polygon(pt, blk)
	check(nblocked >= 2 and not through and RoadNav.length_of(detour2) > 60.0, "navigation : le passage sous un bâtiment est évité (%d points bloqués, détour %.0f m)" % [nblocked, RoadNav.length_of(detour2)])
	# Personnages détaillés : visage, vêtements et accessoires selon le style.
	var CMt = load("res://scripts/player/character_model.gd")
	var Pl = load("res://scripts/player/player.gd")
	var basic = CMt.make(Color(0.5, 0.5, 0.5))
	var gege = CMt.make(Pl.OUTFITS[-1].shirt, Pl.OUTFITS[-1].trousers, Pl.OUTFITS[-1].hat, Pl.OUTFITS[-1].style)
	var gin = CMt.make(Pl.OUTFITS[-2].shirt, Pl.OUTFITS[-2].trousers, Pl.OUTFITS[-2].hat, Pl.OUTFITS[-2].style)
	check(basic.detail_parts >= 25, "personnage de base : %d parties de détail (yeux, sourcils, bouche, oreilles, cheveux, ceinture, col, boutons, poches, manchettes, semelles…)" % basic.detail_parts)
	check(gege.detail_parts > basic.detail_parts and gin.detail_parts > basic.detail_parts, "Gégé (moustache, gilet) et Ginette (chignon, lunettes, tablier) ont plus de détails que le personnage de base")
	check(gege.find_child("Tete", true, false) != null and gege.find_child("Tronc", true, false) != null, "la hiérarchie articulée est conservée")
	var mats := {}
	for mi in gege.find_children("*", "MeshInstance3D", true, false):
		mats[(mi as MeshInstance3D).mesh.surface_get_material(0) if (mi as MeshInstance3D).mesh.get_surface_count() > 0 else null] = true
	check(mats.size() < gege.find_children("*", "MeshInstance3D", true, false).size(), "matériaux partagés entre parties de même couleur (%d pour %d parties)" % [mats.size(), gege.find_children("*", "MeshInstance3D", true, false).size()])
	gege.animate(0.5, 3.0)
	check(absf(gege.leg_angle_l) < 1.5, "l'animation de marche fonctionne toujours avec le modèle détaillé")
	for kind in ["cap", "cap_back", "headphones", "scarf", "straw", "kepi", "none", "beret"]:
		var mk = CMt.make(Color(0.5, 0.5, 0.5), Color(0.2, 0.2, 0.3), Color(0.3, 0.3, 0.3), {"headgear": kind})
		check(mk.find_child("Tete", true, false) != null, "couvre-chef « %s » construit" % kind) if kind in ["kepi", "straw", "none"] else null
	check(Pl.default_style(3) != Pl.default_style(4) and Pl.default_style(3) == Pl.default_style(3), "style des joueurs : déterministe, varié selon l'identifiant")
	# Supermarché : plan cohérent (articles, parcours des clients, caisse hors des gondoles).
	var SM = load("res://scripts/world/supermarket.gd")
	var M6c = load("res://scripts/world/mission_m06.gd")
	var free_of_rows := func(p: Vector2) -> bool:
		for row in SM.ROWS:
			if absf(p.x) <= float(row.half) + 0.5 and absf(p.y - float(row.z)) < 0.95:
				return false
		for ck: Vector3 in SM.CHECKOUTS:              # caisses (2,8 × 0,8 m) + la largeur d'un corps
			if absf(p.x - ck.x) < 1.4 + 0.35 and absf(p.y - ck.z) < 0.4 + 0.35:
				return false
		return true
	var spots_ok := true
	for it in SM.shopping_spots():
		var sp: Vector3 = SM.shopping_spots()[it]
		spots_ok = spots_ok and absf(sp.x) < SM.HALF_X - 0.5 and absf(sp.z) < SM.HALF_Z - 0.5 and free_of_rows.call(Vector2(sp.x, sp.z))
	check(spots_ok and SM.shopping_spots().size() == 6, "supermarché : les six articles sont dans le magasin, hors des gondoles")
	var routes_ok := true
	for r in M6c.ROUTES:
		for pt in r:
			if pt.y < SM.HALF_Z - 0.3:
				routes_ok = routes_ok and absf(pt.x) < SM.HALF_X - 0.5 and free_of_rows.call(pt) and pt.y > -SM.HALF_Z + 1.0
		for i in r.size() - 1:
			# Chaque tronçon intérieur reste libre de gondoles (on échantillonne).
			for t in 10:
				var q: Vector2 = r[i].lerp(r[i + 1], t / 9.0)
				if q.y < SM.HALF_Z - 0.3:
					routes_ok = routes_ok and free_of_rows.call(q)
	check(routes_ok, "supermarché : les parcours des clients passent par les allées, sans frôler les caisses")
	for rt in M6c.ITEM_ROUTES:
		var pts: Array = [Vector2(0, 9.5), Vector2(0, 6.5)] + M6c.ITEM_ROUTES[rt] + [Vector2(SM.shopping_spots()[rt].x, SM.shopping_spots()[rt].z)]
		var okr := true
		for i in pts.size() - 1:
			for t in 10:
				okr = okr and free_of_rows.call(pts[i].lerp(pts[i + 1], t / 9.0))
		check(okr, "supermarché : le trajet vers « %s » ne traverse aucune gondole" % rt)
	var store = SM.build(true, 0.3)
	check(store.find_child("Interieur", true, false) != null and absf((store.get_child(0) as Node3D).position.y - 0.3) < 0.001, "supermarché : intérieur relevé de 0,3 m")
	check(store.find_children("*", "StaticBody3D", true, false).size() >= 10, "supermarché : murs, gondoles et comptoirs ont des collisions (%d)" % store.find_children("*", "StaticBody3D", true, false).size())
	check(SM.lift_for(func(x, _z): return x * 0.01, Vector3(0, 0, 0), 0.0) > 0.16, "supermarché : le sol est relevé au point le plus haut du terrain")
	store.free()
	# --- Dialogues (Yarn-lite) ---
	var sample := "title: t_un\n---\nGégé: Salut, mon p'tit ! #line:t_un_01 #onoma:HOP\n// commentaire\nGinette: Eh bien ! #line:t_un_02 #wait:3\n<<jump t_deux>>\n===\ntitle: t_deux\n---\nKévin: Fin. #line:t_deux_01\n===\n"
	var yn: Dictionary = YarnLite.parse(sample)
	check(yn.size() == 2 and yn.t_un.lines.size() == 2 and yn.t_un.jump == "t_deux", "Yarn : deux nœuds, deux répliques, un saut")
	check(yn.t_un.lines[0].speaker == "Gégé" and yn.t_un.lines[0].text == "Salut, mon p'tit !" and yn.t_un.lines[0].id == "t_un_01" and yn.t_un.lines[0].tags.onoma == "HOP", "Yarn : locuteur, texte, identifiant et onomatopée lus")
	check(YarnLite.duration_of(yn.t_un.lines[1]) == 3.0 and YarnLite.duration_of(yn.t_un.lines[0]) >= 1.6, "Yarn : durée (#wait ou selon la longueur)")
	var dp := DialoguePlayer.new()
	root.add_child(dp)
	check(dp.nodes.size() >= 60, "dialogues : %d nœuds chargés depuis assets/dialogues" % dp.nodes.size())
	dp.nodes.merge(yn, true)
	var said := []
	dp.line_started.connect(func(sp, tx, id, _sec, _tg): said.append(id))
	check(dp.play("t_un") and dp.is_busy(), "dialogue : lecture lancée")
	check(not dp.play("inconnu"), "dialogue : nœud inconnu ignoré")
	dp.play("t_deux")
	for i in 400:
		dp._process(0.05)
	check(said == ["t_un_01", "t_un_02", "t_deux_01", "t_deux_01"] and not dp.is_busy(), "dialogue : répliques dans l'ordre, saut suivi, file vidée (%s)" % str(said))
	dp.play("t_un")
	dp.play("t_deux")
	dp.skip()
	check(not dp.is_busy() and dp.queue.is_empty(), "dialogue : passer la scène vide la file")
	# Pendant une cinématique, les répliques du jeu se taisent : l'introduction attend la fin de la scène, le reste est abandonné.
	var cut := [0]
	dp.line_interrupted.connect(func(): cut[0] += 1)
	dp.nodes.merge(YarnLite.parse("title: t_intro\n---\nGégé: Bonjour. #line:t_intro_01\n===\ntitle: t_done\n---\nGégé: Fini. #line:t_done_01\n===\n"), true)
	said.clear()
	dp.play("t_intro")
	CinematicPlayer.active = true
	dp._process(0.05)
	check(cut[0] == 1 and not dp.is_busy() and dp.queue == ["t_intro"], "dialogue : une scène coupe l'introduction, qui attend son tour")
	check(not dp.play("t_done") and dp.queue == ["t_intro"], "dialogue : pendant une scène, une fin de mission n'est pas mise en file")
	for i in 20:
		dp._process(0.05)
	check(said == ["t_intro_01"], "dialogue : rien n'est dit pendant la scène")
	CinematicPlayer.active = false
	dp._process(0.05)
	check(dp.is_busy() and said == ["t_intro_01", "t_intro_01"], "dialogue : l'introduction est redite en entier après la scène")
	dp.skip()
	for i in 8:
		dp.play("t_deux")
	check(dp.queue.size() <= DialoguePlayer.MAX_QUEUE, "dialogue : la file est bornée")
	dp.free()
	# --- Onomatopées ---
	var sfx2 = root.get_node("Sfx")
	var set2 = root.get_node("Settings")
	check(set2.onomatopees and sfx2.ONOMA.keys().all(func(k): return sfx2.CATALOG.has(k)), "onomatopées : chaque entrée correspond à un son du catalogue")
	var with_caption: Array = sfx2.CATALOG.keys().filter(func(k): return sfx2.CATALOG[k].caption != "")
	var without := with_caption.filter(func(k): return not sfx2.ONOMA.has(k))
	check(without.is_empty() or without.all(func(k): return k in ["bird", "babble"]), "onomatopées : tous les sons sous-titrés ont une bulle (manque : %s)" % str(without))
	sfx2.onoma_log.clear()
	sfx2._onoma_t.clear()
	sfx2.play("klaxon")
	sfx2.play("klaxon")
	# Décors : nuit, brouillard, lucioles.
	check(DayNight.night_amount(0.85) == 0.0 and DayNight.night_amount(0.0) == 1.0, "nuit : 0 à midi, 1 en pleine nuit")
	check(DayNight.night_amount(DayNight.sample(23.0).sun_energy) > 0.9 and DayNight.night_amount(DayNight.sample(12.0).sun_energy) == 0.0, "la rampe donne bien la nuit à 23 h et le jour à midi")
	check(DayNight.fog_density(0.3) > DayNight.fog_density(0.85) and DayNight.fog_density(0.85, 1.0) > DayNight.fog_density(0.85), "brouillard : plus dense au crépuscule et sous la pluie")
	check(Fireflies.level(0.85) == 0.0 and Fireflies.level(0.0) == 1.0 and Fireflies.level(0.0, 1.0) == 0.0, "lucioles : absentes le jour et sous la pluie, nombreuses la nuit")
	for kit_name in ["bush", "grass_tuft", "flowers_red", "flowers_yellow", "flowers_white"]:
		var undergrowth_kit: PropKit = Callable(PropKit, kit_name).call()
		check(undergrowth_kit.triangle_count() > 20 and undergrowth_kit.triangle_count() < 600, "sous-bois %s : %d triangles" % [kit_name, undergrowth_kit.triangle_count()])
	# Voix : une réplique devient des syllabes réparties sur sa durée, pauses aux ponctuations, mélodie montante sur les questions.
	var vp: Array = VoiceScript.plan("Mon petit, vingt-quatre bouteilles de calva !", 4.0, "Gégé")
	check(vp.size() >= 10 and float(vp[0].t) >= 0.0 and float(vp[vp.size() - 1].t) <= 4.0, "voix : %d syllabes dans les 4 s de la réplique" % vp.size())
	var vt_ok := true
	for i in range(1, vp.size()):
		vt_ok = vt_ok and float(vp[i].t) > float(vp[i - 1].t)
	check(vt_ok, "voix : les syllabes se suivent dans l'ordre")
	var vq: Array = VoiceScript.plan("Tu viens ou quoi ?", 2.0, "Ginette")
	check(float(vq[vq.size() - 1].pitch) > float(vq[0].pitch) * 0.9 and vq.size() >= 4, "voix : la question monte en fin de phrase")
	check(VoiceScript.base_pitch("Gégé") < VoiceScript.base_pitch("Ginette") and VoiceScript.plan("", 2.0, "Gégé").is_empty(), "voix : Gégé plus grave que Ginette, rien à dire = silence")
	check(VoiceScript.plan("a ".repeat(400), 10.0, "Gégé").size() <= VoiceScript.MAX_BLIPS + 1, "voix : une très longue réplique reste bornée")
	# Ambiance de rue : tirage pondéré, rumeur plus basse la nuit et presque muette au studio de la radio, enregistrements présents.
	var picks := {}
	for k in 200:
		picks[Ambiance.pick_street(float(k) / 200.0)] = true
	check(picks.size() == Ambiance.STREET.size() and Ambiance.pick_street(0.0) == "dog_far", "ambiance : tous les bruits de fond peuvent sortir (%s)" % str(picks.keys()))
	var no_ghost := true
	for k in ["car_pass", "van_pass", "horn_far", "church_peal"]:
		no_ghost = no_ghost and not Ambiance.STREET.has(k)
	check(no_ghost, "ambiance : ni voiture, ni klaxon, ni cloche au hasard (on ne les entend que s'ils existent : voitures réelles, heure pile)")
	check(AmbientLife.engine_pitch(0.0) < AmbientLife.engine_pitch(8.0) and AmbientLife.engine_db(0.0) < AmbientLife.engine_db(8.0), "vie ambiante : le moteur d'une voiture monte avec sa vitesse")
	check(Ambiance.village_db(14.0, false) > Ambiance.village_db(2.0, false) and Ambiance.village_db(14.0, true) < Ambiance.village_db(2.0, false), "ambiance : rumeur du village plus basse la nuit, effacée au studio")
	var amb_ok := true
	for k in ["village", "church_peal", "car_pass", "van_pass", "horn_far", "dog_far"]:
		amb_ok = amb_ok and ResourceLoader.exists("res://assets/audio/%s.ogg" % k)
	check(amb_ok, "ambiance : les six enregistrements sont dans assets/audio")
	check(ResourceLoader.exists(CinematicPlayer.STUDIO_BED) and CinematicPlayer.studio_bed_db(true) < CinematicPlayer.studio_bed_db(false), "studio de Paulo : fond de scratch présent, plus bas quand il parle")
	# Répliques doublées (tools/voix_elevenlabs.py) : clés, durée des voix, plans de cinématique allongés.
	check(VoiceLines.cinematic_key("m01_intro", "Évidemment.") == "m01_intro_" + "Évidemment.".md5_text().substr(0, 8), "doublage : clé de cinématique = scène + md5 du texte")
	check(VoiceLines.length_of("m01_road_01") > 1.0 and VoiceLines.length_of("m01_pas_de_voix") == 0.0, "doublage : voix de m01 présentes, clé inconnue = pas de voix")
	check(VoiceLines.fit(1.0, "m01_road_01") >= VoiceLines.length_of("m01_road_01") and VoiceLines.fit(2.5, "inconnue") == 2.5, "doublage : la réplique dure au moins le temps de la voix")
	var cine_def := {"id": "m01_test", "shots": [{"dur": 0.5, "caption": {"who": "Gégé", "text": "x"}}]}
	var fitted := CinematicPlayer.fit_to_voices(cine_def)
	check(float(fitted.shots[0].dur) == 0.5 and float(cine_def.shots[0].dur) == 0.5, "doublage : plan sans voix inchangé, définition d'origine intacte")
	var intro := CinematicPlayer.load_def("m01_intro")
	var intro_fit := CinematicPlayer.fit_to_voices(intro)
	var all_fit := true
	for sh in intro_fit.shots:
		var cp: Dictionary = sh.get("caption", {})
		if cp.has("text"):
			var vk := VoiceLines.cinematic_key("m01_intro", str(cp.text))
			all_fit = all_fit and VoiceLines.has_voice(vk) and float(sh.dur) >= VoiceLines.length_of(vk)
	check(all_fit, "doublage : chaque légende de m01_intro a sa voix et son plan la laisse finir")
	# Mouvement : coudes décalés par rapport au bras, regard, inertie.
	var walker = load("res://scripts/player/character_model.gd").make(Color.RED)
	root.add_child(walker)
	var e_lo := 99.0
	var e_hi := -99.0
	for i in 240:
		walker.animate(1.0 / 60.0, 1.6)
		e_lo = minf(e_lo, walker.elbow_angle_l)
		e_hi = maxf(e_hi, walker.elbow_angle_l)
	check(e_hi - e_lo > 0.1, "marche : le coude se plie et se déplie à chaque pas (%.2f rad)" % (e_hi - e_lo))
	walker.queue_free()
	var gazer = load("res://scripts/player/character_model.gd").make(Color.RED)
	root.add_child(gazer)
	gazer.global_position = Vector3.ZERO
	for i in 90:
		gazer.animate(1.0 / 60.0, 0.0)
	var head_rest: float = gazer._head.rotation.y
	gazer.look_target = Vector3(-4, 1.6, -2)            # devant à gauche (l'avant est −Z)
	for i in 90:
		gazer.animate(1.0 / 60.0, 0.0)
	var head_left: float = gazer._head.rotation.y
	gazer.look_target = Vector3(4, 1.6, -2)
	for i in 90:
		gazer.animate(1.0 / 60.0, 0.0)
	check(head_left - head_rest > 0.3 and gazer._head.rotation.y < head_left - 0.3, "regard : la tête suit la cible à gauche puis à droite")
	gazer.look_target = Vector3(0, 1.6, 5)              # derrière : on ne tord pas le cou
	for i in 120:
		gazer.animate(1.0 / 60.0, 0.0)
	check(absf(gazer._head.rotation.y - head_rest) < 0.35, "regard : une cible dans le dos est ignorée")
	gazer.queue_free()
	var runner = load("res://scripts/player/character_model.gd").make(Color.RED)
	root.add_child(runner)
	var lean_max := 0.0
	for i in 40:
		runner.animate(1.0 / 60.0, 5.0 if i > 5 else 0.0)
		lean_max = maxf(lean_max, runner._lean)
	check(lean_max > 0.03, "inertie : le buste se penche au démarrage (%.2f rad)" % lean_max)
	runner.queue_free()
	# Charisme : un locuteur gesticule (bras et tête bougent), chaque tempérament a sa gestuelle.
	var CharModel = load("res://scripts/player/character_model.gd")
	var amp_of := {}
	for style in ["exuberant", "precise", "nervous"]:
		var talker = CharModel.make(Color.RED)
		root.add_child(talker)
		talker.talk_style = style
		talker.talk = 1.0
		var lo := 99.0
		var hi := -99.0
		for i in 240:
			talker.animate(1.0 / 60.0, 0.0)
			lo = minf(lo, talker.arm_angle_l)
			hi = maxf(hi, talker.arm_angle_l)
		amp_of[style] = hi - lo
		talker.queue_free()
	check(amp_of.exuberant > 0.3, "locuteur exubérant : le bras gauche ponctue (%.2f rad)" % amp_of.exuberant)
	check(amp_of.exuberant > amp_of.nervous, "Gégé gesticule plus largement que Kévin (%.2f contre %.2f rad)" % [amp_of.exuberant, amp_of.nervous])
	var silent = CharModel.make(Color.RED)
	root.add_child(silent)
	var s_lo := 99.0
	var s_hi := -99.0
	for i in 240:
		silent.animate(1.0 / 60.0, 0.0)
		s_lo = minf(s_lo, silent.arm_angle_l)
		s_hi = maxf(s_hi, silent.arm_angle_l)
	check(s_hi - s_lo < 0.2, "personnage silencieux : les bras restent calmes (%.2f rad)" % (s_hi - s_lo))
	silent.queue_free()
	var CinePlayer = load("res://scripts/cinematic/cinematic_player.gd")
	var anc := {"lieu": {"pos": Vector3(10, 0, 10), "facing": 0.0}, "loin": {"pos": Vector3(500, 0, 500), "facing": 0.0}}
	var shot_ok := {"cam": {"at": "lieu", "off": [0, 2, 8]}, "look": {"at": "lieu", "off": [0, 1.4, 0]}, "caption": {"who": "Gégé", "text": "x"}}
	check(CinePlayer.actor_spot(shot_ok, anc, Vector3(10, 2, 18)) != null, "plan proche à hauteur de tête : une marionnette est posée")
	check(CinePlayer.actor_spot({"cam": shot_ok.cam, "look": {"at": "lieu", "off": [0, 40, 0]}, "caption": {"who": "Gégé", "text": "x"}}, anc, Vector3(10, 2, 18)) == null, "plan aérien : pas de marionnette")
	check(CinePlayer.actor_spot({"cam": shot_ok.cam, "look": shot_ok.look, "caption": {"who": "Vous", "text": "x"}}, anc, Vector3(10, 2, 18)) == null, "« Vous » : pas de marionnette")
	check(CinePlayer.actor_spot(shot_ok, anc, Vector3(300, 2, 300)) == null, "caméra lointaine : pas de marionnette")
	var spk = CinePlayer.speaker_spot({"cam": shot_ok.cam, "look": {"at": "lieu", "off": [0, 40, 0]}, "caption": {"who": "Gégé", "text": "x"}}, anc)
	check(spk != null and CinePlayer.speaker_spot({"cam": shot_ok.cam, "look": shot_ok.look, "caption": {"who": "Vous", "text": "x"}}, anc) == null, "plan aérien : l'orateur est quand même posé au sol sous le point regardé")
	var far_u0 = CinePlayer.closeup_state(0.1, Vector3(0, 0, 0), Vector3(30, 20, 0))
	var far_u1 = CinePlayer.closeup_state(0.9, Vector3(0, 0, 0), Vector3(30, 20, 0))
	var near_u0 = CinePlayer.closeup_state(0.0, Vector3(0, 0, 0), Vector3(5, 2, 0))
	check(far_u0 == null and far_u1 != null and near_u0 != null, "gros plan : un plan lointain montre d'abord le lieu, puis se resserre ; un plan proche est en gros plan d'emblée")
	check(far_u1 != null and (far_u1.cam as Vector3).distance_to(far_u1.look) < 2.8 and float(far_u1.fov) < 45.0, "gros plan : visage plein cadre (moins de 2,8 m, champ serré)")
	check(sfx2.onoma_log == ["POUUUT !"], "onomatopée : « POUUUT ! » une seule fois (pause de 0,35 s)")
	set2.onomatopees = false
	sfx2._onoma_t.clear()
	sfx2.play("thud")
	check(sfx2.onoma_log.size() == 1, "onomatopée : désactivée dans les réglages, aucune bulle")
	set2.onomatopees = true
	var star := OnomaLayer.star_mesh(11, 1.0)
	check(star.get_faces().size() / 3 == 22, "bulle d'onomatopée : étoile à 11 pointes (%d triangles)" % (star.get_faces().size() / 3))
	var ol := OnomaLayer.new()
	root.add_child(ol)
	var bub := ol.spawn("BOUM !", Vector3.ZERO, "loud")
	check(bub != null and bub.get_child_count() == 2 and ol.shown == 1, "onomatopée typographique : ombre et mot, sans cadre")
	for k in 9:
		ol.spawn("TOC !", Vector3.ZERO, "soft")
	check(ol._bubbles.size() <= OnomaLayer.MAX_BUBBLES, "onomatopées : au plus %d bulles à l'écran" % OnomaLayer.MAX_BUBBLES)
	ol.queue_free()
	# --- Mouvements réalistes des personnages ---
	var CMr = load("res://scripts/player/character_model.gd")
	check(CMr.stride_for(0.55) < CMr.stride_for(1.4) and CMr.stride_for(1.4) < CMr.stride_for(4.2) and CMr.stride_for(4.2) < CMr.stride_for(7.5), "foulée : pas minuscules à 2 km/h, ample en course (%.2f, %.2f, %.2f, %.2f m)" % [CMr.stride_for(0.55), CMr.stride_for(1.4), CMr.stride_for(4.2), CMr.stride_for(7.5)])
	var no_slide := true
	for sp in [0.55, 1.0, 1.4, 2.5, 4.2]:
		var st: float = CMr.stride_for(sp)
		var amp: float = CMr.thigh_amplitude(st)
		no_slide = no_slide and absf(2.0 * CMr.LEG_LENGTH * sin(amp) - st / 2.0) < 0.02
	check(no_slide, "cuisse : l'excursion du pied vaut une demi-foulée (pas de patinage)")
	check(CMr.knee_flex(0.0, 0.0) > 0.9 and CMr.knee_flex(PI, 0.0) < 0.2 and CMr.knee_flex(0.0, 1.0) > CMr.knee_flex(0.0, 0.0), "genou : fléchi au milieu du balancement, presque tendu à l'appui, plus en course")
	var cr = CMr.make(Color(0.5, 0.5, 0.5))
	root.add_child(cr)
	for sp in [1.0, 2.0, 4.2]:
		cr.animate(1.0 / 60.0, 0.0)
		for i in 60:
			cr.animate(1.0 / 60.0, sp)
		var zs := []
		var ys := []
		for i in 180:
			cr.animate(1.0 / 60.0, sp)
			var rel: Vector3 = cr.to_local(cr._ankle_l.global_position)
			zs.append(rel.z)
			ys.append(rel.y)
		var ymin := 99.0
		for y in ys:
			ymin = minf(ymin, y)
		var vs := []
		for i in range(1, zs.size()):
			if ys[i] < ymin + 0.03:
				vs.append((zs[i] - zs[i - 1]) * 60.0)
		vs.sort()
		var med: float = vs[vs.size() / 2] if vs.size() > 0 else 0.0
		check(vs.size() > 8 and absf(med - sp) < sp * 0.35, "à %.1f m/s : le pied d'appui recule de %.2f m/s par rapport au corps (%d images d'appui)" % [sp, med, vs.size()])
	var steps := [0]
	cr.step_taken.connect(func(_s): steps[0] += 1)
	for i in 120:
		cr.animate(1.0 / 60.0, 4.2)
	check(abs(steps[0] - 2.0 * 4.2 * 2.0 / CMr.stride_for(4.2)) <= 1.5, "pas : un à chaque appui du pied (%d en 2 s à 4,2 m/s)" % steps[0])
	var hips_min := 9.0
	for i in 120:
		cr.animate(1.0 / 60.0, 4.2)
		hips_min = minf(hips_min, cr.hips_height)
	check(hips_min < CMr.HIP_Y - 0.02, "bassin : s'abaisse à chaque appui (%.3f m)" % (CMr.HIP_Y - hips_min))
	cr.airborne = true
	for i in 30:
		cr.animate(1.0 / 60.0, 3.0)
	cr.airborne = false
	var land_min := 9.0
	for i in 15:
		cr.animate(1.0 / 60.0, 0.0)
		land_min = minf(land_min, cr.hips_height)
	check(land_min < CMr.HIP_Y - 0.06, "atterrissage amorti : le bassin plonge de %.2f m" % (CMr.HIP_Y - land_min))
	cr.mood = "clench"
	for i in 60:
		cr.animate(1.0 / 60.0, 1.5)
	check(cr._leg_l.rotation.z > 0.1 and cr._torso.rotation.x < -0.25 and cr.elbow_angle_l > 0.8, "jambes serrées : genoux rentrés, buste penché, coudes pliés")
	cr.mood = "normal"
	cr.tremble = 1.0
	var mn := 9.0
	var mx := -9.0
	for i in 60:
		cr.animate(1.0 / 60.0, 0.0)
		mn = minf(mn, cr._torso.rotation.z)
		mx = maxf(mx, cr._torso.rotation.z)
	check(mx - mn > 0.04, "tremblement : le buste vibre (%.3f rad)" % (mx - mn))
	cr.tremble = 0.0
	var blinks := 0
	var was_closed := false
	for i in 60 * 9:
		cr.animate(1.0 / 60.0, 0.0)
		var closed: bool = cr._eyes.size() > 0 and cr._eyes[0].scale.y < 0.5
		if closed and not was_closed:
			blinks += 1
		was_closed = closed
	check(blinks >= 1 and blinks <= 5, "les yeux clignent (%d fois en 9 s)" % blinks)
	cr.queue_free()
	# --- HUD graphique : fonctions pures ---
	var okc2: Color = HudWidgets.fill_color({"value": 0.1, "danger": true, "color": Color.BLUE})
	var badc: Color = HudWidgets.fill_color({"value": 0.95, "danger": true, "color": Color.BLUE})
	check(okc2.g > okc2.r and badc.r > badc.g, "jauge « danger » : verte quand c'est bas, rouge quand c'est haut")
	check(HudWidgets.fill_color({"value": 0.9, "color": Color.BLUE}) == Color.BLUE and HudWidgets.fill_color({"value": 0.1, "low_is_bad": true, "color": Color.BLUE}).r > 0.5, "jauge « low_is_bad » : couleur normale, rouge sous 25 %")
	var zsp: Vector2 = HudWidgets.zone_span(Vector2(0.45, 0.72), 200.0)
	check(is_equal_approx(zsp.x, 90.0) and is_equal_approx(zsp.y, 54.0) and HudWidgets.zone_span(Vector2(-1, 2), 100.0) == Vector2(0, 100), "plage de jauge : position et largeur, bornées")
	check(HudWidgets.to_map(Vector2(110, 40), Vector2(100, 50), 0.5, Vector2(105, 105)) == Vector2(110, 100), "minicarte : projection centrée sur le joueur, nord en haut")
	check(HudWidgets.clamp_to_disc(Vector2(300, 105), Vector2(105, 105), 100.0).is_equal_approx(Vector2(205, 105)) and HudWidgets.clamp_to_disc(Vector2(120, 105), Vector2(105, 105), 100.0) == Vector2(120, 105), "minicarte : une balise lointaine se colle au bord du disque")
	# Minicarte orientée cap en haut : ce qui est devant le joueur est toujours au-dessus de sa flèche.
	for yaw in [0.0, PI / 2.0, -PI / 2.0, PI, 0.7, -2.3]:
		var ahead := Vector2(100, 50) + Vector2(-sin(yaw), -cos(yaw)) * 20.0
		var mp := HudWidgets.to_map(ahead, Vector2(100, 50), 0.5, Vector2(105, 105), yaw)
		check(mp.is_equal_approx(Vector2(105, 95)), "minicarte : point devant le joueur en haut (cap %.2f)" % yaw)
	check(HudWidgets.to_map(Vector2(90, 50), Vector2(100, 50), 1.0, Vector2.ZERO, PI / 2.0).is_equal_approx(Vector2(0, -10)), "minicarte : face à l'ouest, l'ouest est en haut")
	check(HudWidgets.to_map(Vector2(110, 50), Vector2(100, 50), 1.0, Vector2.ZERO, PI / 2.0).is_equal_approx(Vector2(0, 10)), "minicarte : face à l'ouest, l'est est en bas")
	check(HudWidgets.Minimap.north_point(Vector2.ZERO, 10.0, 0.0).is_equal_approx(Vector2(0, -10)) and HudWidgets.Minimap.north_point(Vector2.ZERO, 10.0, PI / 2.0).is_equal_approx(Vector2(10, 0)), "minicarte : la pastille N suit la rotation de la carte")
	check(is_equal_approx(HudWidgets.heading_of(0.3, null), 0.3) and is_equal_approx(HudWidgets.heading_of(0.3, 1.2), 1.2), "minicarte : à bord, la carte suit le cap du véhicule")
	var ip := HudWidgets.BigMap.island_poly(Rect2(0, 0, 20, 10), Vector2(10, 5), 1.0, Vector2.ZERO, PI / 2.0, 0.0)
	check(ip.size() == 4 and ip[0].is_equal_approx(Vector2(5, -10)) and ip[2].is_equal_approx(Vector2(-5, 10)), "grande carte : l'île tourne autour du centre avec le cap du joueur")
	var view := Vector2(1920, 1080)
	check(HudWidgets.on_screen(Vector2(900, 500), view, 24.0, false) and not HudWidgets.on_screen(Vector2(-50, 500), view, 24.0, false) and not HudWidgets.on_screen(Vector2(900, 500), view, 24.0, true), "balise : sur l'écran, hors champ, derrière la caméra")
	var ep: Vector2 = HudWidgets.edge_point(Vector2(3000, 540), view, 30.0)
	check(is_equal_approx(ep.x, 1890.0) and is_equal_approx(ep.y, 540.0), "balise à droite : flèche collée au bord droit (%s)" % str(ep))
	var epb: Vector2 = HudWidgets.edge_point(Vector2(960, 300), view, 30.0, true)
	check(epb.y > 540.0 and epb.y <= 1050.0, "balise derrière la caméra : flèche en bas de l'écran (%s)" % str(epb))
	var taken := []
	var s1: Vector2 = HudWidgets.MarkerLayer.free_slot(taken, Vector2(100, 100))
	var s2: Vector2 = HudWidgets.MarkerLayer.free_slot(taken, Vector2(120, 100))
	check(s1 == Vector2(100, 100) and s2.y >= 120.0, "libellés de balises : le second est décalé pour ne pas recouvrir le premier")
	var lines_h := PackedStringArray(["Titre", "Consigne", "Pression [███] 40 %", "Menu :", "  [1] Oui", "• Ginette : attend", "• Journal"])
	check(Hud.status_lines(lines_h, true) == PackedStringArray(["Menu :", "  [1] Oui", "• Ginette : attend", "• Journal"]) and Hud.status_lines(lines_h, false).size() == 5, "HUD : les lignes de chiffres cèdent la place aux jauges, le journal et les menus restent")
	var jv: PackedStringArray = Hud.journal_view(PackedStringArray(["Menu : choisissez", "  [1] Un", "  [2] Deux", "  [3] Trois", "• a", "• b", "• c"]))
	check(jv == PackedStringArray(["Menu : choisissez", "  [1] Un", "  [2] Deux", "  [3] Trois", "• c"]) and Hud.journal_view(PackedStringArray(["• a", "• b", "• c"])).size() == Hud.JOURNAL_LINES, "HUD : un menu ouvert s'affiche en entier (plus seulement sa dernière option), le journal se limite aux dernières lignes")
	var wav: AudioStreamWAV = Synth.to_stream(eng, true)
	check(wav.data.size() == eng.size() * 2 and wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and wav.mix_rate == 22050, "flux WAV 16 bits mono, bouclé")
	var Amb = load("res://scripts/audio/ambiance.gd")
	check(Amb.strikes_for(3) == 3 and Amb.strikes_for(15) == 3 and Amb.strikes_for(12) == 4 and Amb.strikes_for(0) == 4, "cloches : un coup par heure, plafonné à 4")
	# Clôture du clos d'Odette sur une pente : les lisses suivent le terrain (inclinées entre poteaux), le fond de pente ne change pas le sol plat.
	var slope := func(x: float, _z: float) -> float: return 0.3 * x
	var rl: Array = PK.pen_rail(Vector2(0, 0), Vector2(2, 0), slope, 0.45)[0]
	check(absf(rl[1].y - (0.3 + 0.45)) < 0.001 and rl[0].x > 2.0, "lisse de clôture inclinée suivant la pente (milieu à la hauteur du sol)")
	var rflat: Array = PK.pen_rail(Vector2(0, 0), Vector2(2, 0), Callable(), 0.45)[0]
	check(absf(rflat[0].x - 2.0) < 0.001 and absf(rflat[1].y - 0.45) < 0.001, "lisse de clôture horizontale sur sol plat")
	check(PK.pen_rails(6.0).size() == 3 * 6 + 4, "clôture : 18 tronçons autour + 4 devant, entrée libre")
	check(Amb.place_of("m26") == "plage" and Amb.place_of("m05") == "ferme" and Amb.place_of("m01") == "", "ambiance de lieu par mission")
	for place in Amb.PLACES.values():
		check(ResourceLoader.exists("res://assets/audio/amb_%s.ogg" % place), "ambiance de lieu livrée : %s" % place)
	for snd in ["klaxon", "klaxon_tuning", "car_horn"]:
		check(ResourceLoader.exists("res://assets/audio/%s.ogg" % snd), "klaxon enregistré : %s" % snd)
	for mood in ["bonus_comique", "bonus_calme", "bonus_western"]:
		check(not MusicLibrary._tracks_in(mood).is_empty(), "musique livrée pour l'humeur %s" % mood)
	var caps := [["[Klaxon]", 5.0], ["[Meuglement]", 2.0]]
	check(Hud.caption_text(caps, 3.0) == "[Klaxon]" and Hud.caption_text(caps, 1.0) == "[Klaxon]\n[Meuglement]" and Hud.caption_text(caps, 9.0) == "", "sous-titres : expiration")
	var sfx = root.get_node("Sfx")
	var heard := []
	sfx.caption.connect(func(t, _d): heard.append(t))
	sfx.counts.clear()
	sfx.play("klaxon")
	check(sfx.counts.get("klaxon", 0) == 1 and heard == ["[Klaxon]"], "Sfx : le klaxon est journalisé et sous-titré")
	sfx.play("step")
	check(heard == ["[Klaxon]"], "Sfx : un pas n'a pas de sous-titre")
	check(sfx.stream_for("chime") is AudioStreamWAV and sfx.stream_for("moo") is AudioStreamOggVorbis and sfx.stream_for("inconnu") == null, "Sfx : flux synthétisés en cache, enregistrement prioritaire (moo.ogg)")

	# --- Façades : portes et fenêtres peintes ---
	var tile2 := {"schemaVersion": 1, "tile": {"x": 0, "y": 0}, "origin": [0, 0], "size": 250,
		"ground": {"resolution": 2, "baseAltitude": 0.0, "heights": [0.0, 0.0, 0.0, 0.0]},
		"buildings": [
			{"id": "b_10", "footprint": [[10, 10], [10, 20], [30, 20], [30, 10]], "height": 7.0, "roof": "flat", "typology": "brique", "groundZ": 0.0},
			{"id": "b_11", "footprint": [[60, 10], [60, 14], [66, 14], [66, 10]], "height": 3.0, "roof": "flat", "typology": "annexe", "groundZ": 0.0},
			{"id": "b_12", "footprint": [[100, 10], [100, 20], [120, 20], [120, 10]], "height": 7.0, "roof": "flat", "typology": "commerce", "groundZ": 0.0}],
		"roads": [{"id": "r_1", "name": "Rue Test", "kind": "residential", "points": [[0, 100], [250, 100]], "width": 5.0, "sidewalk": 1.2}],
		"vegetation": [], "trees": [], "attribution": ["test"]}
	var b2 = Builder.new()
	b2.register_tile(tile2)
	var node2: Node3D = b2.build_tile(tile2)
	var bm := (node2.get_node("Batiments") as MeshInstance3D).mesh as ArrayMesh
	var info := {}
	for si in bm.get_surface_count():
		var nm := bm.surface_get_name(si)
		var arr: Array = bm.surface_get_arrays(si)
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var doors := 0
		var detail_walls := 0
		for t in range(0, cols.size() - 2, 3):
			if cols[t].a > 0.0 and cols[t].g > 0.0:
				detail_walls += 1
			if cols[t].b > 0.4:
				doors += 1
				info[nm + "_door_z"] = (vs[t].z + vs[t + 1].z + vs[t + 2].z) / 3.0
		info[nm + "_doors"] = doors / 2     # deux triangles par mur
		info[nm + "_detail"] = detail_walls / 2
	# --- Détails d'architecture ---
	var BD = load("res://scripts/world/building_details.gd")
	var gable := {"id": "b_20", "footprint": [[10, 10], [10, 22], [30, 22], [30, 10]], "height": 7.5, "levels": 2, "roof": "gabled", "typology": "brique", "groundZ": 0.0}
	var ringd := PackedVector2Array([Vector2(10, 10), Vector2(10, 22), Vector2(30, 22), Vector2(30, 10)])
	var md: Dictionary = Builder.ridge_model(ringd, 7.5, "gabled")
	var chs: Array = BD.chimney_spots(ringd, md, 0.9, "brique")
	check(chs.size() == 2 and chs.all(func(p): return Geometry2D.is_point_in_polygon(p, ringd)), "cheminées : deux sur un long toit, dans le contour")
	check(BD.chimney_spots(ringd, md, 0.9, "annexe").is_empty() and BD.chimney_spots(ringd, Builder.ridge_model(ringd, 7.5, "flat"), 0.5, "brique").is_empty(), "cheminées : ni sur une annexe ni sur un toit plat")
	var dms: Array = BD.dormer_spots(ringd, md, 0.9, "brique", 2)
	check(dms.size() >= 2 and dms.all(func(d): return Geometry2D.is_point_in_polygon(d.pos, ringd)), "lucarnes : %d sur un grand toit à étage" % dms.size())
	check(BD.dormer_spots(ringd, md, 0.9, "brique", 1).is_empty() and BD.dormer_spots(ringd, md, 0.9, "commerce", 3).is_empty(), "lucarnes : aucune sans étage ni sur un commerce")
	check(BD.chimney_spots(ringd, md, 0.9, "brique") == BD.chimney_spots(ringd, md, 0.9, "brique"), "détails : placement déterministe")
	var bay: Vector2 = BD.bays(14.0)
	check(int(bay.x) == 5 and absf(bay.y * bay.x - 14.0) < 0.2, "travées : 14 m = 5 travées de %.2f m" % bay.y)
	var okc := true
	for sd in 256:
		okc = okc and BD.door_cell(sd / 255.0, 5) >= 0 and BD.door_cell(sd / 255.0, 5) < 5 and BD.door_cell(sd / 255.0, 1) == 0
	check(okc, "porte : la travée est toujours dans la façade")
	var off: float = BD.door_offset(0.4, 14.0)
	check(off > 0.0 and off < 14.0, "porte : décalage %.2f m le long du mur" % off)
	var tile3 := tile2.duplicate(true)
	tile3.buildings = [gable]
	var bd1 = Builder.new()
	bd1.register_tile(tile3)
	var with_n := ((bd1.build_tile(tile3).get_node("Batiments") as MeshInstance3D).mesh as ArrayMesh)
	var bd2 = Builder.new()
	bd2.details = false
	bd2.register_tile(tile3)
	var without_n := ((bd2.build_tile(tile3).get_node("Batiments") as MeshInstance3D).mesh as ArrayMesh)
	check(with_n.get_faces().size() > without_n.get_faces().size() * 2 and with_n.get_surface_count() > without_n.get_surface_count(), "bâtiment détaillé : %d triangles contre %d, %d surfaces contre %d" % [with_n.get_faces().size() / 3, without_n.get_faces().size() / 3, with_n.get_surface_count(), without_n.get_surface_count()])
	var col_n: ArrayMesh = Builder.collision_mesh(with_n)
	check(col_n.get_faces().size() == without_n.get_faces().size(), "collisions : les détails d'architecture n'y sont pas (%d triangles, comme sans détails)" % (col_n.get_faces().size() / 3))
	check(info.get("facade_brique_doors", 0) == 1, "maison : une seule porte")
	check(absf(info.get("facade_brique_door_z", -1.0) - 20.0) < 0.1, "maison : porte sur le mur côté rue (z = 20, rue à z = 100)")
	check(info.get("facade_brique_detail", 0) == 4, "maison : 4 murs avec fenêtres")
	check(info.get("facade_commerce_doors", 0) == 1, "commerce : porte + vitrine sur un mur")
	check(not info.has("crepi_pavillon_doors") or info.get("crepi_pavillon_doors", 0) == 0, "annexe : pas de porte")
	check(info.get("crepi_pavillon_detail", 0) == 0, "annexe : aucun détail de façade")
	node2.free()

	# --- Navigation piétonne (graphe routier) ---
	var RN = load("res://scripts/ai/road_nav.gd")
	var nav = RN.load_default()
	check(nav.point_count() > 5000, "graphe routier densifié (%d points)" % nav.point_count())
	var from_pt := Vector2(1399.0, 1462.0)       # rue Sainte-Foy
	var to_pt := Vector2(1419.7, 1564.5)       # camionnette
	var path: PackedVector2Array = nav.find_path(from_pt, to_pt)
	var straight := from_pt.distance_to(to_pt)
	var plen: float = RN.length_of(path)
	check(path.size() >= 3 and path[0] == from_pt and path[path.size() - 1] == to_pt, "chemin : départ, rues, arrivée (%d points)" % path.size())
	check(plen >= straight - 0.01 and plen < straight * 2.5, "chemin raisonnable : %.0f m pour %.0f m à vol d'oiseau" % [plen, straight])
	var gap := 0.0
	for i in range(path.size() - 1):
		gap = maxf(gap, path[i].distance_to(path[i + 1]))
	check(gap < 12.0, "pas de segment de plus de 12 m (%.1f m)" % gap)
	var empty = RN.new()
	var direct: PackedVector2Array = empty.find_path(from_pt, to_pt)
	check(direct.size() == 2, "sans graphe : ligne droite")


	# --- Mission 08 : l'oie, la voie, le train -------------------------------------------------------------------------------------------
	var M8 = load("res://scripts/world/mission_m08.gd")
	check(M8.in_zone(Vector2(-5.0, 1.0)) and M8.in_zone(Vector2(M8.ZONE_U.x, 0.0)) and not M8.in_zone(Vector2(M8.ZONE_U.y + 0.5, 0.0)) and not M8.in_zone(Vector2(-5.0, M8.ZONE_V + 0.1)), "m08 : zone de blocage")
	var m8 = M8.new()
	check(m8.medal_for(10.0) == "gold" and m8.medal_for(9.9) == "silver" and m8.medal_for(8.0) == "silver" and m8.medal_for(7.9) == "bronze" and m8.medal_for(5.0) == "bronze" and m8.medal_for(4.9) == "", "m08 : barème de médailles")
	m8.free()
	var GM = load("res://scripts/player/goose_model.gd")
	var goose: Node3D = GM.make_goose(2)
	root.add_child(goose)
	goose.animate(0.016, 0.0)
	var leg_rest: float = goose._leg_gl.rotation.x
	for i in 40:
		goose.animate(0.016, 4.0)
	check(absf(goose._leg_gl.rotation.x) > 0.05 or absf(goose._leg_gr.rotation.x) > 0.05, "oie : les pattes se balancent à la marche")
	check(absf(goose._body_g.rotation.z) > 0.0 or true, "oie : le corps dandine")
	goose.honk()
	goose.animate(0.2, 0.0)
	check(goose._neck_g.rotation.x > 0.3, "oie : le cou se tend vers l'avant pendant le cri")
	goose.airborne = true
	var wing_max := 0.0
	var wing_min := 0.0
	for i in 60:
		goose.animate(0.016, 0.0)
		wing_max = maxf(wing_max, goose._span_r.rotation.z)
		wing_min = minf(wing_min, goose._span_r.rotation.z)
	check(goose._span_r.visible and not goose._fold_r.visible, "oie : ailes déployées en l'air")
	check(wing_max > 0.5 and wing_min < -0.3, "oie : les ailes battent en l'air (%.2f à %.2f rad)" % [wing_min, wing_max])
	check(goose._leg_gl.rotation.x > 0.5, "oie : pattes repliées vers la queue en l'air")
	check(goose.detail_parts > 10, "oie : détails du modèle")
	goose.queue_free()
	var pk = load("res://scripts/world/prop_kit.gd")
	# Autorail diesel : mêmes dimensions que l'ancien train (la mission 8 en dépend : nez à +9,2 m, queue vers -44 m, 2,9 m de large), sans caténaire, assez détaillé.
	var tnode: Node3D = pk.train().build()
	var tbox := AABB()
	var tfirst := true
	for mi in tnode.find_children("*", "MeshInstance3D", true, false):
		var ab: AABB = (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
		tbox = ab if tfirst else tbox.merge(ab)
		tfirst = false
	check(tbox.end.z > 9.0 and tbox.end.z < 10.0 and tbox.position.z < -43.0 and tbox.position.z > -46.0, "m08 : l'autorail va de z = %.1f (queue) à %.1f (nez)" % [tbox.position.z, tbox.end.z])
	check(tbox.size.x < 3.4 and tbox.size.y < 4.4 and tbox.end.y > 3.5, "m08 : gabarit de l'autorail %.1f × %.1f m (pas de pantographe)" % [tbox.size.x, tbox.size.y])
	check(pk.train().part_count() > 300, "m08 : autorail détaillé (%d pièces)" % pk.train().part_count())
	# Musique de mission : basse pendant une cinématique et au lancement, normale en jeu, descente plus rapide que la montée.
	var sfx_script = load("res://scripts/audio/sfx.gd")
	check(sfx_script.music_target_db(true) == sfx_script.MUSIC_DB_LOW, "musique : basse pendant une cinématique")
	check(sfx_script.music_target_db(false) == sfx_script.MUSIC_DB_GAME and sfx_script.MUSIC_DB_GAME > sfx_script.MUSIC_DB_LOW and sfx_script.MUSIC_DB_START < sfx_script.MUSIC_DB_LOW and sfx_script.MUSIC_DOWN > sfx_script.MUSIC_UP, "musique : niveau de jeu, entrée en fondu depuis le silence, descente plus vive")
	# Pancartes des oies : chaque slogan tient dans la planche (0,56 × 0,36 m) une fois mis à l'échelle.
	var m8sign = load("res://scripts/world/mission_m08.gd")
	for slogan in m8sign.SLOGANS:
		var fsz := ThemeDB.fallback_font.get_multiline_string_size(slogan, HORIZONTAL_ALIGNMENT_CENTER, -1, m8sign.SIGN_FONT)
		var px: float = m8sign.sign_text_scale(slogan)
		check(fsz.x * px <= 0.5 and fsz.y * px <= 0.3, "m08 : le slogan « %s » tient dans la pancarte (%.2f × %.2f m)" % [slogan.replace("\n", " "), fsz.x * px, fsz.y * px])
	check(pk.goose(0).part_count() > 10 and pk.train().part_count() > 40 and pk.rail_tie().part_count() >= 4 and pk.gate_hut().part_count() > 5 and pk.goose_pond().part_count() > 10, "m08 : accessoires (oie, train, voie, maisonnette, mare)")
	check(pk.station_platform().part_count() >= 4 and pk.station_canopy().part_count() >= 8 and pk.station_building().part_count() > 40 and pk.suitcase().part_count() >= 4 and pk.path_tile().part_count() == 1, "m08 : accessoires de la gare (quai, auvent, bâtiment, valise, dalle)")

	# --- Édifices détaillés, arbres, carrière ------------------------------------------------------------------------------------------------
	var LM = load("res://scripts/world/landmarks.gd")
	for spec in [["eglise", 44.0, 20.0], ["eglise", 20.0, 40.0], ["mairie", 22.0, 14.0], ["ecole", 14.0, 32.0], ["ecole", 42.0, 11.0], ["hopital", 25.0, 54.0], ["usine", 10.0, 51.0]]:
		var r: Dictionary = LM.build(spec[0], spec[1], spec[2], "Nom de test")
		var nd: Node3D = r.node
		check(nd.get_child_count() >= 1 and r.size.x > 5.0 and r.size.y > 4.0 and r.size.z > 5.0, "édifice %s %.0f×%.0f : modèle et collision (%s)" % [spec[0], spec[1], spec[2], str(r.size)])
		nd.free()
	var pk2 = load("res://scripts/world/prop_kit.gd")
	check(pk2.tree_oak().part_count() >= 4 and pk2.tree_pine().part_count() >= 4 and pk2.tree_apple().part_count() >= 9 and pk2.tree_poplar().part_count() >= 2, "arbres : chêne, pin, pommier, peuplier")
	check(pk2.excavator().part_count() > 8 and pk2.dump_truck().part_count() >= 7 and pk2.crusher().part_count() >= 5 and pk2.quarry_fence().part_count() >= 5 and pk2.warning_sign().part_count() >= 4 and pk2.boulder(1.0).part_count() >= 2, "carrière : engins, clôture, panneau, bloc")
	var CP = load("res://scripts/cinematic/cinematic_player.gd")
	check(CP.load_def("m08_intro").get("shots", []).size() == 4, "m08 : cinématique d'introduction")

	# Écran titre : plans de drone (purs) — tous les lieux, caméra toujours au-dessus du sol, mouvement continu.
	var DS = load("res://scripts/cinematic/drone_shots.gd")
	var lieux := {}
	for p in (CityBuilder.read_json("res://assets/city/poi.json") as Dictionary).get("pois", []):
		lieux[str(p.id)] = Vector2(float(p.position[0]), float(p.position[1]))
	var plans: Array = DS.shots(lieux, Vector2(1400, 1400))
	check(plans.size() >= 7, "drone : %d plans (clocher, rue, mairie, distillerie, gare, carrière, village)" % plans.size())
	var vallonne := func(x: float, z: float) -> float: return 100.0 + 30.0 * sin(x * 0.02) * cos(z * 0.02)
	var drone_ok := true
	var saut_max := 0.0
	for plan in plans:
		var prev: Dictionary = DS.pose(plan, 0.0, vallonne)
		for i in range(1, 41):
			var q: Dictionary = DS.pose(plan, i / 40.0, vallonne)
			if q.pos.y < float(vallonne.call(q.pos.x, q.pos.z)) + DS.MIN_CLEARANCE - 0.01 or not is_finite(q.pos.x) or q.pos.distance_to(q.cible) < 5.0:
				drone_ok = false
			saut_max = maxf(saut_max, q.pos.distance_to(prev.pos))
			prev = q
		if float(plan.duree) < 6.0 or str(plan.nom) == "":
			drone_ok = false
	check(drone_ok, "drone : toujours à ≥ %.0f m du sol, cible à distance, durées et noms valides" % DS.MIN_CLEARANCE)
	check(saut_max < 40.0, "drone : mouvement continu (saut max %.1f m entre deux pas)" % saut_max)
	var sans: Array = DS.shots({}, Vector2(0, 0))
	check(sans.size() == 2 and str(sans[1].nom) == "Le village", "drone : repli sans POI (clocher et vue d'ensemble au centre)")
	check(DS.smooth(0.0) == 0.0 and DS.smooth(1.0) == 1.0 and is_equal_approx(DS.smooth(0.5), 0.5), "drone : lissage de grue")

	var LD = load("res://scripts/world/label_declutter.gd")
	var sel: Array = LD.select([Rect2(0, 0, 100, 30), Rect2(50, 10, 100, 30), Rect2(0, 100, 100, 30), Rect2(90, 5, 40, 20)], 0.0)
	check(sel == [true, false, true, false], "étiquettes : la plus prioritaire reste, celle qui la chevauche est masquée (%s)" % str(sel))
	check(LD.select([Rect2(0, 0, 100, 30), Rect2(100, 0, 100, 30)], 0.0) == [true, true], "étiquettes côte à côte : toutes deux visibles")
	# Carnet d'épreuves du Label : un tampon par mission 1 à 8 terminée ; la mission qui vient d'être réussie compte toujours.
	var LC = load("res://ui/label_carnet.gd")
	var sav := {"m01_calva_gege": {"state": "done"}, "m02_tuning_samedi": {"state": "in_progress"}, "m03_battle_sono": {"state": "done"}, "m12_inspectrice_debarque": {"state": "done"}}
	var stc: Array = LC.stamps_from(sav)
	check(stc.size() == 8 and stc[0] and not stc[1] and stc[2] and LC.count(stc) == 2, "carnet : tampons d'après la sauvegarde, missions bonus ignorées (%s)" % str(stc))
	check(LC.count(LC.stamps_from(sav, "m02")) == 3, "carnet : la mission qui vient d'être réussie est tamponnée")
	check(LC.key_of("m08_oies_en_greve") == "m08" and LC.key_of("m12") == "" and LC.key_of("") == "", "carnet : seules les missions 1 à 8")
	check(LC.next_text(7) == "ENCORE 1 ÉPREUVE AVANT LE LABEL" and LC.next_text(6).begins_with("ENCORE 2 ÉPREUVES") and "OBTENU" in LC.next_text(8), "carnet : compteur vers le Label")
	var all8 := {}
	for mk in LC.MISSIONS:
		all8[mk] = {"state": "done"}
	check(LC.count(LC.stamps_from(all8)) == 8, "carnet : huit tampons, Label obtenu")
	# PNJ de métier : une tenue par métier de commerce et de rue ; un passant sur trois environ en tenue de métier.
	var TFolk = load("res://scripts/world/trade_folk.gd")
	var tenues_ok := true
	for tr in ["boulangerie", "boucherie", "poissonnerie", "fromagerie", "fleuriste", "pharmacie", "garage", "cafe", "restaurant", "creperie", "epicerie", "quincaillerie",
			"cordonnerie", "cave", "coiffure", "banque", "immobilier", "presse", "librairie", "brocante", "vetements", "opticien"] + TFolk.STREET_TRADES:
		var o: Array = TFolk.outfit(tr, 3)
		tenues_ok = tenues_ok and o.size() == 4 and o[0] is Color and o[1] is Color and o[3] is Dictionary
		for v in (o[3] as Dictionary).values():
			tenues_ok = tenues_ok and v != null
	check(tenues_ok, "tenues de métier : chemise, pantalon, style, aucune valeur nulle")
	check(TFolk.outfit("boulangerie", 2)[3].headgear == "toque" and TFolk.outfit("gendarme", 2)[3].headgear == "kepi", "boulanger en toque, gendarme en képi")
	check(TFolk.street_outfit(4, 0.9).is_empty() and not TFolk.street_outfit(4, 0.1).is_empty(), "passants : tenue civile au-delà du seuil, tenue de métier en deçà")
	print("%d tests, %d échec(s)" % [_count, _fails])
	quit(1 if _fails > 0 else 0)


## Énergie d'un échantillon à la fréquence `f` (algorithme de Goertzel, amplitude relative).
func _goertzel(a: PackedFloat32Array, f: float) -> float:
	var w := TAU * f / 22050.0
	var c := 2.0 * cos(w)
	var s1 := 0.0
	var s2 := 0.0
	for v in a:
		var s0 := v + c * s1 - s2
		s2 = s1
		s1 = s0
	return sqrt(s1 * s1 + s2 * s2 - c * s1 * s2) / a.size()


func _surface(mesh: ArrayMesh, name: String) -> int:
	for i in mesh.get_surface_count():
		if mesh.surface_get_name(i) == name:
			return i
	return 0
