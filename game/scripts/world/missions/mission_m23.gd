class_name MissionM23
extends MissionGeneric
## Mission 23 « Les sangliers contre-attaquent » : le joueur EST un sanglier de la harde. Des cars de Parigots ont envahi l'aire d'autoroute des Quatre Vents :
## il faut faire le plus de dégâts possible en un minimum de temps, en chargeant tout.
##   - Objectif 1 : piquer la nourriture du pique-nique (on court dessus, ou coup de défenses) ;
##   - Objectif 2 : crever les pneus des voitures (on fonce dans une roue) ; un véhicule aux quatre pneus à plat est « immobilisé » (prime) ;
##   - Objectif 3 : faire fuir les Parigots (ils paniquent quand un sanglier charge, la panique se propage, ils quittent l'aire).
##   - Gestion de la destruction : chaque objet a des points de résistance et une valeur en euros ; la valeur des dégâts s'accumule (score), multipliée par un combo
##     quand on enchaîne les casses (×1 → ×3). Chrono court ; les trois quotas remplis terminent la mission tout de suite avec une prime de temps.
##     Médailles d'après le total (dégâts + prime de temps) : le plus de dégâts en le moins de temps.
## Commandes : courir = charger (toute casse au contact), E = coup de défenses (casse ce qui est devant, 3 m, recharge 0,8 s).
## L'aire (autoroute, bretelles, parking, pelouse de pique-nique, bosquet) est construite dans le jeu d'après le POI `aire_autoroute` : décor sur chaque pair, objets
## destructibles = entités répliquées (données de l'étape « aire »). Fonctions pures testées : qa/unit/run_m23_tests.gd ; partie complète : qa/integration/m23_flow.gd.

const ANCHOR_POI := "aire_autoroute"
const TOUCH_V := 2.0                # m/s : vitesse minimale pour crever un pneu
const CHARGE_V := 4.8               # m/s : vitesse minimale d'une charge qui casse un objet
const TIRE_REACH := 1.7             # m : distance au centre d'une roue pour la crever
const FOOD_REACH := 1.6             # m : pour piquer une denrée
const PROP_REACH := 1.5             # m : s'ajoute au rayon de l'objet
const GORE_REACH := 2.4             # m : rayon du coup de défenses, centré 1,3 m devant le sanglier
const GORE_AHEAD := 1.3
const GORE_CD := 0.8
const HIT_CD := 0.45                # s entre deux coups sur le même objet
const SCARE_R := 9.0                # m : un sanglier qui court à moins de ça fait paniquer un Parigot
const CHAIN_R := 6.5                # m : la panique se propage
const PARI_SPEED := 5.4             # m/s : un Parigot qui détale (le sanglier trotte à 4,6 et charge à 8)
const PANIC_MAX := 7.0              # s : au bout de ce temps, le Parigot est considéré comme parti
const AREA_R := 56.0                # m autour du centre de l'aire : hors de ce rayon, il a quitté l'aire
const TIRE_VAL := 100
const TIRE_ALL := 300               # prime « véhicule immobilisé »
const FOOD_VAL := 80
const FLEE_VAL := 150
const COMBO_WINDOW := 2.5           # s
const COMBO_MAX := 3
const TIME_BONUS := 15              # points par seconde restante quand les trois quotas sont remplis
const PROP_R := {"table": 1.3, "pliant": 0.5, "parasol": 0.5, "glaciere": 0.5, "poubelle": 0.45, "barbecue": 0.7, "panneau": 0.9, "wc": 1.1}
const PROP_HP := {"table": 2, "pliant": 1, "parasol": 1, "glaciere": 1, "poubelle": 1, "barbecue": 2, "panneau": 2, "wc": 3}
const PROP_VAL := {"table": 120, "pliant": 40, "parasol": 60, "glaciere": 50, "poubelle": 50, "barbecue": 100, "panneau": 150, "wc": 250}
const PROP_LABEL := {"table": "Table de pique-nique", "pliant": "Chaise pliante", "parasol": "Parasol", "glaciere": "Glacière", "poubelle": "Poubelle",
	"barbecue": "Barbecue", "panneau": "Panneau de l'aire", "wc": "Toilettes"}
const FOODS := ["baguette", "melon", "saucisson", "fromage", "jambon", "bouteille"]

var _a_last := {}                   # pair -> dernière position (x, z) : vitesse mesurée côté serveur
var _a_cd := {}                     # pair -> recharge du coup de défenses
var _a_root: Node3D
var _a_traffic: Array = []
var _a_fx_seen := 0
var _a_wr_seen := {}                # identifiants des objets déjà vus cassés (effets)
var _a_flat_seen := {}              # identifiant du véhicule -> nombre de pneus à plat déjà vus
var _a_pan_seen := {}


func _init() -> void:
	mission_id = "m23_sangliers_contre_attaquent"
	title = "Les sangliers contre-attaquent"


# --- Fonctions pures (testées) ----------------------------------------------------------------------------------------------------------------

## Multiplicateur du combo après `n` casses consécutives (fenêtre de 2,5 s) : ×1, puis +1 toutes les trois casses, plafonné.
static func combo_mult(n: int) -> int:
	return clampi(1 + n / 3, 1, COMBO_MAX)


## Médaille d'après le total de points. `rules` = {"gold": {"score": n}, "silver": {"score": n}, "bronze": {...}}.
static func medal_for_score(rules: Dictionary, score: int) -> String:
	if score >= int((rules.get("gold", {}) as Dictionary).get("score", 99999)):
		return "gold"
	if score >= int((rules.get("silver", {}) as Dictionary).get("score", 99999)):
		return "silver"
	return "bronze"


## Roues d'un véhicule dans son repère (x à droite, z vers l'avant), en mètres.
static func wheels(shp: String) -> Array:
	match shp:
		"citadine":
			return [Vector2(-0.87, 1.22), Vector2(0.87, 1.22), Vector2(-0.87, -1.22), Vector2(0.87, -1.22)]
		"berline":
			return [Vector2(-0.87, 1.44), Vector2(0.87, 1.44), Vector2(-0.87, -1.44), Vector2(0.87, -1.44)]
		"fourgon":
			return [Vector2(-0.87, 1.41), Vector2(0.87, 1.41), Vector2(-0.87, -1.41), Vector2(0.87, -1.41)]
		"camping":
			return [Vector2(-1.05, 2.0), Vector2(1.05, 2.0), Vector2(-1.05, -2.0), Vector2(1.05, -2.0)]
		"car":
			return [Vector2(-1.2, 3.4), Vector2(1.2, 3.4), Vector2(-1.2, -2.6), Vector2(1.2, -2.6), Vector2(-1.2, -3.9), Vector2(1.2, -3.9)]
	return []


## Boîte de collision (taille) d'un véhicule.
static func vehicle_size(shp: String) -> Vector3:
	return {"citadine": Vector3(1.9, 1.5, 3.9), "berline": Vector3(1.9, 1.5, 4.6), "fourgon": Vector3(1.9, 2.0, 4.5), "camping": Vector3(2.3, 2.9, 6.4), "car": Vector3(2.6, 3.2, 11.0)}.get(shp, Vector3(2, 1.5, 4))


## Position monde (x, z) de la roue `i` d'un véhicule placé en (x, z) tourné de `yaw` (rad, rotation du nœud autour de Y).
static func wheel_world(shp: String, at: Vector2, yaw: float, i: int) -> Vector2:
	var w: Vector2 = wheels(shp)[i]
	return Vector2(at.x + w.x * cos(yaw) + w.y * sin(yaw), at.y - w.x * sin(yaw) + w.y * cos(yaw))


## Les véhicules de l'aire (repère local : (0, 0) = POI `aire_autoroute`). Les cars et voitures sont garés museau au nord (yaw 180°).
static func vehicles() -> Array:
	return [
		{"shp": "citadine", "dx": -40.0, "dz": 9.5, "yaw": 180.0, "col": "#e74c3c", "lab": "Citadine des Parigots"},
		{"shp": "berline", "dx": -33.0, "dz": 9.5, "yaw": 180.0, "col": "#2980b9", "lab": "Berline des Parigots"},
		{"shp": "fourgon", "dx": -26.0, "dz": 9.5, "yaw": 180.0, "col": "#ecf0f1", "lab": "Fourgon des Parigots"},
		{"shp": "citadine", "dx": -19.0, "dz": 9.5, "yaw": 180.0, "col": "#f1c40f", "lab": "Citadine jaune"},
		{"shp": "camping", "dx": -6.0, "dz": 11.5, "yaw": 180.0, "col": "#16a085", "lab": "Camping-car des Parigots"},
		{"shp": "car", "dx": 30.0, "dz": 14.5, "yaw": 180.0, "col": "#8e44ad", "lab": "Car de touristes"},
	]


## Tables du pique-nique (dx, dz) et leurs denrées (décalage dans le repère de la table).
static func tables() -> Array:
	return [Vector2(-32.0, 31.0), Vector2(-14.0, 31.0), Vector2(14.0, 31.0), Vector2(32.0, 31.0)]


static func food_spots() -> Array:
	var out := []
	var k := 0
	for t in tables():
		for off in [-0.75, 0.0, 0.75]:
			out.append({"shp": FOODS[k % FOODS.size()], "dx": t.x + off, "dz": t.y + (0.12 if off == 0.0 else -0.05), "y": 0.84})
			k += 1
	for b in [Vector2(-22.0, 38.0), Vector2(22.0, 38.0)]:
		out.append({"shp": "panier", "dx": b.x, "dz": b.y, "y": 0.04})
	return out


## Objets destructibles : forme, position, cap (degrés).
static func props() -> Array:
	var out := []
	for t in tables():
		out.append({"shp": "table", "dx": t.x, "dz": t.y, "yaw": 0.0})
		out.append({"shp": "glaciere", "dx": t.x + 1.9, "dz": t.y + 0.2, "yaw": 20.0})
		out.append({"shp": "pliant", "dx": t.x - 1.7, "dz": t.y + 1.4, "yaw": -30.0})
	out.append({"shp": "pliant", "dx": -12.0, "dz": 33.2, "yaw": 15.0})
	out.append({"shp": "pliant", "dx": 12.0, "dz": 33.4, "yaw": 160.0})
	out.append({"shp": "parasol", "dx": -22.0, "dz": 35.0, "yaw": 0.0})
	out.append({"shp": "parasol", "dx": 22.0, "dz": 35.0, "yaw": 0.0})
	out.append({"shp": "parasol", "dx": -6.0, "dz": 36.0, "yaw": 0.0})
	out.append({"shp": "poubelle", "dx": -44.0, "dz": 27.0, "yaw": 0.0})
	out.append({"shp": "poubelle", "dx": 44.0, "dz": 27.0, "yaw": 0.0})
	out.append({"shp": "barbecue", "dx": 7.0, "dz": 37.0, "yaw": 0.0})
	out.append({"shp": "panneau", "dx": -40.0, "dz": 26.0, "yaw": 0.0})
	out.append({"shp": "wc", "dx": 43.0, "dz": 33.0, "yaw": 180.0})
	return out


## Les Parigots : (dx, dz, nom, couleur).
static func parigots() -> Array:
	return [
		[-30.0, 34.5, "Parigot au col roulé", "#7f8c8d"], [-14.0, 28.5, "Parisienne au chapeau", "#e84393"], [14.0, 34.5, "Touriste photographe", "#2c3e50"],
		[30.0, 28.5, "Parigot aux chaussures de ville", "#95a5a6"], [-22.0, 40.0, "Parisienne au thermos", "#a569bd"], [22.0, 40.5, "Parigot au sandwich", "#5d6d7e"],
		[-30.0, 17.0, "Parigot au guide vert", "#1abc9c"], [8.0, 20.5, "Parisienne aux lunettes de soleil", "#e67e22"],
	]


## Un Parigot qui panique fuit-il dans la bonne direction ? Cap de fuite (vecteur unitaire) : à l'opposé du sanglier le plus proche, légèrement dévié vers le large.
static func flee_dir(p: Vector2, boar: Vector2, center: Vector2) -> Vector2:
	var away := p - boar
	if away.length() < 0.05:
		away = p - center
	if away.length() < 0.05:
		away = Vector2(0, 1)
	return away.normalized()


# --- Lieux ------------------------------------------------------------------------------------------------------------------------------------

func _anchor() -> Vector2:
	return _place_xz({"poi": ANCHOR_POI, "off": [0.0, 0.0]})


func _wxz(dx: float, dz: float) -> Vector2:
	return _anchor() + Vector2(dx, dz)


func _is_aire() -> bool:
	return not data.is_empty() and data.has("fxn") and not _stages.is_empty() and str(_stage().get("kind", "")) == "aire"


# --- Entrée dans l'étape ----------------------------------------------------------------------------------------------------------------------

func _enter_stage(i: int) -> void:
	super._enter_stage(i)
	var st: Dictionary = _stages[i]
	if str(st.kind) != "aire":
		return
	data["score"] = 0
	data["combo"] = 0
	data["combo_t"] = 0.0
	data["tires"] = 0
	data["food"] = 0
	data["fled"] = 0
	data["wrecked"] = 0
	data["need_t"] = int(st.get("need_tires", 8))
	data["need_f"] = int(st.get("need_food", 6))
	data["need_p"] = int(st.get("need_flee", 6))
	data["fx"] = []
	data["fxn"] = 0
	data.need = 1
	_a_last.clear()
	_a_cd.clear()
	for v in vehicles():
		var xz := _wxz(float(v.dx), float(v.dz))
		var ws := wheels(str(v.shp))
		var tires := []
		for _w in ws:
			tires.append(0)
		var e := _add_ent("veh", xz, str(v.lab), str(v.col), {"shp": str(v.shp), "tires": tires, "imm": false})
		e["f"] = deg_to_rad(float(v.yaw))
	for p in props():
		var xz2 := _wxz(float(p.dx), float(p.dz))
		var s := str(p.shp)
		var e2 := _add_ent("prop", xz2, str(PROP_LABEL[s]), "#c0a070", {"shp": s, "hp": int(PROP_HP[s]), "val": int(PROP_VAL[s]), "wr": false})
		e2["f"] = deg_to_rad(float(p.yaw))
	for f in food_spots():
		var xz3 := _wxz(float(f.dx), float(f.dz))
		_add_ent("food", xz3, "Pique-nique", "#e8a33c", {"shp": str(f.shp), "h": float(f.y)})
	for pg in parigots():
		var xz4 := _wxz(float(pg[0]), float(pg[1]))
		var r := _add_ent("runner", xz4, str(pg[2]), str(pg[3]), {"shp": "parigot", "pan": false})
		r["f"] = PI
		_rt[int(r.id)] = {"t": 0.0}
	_mark()


# --- Boucle serveur ---------------------------------------------------------------------------------------------------------------------------

func _stage_timeout(st: Dictionary) -> void:
	if str(st.kind) == "aire":
		_a_finish(false)
		return
	super._stage_timeout(st)


func _server_tick(delta: float) -> void:
	super._server_tick(delta)
	if not _is_aire() or step in ["scene", "done", "failed"]:
		return
	_a_tick(delta)


func _a_tick(delta: float) -> void:
	data.combo_t = float(data.combo_t) - delta
	if float(data.combo_t) <= 0.0 and int(data.combo) > 0:
		data.combo = 0
	for k in _a_cd.keys():
		_a_cd[k] = maxf(float(_a_cd[k]) - delta, 0.0)
	var boars := []
	for p in _players():
		if p.is_driving():
			continue
		var xz := Vector2(p.global_position.x, p.global_position.z)
		var last: Vector2 = _a_last.get(p.peer_id, xz)
		var sp := (xz - last).length() / maxf(delta, 0.0001)
		_a_last[p.peer_id] = xz
		boars.append({"peer": p.peer_id, "xz": xz, "v": minf(sp, 14.0)})
	for b in boars:
		_a_contact(b)
	_a_parigots(boars, delta)
	if int(data.tires) >= int(data.need_t) and int(data.food) >= int(data.need_f) and int(data.fled) >= int(data.need_p):
		_a_finish(true)
	_dirty = true


func _a_cool(e: Dictionary, delta_key := "hc") -> bool:
	var rt: Dictionary = _rt.get(int(e.id), {})
	return float(data.used) - float(rt.get(delta_key, -9.0)) < HIT_CD


func _a_stamp(e: Dictionary, key := "hc") -> void:
	var rt: Dictionary = _rt.get(int(e.id), {})
	rt[key] = float(data.used)
	_rt[int(e.id)] = rt


## Contacts d'un sanglier qui court : pneus, denrées, objets cassables.
func _a_contact(b: Dictionary) -> void:
	var xz: Vector2 = b.xz
	var v := float(b.v)
	for e in (data.ents as Array).duplicate():
		match str(e.k):
			"veh":
				if v >= TOUCH_V and not _a_cool(e):
					var i := _a_wheel_near(e, xz, TIRE_REACH)
					if i >= 0:
						_a_stamp(e)
						_a_puncture(e, i)
			"food":
				if v >= 1.0 and _ent_xz(e).distance_to(xz) <= FOOD_REACH:
					_a_eat(e)
			"prop":
				if v >= CHARGE_V and not bool(e.wr) and not _a_cool(e) and _ent_xz(e).distance_to(xz) <= float(PROP_R[str(e.shp)]) + PROP_REACH:
					_a_stamp(e)
					_a_damage(e)


func _a_wheel_near(e: Dictionary, xz: Vector2, reach: float) -> int:
	var best := -1
	var bd := reach
	for i in (e.tires as Array).size():
		if int(e.tires[i]) != 0:
			continue
		var d := wheel_world(str(e.shp), _ent_xz(e), float(e.f), i).distance_to(xz)
		if d <= bd:
			bd = d
			best = i
	return best


func _a_award(val: int, at: Vector2, kind: String) -> void:
	var mult := combo_mult(int(data.combo))
	data.combo = int(data.combo) + 1
	data.combo_t = COMBO_WINDOW
	var gain := val * mult
	data.score = int(data.score) + gain
	_a_fx(at, "+%d €" % gain + (" (×%d)" % mult if mult > 1 else ""), kind)


func _a_fx(at: Vector2, text: String, kind: String) -> void:
	data.fxn = int(data.fxn) + 1
	var l: Array = data.fx
	l.append({"n": int(data.fxn), "x": at.x, "z": at.y, "t": text, "k": kind})
	while l.size() > 10:
		l.pop_front()


func _a_puncture(e: Dictionary, i: int) -> void:
	e.tires[i] = 1
	data.tires = int(data.tires) + 1
	var w := wheel_world(str(e.shp), _ent_xz(e), float(e.f), i)
	_a_award(TIRE_VAL, w, "tire")
	var all := true
	for t in e.tires:
		all = all and int(t) == 1
	if all and not bool(e.imm):
		e.imm = true
		_a_award(TIRE_ALL, _ent_xz(e), "immo")
		_log("%s immobilisé !" % str(e.lab))
	_mark()


func _a_eat(e: Dictionary) -> void:
	var at := _ent_xz(e)
	var big := str(e.shp) == "panier"
	_remove_ent(int(e.id))
	data.food = int(data.food) + 1
	_a_award(FOOD_VAL * (2 if big else 1), at, "eat")
	_mark()


func _a_damage(e: Dictionary) -> void:
	e.hp = int(e.hp) - 1
	var at := _ent_xz(e)
	if int(e.hp) <= 0:
		e.wr = true
		data.wrecked = int(data.wrecked) + 1
		_a_award(int(e.val), at, "wreck")
	else:
		_a_fx(at, "", "dent")
	_mark()


## Coup de défenses (E) : casse ce qui est devant (≈ 3 m), pique les denrées, crève la roue la plus proche, effraie les Parigots.
func _a_gore(peer: int) -> void:
	if float(_a_cd.get(peer, 0.0)) > 0.0:
		return
	var a := actor(peer)
	if a == null:
		return
	_a_cd[peer] = GORE_CD
	var here := Vector2(a.global_position.x, a.global_position.z)
	var fwd := Vector2(0, 1)
	var pl := a as Player
	if pl != null and pl.model != null:
		var bz := pl.model.global_transform.basis.z
		fwd = Vector2(bz.x, bz.z).normalized()
	var tip := here + fwd * GORE_AHEAD
	_a_gore_fx[peer] = float(data.used)
	data["gore"] = {"p": peer, "t": float(data.used)}
	for e in (data.ents as Array).duplicate():
		match str(e.k):
			"veh":
				var i := _a_wheel_near(e, tip, GORE_REACH)
				if i >= 0:
					_a_puncture(e, i)
			"food":
				if _ent_xz(e).distance_to(tip) <= GORE_REACH + 0.4:
					_a_eat(e)
			"prop":
				if not bool(e.wr) and _ent_xz(e).distance_to(tip) <= float(PROP_R[str(e.shp)]) + GORE_REACH:
					_a_damage(e)
			"runner":
				if _ent_xz(e).distance_to(here) <= SCARE_R + 3.0 and not bool(e.pan):
					_a_panic(e)
	_mark()


var _a_gore_fx := {}


func _on_interact(peer: int) -> void:
	if not _is_aire():
		super._on_interact(peer)
		return
	_a_gore(peer)


func _interact_target(peer: int, pos: Vector3) -> Dictionary:
	if not _is_aire():
		return super._interact_target(peer, pos)
	return {"kind": "gore", "label": "Coup de défenses (casse ce qui est devant)"}


## Parigots : au repos tant qu'aucun sanglier ne court près d'eux ; puis panique (et propagation), fuite hors de l'aire.
func _a_parigots(boars: Array, delta: float) -> void:
	_ensure_nav()
	var center := _wxz(0.0, 22.0)
	for e in (data.ents as Array).duplicate():
		if str(e.k) != "runner" or str(e.get("shp", "")) != "parigot":
			continue
		var p := _ent_xz(e)
		var near := Vector2.ZERO
		var nd := INF
		var near_v := 0.0
		for b in boars:
			var d := p.distance_to(b.xz)
			if d < nd:
				nd = d
				near = b.xz
				near_v = float(b.v)
		if not bool(e.pan):
			if nd <= SCARE_R and near_v >= 3.0 or nd <= 3.0:
				_a_panic(e)
			else:
				for o in data.ents:
					if str(o.k) == "runner" and bool(o.get("pan", false)) and _ent_xz(o).distance_to(p) <= CHAIN_R:
						_a_panic(e)
						break
			continue
		var rt: Dictionary = _rt.get(int(e.id), {"t": 0.0})
		rt.t = float(rt.t) + delta
		_rt[int(e.id)] = rt
		var dir := flee_dir(p, near if nd < 30.0 else p - Vector2(e.get("dx", 0.0), e.get("dz", 1.0)), center)
		if nd >= 30.0:
			dir = Vector2(sin(float(e.f)), cos(float(e.f)))
		var np := _walls.step(p, dir, PARI_SPEED * delta)
		e.x = np.x
		e.z = np.y
		e.f = atan2(dir.x, dir.y)
		if np.distance_to(center) > AREA_R or float(rt.t) >= PANIC_MAX:
			_remove_ent(int(e.id))
			data.fled = int(data.fled) + 1
			_a_award(FLEE_VAL, np, "flee")
			_mark()


func _a_panic(e: Dictionary) -> void:
	e.pan = true
	_rt[int(e.id)] = {"t": 0.0}
	_a_fx(_ent_xz(e), "", "scream")
	_mark()


func _a_finish(win: bool) -> void:
	if step in ["done", "failed"]:
		return
	var left := maxf(float(data.t_left), 0.0)
	var bonus := int(left * TIME_BONUS) if win else 0
	data.score = int(data.score) + bonus
	var rules: Dictionary = gp.get("medals", {})
	var m := medal_for_score(rules, int(data.score)) if win else ""
	data.final = {"score": int(data.score), "bonus": bonus, "medal": m, "left": snappedf(left, 0.1), "tires": int(data.tires), "food": int(data.food), "fled": int(data.fled)}
	if win:
		_log("Aire dévastée : %s € de dégâts, %d s de prime." % [fmt_eur(int(data.score)), int(left)])
	else:
		_log("Le temps est écoulé : l'aire tient encore debout.")
	finish(win, m)


static func fmt_eur(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += " "
		out += s[i]
	return ("-" if n < 0 else "") + out


# --- HUD --------------------------------------------------------------------------------------------------------------------------------------

func _objective_text() -> String:
	if not _is_aire() or step in ["done", "failed"]:
		return super._objective_text()
	return "%s — Pneus %d/%d · Pique-nique %d/%d · Parigots %d/%d" % [str(_stage().get("text", "")), int(data.tires), int(data.need_t), int(data.food), int(data.need_f), int(data.fled), int(data.need_p)]


func _gauges() -> Array:
	var out := super._gauges()
	if _is_aire() and step not in ["done", "failed"]:
		var gold := float((gp.get("medals", {}).get("gold", {}) as Dictionary).get("score", 5000))
		out.append(gauge("degats", "Dégâts", clampf(float(data.score) / gold, 0.0, 1.0), C_ITEM, "%s €" % fmt_eur(int(data.score))))
		if int(data.combo) >= 2:
			out.append(gauge("combo", "Combo", clampf(float(data.combo_t) / COMBO_WINDOW, 0.0, 1.0), C_GOAL, "×%d" % combo_mult(int(data.combo))))
	return out


func _markers() -> Array:
	if not _is_aire() or step in ["done", "failed", "scene"]:
		return super._markers()
	var out := []
	var me := actor(local_peer())
	var here := Vector2(me.global_position.x, me.global_position.z) if me != null else _wxz(0.0, 22.0)
	var best := {"veh": {}, "food": {}, "runner": {}}
	var bd := {"veh": INF, "food": INF, "runner": INF}
	for e in data.ents:
		var k := str(e.k)
		if not best.has(k):
			continue
		if k == "veh" and (e.tires as Array).count(0) == 0:
			continue
		if k == "runner" and bool(e.get("pan", false)):
			continue
		var d := _ent_xz(e).distance_to(here)
		if d < float(bd[k]):
			bd[k] = d
			best[k] = e
	var labels := {"veh": "Pneus", "food": "Pique-nique", "runner": "Parigot"}
	var done := {"veh": int(data.tires) >= int(data.need_t), "food": int(data.food) >= int(data.need_f), "runner": int(data.fled) >= int(data.need_p)}
	for k in best:
		var e: Dictionary = best[k]
		if e.is_empty() or bool(done[k]):
			continue
		out.append(marker(Vector3(float(e.x), ground_y(Vector3(float(e.x), 0, float(e.z))) + 1.0, float(e.z)), labels[k], C_ITEM))
	return out


func result_text() -> String:
	if step == "done":
		return "Mission accomplie — %s · %s € de dégâts" % [medal_text(medal if medal != "" else "bronze"), fmt_eur(int(data.get("score", 0)))]
	if step == "failed":
		return "Mission ratée — %s € de dégâts, pas assez" % fmt_eur(int(data.get("score", 0)))
	return ""


func carried_kind(_peer: int) -> String:
	return "caisse"


# --- Décor de l'aire (tous les pairs) ---------------------------------------------------------------------------------------------------------

func _build_world(p: Array) -> void:
	super._build_world(p)
	_a_build_decor()


## Maillage d'aplats au sol qui épouse le relief : `quads` = [[a, b, c, d] (Vector2 monde)], posé `lift` m au-dessus du terrain.
func _a_ground_mesh(quads: Array, col: Color, lift: float, origin: Vector3) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for q in quads:
		var vs := []
		for c in q:
			var c2: Vector2 = c
			vs.append(Vector3(c2.x - origin.x, ground_y(Vector3(c2.x, 0.0, c2.y)) - origin.y + lift, c2.y - origin.z))
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(vs[idx])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = PropKit.material_for(col)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _a_rect(x0: float, z0: float, x1: float, z1: float, step_m := 6.0) -> Array:
	var out := []
	var nx := maxi(int(ceil((x1 - x0) / step_m)), 1)
	var nz := maxi(int(ceil((z1 - z0) / step_m)), 1)
	for i in nx:
		for j in nz:
			var xa := x0 + (x1 - x0) * float(i) / float(nx)
			var xb := x0 + (x1 - x0) * float(i + 1) / float(nx)
			var za := z0 + (z1 - z0) * float(j) / float(nz)
			var zb := z0 + (z1 - z0) * float(j + 1) / float(nz)
			out.append([_wxz(xa, za), _wxz(xb, za), _wxz(xb, zb), _wxz(xa, zb)])
	return out


## Ruban le long d'une polyligne locale (largeur `w`), pour les bretelles.
func _a_ribbon(pts: Array, w: float) -> Array:
	var out := []
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x) * w * 0.5
		out.append([_wxz(a.x - n.x, a.y - n.y), _wxz(b.x - n.x, b.y - n.y), _wxz(b.x + n.x, b.y + n.y), _wxz(a.x + n.x, a.y + n.y)])
	return out


static func ramp_points(x0: float, z0: float, x1: float, z1: float, bulge: float) -> Array:
	var out := []
	for k in 13:
		var t := float(k) / 12.0
		var x := lerpf(x0, x1, t)
		var z := lerpf(z0, z1, t * t * (3.0 - 2.0 * t))
		out.append(Vector2(x, z))
	return out


func _a_build_decor() -> void:
	var a := _anchor()
	var origin := Vector3(a.x, ground_y(Vector3(a.x, 0.0, a.y)), a.y)
	_a_root = Node3D.new()
	_a_root.name = "AireAutoroute"
	_a_root.position = origin
	get_parent().add_child(_a_root)
	var asphalt := Color(0.3, 0.31, 0.34)
	var asphalt2 := Color(0.36, 0.37, 0.4)
	var white := Color(0.95, 0.95, 0.92)
	var yellowish := Color(0.96, 0.82, 0.3)
	# Autoroute : deux chaussées de 7 m séparées par un terre-plein, bandes d'arrêt d'urgence, lignes blanches, tirets.
	_a_root.add_child(_a_ground_mesh(_a_rect(-125.0, -31.0, 125.0, -24.0), asphalt, 0.05, origin))
	_a_root.add_child(_a_ground_mesh(_a_rect(-125.0, -21.0, 125.0, -14.0), asphalt, 0.05, origin))
	_a_root.add_child(_a_ground_mesh(_a_rect(-125.0, -14.0, 125.0, -11.0), asphalt2, 0.05, origin))
	_a_root.add_child(_a_ground_mesh(_a_rect(-125.0, -34.0, 125.0, -31.0), asphalt2, 0.05, origin))
	_a_root.add_child(_a_ground_mesh(_a_rect(-125.0, -24.0, 125.0, -21.0, 6.0), Color(0.42, 0.5, 0.3), 0.04, origin))      # terre-plein herbeux
	var lines := []
	for z in [-30.8, -24.2, -20.8, -14.2]:
		lines.append_array(_a_rect(-125.0, z - 0.08, 125.0, z + 0.08, 8.0))
	_a_root.add_child(_a_ground_mesh(lines, white, 0.09, origin))
	var dashes := []
	for z in [-27.5, -17.5]:
		var x := -123.0
		while x < 123.0:
			dashes.append_array(_a_rect(x, z - 0.1, x + 3.0, z + 0.1, 3.0))
			x += 9.0
	_a_root.add_child(_a_ground_mesh(dashes, white, 0.09, origin))
	# Bretelles de sortie (à l'ouest) et d'entrée (à l'est) : de la bande d'arrêt d'urgence au parking.
	var ramps := _a_ribbon(ramp_points(-100.0, -12.5, -47.0, 8.0, 0.0), 5.5)
	ramps.append_array(_a_ribbon(ramp_points(47.0, 8.0, 100.0, -12.5, 0.0).map(func(v): return v), 5.5))
	_a_root.add_child(_a_ground_mesh(ramps, asphalt, 0.06, origin))
	# Parking : asphalte, bordure claire côté pelouse, marquage des places.
	_a_root.add_child(_a_ground_mesh(_a_rect(-48.0, 4.0, 48.0, 24.0, 4.0), asphalt, 0.06, origin))
	_a_root.add_child(_a_ground_mesh(_a_rect(-48.0, 24.0, 48.0, 25.0, 4.0), Color(0.75, 0.73, 0.68), 0.1, origin))
	var bays := []
	var bx := -44.0
	while bx <= 44.0:
		bays.append_array(_a_rect(bx - 0.06, 5.0, bx + 0.06, 13.5, 4.0))
		bx += 3.5
	_a_root.add_child(_a_ground_mesh(bays, white, 0.1, origin))
	_a_root.add_child(_a_ground_mesh(_a_rect(-47.0, 4.6, 47.0, 4.76, 6.0), yellowish, 0.1, origin))
	# Glissière du terre-plein, panneau « 130 », lampadaires, buissons, bosquet.
	var k := PropKit.new()
	var xs := -120.0
	while xs <= 120.0:
		var gy := ground_y(Vector3(a.x + xs, 0.0, a.y - 22.5)) - origin.y
		k.add_box(Vector3(5.8, 0.3, 0.08), Vector3(xs, gy + 0.62, -22.5), Color(0.72, 0.74, 0.78))
		k.add_box(Vector3(0.1, 0.7, 0.1), Vector3(xs - 2.7, gy + 0.35, -22.5), Color(0.5, 0.52, 0.56))
		xs += 6.0
	_a_root.add_child(k.build())
	var kl := PropKit.new()
	for lx in [-36.0, -12.0, 12.0, 36.0]:
		var gy2 := ground_y(Vector3(a.x + lx, 0.0, a.y + 25.5)) - origin.y
		kl.append(PropKit.lamp(), Transform3D(Basis.IDENTITY, Vector3(lx, gy2, 25.5)))
	_a_root.add_child(kl.build())
	var rng := RandomNumberGenerator.new()
	rng.seed = 2323
	var kb := PropKit.new()
	var bxp := -56.0
	while bxp <= 56.0:
		var bz := 44.0 + rng.randf_range(-1.5, 1.5)
		var gy3 := ground_y(Vector3(a.x + bxp, 0.0, a.y + bz)) - origin.y
		var sc := rng.randf_range(1.0, 1.7)
		kb.append(PropKit.bush(), Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), Vector3(bxp, gy3, bz)))
		bxp += rng.randf_range(3.0, 5.0)
	for tpos in [Vector2(-54.0, 41.0), Vector2(-40.0, 46.0), Vector2(40.0, 46.0), Vector2(54.0, 41.0), Vector2(-56.0, 12.0), Vector2(56.0, 12.0), Vector2(-52.0, -2.0), Vector2(52.0, -2.0)]:
		var gy4 := ground_y(Vector3(a.x + tpos.x, 0.0, a.y + tpos.y)) - origin.y
		kb.append(PropKit.tree_oak(), Transform3D(Basis.IDENTITY, Vector3(tpos.x, gy4, tpos.y)))
	for bp in [Vector2(-22.0, 38.0), Vector2(22.0, 38.0)]:          # nappes à carreaux sous les paniers
		var gy5 := ground_y(Vector3(a.x + bp.x, 0.0, a.y + bp.y)) - origin.y
		kb.add_box(Vector3(2.2, 0.03, 1.8), Vector3(bp.x, gy5 + 0.03, bp.y), Color(0.85, 0.2, 0.2))
		kb.add_box(Vector3(2.2, 0.035, 0.45), Vector3(bp.x, gy5 + 0.035, bp.y), Color(0.97, 0.95, 0.9))
	_a_root.add_child(kb.build())
	# Circulation sur l'autoroute (décor animé, aucune collision) : six véhicules qui bouclent.
	for i in 6:
		var north := i % 2 == 0
		var m := PropKit.traffic_car(Color.from_hsv(float(i) * 0.17, 0.55, 0.85), [0, 1, 2][i % 3]).build()
		var n := Node3D.new()
		n.add_child(m)
		n.position = Vector3(-125.0 + 42.0 * float(i), 0.0, -27.5 if north else -17.5)
		n.rotation.y = -PI / 2.0 if north else PI / 2.0          # le nord roule vers l'ouest (−X), le sud vers l'est (+X)
		n.set_meta("dir", -1.0 if north else 1.0)
		n.set_meta("z", -27.5 if north else -17.5)
		_a_root.add_child(n)
		_a_traffic.append(n)


func _process(delta: float) -> void:
	super._process(delta)
	for n in _a_traffic:
		var nn := n as Node3D
		var dir: float = nn.get_meta("dir")
		nn.position.x += dir * 24.0 * delta
		if nn.position.x > 125.0:
			nn.position.x = -125.0
		elif nn.position.x < -125.0:
			nn.position.x = 125.0
		var wz: float = nn.get_meta("z")
		var gwx := _anchor().x + nn.position.x
		nn.position.y = ground_y(Vector3(gwx, 0.0, _anchor().y + wz)) - _a_root.position.y + 0.05


# --- Entités (tous les pairs) -----------------------------------------------------------------------------------------------------------------

func _make_ent_node(e: Dictionary) -> Node3D:
	match str(e.k):
		"veh":
			return _veh_model(e)
		"prop":
			return _prop_node(e)
		"food":
			return _food_node(e)
	return super._make_ent_node(e)


func _veh_model(e: Dictionary) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Caisse"
	root.add_child(body)
	var col := Color.html(str(e.col))
	var shp := str(e.shp)
	var kit: PropKit
	match shp:
		"citadine":
			kit = PropKit.traffic_car(col, 0)
		"berline":
			kit = PropKit.traffic_car(col, 1)
		"fourgon":
			kit = PropKit.traffic_car(col, 2)
		"camping":
			kit = _camping_kit(col)
		_:
			kit = _car_kit(col)
	body.add_child(kit.build())
	if shp == "car":
		_add_label(root, "Voyage-Voyage Cars", 3.6, Color(0.97, 0.9, 0.5))
	var sz := vehicle_size(shp)
	SoloSolids.attach_box(root, sz)
	return root


func _camping_kit(col: Color) -> PropKit:
	var k := PropKit.new()
	var dark := Color(0.12, 0.15, 0.2)
	var noir := Color(0.1, 0.1, 0.12)
	k.add_rbox(Vector3(2.3, 2.1, 6.0), Vector3(0, 1.55, -0.2), Color(0.95, 0.94, 0.9), 0.2)
	k.add_rbox(Vector3(2.2, 1.3, 1.6), Vector3(0, 1.15, 3.2), Color(0.95, 0.94, 0.9), 0.2)
	k.add_box(Vector3(2.32, 0.35, 5.0), Vector3(0, 1.0, -0.2), col)
	k.add_box(Vector3(2.0, 0.7, 0.06), Vector3(0, 1.5, 4.0), dark, Vector3(-0.3, 0, 0))
	for sx in [-1.0, 1.0]:
		k.add_box(Vector3(0.05, 0.6, 1.4), Vector3(sx * 1.16, 1.95, 0.8), dark)
		k.add_box(Vector3(0.05, 0.6, 1.0), Vector3(sx * 1.16, 1.95, -1.5), dark)
		for sz in [-2.0, 2.0]:
			k.add_cyl(0.42, 0.42, 0.3, Vector3(sx * 1.05, 0.42, sz), noir, Vector3(0, 0, PI / 2.0), 12)
			k.add_cyl(0.22, 0.22, 0.32, Vector3(sx * 1.06, 0.42, sz), Color(0.82, 0.83, 0.86), Vector3(0, 0, PI / 2.0), 8)
	k.add_box(Vector3(0.9, 0.18, 0.9), Vector3(0, 2.7, -0.8), Color(0.82, 0.84, 0.88))
	k.add_box(Vector3(0.5, 0.12, 0.03), Vector3(0, 0.55, -3.22), Color(0.96, 0.96, 0.92))
	return k


func _car_kit(col: Color) -> PropKit:
	var k := PropKit.new()
	var dark := Color(0.12, 0.15, 0.2)
	var noir := Color(0.1, 0.1, 0.12)
	k.add_rbox(Vector3(2.55, 2.9, 11.0), Vector3(0, 1.85, 0), Color(0.94, 0.94, 0.96), 0.25)
	k.add_box(Vector3(2.57, 0.5, 11.02), Vector3(0, 0.8, 0), col)
	k.add_box(Vector3(2.57, 0.45, 11.02), Vector3(0, 2.85, 0), col.lightened(0.15))
	for sx in [-1.0, 1.0]:
		k.add_box(Vector3(0.05, 0.95, 9.0), Vector3(sx * 1.28, 2.2, -0.4), dark)
		for sz in [3.4, -2.6, -3.9]:
			k.add_cyl(0.52, 0.52, 0.32, Vector3(sx * 1.2, 0.52, sz), noir, Vector3(0, 0, PI / 2.0), 12)
			k.add_cyl(0.27, 0.27, 0.34, Vector3(sx * 1.21, 0.52, sz), Color(0.82, 0.83, 0.86), Vector3(0, 0, PI / 2.0), 8)
	k.add_box(Vector3(2.3, 1.2, 0.06), Vector3(0, 2.15, 5.52), dark, Vector3(-0.15, 0, 0))
	k.add_box(Vector3(0.9, 1.9, 0.06), Vector3(0.7, 1.35, 5.5), Color(0.55, 0.62, 0.7))
	k.add_box(Vector3(1.0, 0.05, 2.4), Vector3(0, 3.35, -1.2), Color(0.82, 0.84, 0.88))
	return k


func _prop_node(e: Dictionary) -> Node3D:
	var root := Node3D.new()
	var m := Node3D.new()
	m.name = "M"
	root.add_child(m)
	var k := PropKit.new()
	var shp := str(e.shp)
	var tint: Array = [Color(0.9, 0.3, 0.25), Color(0.25, 0.55, 0.85), Color(0.95, 0.75, 0.2), Color(0.3, 0.7, 0.4)]
	var c: Color = tint[int(absf(float(e.x)) * 3.0 + absf(float(e.z))) % 4]
	match shp:
		"table":
			k = PropKit.table(0)
		"pliant":
			k.add_box(Vector3(0.5, 0.05, 0.55), Vector3(0, 0.38, 0.0), c, Vector3(-0.35, 0, 0))
			k.add_box(Vector3(0.5, 0.05, 0.5), Vector3(0, 0.55, -0.28), c.lightened(0.25), Vector3(-1.05, 0, 0))
			for sx in [-0.26, 0.26]:
				k.add_box(Vector3(0.04, 0.5, 0.04), Vector3(sx, 0.22, 0.18), Color(0.7, 0.72, 0.76), Vector3(0.45, 0, 0))
				k.add_box(Vector3(0.04, 0.5, 0.04), Vector3(sx, 0.22, -0.18), Color(0.7, 0.72, 0.76), Vector3(-0.45, 0, 0))
		"parasol":
			k.add_cyl(0.025, 0.03, 2.3, Vector3(0, 1.15, 0), Color(0.85, 0.85, 0.88), Vector3.ZERO, 6)
			k.add_cyl(0.0, 1.35, 0.5, Vector3(0, 2.4, 0), c, Vector3.ZERO, 8)
			k.add_cyl(0.0, 1.0, 0.3, Vector3(0, 2.58, 0), Color(0.97, 0.95, 0.9), Vector3.ZERO, 8)
		"glaciere":
			k.add_box(Vector3(0.7, 0.4, 0.45), Vector3(0, 0.2, 0), Color(0.2, 0.45, 0.8))
			k.add_box(Vector3(0.72, 0.1, 0.47), Vector3(0, 0.45, 0), Color(0.95, 0.95, 0.97))
		"poubelle":
			k.add_cyl(0.38, 0.32, 0.9, Vector3(0, 0.45, 0), Color(0.25, 0.5, 0.3), Vector3.ZERO, 10)
			k.add_cyl(0.4, 0.4, 0.07, Vector3(0, 0.92, 0), Color(0.2, 0.4, 0.25), Vector3.ZERO, 10)
		"barbecue":
			k = PropKit.brazier()
		"panneau":
			for sx in [-1.2, 1.2]:
				k.add_box(Vector3(0.12, 2.6, 0.12), Vector3(sx, 1.3, 0), Color(0.5, 0.5, 0.55))
			k.add_box(Vector3(3.2, 1.2, 0.1), Vector3(0, 2.4, 0), Color(0.1, 0.35, 0.7))
			k.add_box(Vector3(3.0, 1.0, 0.11), Vector3(0, 2.4, 0.0), Color(0.12, 0.4, 0.78))
			_add_label(m, "AIRE DES QUATRE VENTS", 2.4, Color(1, 1, 1))
		"wc":
			k = PropKit.wc_cabin()
	root.set_meta("kit_shp", shp)
	m.add_child(k.build())
	return root


func _food_node(e: Dictionary) -> Node3D:
	var root := Node3D.new()
	var k := PropKit.new()
	match str(e.shp):
		"baguette":
			k.add_cyl(0.05, 0.05, 0.6, Vector3(0, 0.05, 0), Color(0.85, 0.62, 0.3), Vector3(0, 0, PI / 2.0), 6)
		"melon":
			k.add_sphere(0.15, Vector3(0, 0.15, 0), Color(0.96, 0.7, 0.3), Vector3.ONE, 8)
		"saucisson":
			k.add_cyl(0.06, 0.06, 0.4, Vector3(0, 0.06, 0), Color(0.55, 0.25, 0.2), Vector3(0, 0, PI / 2.0), 7)
		"fromage":
			k.add_cyl(0.16, 0.16, 0.1, Vector3(0, 0.06, 0), Color(0.97, 0.88, 0.4), Vector3.ZERO, 9)
			k.add_box(Vector3(0.12, 0.1, 0.14), Vector3(0.14, 0.06, 0.1), Color(0.97, 0.9, 0.5))
		"jambon":
			k.add_sphere(0.17, Vector3(0, 0.17, 0), Color(0.93, 0.55, 0.55), Vector3(1.0, 0.8, 1.2), 8)
			k.add_cyl(0.03, 0.03, 0.22, Vector3(0, 0.12, 0.2), Color(0.95, 0.93, 0.85), Vector3(PI / 2.0, 0, 0), 5)
		"bouteille":
			k.add_cyl(0.06, 0.06, 0.28, Vector3(0, 0.14, 0), Color(0.2, 0.5, 0.3), Vector3.ZERO, 8)
			k.add_cyl(0.025, 0.04, 0.12, Vector3(0, 0.34, 0), Color(0.2, 0.5, 0.3), Vector3.ZERO, 6)
		"panier":
			k.add_cyl(0.32, 0.28, 0.3, Vector3(0, 0.18, 0), Color(0.72, 0.52, 0.28), Vector3.ZERO, 10)
			k.add_box(Vector3(0.5, 0.05, 0.3), Vector3(0, 0.36, 0), Color(0.9, 0.25, 0.25))
			k.add_cyl(0.03, 0.03, 0.4, Vector3(0, 0.5, 0), Color(0.62, 0.44, 0.24), Vector3(0, 0, PI / 2.0), 5)
			k.add_cyl(0.06, 0.05, 0.3, Vector3(0.12, 0.55, 0.0), Color(0.78, 0.55, 0.3), Vector3.ZERO, 6)
	var n := k.build()
	n.position.y = float(e.get("h", 0.0))
	root.add_child(n)
	return root


# --- Effets et états (tous les pairs) ---------------------------------------------------------------------------------------------------------

func _refresh_visuals(delta: float) -> void:
	super._refresh_visuals(delta)
	if _ents_root == null or data.is_empty() or not data.has("fx"):
		return
	for e in data.ents:
		var n: Node3D = _ent_nodes.get(int(e.id))
		if n == null:
			continue
		match str(e.k):
			"veh":
				_veh_sync(e, n)
			"prop":
				_prop_sync(e, n)
			"runner":
				var mdl = n.get_meta("model", null)
				if mdl is CharacterModel:
					(mdl as CharacterModel).mood = "panic" if bool(e.get("pan", false)) else "normal"
	var seen := _a_fx_seen
	for f in data.fx:
		if int(f.n) > seen:
			_a_fx_seen = maxi(_a_fx_seen, int(f.n))
			_a_play_fx(f)
	var g: Dictionary = data.get("gore", {})
	if not g.is_empty():
		var key := float(g.t)
		if key != float(_a_pan_seen.get("gore", -1.0)):
			_a_pan_seen["gore"] = key
			var pn := actor(int(g.p))
			if pn is Player and (pn as Player).model is BoarModel:
				((pn as Player).model as BoarModel).gore()


func _veh_sync(e: Dictionary, n: Node3D) -> void:
	var flat := (e.tires as Array).count(1)
	if int(_a_flat_seen.get(int(e.id), 0)) == flat and n.has_meta("flat_done"):
		return
	_a_flat_seen[int(e.id)] = flat
	n.set_meta("flat_done", true)
	var body := n.get_node_or_null("Caisse") as Node3D
	if body == null:
		return
	var shp := str(e.shp)
	var ws := wheels(shp)
	var pitch := 0.0
	var roll := 0.0
	var drop := 0.0
	for i in ws.size():
		if int((e.tires as Array)[i]) != 1:
			continue
		var w: Vector2 = ws[i]
		pitch += 0.05 * signf(w.y)
		roll -= 0.05 * signf(w.x)
		drop += 0.05
		var disk := n.get_node_or_null("Flat%d" % i)
		if disk == null:
			var kd := PropKit.new()
			kd.add_box(Vector3(0.34, 0.06, 0.8), Vector3(w.x * 1.12, 0.05, w.y), Color(0.06, 0.06, 0.07))
			disk = kd.build()
			disk.name = "Flat%d" % i
			n.add_child(disk)
	body.position.y = -drop
	body.rotation = Vector3(pitch, 0.0, roll)


func _prop_sync(e: Dictionary, n: Node3D) -> void:
	var wr := bool(e.wr)
	var m := n.get_node_or_null("M") as Node3D
	if m == null or bool(n.get_meta("wr", false)) == wr:
		return
	n.set_meta("wr", wr)
	if not wr:
		return
	var side := 1.0 if int(e.id) % 2 == 0 else -1.0
	match str(e.shp):
		"parasol":
			m.rotation = Vector3(0.0, 0.0, side * 1.1)
			m.position.y = 0.2
		"panneau", "poubelle", "glaciere", "pliant", "table", "barbecue":
			m.rotation = Vector3(side * 0.25, 0.0, side * 1.0)
			m.scale = Vector3(1.0, 0.85, 1.0)
			m.position.y = 0.1
		"wc":
			m.rotation = Vector3(0.0, 0.0, side * 1.45)
			m.position.y = 0.4


func _a_play_fx(f: Dictionary) -> void:
	var at := Vector3(float(f.x), ground_y(Vector3(float(f.x), 0.0, float(f.z))), float(f.z))
	var kind := str(f.k)
	var sfx := get_node_or_null("/root/Sfx")
	match kind:
		"tire":
			_a_puff(at + Vector3(0, 0.3, 0), Color(0.9, 0.9, 0.9))
			if sfx:
				sfx.play_at("sizzle", at, 3.0, 0.8)
				sfx.say_onoma("PSSSHHH !", at, "loud")
		"immo":
			if sfx:
				sfx.play_at("fail", at, -2.0, 1.2)
		"eat":
			_a_burst(at + Vector3(0, 0.5, 0), Color(0.9, 0.6, 0.3), 6)
			if sfx:
				sfx.play_at("crate", at, 0.0, 1.5)
		"wreck":
			_a_burst(at + Vector3(0, 0.6, 0), Color(0.75, 0.6, 0.4), 14)
			if sfx:
				sfx.play_at("crate", at, 3.0, 0.7)
				sfx.say_onoma("CRAAAC !", at, "loud")
		"dent":
			if sfx:
				sfx.play_at("thud", at, -2.0, 1.2)
		"scream":
			if sfx:
				sfx.play_at("groan", at, -4.0, 1.6)
		"flee":
			pass
	if str(f.t) != "":
		_a_float_text(at + Vector3(0, 1.8, 0), str(f.t), kind)


func _a_float_text(at: Vector3, text: String, kind: String) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0011
	l.font_size = 64
	l.outline_size = 16
	l.modulate = {"tire": Color(0.6, 0.9, 1.0), "immo": Color(1.0, 0.85, 0.3), "eat": Color(1.0, 0.8, 0.5), "wreck": Color(1.0, 0.6, 0.3), "flee": Color(0.9, 0.7, 1.0)}.get(kind, Color.WHITE)
	l.outline_modulate = Color(0.1, 0.08, 0.06)
	get_parent().add_child(l)
	l.global_position = at
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 1.6, 1.1)
	tw.tween_property(l, "modulate:a", 0.0, 1.1).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)


func _a_puff(at: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.25
	sm.height = 0.5
	mi.mesh = sm
	mi.material_override = PropKit.material_for(col)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(mi)
	mi.global_position = at
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 3.0, 0.7)
	tw.tween_property(mi, "position:y", mi.position.y + 0.8, 0.7)
	tw.chain().tween_callback(mi.queue_free)


func _a_burst(at: Vector3, col: Color, n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x * 31.0 + at.z * 17.0)
	for i in n:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.12, 0.12) * rng.randf_range(0.6, 1.6)
		mi.mesh = bm
		mi.material_override = PropKit.material_for(col.lightened(rng.randf_range(-0.2, 0.3)))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(mi)
		mi.global_position = at
		var v := Vector3(rng.randf_range(-1.8, 1.8), rng.randf_range(1.5, 3.2), rng.randf_range(-1.8, 1.8))
		var tw := mi.create_tween()
		tw.set_parallel(true)
		tw.tween_property(mi, "position", mi.position + v * 0.7 + Vector3(0, -0.25, 0), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "rotation", Vector3(rng.randf_range(-6, 6), rng.randf_range(-6, 6), 0.0), 0.7)
		tw.chain().tween_interval(0.6)
		tw.chain().tween_callback(mi.queue_free)
