class_name MissionM21
extends MissionScripted
## Mission 21 « Kenavo again ! » : la buvette du stade, deux barmans. Tonton Gégé (le joueur) sert du calva, le barman breton sert du chouchen.
## Les supporters ne choisissent pas : le premier qui leur met un gobelet en main les « convertit ». Celui qui en sert le plus gagne la saison.
## Même buvette et même geste que la mission 17 (gobelet au fût, aller-retour au comptoir) ; le barman breton est un PNJ du serveur (il marche, remplit, sert).
## Fonctions pures testées : qa/unit/run_m21_tests.gd.

const STADE_NODE := "Stade_stade_communal"
const HOUR := 17.0
const SERVICE_TIME := 110.0
const ARRIVE_EVERY := 2.6                                       # un supporter toutes les 2,6 s : les deux barmans ont du travail en continu
const PATIENCE := 12.0
const SLOTS := 5                                                # places au comptoir : deux côté Gégé, une au milieu, deux côté Breton
const ARRIVALS := 38
const SPAWN_L := Vector3(40.0, 0.0, 46.3)                      # le joueur commence DANS la buvette, derrière le comptoir
const CALVA_L := Vector3(35.4, 0.0, 43.7)                      # fût de Gégé (côté gauche du bar)
const CHOUCHEN_L := Vector3(44.6, 0.0, 43.7)                   # fût du Breton (côté droit)
const ROW_Z := 45.4                                            # ligne de travail des barmans, entre les fûts et le comptoir
const REACH := 1.9
const SERVE_REACH := 2.9
const BRETON_SPEED := 3.4                                      # m/s : le Breton trottine (plus lent que la marche du joueur : 4,2). Simulation 04/12 : à 4,6 il battait un joueur à pied d'un ou deux points
const BRETON_FILL := 1.5                                       # s pour remplir un gobelet
const BRETON_SERVE_PAUSE := 0.9                                # s pour tendre le gobelet

var _stade: Node3D
var _fut_nodes := {}
var _slot_models: Array = [null, null, null, null, null]
var _slot_ids: Array = [-99, -99, -99, -99, -99]
var _breton: CharacterModel
var _breton_cup: Node3D
var _intro_logged := false


func _init() -> void:
	mission_id = "m21_kenavo_again"
	title = "Kenavo again !"
	steps_order = ["buvette"]


# --- Fonctions pures (testées) ----------------------------------------------------------------------------------------------------------------

## Qui gagne : celui qui a servi le plus de supporters (égalité = le public vote chouchen, par politesse bretonne).
static func is_win(gege: int, breton: int) -> bool:
	return gege > breton


## Médaille : or = 16 servis et 10 de mieux que le Breton ; argent = 11 servis ; bronze = simple victoire.
static func medal_for(gege: int, breton: int) -> String:
	if not is_win(gege, breton):
		return ""
	if gege >= 16 and gege - breton >= 10:
		return "gold"
	if gege >= 11:
		return "silver"
	return "bronze"


## Place (0 à 2) que le Breton vise : la plus à droite (son côté) parmi les clients qui attendent encore ; -1 s'il n'y en a pas.
static func breton_target(slots: Array) -> int:
	for i in range(slots.size() - 1, -1, -1):
		if not (slots[i] as Dictionary).is_empty():
			return i
	return -1


## Place où s'installe le supporter n° `id` (pure, testée) : du côté le moins chargé (Gégé à gauche, le Breton à droite, le milieu
## pour départager), jamais systématiquement chez le joueur ; à égalité, un supporter sur deux va de chaque côté. -1 si le comptoir est plein.
static func arrival_slot(slots: Array, id: int) -> int:
	var n := slots.size()
	var half := n / 2
	var left := 0
	var right := 0
	for i in n:
		if not (slots[i] as Dictionary).is_empty():
			if i < half:
				left += 1
			elif i > half or n % 2 == 0:
				right += 1
	var order: Array = []
	var left_first := left < right or (left == right and id % 2 == 0)
	var lefts := range(half - 1, -1, -1)
	var rights := range(n - half, n)
	order = (lefts + rights) if left_first else (rights + lefts)
	if n % 2 == 1:
		order.insert(2 if order.size() >= 2 else 0, half)          # le milieu, après la première place du côté choisi
	for i in order:
		if (slots[i] as Dictionary).is_empty():
			return i
	return -1


## Couleur d'un breuvage (couvercle du fût, marqueurs).
static func drink_color(kind: String) -> Color:
	return Color(0.82, 0.42, 0.14) if kind == "calva" else Color(0.96, 0.84, 0.3)


## Chemise du supporter n° `i` (déterministe) : le public est mêlé, ni rouge et noir ni breton.
static func fan_shirt(i: int) -> Color:
	var cols := [Color(0.25, 0.5, 0.75), Color(0.35, 0.65, 0.4), Color(0.8, 0.45, 0.25), Color(0.6, 0.4, 0.7), Color(0.85, 0.75, 0.3), Color(0.3, 0.6, 0.65)]
	return cols[i % cols.size()]


# --- Décors et visuels ------------------------------------------------------------------------------------------------------------------------

func local_to_world(l: Vector3) -> Vector3:
	return _stade.to_global(l) if _stade != null else l


func spawn_hint() -> Vector3:
	return local_to_world(SPAWN_L)


func slot_local(i: int) -> Vector3:
	return CityBuilder.STADE_BUVETTE + Vector3(-4.4 + 2.2 * float(i), 0.0, 3.1)


func counter_local() -> Vector3:
	return CityBuilder.STADE_BUVETTE + Vector3(0.0, 0.0, 0.4)


func _build_world(_p: Array) -> void:
	var w := get_parent()
	_stade = w.find_child(STADE_NODE, true, false) as Node3D
	data = {"left": SERVICE_TIME, "slots": [{}, {}, {}, {}, {}], "arrived": 0, "g": 0, "b": 0, "lost": 0, "carry": {},
		"br": {"x": CHOUCHEN_L.x, "z": ROW_Z, "f": PI, "st": "idle", "tgt": -1, "t": 0.0, "cup": false}, "final": [0, 0]}
	if _stade == null:
		return
	_make_fut("calva", CALVA_L)
	_make_fut("chouchen", CHOUCHEN_L)
	_breton = CharacterModel.make(Color(0.93, 0.93, 0.97), Color(0.18, 0.22, 0.4), Color(0.15, 0.22, 0.5),
		{"headgear": "cap", "hair": Color(0.5, 0.3, 0.15), "vest": Color(0.15, 0.25, 0.55), "scarf": Color(0.9, 0.25, 0.25), "moustache": Color(0.5, 0.3, 0.15)})
	_breton.name = "BartenderBreton"
	_stade.add_child(_breton)
	_breton.position = Vector3(CHOUCHEN_L.x, 0.0, ROW_Z)
	var cup := PropKit.new()
	cup.add_cyl(0.07, 0.05, 0.14, Vector3.ZERO, drink_color("chouchen"), Vector3.ZERO, 8)
	_breton_cup = cup.build()
	_breton_cup.position = Vector3(0.0, 1.0, -0.45)
	_breton_cup.visible = false
	_breton.add_child(_breton_cup)


func _add_floating_label(parent: Node3D, text: String, y: float, col: Color) -> void:
	var lab := Label3D.new()
	lab.text = text
	lab.font_size = 52
	lab.outline_size = 12
	lab.modulate = col
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.no_depth_test = true
	lab.position = Vector3(0, y, 0)
	parent.add_child(lab)


func _make_fut(kind: String, at: Vector3) -> void:
	var k := PropKit.new()
	k.add_cyl(0.5, 0.5, 0.95, Vector3(0, 0.48, 0), Color(0.5, 0.33, 0.18))
	k.add_cyl(0.52, 0.52, 0.07, Vector3(0, 0.3, 0), Color(0.25, 0.22, 0.2))
	k.add_cyl(0.52, 0.52, 0.07, Vector3(0, 0.7, 0), Color(0.25, 0.22, 0.2))
	k.add_cyl(0.43, 0.43, 0.06, Vector3(0, 0.97, 0), drink_color(kind))
	k.add_box(Vector3(0.12, 0.12, 0.22), Vector3(0, 0.45, 0.55), Color(0.7, 0.62, 0.3))
	var n := k.build()
	n.name = "Fut_" + kind
	n.position = at
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.5
	cyl.height = 1.0
	cs.shape = cyl
	cs.position = Vector3(0, 0.5, 0)
	body.add_child(cs)
	n.add_child(body)
	_add_floating_label(n, "Calva de Gégé" if kind == "calva" else "Chouchen breton", 1.7, drink_color(kind).lightened(0.25))
	_stade.add_child(n)
	_fut_nodes[kind] = n


func _after_sync() -> void:
	_refresh_visuals(0.0)


func _process(delta: float) -> void:
	super._process(delta)
	_refresh_visuals(delta)
	if _players_root:
		for p in _players_root.get_children():
			if p is Player:
				(p as Player).carrying = (data.get("carry", {}) as Dictionary).has((p as Player).peer_id)
				(p as Player).carry_kind = "gobelet"


func _refresh_visuals(delta: float) -> void:
	if _stade == null or data.is_empty():
		return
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
			var shirt := fan_shirt(sid)
			var m := CharacterModel.make(shirt, Color(0.22, 0.24, 0.3), shirt, {"headgear": "none", "hair": Color(0.25, 0.18, 0.12)})
			m.position = slot_local(i)
			m.rotation.y = PI
			_stade.add_child(m)
			_slot_models[i] = m
	if _breton != null:
		var br: Dictionary = data.br
		var target := Vector3(float(br.x), 0.0, float(br.z))
		var k := 1.0 if delta <= 0.0 else minf(delta * 10.0, 1.0)
		_breton.position = _breton.position.lerp(target, k)
		_breton.rotation.y = lerp_angle(_breton.rotation.y, float(br.f), k)
		_breton_cup.visible = bool(br.cup)


# --- Serveur ----------------------------------------------------------------------------------------------------------------------------------

func _server_tick(delta: float) -> void:
	var dn = get_parent().get("day_night")
	if dn:
		dn.running = false
		dn.hour = HOUR
	if not _intro_logged:
		_intro_logged = true
		_log("Deux barmans, deux fûts : calva pour vous, chouchen pour le Breton. Les supporters boivent ce qu'on leur tend : soyez plus rapide que lui !")
	data.left = maxf(float(data.left) - delta, 0.0)
	_tick_slots(delta)
	_tick_breton(delta)
	_dirty = true
	var empty := true
	for s in data.slots:
		if not (s as Dictionary).is_empty():
			empty = false
	if float(data.left) <= 0.0 or (int(data.arrived) >= ARRIVALS and empty):
		_conclude()


func _tick_slots(delta: float) -> void:
	var slots: Array = data.slots
	for i in SLOTS:
		var s: Dictionary = slots[i]
		if s.is_empty():
			continue
		s.ttl = float(s.ttl) - delta
		if float(s.ttl) <= 0.0:
			data.lost = int(data.lost) + 1
			_log("Un supporter repart sans avoir bu (trop lents tous les deux).")
			slots[i] = {}
	var due := int((SERVICE_TIME - float(data.left)) / ARRIVE_EVERY)
	if int(data.arrived) < ARRIVALS and int(data.arrived) <= due:
		var i := arrival_slot(slots, int(data.arrived))
		if i >= 0:
			slots[i] = {"id": int(data.arrived), "ttl": PATIENCE}
			data.arrived = int(data.arrived) + 1


## Le barman breton : choisit un client (son côté d'abord), va remplir un gobelet à son fût, le porte au client et le sert, sauf si Gégé l'a déjà fait.
func _tick_breton(delta: float) -> void:
	var br: Dictionary = data.br
	match str(br.st):
		"idle":
			var t := breton_target(data.slots)
			if t >= 0:
				br.tgt = t
				br.st = "fetch"
		"fetch":
			if _walk_breton(br, CHOUCHEN_L.x, ROW_Z, delta):
				br.st = "fill"
				br.t = BRETON_FILL
		"fill":
			br.t = float(br.t) - delta
			if float(br.t) <= 0.0:
				br.cup = true
				br.st = "bring"
		"bring":
			var t2 := int(br.tgt)
			if t2 < 0 or (data.slots[t2] as Dictionary).is_empty():
				t2 = breton_target(data.slots)               # son client a été servi par Gégé : il en vise un autre, gobelet en main
				br.tgt = t2
			if t2 < 0:
				br.st = "return"
			else:
				var sx := slot_local(t2).x
				if _walk_breton(br, sx, ROW_Z, delta):
					br.st = "give"
					br.t = BRETON_SERVE_PAUSE
					br.f = 0.0                                  # face au comptoir (+Z)
		"give":
			br.t = float(br.t) - delta
			if float(br.t) <= 0.0:
				var t3 := int(br.tgt)
				if t3 >= 0 and not (data.slots[t3] as Dictionary).is_empty():
					data.slots[t3] = {}
					data.b = int(data.b) + 1
					_log("Le Breton sert un supporter : chouchen ! (%d – %d)" % [int(data.g), int(data.b)])
					bark("m21_breton_serve", 6.0)
				br.cup = false
				br.st = "idle"
		"return":
			br.cup = false
			if _walk_breton(br, CHOUCHEN_L.x, ROW_Z, delta):
				br.st = "idle"
	data.br = br


## Avance le barman vers (x, z) ; vrai quand il y est.
func _walk_breton(br: Dictionary, x: float, z: float, delta: float) -> bool:
	var d := Vector2(x - float(br.x), z - float(br.z))
	if d.length() <= 0.05:
		return true
	var step := minf(BRETON_SPEED * delta, d.length())
	var dir := d.normalized()
	br.x = float(br.x) + dir.x * step
	br.z = float(br.z) + dir.y * step
	br.f = atan2(-dir.x, -dir.y)
	return d.length() - step <= 0.05


func _conclude() -> void:
	var g := int(data.g)
	var b := int(data.b)
	data.final = [g, b]
	var win := is_win(g, b)
	_log("Calva %d, chouchen %d : %s" % [g, b, "le public vote calva !" if win else "le public vote chouchen…"])
	finish(win, medal_for(g, b))


func _nearest_fut_calva(pos: Vector3) -> bool:
	return pos.distance_to(local_to_world(CALVA_L)) < REACH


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
	if a == null or step != "buvette":
		return
	var pos := a.global_position
	var carry: Dictionary = data.carry
	if _nearest_fut_calva(pos):
		carry[peer] = "calva"
		_log("Gobelet de calva rempli.")
		bark("m21_pour")
		_mark()
		return
	var i := _nearest_slot(pos)
	if i < 0:
		return
	if not carry.has(peer):
		_log("Il vous faut un gobelet : courez au fût de calva !")
		return
	carry.erase(peer)
	data.slots[i] = {}
	data.g = int(data.g) + 1
	_log("Calva servi ! (%d – %d)" % [int(data.g), int(data.b)])
	bark("m21_serve", 6.0)
	_mark()


# --- HUD --------------------------------------------------------------------------------------------------------------------------------------

func _interact_target(peer: int, pos: Vector3) -> Dictionary:
	if data.is_empty() or step != "buvette":
		return {}
	var carry: Dictionary = data.carry
	if _nearest_fut_calva(pos):
		return {"kind": "take", "label": "Changer de gobelet : calva" if carry.has(peer) else "Remplir un gobelet : calva"}
	var i := _nearest_slot(pos)
	if i >= 0:
		return {"kind": "serve", "label": "Servir le supporter"} if carry.has(peer) else {"kind": "none", "label": "Prenez un gobelet au fût de calva"}
	return {}


func _objective_text() -> String:
	match step:
		"buvette":
			return "Servez plus de supporters que le barman breton : gobelet de calva au fût, puis au comptoir. Premier servi, premier converti !"
		"done":
			return "Le calva reste la boisson officielle."
		"failed":
			return "Le chouchen l'emporte."
	return ""


func _gauges() -> Array:
	if data.is_empty():
		return []
	var out := []
	var total := maxf(float(int(data.g) + int(data.b)), 1.0)
	out.append(gauge("calva", "Calva (vous)", float(int(data.g)) / 16.0, C_OK, "%d" % int(data.g)))
	out.append(gauge("chouchen", "Chouchen (Breton)", float(int(data.b)) / 16.0, C_DANGER, "%d" % int(data.b), {"danger": true}))
	if step == "buvette":
		out.append(gauge("temps", "Service", float(data.left) / SERVICE_TIME, C_GOAL, format_time(float(data.left)), {"low_is_bad": true}))
	return out


func _markers() -> Array:
	if data.is_empty() or step != "buvette":
		return []
	if (data.carry as Dictionary).has(local_peer()):
		var best := -1
		for i in SLOTS:
			if not (data.slots[i] as Dictionary).is_empty():
				best = i
				break
		if best >= 0:
			return [marker(local_to_world(slot_local(best)), "Supporter à servir", C_GOAL)]
		return [marker(local_to_world(counter_local()), "Le comptoir", C_GOAL)]
	return [marker(local_to_world(CALVA_L), "Fût de calva", C_ITEM)]


func result_text() -> String:
	if step == "done" or step == "failed":
		return "Calva %d – chouchen %d" % [int(data.final[0]), int(data.final[1])] + ((" · " + medal_text(medal if medal != "" else "bronze")) if step == "done" else "")
	return ""
