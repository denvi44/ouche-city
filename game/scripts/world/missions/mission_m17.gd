class_name MissionM17
extends MissionScripted
## Mission 17 « Le Picogny FC » : l'AS Frouch est menée 2-0 à la mi-temps. Tonton Gégé sert son breuvage aux joueurs du Picogny FC, à la buvette du stade.
## Préparation (on approvisionne les fûts : puissance du breuvage), service (qui servir ? seulement les rouges et noirs !), seconde mi-temps (cinématique : les joueurs servis
## pètent de plus en plus fort, puis courent aux toilettes), score final. Que des fonctions pures pour le calcul (testées : qa/unit/run_m17_tests.gd).

const STADE_NODE := "Stade_stade_communal"
const PREP_TIME := 45.0          # réglé d'après le joueur testeur : un joueur à pied met ~21 s, 45 s laissent de la marge sans ennuyer
const SERVICE_TIME := 110.0
const SCENE_TIME := 30.0
const ARRIVE_EVERY := 5.5
const PATIENCE := 15.0
const SLOTS := 3
const ARRIVALS := 15
const INGREDIENTS := ["prunes", "calva", "sucre"]
const SPAWN_L := Vector3(10.0, 0.0, 56.0)                                     # repères locaux du stade
const CRATES_L := {"prunes": Vector3(18.0, 0.0, 57.0), "calva": Vector3(24.0, 0.0, 57.0), "sucre": Vector3(30.0, 0.0, 57.0)}
const REACH := 2.2
const SERVE_REACH := 1.9

var _stade: Node3D
var _match: StadeMatch
var _crate_nodes := {}
var _slot_models: Array = [null, null, null]
var _slot_ids: Array = [-99, -99, -99]
var _scene_started := false


func _init() -> void:
	mission_id = "m17_picogny_fc"
	title = "Le Picogny FC"
	steps_order = ["prep", "service", "scene"]


# --- Fonctions pures (testées) ----------------------------------------------------------------------------------------------------------------

## Ordre d'arrivée à la buvette, déterministe : 11 joueurs du Picogny (rouge et noir), 2 de l'AS Frouch (bleu et blanc), l'arbitre et le soigneur du Picogny.
static func roster() -> Array:
	var r: Array = []
	for i in 11:
		r.append({"team": "pic", "num": i + 1, "name": "Rouge n°%d" % (i + 1)})
	r.append({"team": "asf", "num": 4, "name": "Bleu n°4"})
	r.append({"team": "asf", "num": 9, "name": "Bleu n°9"})
	r.append({"team": "ref", "num": 0, "name": "L'arbitre"})
	r.append({"team": "medic", "num": 0, "name": "Le soigneur"})
	var seed_v := 17
	for i in range(r.size() - 1, 0, -1):
		seed_v = (seed_v * 1103515245 + 12345) & 0x7fffffff
		var j := seed_v % (i + 1)
		var t = r[i]
		r[i] = r[j]
		r[j] = t
	return r


## Puissance du breuvage selon le nombre d'ingrédients versés (0 à 3) : 25 de base + 25 par ingrédient.
static func power_for(loaded: int) -> float:
	return 25.0 + 25.0 * float(clampi(loaded, 0, 3))


## Score final [AS Frouch, Picogny] : 2-0 à la mi-temps pour le Picogny. L'effet = joueurs servis × puissance ; le gardien servi donne un but de plus ;
## chaque paire de joueurs de l'AS Frouch servis par erreur en retire un ; le Picogny en marque un de plus si l'effet est faible.
static func final_score(served: int, power: float, asf_sick: int, gk_served: bool) -> Vector2i:
	var swing := float(served) * power / 100.0
	var asf := maxi(int(swing * 0.9) + (1 if gk_served else 0) - asf_sick / 2, 0)
	var pic := 2 + (1 if swing < 3.0 else 0)
	return Vector2i(asf, pic)


static func is_win(score: Vector2i) -> bool:
	return score.x > score.y


## Médaille : or = 9 servis ou plus, puissance 80 % ou plus, aucun carton, 3 buts d'écart ; argent = 6 servis ; bronze = victoire.
static func medal_for(score: Vector2i, served: int, power: float, cards: int) -> String:
	if not is_win(score):
		return ""
	if served >= 9 and power >= 80.0 and cards == 0 and score.x - score.y >= 3:
		return "gold"
	if served >= 6:
		return "silver"
	return "bronze"


## Effet d'un service : {kind: "pic"|"asf"|"ref"|"medic"} -> ce que ça change (testé).
static func serve_effect(team: String) -> Dictionary:
	match team:
		"pic":
			return {"served": 1}
		"medic":
			return {"served": 0, "bonus": 15.0, "served_team": 1}     # le soigneur passe les gobelets : la puissance monte
		"asf":
			return {"sick": 1}
		"ref":
			return {"card": 1}
	return {}


# --- Décors et visuels ------------------------------------------------------------------------------------------------------------------------

func local_to_world(l: Vector3) -> Vector3:
	return _stade.to_global(l) if _stade != null else l


func spawn_hint() -> Vector3:
	return local_to_world(SPAWN_L)


func slot_local(i: int) -> Vector3:
	return CityBuilder.STADE_BUVETTE + Vector3(-2.4 + 2.4 * float(i), 0.0, 3.1)


func barrel_local() -> Vector3:
	return CityBuilder.STADE_BUVETTE + Vector3(0.0, 0.0, -1.0)


func _build_world(_p: Array) -> void:
	var w := get_parent()
	_stade = w.find_child(STADE_NODE, true, false) as Node3D
	data = {"power": power_for(0), "loaded": 0, "carry": {}, "crates": {"prunes": "ground", "calva": "ground", "sucre": "ground"}, "prep_left": PREP_TIME,
		"service_left": SERVICE_TIME, "slots": [{}, {}, {}], "arrived": 0, "served": [], "served_n": 0, "asf_sick": 0, "cards": 0, "gk": false, "bonus": 0.0, "left_n": 0, "final": [0, 2]}
	for i in 11:
		data.served.append(false)
	if _stade == null:
		return
	_match = StadeMatch.new()
	_match.name = "Match"
	_match.toilets_at = CityBuilder.STADE_TOILETTES + Vector3(0.0, 0.0, 2.2)
	_stade.add_child(_match)
	_match.setup()
	var cols := {"prunes": Color(0.45, 0.2, 0.55), "calva": Color(0.85, 0.6, 0.15), "sucre": Color(0.95, 0.95, 0.9)}
	for ing in INGREDIENTS:
		var k := PropKit.new()
		k.add_box(Vector3(0.9, 0.6, 0.7), Vector3(0, 0.3, 0), Color(0.55, 0.4, 0.25))
		k.add_box(Vector3(0.7, 0.12, 0.5), Vector3(0, 0.66, 0), cols[ing])
		var n := k.build()
		n.name = "Ingredient_" + ing
		n.position = CRATES_L[ing]
		_stade.add_child(n)
		_crate_nodes[ing] = n


func _after_sync() -> void:
	_refresh_visuals()


func _process(delta: float) -> void:
	super._process(delta)
	_refresh_visuals()
	if _players_root:
		for p in _players_root.get_children():
			if p is Player:
				(p as Player).carrying = (data.get("carry", {}) as Dictionary).has((p as Player).peer_id)


func _refresh_visuals() -> void:
	if _stade == null or data.is_empty():
		return
	for ing in _crate_nodes:
		(_crate_nodes[ing] as Node3D).visible = str(data.crates[ing]) == "ground"
	# Joueurs au comptoir : un modèle par place, recréé quand l'occupant change.
	var slots: Array = data.slots
	for i in SLOTS:
		var s: Dictionary = slots[i]
		var sid: int = int(s.get("id", -1)) if not s.is_empty() else -1
		if sid == int(_slot_ids[i]):
			continue
		_slot_ids[i] = sid
		if _slot_models[i] != null:
			(_slot_models[i] as Node3D).queue_free()
			_slot_models[i] = null
		if sid >= 0:
			var team: String = s.team
			var shirt: Color = {"pic": Color(0.8, 0.15, 0.15), "asf": Color(0.18, 0.4, 0.8), "ref": Color(0.1, 0.1, 0.12), "medic": Color(0.9, 0.9, 0.95)}[team]
			var shorts: Color = {"pic": Color(0.12, 0.12, 0.14), "asf": Color(0.95, 0.95, 0.95), "ref": Color(0.1, 0.1, 0.12), "medic": Color(0.9, 0.9, 0.95)}[team]
			var m := CharacterModel.make(shirt, shorts, shirt, {"headgear": "none", "hair": Color(0.25, 0.18, 0.12)})
			m.position = slot_local(i)
			m.rotation.y = PI
			var lb := Label3D.new()
			lb.text = str(s.name)
			lb.font_size = 48
			lb.pixel_size = 0.006
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.no_depth_test = true
			lb.position = Vector3(0, 2.3, 0)
			lb.modulate = shirt.lightened(0.5) if team != "ref" else Color(0.9, 0.9, 0.9)
			m.add_child(lb)
			_stade.add_child(m)
			_slot_models[i] = m
	# La seconde mi-temps démarre chez tous les pairs avec les mêmes données.
	if step == "scene" and not _scene_started and _match != null:
		_scene_started = true
		_match.start_second_half(float(data.power), data.served)


# --- Serveur ----------------------------------------------------------------------------------------------------------------------------------

func _server_tick(delta: float) -> void:
	match step:
		"prep":
			data.prep_left = maxf(float(data.prep_left) - delta, 0.0)
			if int(data.loaded) >= 3 or float(data.prep_left) <= 0.0:
				_start_service()
		"service":
			data.service_left = maxf(float(data.service_left) - delta, 0.0)
			_tick_service(delta)


func _start_service() -> void:
	data.carry = {}
	for ing in INGREDIENTS:
		if str(data.crates[ing]) == "carried":
			data.crates[ing] = "ground"
	_log("Mi-temps ! Les joueurs arrivent à la buvette : seulement les rouge et noir !")
	set_step("service")


func _tick_service(delta: float) -> void:
	var slots: Array = data.slots
	var changed_any := false
	for i in SLOTS:
		var s: Dictionary = slots[i]
		if s.is_empty():
			continue
		s.ttl = float(s.ttl) - delta
		if float(s.ttl) <= 0.0:
			if str(s.team) == "pic":
				data.left_n = int(data.left_n) + 1
				_log("%s repart sans avoir bu." % str(s.name))
			slots[i] = {}
			changed_any = true
	# Une arrivée toutes les ARRIVE_EVERY secondes, dans la première place libre.
	var due := int(float(SERVICE_TIME - float(data.service_left)) / ARRIVE_EVERY)
	if int(data.arrived) < ARRIVALS and int(data.arrived) <= due:
		for i in SLOTS:
			if (slots[i] as Dictionary).is_empty():
				var r: Dictionary = roster()[int(data.arrived)]
				slots[i] = {"id": int(data.arrived), "team": r.team, "num": r.num, "name": r.name, "ttl": PATIENCE}
				data.arrived = int(data.arrived) + 1
				changed_any = true
				break
	if changed_any:
		_dirty = true
	var empty := true
	for s in slots:
		if not (s as Dictionary).is_empty():
			empty = false
	if float(data.service_left) <= 0.0 or (int(data.arrived) >= ARRIVALS and empty):
		_start_second_half()


func _start_second_half() -> void:
	var power := minf(float(data.power) + float(data.bonus), 100.0)
	data.power = power
	var served_n := 0
	for b in data.served:
		if bool(b):
			served_n += 1
	data.served_n = served_n
	var sc := final_score(served_n, power, int(data.asf_sick), bool(data.gk))
	data.final = [sc.x, sc.y]
	_log("Reprise ! Le breuvage fait son effet…")
	begin_scene("second_half", SCENE_TIME)


func _scene_done(_s: String) -> void:
	var sc := Vector2i(int(data.final[0]), int(data.final[1]))
	var medal_name := medal_for(sc, int(data.served_n), float(data.power), int(data.cards))
	if is_win(sc):
		_log("AS Frouch %d, Picogny FC %d : le match est renversé !" % [sc.x, sc.y])
	else:
		_log("AS Frouch %d, Picogny FC %d : le Picogny tient bon." % [sc.x, sc.y])
	finish(is_win(sc), medal_name)


func _nearest_crate(pos: Vector3) -> String:
	var best := ""
	var bd := REACH
	for ing in INGREDIENTS:
		if str(data.crates[ing]) != "ground":
			continue
		var d := pos.distance_to(local_to_world(CRATES_L[ing]))
		if d < bd:
			bd = d
			best = ing
	return best


func _nearest_slot(pos: Vector3) -> int:
	var best := -1
	var bd := SERVE_REACH
	for i in SLOTS:
		if (data.slots[i] as Dictionary).is_empty():
			continue
		var d := pos.distance_to(local_to_world(slot_local(i)))
		if d < bd:
			bd = d
			best = i
	return best


func _on_interact(peer: int) -> void:
	var a := actor(peer)
	if a == null:
		return
	var pos := a.global_position
	if step == "prep":
		var carry: Dictionary = data.carry
		if carry.has(peer):
			if pos.distance_to(local_to_world(barrel_local())) <= REACH + 1.2:
				var ing: String = carry[peer]
				carry.erase(peer)
				data.crates[ing] = "loaded"
				data.loaded = int(data.loaded) + 1
				data.power = power_for(int(data.loaded))
				_log("%s versé dans le fût : breuvage à %d %%." % [ing.capitalize(), int(data.power)])
				bark("m17_pour")
				_mark()
		else:
			var ing := _nearest_crate(pos)
			if ing != "":
				data.crates[ing] = "carried"
				carry[peer] = ing
				_mark()
	elif step == "service":
		var i := _nearest_slot(pos)
		if i < 0:
			return
		_serve(i)


func _serve(i: int) -> void:
	var s: Dictionary = data.slots[i]
	var eff := serve_effect(str(s.team))
	match str(s.team):
		"pic":
			data.served[int(s.num) - 1] = true
			_log("%s a bu. Il a l'air content… pour l'instant." % str(s.name))
			if int(s.num) == 1:
				data.gk = true
				bark("m17_serve_gk")
			bark("m17_serve_pic", 6.0)
		"medic":
			data.bonus = float(data.bonus) + float(eff.bonus)
			_log("Le soigneur du Picogny distribue les gobelets : le breuvage monte de 15 %.")
			bark("m17_serve_medic")
		"asf":
			data.asf_sick = int(data.asf_sick) + 1
			_log("Oups : %s est de chez nous !" % str(s.name))
			bark("m17_serve_asf")
		"ref":
			data.cards = int(data.cards) + 1
			_log("Carton %s pour Gégé !" % ("jaune" if int(data.cards) == 1 else "rouge"))
			bark("m17_serve_ref")
			if int(data.cards) >= 2:
				data.slots[i] = {}
				result = "lose"
				finish(false)
				return
	data.slots[i] = {}
	_mark()


# --- HUD --------------------------------------------------------------------------------------------------------------------------------------

func _interact_target(peer: int, pos: Vector3) -> Dictionary:
	if data.is_empty():
		return {}
	if step == "prep":
		if (data.carry as Dictionary).has(peer):
			if pos.distance_to(local_to_world(barrel_local())) <= REACH + 1.2:
				return {"kind": "load", "label": "Verser dans le fût"}
			return {"kind": "none", "label": "Portez-le au fût de la buvette"}
		var ing := _nearest_crate(pos)
		return {"kind": "take", "label": "Prendre : %s" % ing} if ing != "" else {}
	if step == "service":
		var i := _nearest_slot(pos)
		if i >= 0:
			var s: Dictionary = data.slots[i]
			return {"kind": "serve", "label": "Servir %s" % str(s.name)}
	return {}


func _objective_text() -> String:
	match step:
		"prep":
			return "Approvisionnez le fût de la buvette : prunes, calva, sucre (%d/3). Plus il y en a, plus le breuvage est fort !" % int(data.loaded)
		"service":
			return "Mi-temps : servez les joueurs du Picogny FC (rouge et noir). Pas l'AS Frouch, pas l'arbitre !"
		"scene":
			return "Seconde mi-temps…"
		"done":
			return "Le match est renversé."
		"failed":
			return "Le Picogny a gagné."
	return ""


func _gauges() -> Array:
	if data.is_empty():
		return []
	var out := []
	var power := minf(float(data.power) + float(data.bonus), 100.0)
	out.append(gauge("breuvage", "Breuvage", power / 100.0, Color(0.85, 0.55, 0.15), "%d %%" % int(power)))
	if step == "prep":
		out.append(gauge("temps", "Préparation", float(data.prep_left) / PREP_TIME, C_GOAL, format_time(float(data.prep_left)), {"low_is_bad": true}))
	elif step == "service":
		out.append(gauge("servis", "Rouges servis", float(int(_count_served())) / 11.0, C_OK, "%d / 11" % _count_served()))
		out.append(gauge("temps", "Mi-temps", float(data.service_left) / SERVICE_TIME, C_GOAL, format_time(float(data.service_left)), {"low_is_bad": true}))
		if int(data.cards) > 0:
			out.append(gauge("cartons", "Cartons", float(data.cards) / 2.0, C_DANGER, "%d / 2" % int(data.cards), {"danger": true}))
	return out


func _count_served() -> int:
	var n := 0
	for b in data.served:
		if bool(b):
			n += 1
	return n


func _markers() -> Array:
	if data.is_empty():
		return []
	var out := []
	if step == "prep":
		var me := actor(local_peer())
		if me and (data.carry as Dictionary).has(local_peer()):
			out.append(marker(local_to_world(barrel_local()), "Le fût de la buvette", C_PLACE))
		else:
			for ing in INGREDIENTS:
				if str(data.crates[ing]) == "ground":
					out.append(marker(local_to_world(CRATES_L[ing]), str(ing).capitalize(), C_ITEM))
					break
	elif step == "service":
		out.append(marker(local_to_world(CityBuilder.STADE_BUVETTE + Vector3(0, 0, 3.1)), "La buvette", C_GOAL))
	return out


func result_text() -> String:
	if step == "done":
		return "AS Frouch %d – %d Picogny FC · %s" % [int(data.final[0]), int(data.final[1]), medal_text(medal if medal != "" else "bronze")]
	if step == "failed":
		return "AS Frouch %d – %d Picogny FC" % [int(data.final[0]), int(data.final[1]) if int(data.cards) < 2 else 2]
	return ""
