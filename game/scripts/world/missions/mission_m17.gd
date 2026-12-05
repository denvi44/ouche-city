class_name MissionM17
extends MissionScripted
## Mission 17 « Le Picogny FC » : l'AS Frouch est menée 2-0 à la mi-temps. Tonton Gégé sert son breuvage aux joueurs du Picogny FC, à la buvette du stade.
## Préparation (on approvisionne les fûts : puissance du breuvage), service (qui servir ? seulement les rouges et noirs !), seconde mi-temps (cinématique : les joueurs servis
## pètent de plus en plus fort, puis courent aux toilettes), score final. Que des fonctions pures pour le calcul (testées : qa/unit/run_m17_tests.gd).

const STADE_NODE := "Stade_stade_communal"
const HOUR := 16.0               # le match se joue à 16 h, l'horloge du monde est figée
const SERVICE_TIME := 110.0
const SCENE_TIME := 30.0
const ARRIVE_EVERY := 5.5
const PATIENCE := 16.0
const SLOTS := 3
const ARRIVALS := 15
const INGREDIENTS := ["prunes", "calva", "sucre"]
const SPAWN_L := Vector3(40.0, 0.0, 46.3)                                     # repères locaux du stade : le joueur commence DANS la buvette, derrière le comptoir
## Les trois fûts, contre le mur du fond de la buvette, aux deux bouts et au milieu : chaque gobelet est un aller-retour le long du comptoir.
const FUTS_L := {"sucre": Vector3(34.8, 0.0, 43.7), "calva": Vector3(40.0, 0.0, 43.7), "prunes": Vector3(45.2, 0.0, 43.7)}
const FUT_NAMES := {"prunes": "prunes", "calva": "calva", "sucre": "sucre"}
const REACH := 1.9
const SERVE_REACH := 2.9          # le client est de l'autre côté du comptoir (1,1 m de large)

var _stade: Node3D
var _match: StadeMatch
var _fut_nodes := {}
var _intro_logged := false
var _slot_models: Array = [null, null, null]
var _slot_labels: Array = [null, null, null]
var _slot_ids: Array = [-99, -99, -99]
var _scene_started := false


func _init() -> void:
	mission_id = "m17_picogny_fc"
	title = "Le Picogny FC"
	steps_order = ["service", "scene"]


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


## Breuvage commandé par l'arrivée n° `i` (déterministe, les trois fûts tournent) : prunes, calva ou sucre.
static func order_of(i: int) -> String:
	return INGREDIENTS[(i * 2 + 1) % INGREDIENTS.size()]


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
	return CityBuilder.STADE_BUVETTE + Vector3(-4.5 + 4.5 * float(i), 0.0, 3.1)


func counter_local() -> Vector3:
	return CityBuilder.STADE_BUVETTE + Vector3(0.0, 0.0, 0.4)


func _build_world(_p: Array) -> void:
	var w := get_parent()
	_stade = w.find_child(STADE_NODE, true, false) as Node3D
	data = {"power": power_for(0), "loaded": 0, "carry": {}, "tapped": [],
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
	for ing in INGREDIENTS:
		var k := PropKit.new()
		k.add_cyl(0.5, 0.5, 0.95, Vector3(0, 0.48, 0), Color(0.5, 0.33, 0.18))                 # le fût
		k.add_cyl(0.52, 0.52, 0.07, Vector3(0, 0.3, 0), Color(0.25, 0.22, 0.2))                # cerclages
		k.add_cyl(0.52, 0.52, 0.07, Vector3(0, 0.7, 0), Color(0.25, 0.22, 0.2))
		k.add_cyl(0.43, 0.43, 0.06, Vector3(0, 0.97, 0), fut_color(ing))                       # couvercle à la couleur du breuvage
		k.add_box(Vector3(0.12, 0.12, 0.22), Vector3(0, 0.45, 0.55), Color(0.7, 0.62, 0.3))      # robinet
		var n := k.build()
		n.name = "Fut_" + ing
		n.position = FUTS_L[ing]
		var body := StaticBody3D.new()                              # un fût est solide : on le contourne
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.5
		cyl.height = 1.0
		cs.shape = cyl
		cs.position = Vector3(0, 0.5, 0)
		body.add_child(cs)
		n.add_child(body)
		var lab := Label3D.new()
		lab.text = ing.capitalize()
		lab.font_size = 56
		lab.outline_size = 12
		lab.modulate = fut_color(ing).lightened(0.25)
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.no_depth_test = true
		lab.position = Vector3(0, 1.6, 0)
		n.add_child(lab)
		_stade.add_child(n)
		_fut_nodes[ing] = n


## Couleur d'un breuvage (couvercle du fût, bulle de commande, marqueurs).
static func fut_color(ing: String) -> Color:
	return {"prunes": Color(0.6, 0.3, 0.75), "calva": Color(0.9, 0.62, 0.15), "sucre": Color(0.95, 0.95, 0.85)}.get(ing, Color.WHITE)


func _after_sync() -> void:
	_refresh_visuals()


func _process(delta: float) -> void:
	super._process(delta)
	_refresh_visuals()
	if _players_root:
		for p in _players_root.get_children():
			if p is Player:
				(p as Player).carrying = (data.get("carry", {}) as Dictionary).has((p as Player).peer_id)
				(p as Player).carry_kind = "gobelet"


func _refresh_visuals() -> void:
	if _stade == null or data.is_empty():
		return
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
			_slot_labels[i] = null
		if sid >= 0:
			var team: String = s.team
			var shirt: Color = {"pic": Color(0.8, 0.15, 0.15), "asf": Color(0.18, 0.4, 0.8), "ref": Color(0.1, 0.1, 0.12), "medic": Color(0.9, 0.9, 0.95)}[team]
			var shorts: Color = {"pic": Color(0.12, 0.12, 0.14), "asf": Color(0.95, 0.95, 0.95), "ref": Color(0.1, 0.1, 0.12), "medic": Color(0.9, 0.9, 0.95)}[team]
			var m := CharacterModel.make(shirt, shorts, shirt, {"headgear": "none", "hair": Color(0.25, 0.18, 0.12), "shorts": shorts, "socks": shirt})
			m.position = slot_local(i)
			m.rotation.y = PI
			_stade.add_child(m)
			_slot_models[i] = m
			if true:
				var want := str(s.get("want", ""))
				var bub := Label3D.new()                                    # bulle de commande : le breuvage que le client attend
				bub.text = "%s !" % want.capitalize()
				bub.font_size = 64
				bub.outline_size = 14
				bub.modulate = fut_color(want).lightened(0.2)
				bub.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				bub.no_depth_test = true
				bub.position = Vector3(0, 2.35, 0)
				m.add_child(bub)
				_slot_labels[i] = bub
	# La seconde mi-temps démarre chez tous les pairs avec les mêmes données.
	if step == "scene" and not _scene_started and _match != null:
		_scene_started = true
		_match.start_second_half(float(data.power), data.served)


# --- Serveur ----------------------------------------------------------------------------------------------------------------------------------

func _server_tick(delta: float) -> void:
	var dn = get_parent().get("day_night")
	if dn:
		dn.running = false
		dn.hour = HOUR
	if not _intro_logged:
		_intro_logged = true
		_log("Mi-temps ! Au comptoir : chaque client commande un breuvage, courez le chercher au bon fût. Seulement les rouge et noir !")
	if step == "service":
		data.service_left = maxf(float(data.service_left) - delta, 0.0)
		_tick_service(delta)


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
				slots[i] = {"id": int(data.arrived), "team": r.team, "num": r.num, "name": r.name, "ttl": PATIENCE, "want": order_of(int(data.arrived))}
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


func _nearest_fut(pos: Vector3) -> String:
	var best := ""
	var bd := REACH
	for ing in INGREDIENTS:
		var d := pos.distance_to(local_to_world(FUTS_L[ing]))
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
	if a == null or step != "service":
		return
	var pos := a.global_position
	var carry: Dictionary = data.carry
	var fut := _nearest_fut(pos)
	if fut != "":
		carry[peer] = fut                                  # un gobelet à la fois : on le rapporte au comptoir, puis on retourne en chercher un autre
		_log("Gobelet rempli au fût de %s." % FUT_NAMES[fut])
		bark("m17_pour")
		_mark()
		return
	var i := _nearest_slot(pos)
	if i < 0:
		return
	if not carry.has(peer):
		_log("Il vous faut un gobelet : courez au fût de %s !" % FUT_NAMES[str((data.slots[i] as Dictionary).want)])
		return
	var s: Dictionary = data.slots[i]
	if str(carry[peer]) != str(s.want) and str(s.team) in ["pic", "medic"]:
		_log("%s : « Moi, c'est du %s ! »" % [str(s.name), FUT_NAMES[str(s.want)]])
		return
	var ing := str(carry[peer])
	carry.erase(peer)
	_serve(i, ing)


func _serve(i: int, ing: String) -> void:
	var s: Dictionary = data.slots[i]
	var eff := serve_effect(str(s.team))
	match str(s.team):
		"pic":
			_tap(ing)
			data.served[int(s.num) - 1] = true
			_log("%s a bu. Il a l'air content… pour l'instant." % str(s.name))
			if int(s.num) == 1:
				data.gk = true
				bark("m17_serve_gk")
			bark("m17_serve_pic", 6.0)
		"medic":
			_tap(ing)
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


## Un breuvage servi pour la première fois à un joueur du Picogny : le mélange se corse (+25 % par breuvage différent).
func _tap(ing: String) -> void:
	var tapped: Array = data.tapped
	if not tapped.has(ing):
		tapped.append(ing)
		data.loaded = tapped.size()
		data.power = power_for(int(data.loaded))


# --- HUD --------------------------------------------------------------------------------------------------------------------------------------

func _interact_target(peer: int, pos: Vector3) -> Dictionary:
	if data.is_empty() or step != "service":
		return {}
	var carry: Dictionary = data.carry
	var fut := _nearest_fut(pos)
	if fut != "":
		return {"kind": "take", "label": ("Changer pour : %s" if carry.has(peer) else "Remplir un gobelet : %s") % FUT_NAMES[fut]}
	var i := _nearest_slot(pos)
	if i >= 0:
		var s: Dictionary = data.slots[i]
		if carry.has(peer):
			return {"kind": "serve", "label": "Servir %s" % str(s.name)}
		return {"kind": "none", "label": "%s attend du %s : prenez un gobelet" % [str(s.name), FUT_NAMES[str(s.want)]]}
	return {}


func _objective_text() -> String:
	match step:
		"service":
			return "Mi-temps : faites des allers-retours entre les trois fûts et le comptoir. Servez le breuvage commandé aux joueurs rouge et noir, pas à l'AS Frouch ni à l'arbitre !"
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
	if step == "service":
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
	if step == "service":
		if (data.carry as Dictionary).has(local_peer()):
			out.append(marker(local_to_world(counter_local()), "Le comptoir", C_GOAL))
		else:
			var want := ""
			for sl in data.slots:
				if not (sl as Dictionary).is_empty() and str(sl.team) in ["pic", "medic"]:
					want = str(sl.want)
					break
			for ing in INGREDIENTS if want == "" else [want]:
				out.append(marker(local_to_world(FUTS_L[ing]), "Fût de %s" % FUT_NAMES[ing], C_ITEM))
				break
	return out


func result_text() -> String:
	if step == "done":
		return "AS Frouch %d – %d Picogny FC · %s" % [int(data.final[0]), int(data.final[1]), medal_text(medal if medal != "" else "bronze")]
	if step == "failed":
		return "AS Frouch %d – %d Picogny FC" % [int(data.final[0]), int(data.final[1]) if int(data.cards) < 2 else 2]
	return ""
