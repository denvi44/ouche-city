class_name MissionGeneric
extends MissionScripted
## Missions bonus 10 à 28 pilotées par les données : `missions/mNN_*.json` porte un bloc `gameplay` = une liste d'étapes (« stages »), chacune d'un genre :
##   collect (ramasser / livrer), goto (points dans l'ordre), stealth (gardes à cône de vision), rhythm (touche E au tempo), defend (repousser des PNJ qui arrivent),
##   chase (attraper / effrayer des PNJ qui fuient), shoot (viser un PNJ qui passe).
## Une étape peut aussi porter des `pests` (PNJ gênants : mistake / leak / alert). Les fonctions pures (médaille, battue, cône) sont testées dans qa/unit/run_generic_tests.gd.
## Lieu = {"poi": id, "off": [dx, dz]} ; tout l'état (entités, jauges) vit dans `data` côté serveur et est répliqué ; les clients ne résolvent aucun lieu.

const REACH := 2.6
const GOAL_RADIUS := 3.6
const HIT_RADIUS := 1.3
const FLEE_RANGE := 9.0
const LOW_ALERT := 12.0
const BOARD_REACH := 4.5            # distance max pour monter dans le véhicule de la mission

var key := ""
var gp := {}
var _stages: Array = []
var _rt := {}                 # état serveur non répliqué, par identifiant d'entité
var _spawn_t := {}            # minuteries d'apparition des PNJ gênants
var _next_id := 1
var _ent_nodes := {}
var _ents_root: Node3D
var _scene_started := false
var _decor_root: Node3D
var _walls: WallGrid              # murs de la ville : aucun PNJ ne les traverse (serveur)
var _nav                          # RoadNav des piétons (contourne les bâtiments)
var _probe_shape: SphereShape3D


## Appelé par le registre avant l'ajout à l'arbre : charge le bloc gameplay.
func configure(k: String, mid: String) -> void:
	key = k
	mission_id = mid
	var path := "res://assets/missions/%s.json" % mid
	if FileAccess.file_exists(path):
		var m = JSON.parse_string(FileAccess.get_file_as_string(path))
		if m is Dictionary:
			title = str(m.get("title", title))
			rewards = m.get("rewards", {})
			gp = m.get("gameplay", {})
			gp["medals"] = m.get("medals", {})
	_stages = gp.get("stages", [])
	steps_order = []
	for s in _stages:
		steps_order.append(str(s.id))


# --- Fonctions pures (testées) ----------------------------------------------------------------------------------------------------------------

## Médaille d'après les fautes et la part du temps utilisé. `rules` = {"gold": {"mistakes": n, "time": f}, "silver": {"mistakes": n}}.
static func medal_for(rules: Dictionary, mistakes: int, time_frac: float) -> String:
	var g: Dictionary = rules.get("gold", {})
	var s: Dictionary = rules.get("silver", {})
	if mistakes <= int(g.get("mistakes", 0)) and time_frac <= float(g.get("time", 0.7)):
		return "gold"
	if mistakes <= int(s.get("mistakes", 2)):
		return "silver"
	return "bronze"


## Un garde à (g, orientation f) voit-il le point p ? Cône de demi-angle cone/2 (rad), portée range.
static func sees(g: Vector2, f: float, p: Vector2, range_m: float, cone: float) -> bool:
	var d := p - g
	var dist := d.length()
	if dist > range_m:
		return false
	if dist < 1.2:
		return true
	var fwd := Vector2(sin(f), cos(f))
	return acos(clampf(fwd.dot(d / dist), -1.0, 1.0)) <= cone * 0.5


## Position le long d'un chemin bouclé (aller-retour) à la distance s.
static func along(path: Array, s: float) -> Dictionary:
	if path.size() < 2:
		return {"pos": path[0] if path.size() == 1 else Vector2.ZERO, "dir": Vector2(0, 1)}
	var total := 0.0
	for i in range(path.size() - 1):
		total += (path[i + 1] - path[i]).length()
	var m := fmod(s, total * 2.0)
	var back := m > total
	if back:
		m = total * 2.0 - m
	var acc := 0.0
	for i in range(path.size() - 1):
		var seg: Vector2 = path[i + 1] - path[i]
		if acc + seg.length() >= m:
			var u := (m - acc) / maxf(seg.length(), 0.001)
			var dir := seg.normalized() * (-1.0 if back else 1.0)
			return {"pos": path[i].lerp(path[i + 1], u), "dir": dir}
		acc += seg.length()
	return {"pos": path[path.size() - 1], "dir": Vector2(0, 1)}


# --- Lieux et entités --------------------------------------------------------------------------------------------------------------------------

func _place_xz(pl: Dictionary) -> Vector2:
	var p := poi(str(pl.poi))
	var base := Vector2(float(p.position[0]), float(p.position[1])) if not p.is_empty() else Vector2(1400, 1460)
	var off: Array = pl.get("off", [0, 0])
	return base + Vector2(float(off[0]), float(off[1]))


## Position monde d'un lieu, recalée sur un sol libre (serveur).
func place_pos(pl: Dictionary, snap := true) -> Vector3:
	var xz := _place_xz(pl)
	var v := Vector3(xz.x, ground_y(Vector3(xz.x, 0, xz.y)), xz.y)
	var w := get_parent()
	if snap and w != null and w.has_method("find_free_spawn"):
		var s: Vector3 = w.find_free_spawn(v)
		return Vector3(s.x, ground_y(s), s.z)
	return v


func spawn_hint() -> Vector3:
	if not gp.has("spawn") or _pois.is_empty():
		return Vector3.ZERO
	return place_pos(gp.spawn, false)


static func _xz(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _stage() -> Dictionary:
	var i := clampi(int(data.get("si", 0)), 0, maxi(_stages.size() - 1, 0))
	return _stages[i] if not _stages.is_empty() else {}


func _add_ent(k: String, pos: Vector2, label: String, col: String, extra := {}) -> Dictionary:
	var e := {"id": _next_id, "k": k, "x": pos.x, "z": pos.y, "f": 0.0, "lab": label, "col": col, "st": "on"}
	e.merge(extra, true)
	_next_id += 1
	(data.ents as Array).append(e)
	return e


func _ent(id: int) -> Dictionary:
	for e in data.ents:
		if int(e.id) == id:
			return e
	return {}


func _remove_ent(id: int) -> void:
	for i in (data.ents as Array).size():
		if int(data.ents[i].id) == id:
			(data.ents as Array).remove_at(i)
			break
	_rt.erase(id)


func _players() -> Array:
	var out := []
	if _players_root:
		for p in _players_root.get_children():
			if p is Player:
				out.append(p)
	return out


func _nearest_player(p: Vector2) -> Dictionary:
	var best := {}
	var bd := INF
	for pl in _players():
		var d := Vector2(pl.global_position.x, pl.global_position.z).distance_to(p)
		if d < bd:
			bd = d
			best = {"node": pl, "d": d, "xz": Vector2(pl.global_position.x, pl.global_position.z)}
	return best


func _ent_xz(e: Dictionary) -> Vector2:
	return Vector2(float(e.x), float(e.z))


# --- Cycle de la mission -----------------------------------------------------------------------------------------------------------------------

func _build_world(_p: Array) -> void:
	data = {"si": 0, "ents": [], "carry": {}, "count": 0, "need": 1, "t_left": 0.0, "t_total": 1.0, "used": 0.0, "mist": 0, "alert": 0.0, "hits": 0, "leaks": 0,
		"goal": [], "beat": {}, "ammo": 0, "points_done": 0, "stage_text": "", "final": {}, "driver": 0}
	_ents_root = Node3D.new()
	_ents_root.name = "BonusEnts"
	get_parent().add_child(_ents_root)
	_decor_root = Node3D.new()
	_decor_root.name = "BonusDecor"
	get_parent().add_child(_decor_root)
	for d in gp.get("decor", []):
		var n := _make_decor(d)
		if n != null:
			n.position = place_pos(d.at, false)
			n.rotation.y = deg_to_rad(float(d.get("yaw", 0.0)))
			_decor_root.add_child(n)
	_build_vehicle()


## Le véhicule de la mission (tracteur de la course) : même nom « Van » sur tous les pairs, le monde l'adopte comme véhicule du joueur.
func _build_vehicle() -> void:
	var vs: Dictionary = gp.get("vehicle", {})
	if vs.is_empty():
		return
	var v := TractorCar.new()
	v.name = "Van"
	var p := place_pos(vs.at, false)
	v.position = Vector3(p.x, p.y + 0.4, p.z)
	v.rotation.y = deg_to_rad(float(vs.get("yaw", 0.0)))
	get_parent().add_child(v)
	van = v
	get_parent().set("van", v)


func _on_step(s: String) -> void:
	if not is_server():
		return
	if s in ["done", "failed"]:
		_eject_driver()
		return
	var idx := steps_order.find(s)
	if idx >= 0:
		_enter_stage(idx)


func _enter_stage(i: int) -> void:
	var st: Dictionary = _stages[i]
	if not bool(st.get("drive", false)):
		_eject_driver()
	data.si = i
	data.ents = []
	data.carry = {}
	data.count = 0
	data.alert = 0.0
	data.hits = 0
	data.leaks = 0
	data.goal = []
	data.beat = {}
	data.points_done = 0
	data.t_left = float(st.get("time", 120.0))
	data.t_total = data.t_left
	data.stage_text = str(st.get("text", ""))
	if str(st.kind) == "rhythm" and not st.has("time"):
		data.t_left = float(st.get("lead", 2.5)) + float(st.get("beats", 16)) * float(st.get("period", 0.9)) + 6.0
		data.t_total = data.t_left
	_rt.clear()
	_spawn_t.clear()
	match str(st.kind):
		"collect", "stealth":
			var items: Array = st.get("items", [])
			for it in items:
				var xz := _xz(place_pos(it.at))
				_add_ent(str(it.get("k", "item")), xz, str(it.get("label", "")), str(it.get("col", "#e8a33c")), {"act": str(it.get("act", "")), "shp": str(it.get("shape", ""))})
			data.need = int(st.get("need", items.size()))
			if st.has("deliver"):
				var dp := place_pos(st.deliver.at)
				data.goal = [dp.x, dp.z]
				_add_ent("goal", Vector2(dp.x, dp.z), str(st.deliver.get("label", "")), "#f7c734")
			elif st.kind == "stealth" and st.has("goal"):
				var gp3 := place_pos(st.goal.at)
				data.goal = [gp3.x, gp3.z]
				_add_ent("goal", Vector2(gp3.x, gp3.z), str(st.goal.get("label", "")), "#f7c734")
			if st.kind == "stealth":
				_make_guards(st)
		"goto":
			var pts: Array = st.get("points", [])
			data.need = pts.size()
			_goto_goal(st)
		"rhythm":
			var beats := int(st.get("beats", 16))
			data.need = int(ceil(float(beats) * float(st.get("need_frac", 0.6))))
			data.beat = {"t": -float(st.get("lead", 2.5)), "n": 0, "hits": 0, "miss": 0, "k": beats}
			if st.has("at"):
				var rp := place_pos(st.at)
				data.goal = [rp.x, rp.z]
		"defend":
			data.need = int(st.get("need", 8))
			var tp := place_pos(st.target)
			data.goal = [tp.x, tp.z]
			_add_ent("goal", Vector2(tp.x, tp.z), str(st.target.get("label", "")), "#f7c734")
		"chase":
			var rs: Array = st.get("runners", [])
			for r in rs:
				var xz2 := _xz(place_pos(r.at))
				_add_ent("runner", xz2, str(r.get("label", "")), str(r.get("col", "#d94f7a")))
			data.need = int(st.get("need", rs.size()))
		"shoot":
			var a := _xz(place_pos(st.path[0]))
			var b := _xz(place_pos(st.path[1]))
			_rt["path"] = [a] + _legs(a, b)
			_rt["s"] = 0.0
			var rn := _add_ent("runner", a, str(st.get("label", "")), str(st.get("col", "#3a6fd9")))
			_rt["runner"] = int(rn.id)
			var ap := place_pos(st.aim)
			data.goal = [ap.x, ap.z]
			data.ammo = int(st.get("ammo", 8))
			data.need = int(st.get("need", 4))
	if st.has("pests"):
		for j in (st.pests as Array).size():
			_spawn_t[j] = float((st.pests[j] as Dictionary).get("first", (st.pests[j] as Dictionary).get("every", 10.0) * 0.5))
	if st.has("intro_log"):
		_log(str(st.intro_log))
	bark("%s_%s" % [dialogue_prefix(), str(st.id)])
	_mark()


func _goto_goal(st: Dictionary) -> void:
	var pts: Array = st.get("points", [])
	var i := int(data.points_done)
	(data.ents as Array).clear()
	if i < pts.size():
		var p := place_pos(pts[i].at)
		data.goal = [p.x, p.z]
		_add_ent("goal", Vector2(p.x, p.z), str(pts[i].get("label", "")), "#f7c734")


func _make_guards(st: Dictionary) -> void:
	for g in st.get("guards", []):
		var path: Array = []
		for pl in g.path:
			var q := _xz(place_pos(pl, false))
			if path.is_empty():
				path.append(q)
			else:
				path.append_array(_legs(path[path.size() - 1], q))          # un trajet qui traverserait un bâtiment le contourne
		var e := _add_ent("guard", path[0], str(g.get("label", "")), str(g.get("col", "#c0392b")),
			{"range": float(g.get("range", 9.0)), "cone": deg_to_rad(float(g.get("cone", 70.0)))})
		_rt[int(e.id)] = {"path": path, "s": float(g.get("phase", 0.0)), "speed": float(g.get("speed", 1.6)), "pause": 0.0}


# --- Boucle serveur ---------------------------------------------------------------------------------------------------------------------------

func _server_tick(delta: float) -> void:
	if data.is_empty() or _stages.is_empty() or step in ["scene", "done", "failed"]:
		return
	var st := _stage()
	data.used = float(data.used) + delta
	if float(data.t_total) > 0.0:
		data.t_left = float(data.t_left) - delta
		if float(data.t_left) <= 0.0:
			_stage_timeout(st)
			return
	if st.has("pests"):
		_tick_pests(st, delta)
	if step in ["done", "failed"]:
		return
	match str(st.kind):
		"collect":
			_tick_collect(st)
		"goto":
			_tick_goto(st)
		"stealth":
			_tick_guards(st, delta)
			_tick_collect(st)
		"rhythm":
			_tick_rhythm(st, delta)
		"defend":
			_tick_defend(st)
		"chase":
			_tick_chase(st, delta)
		"shoot":
			_tick_shoot(st, delta)
	_dirty = true


func _stage_timeout(st: Dictionary) -> void:
	if str(st.kind) == "defend" and int(data.hits) >= int(data.need):
		_stage_done()
		return
	_log("Le temps est écoulé.")
	finish(false)


func _any_near(xz: Vector2, r: float) -> bool:
	for pl in _players():
		if Vector2(pl.global_position.x, pl.global_position.z).distance_to(xz) <= r:
			return true
	return false


func _goal_xz() -> Vector2:
	return Vector2(float(data.goal[0]), float(data.goal[1])) if (data.goal as Array).size() == 2 else Vector2(INF, INF)


func _tick_goto(st: Dictionary) -> void:
	if (data.goal as Array).size() < 2:
		return
	var rad := float(st.get("radius", GOAL_RADIUS))
	if _any_near(_goal_xz(), rad):
		var pts: Array = st.points
		var cur: Dictionary = pts[int(data.points_done)]
		if cur.has("log"):
			_log(str(cur.log))
		data.points_done = int(data.points_done) + 1
		data.count = int(data.points_done)
		if int(data.points_done) >= pts.size():
			_stage_done()
		else:
			_goto_goal(st)
			_mark()


func _tick_collect(st: Dictionary) -> void:
	var need_deliver := st.has("deliver")
	if int(data.count) >= int(data.need):
		if str(st.kind) == "stealth" and st.has("goal") and not need_deliver:
			if _any_near(_goal_xz(), GOAL_RADIUS):
				_stage_done()
		else:
			_stage_done()


func _tick_guards(st: Dictionary, delta: float) -> void:
	_ensure_nav()
	var seen_any := false
	var rate := float(st.get("alert_rate", 55.0))
	for e in data.ents:
		if str(e.k) != "guard":
			continue
		var rt: Dictionary = _rt.get(int(e.id), {})
		if rt.is_empty():
			continue
		if float(rt.pause) > 0.0:
			rt.pause = float(rt.pause) - delta
		else:
			_guard_walk(e, rt, delta)
		for pl in _players():
			var pp := Vector2(pl.global_position.x, pl.global_position.z)
			if sees(_ent_xz(e), float(e.f), pp, float(e.range), float(e.cone)) and not _walls.crosses(_ent_xz(e), pp):
				var closeness := 1.0 + (1.0 - clampf(pp.distance_to(_ent_xz(e)) / float(e.range), 0.0, 1.0))
				data.alert = minf(float(data.alert) + rate * closeness * delta, 100.0)
				seen_any = true
	if not seen_any:
		data.alert = maxf(float(data.alert) - LOW_ALERT * delta, 0.0)
	if float(data.alert) >= 100.0:
		data.alert = 0.0
		_mistake("Repéré !")
		for e in data.ents:
			if str(e.k) == "guard":
				(_rt[int(e.id)] as Dictionary).pause = 2.5


## Un garde suit son circuit sans jamais entrer dans un mur : il marche vers le point du circuit qu'il vise (`_walls.step` le fait longer les obstacles) et ne vise plus loin que lorsqu'il l'a rattrapé ;
## coincé plus d'une seconde et demie, il saute un peu plus loin sur son circuit.
func _guard_walk(e: Dictionary, rt: Dictionary, delta: float) -> void:
	var p := _ent_xz(e)
	var a := along(rt.path, float(rt.s))
	if p.distance_to(a.pos) < 1.2:
		rt.s = float(rt.s) + float(rt.speed) * delta
		a = along(rt.path, float(rt.s))
	var dir: Vector2 = a.pos - p
	var np := _walls.step(p, dir, float(rt.speed) * delta)
	rt["still"] = float(rt.get("still", 0.0)) + delta if np.distance_to(p) < float(rt.speed) * delta * 0.3 and dir.length() > 1.0 else 0.0
	if float(rt.still) > 1.5:
		rt["still"] = 0.0
		rt.s = float(rt.s) + 1.5
	e.x = np.x
	e.z = np.y
	var face: Vector2 = dir if dir.length() > 0.3 else a.dir
	if face.length() > 0.01:
		e.f = atan2(face.x, face.y)


func _mistake(text: String) -> void:
	data.mist = int(data.mist) + 1
	_log(text)
	bark("%s_oups" % dialogue_prefix(), 6.0)
	if int(data.mist) > int(gp.get("max_mistakes", 5)):
		_log("Trop d'erreurs : la mission est ratée.")
		finish(false)


func _tick_rhythm(st: Dictionary, delta: float) -> void:
	var b: Dictionary = data.beat
	var period := float(st.get("period", 0.9))
	var window := float(st.get("window", 0.32))
	b.t = float(b.t) + delta
	while int(b.n) < int(b.k) and float(b.t) > float(int(b.n)) * period + window:
		b.miss = int(b.miss) + 1
		b.n = int(b.n) + 1
	if int(b.n) >= int(b.k):
		if int(b.hits) >= int(data.need):
			data.mist = int(data.mist) + int(b.miss) / 4
			_stage_done()
		else:
			_log("Pas assez au rythme.")
			finish(false)


## Phase du prochain temps (0 = loin, 1 = maintenant) pour la jauge.
func beat_phase() -> float:
	var st := _stage()
	var b: Dictionary = data.get("beat", {})
	if b.is_empty() or int(b.n) >= int(b.k):
		return 0.0
	var period := float(st.get("period", 0.9))
	return clampf(1.0 - (float(int(b.n)) * period - float(b.t)) / period, 0.0, 1.0)


func _tick_defend(st: Dictionary) -> void:
	var rule_leaks := int(st.get("max_leaks", 5))
	if int(data.leaks) > rule_leaks:
		_log("Trop de passages : la mission est ratée.")
		finish(false)
	elif int(data.hits) >= int(data.need):
		_stage_done()


func _tick_chase(st: Dictionary, delta: float) -> void:
	var speed := float(st.get("speed", 3.0))
	var area := _place_area(st)
	for e in data.ents:
		if str(e.k) != "runner":
			continue
		var p := _ent_xz(e)
		var near := _nearest_player(p)
		if near.is_empty() or float(near.d) > FLEE_RANGE:
			continue
		var away: Vector2 = (p - near.xz).normalized()
		_ensure_nav()
		var np := _walls.step(p, away, speed * delta)
		if area.size() == 2 and (np - area[0]).length() > float(area[1]):
			np = _walls.step(p, Vector2(away.y, -away.x), speed * delta)          # au bord de l'aire : on contourne
		e.x = np.x
		e.z = np.y
		e.f = atan2(away.x, away.y)
	if int(data.count) >= int(data.need):
		_stage_done()


func _place_area(st: Dictionary) -> Array:
	if not st.has("area"):
		return []
	return [_place_xz(st.area), float(st.area.get("r", 40.0))]


func _tick_shoot(st: Dictionary, delta: float) -> void:
	var path: Array = _rt.path
	_rt.s = float(_rt.s) + float(st.get("speed", 4.0)) * delta
	var a := along(path, float(_rt.s))
	var e := _ent(int(_rt.runner))
	if not e.is_empty():
		e.x = a.pos.x
		e.z = a.pos.y
		e.f = atan2(a.dir.x, a.dir.y)
	if int(data.hits) >= int(data.need):
		_stage_done()
	elif int(data.ammo) <= 0:
		_log("Plus de munitions.")
		finish(false)


# --- PNJ gênants --------------------------------------------------------------------------------------------------------------------------------

func _tick_pests(st: Dictionary, delta: float) -> void:
	var specs: Array = st.pests
	for j in specs.size():
		var sp: Dictionary = specs[j]
		_spawn_t[j] = float(_spawn_t.get(j, 5.0)) - delta
		var alive := 0
		for e in data.ents:
			if str(e.k) == "pest" and int(e.get("spec", -1)) == j:
				alive += 1
		if float(_spawn_t[j]) <= 0.0 and alive < int(sp.get("max", 2)) and _pest_spawned(j) < int(sp.get("total", 999)):
			_spawn_t[j] = float(sp.get("every", 10.0))
			var at: Vector2 = _xz(place_pos(sp.from, false))
			var e := _add_ent("pest", at, str(sp.get("label", "")), str(sp.get("col", "#e8c820")), {"spec": j})
			_rt[int(e.id)] = {"spawn": at, "spec": j}
			_rt["spawned_%d" % j] = _pest_spawned(j) + 1
	var gone := []
	for e in data.ents:
		if str(e.k) != "pest":
			continue
		var sp2: Dictionary = specs[int(e.spec)]
		var p := _ent_xz(e)
		var goal: Vector2
		var to_player := str(sp2.get("to", "player")) == "player"
		var near := _nearest_player(p)
		if to_player:
			if near.is_empty():
				continue
			goal = near.xz
		else:
			goal = _place_xz(sp2.to) if sp2.to is Dictionary else _goal_xz()
		var dir := goal - p
		var dist := dir.length()
		var reach := float(sp2.get("touch", 1.4))
		_ensure_nav()
		if dist <= reach and not _walls.crosses(p, goal):          # pas de contact à travers un mur
			gone.append(int(e.id))
			_pest_effect(sp2, e)
			continue
		_walk(e, goal, float(sp2.get("speed", 2.0)), delta)
	for id in gone:
		_remove_ent(id)


# --- Murs et navigation des PNJ ---------------------------------------------------------------------------------------------------------------

func _ensure_nav() -> void:
	if _walls == null:
		_walls = WallGrid.from_city()
		_walls.probe = _occupied
		_nav = load("res://scripts/ai/road_nav.gd").load_default()


## Un obstacle physique du monde (calque 1 : bâtiments, clôtures, décors) occupe-t-il ce point à hauteur de corps ? Les joueurs et le véhicule ne comptent pas.
func _occupied(p: Vector2) -> bool:
	var w := get_parent() as Node3D
	if w == null:
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	if _probe_shape == null:
		_probe_shape = SphereShape3D.new()
		_probe_shape.radius = 0.35
	q.shape = _probe_shape
	q.transform = Transform3D(Basis(), Vector3(p.x, ground_y(Vector3(p.x, 0.0, p.y)) + 0.95, p.y))
	q.collision_mask = 1
	var skip: Array[RID] = []
	for pl in _players():
		skip.append((pl as CollisionObject3D).get_rid())
	if van != null:
		skip.append(van.get_rid())
	q.exclude = skip
	return not w.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Points à suivre de a à b (sans a) : tout droit si aucun mur ne coupe ; sinon par les rues si le détour est raisonnable (≤ 2,5 fois + 25 m), sinon par une grille locale autour des bâtiments.
func _legs(a: Vector2, b: Vector2) -> Array:
	_ensure_nav()
	if not _walls.crosses(a, b):
		return [b]
	var direct := a.distance_to(b)
	var pth: PackedVector2Array = _nav.find_path(a, b)
	var total := 0.0
	for i in range(pth.size() - 1):
		total += pth[i].distance_to(pth[i + 1])
	if total <= 2.5 * direct + 25.0:
		var out := []
		for i in range(1, pth.size()):
			out.append(pth[i])
		return out
	var gp := _walls.grid_path(a, b)
	if gp.size() < 2:
		gp = _walls.grid_path(a, b, 70.0)
	var out2 := []
	for i in range(1, gp.size()):
		out2.append(gp[i])
	return out2 if not out2.is_empty() else [b]


## Un PNJ marche vers `goal` en contournant les bâtiments : itinéraire par les rues recalculé toutes les secondes (le joueur bouge), et jamais un pas dans un mur.
func _walk(e: Dictionary, goal: Vector2, speed: float, delta: float) -> void:
	var rt: Dictionary = _rt.get(int(e.id), {})
	var p := _ent_xz(e)
	rt["replan"] = float(rt.get("replan", 0.0)) - delta
	if float(rt.replan) <= 0.0 or (rt.get("goal", Vector2(INF, INF)) as Vector2).distance_to(goal) > 6.0:
		rt["replan"] = 1.0
		rt["goal"] = goal
		rt["path"] = [p] + _legs(p, goal)
		rt["pi"] = 1
	var path: Array = rt.path
	var pi := int(rt.pi)
	while pi < path.size() - 1 and (p.distance_to(path[pi]) < 1.2 or _walls.blocked(path[pi])):          # point atteint, ou pris dans un mur (collision plus large que le contour) : on passe au suivant
		pi += 1
	rt["pi"] = pi
	_rt[int(e.id)] = rt
	var tgt: Vector2 = path[mini(pi, path.size() - 1)]
	var dir := tgt - p
	var np := _walls.step(p, dir, speed * delta, float(rt.get("side", 0.0)))
	if _walls.last_side != 0.0:                        # il longe un mur : il garde ce côté 2 s (jusqu'au bout du bâtiment)
		rt["side"] = _walls.last_side
		rt["side_t"] = 2.0
	else:
		rt["side_t"] = float(rt.get("side_t", 0.0)) - delta
		if float(rt.side_t) <= 0.0:
			rt["side"] = 0.0
	# Coincé contre un mur plus d'une seconde et demie : on saute le point visé et on recalcule l'itinéraire.
	rt["still"] = float(rt.get("still", 0.0)) + delta if np.distance_to(p) < speed * delta * 0.3 and dir.length() > 1.0 else 0.0
	if float(rt.still) > 1.5:
		rt["still"] = 0.0
		rt["pi"] = mini(pi + 1, path.size() - 1)
		rt["replan"] = 0.0
	e.x = np.x
	e.z = np.y
	if dir.length() > 0.01:
		e.f = atan2(dir.x, dir.y)


func _pest_spawned(j: int) -> int:
	return int(_rt.get("spawned_%d" % j, 0))


func _pest_effect(sp: Dictionary, e: Dictionary) -> void:
	match str(sp.get("effect", "mistake")):
		"leak":
			data.leaks = int(data.leaks) + 1
			_log(str(sp.get("leak_text", "%s est passé !" % str(e.lab))))
		"alert":
			data.alert = minf(float(data.alert) + 45.0, 100.0)
			_log(str(sp.get("hit_text", "%s vous a repéré !" % str(e.lab))))
		_:
			_mistake(str(sp.get("hit_text", "%s a frappé !" % str(e.lab))))


# --- Interaction ------------------------------------------------------------------------------------------------------------------------------

func _pest_near(pos: Vector3, reach: float) -> int:
	var best := -1
	var bd := reach
	for e in data.ents:
		if str(e.k) != "pest":
			continue
		var sp: Dictionary = _stage().pests[int(e.spec)]
		if not bool(sp.get("repel", true)):
			continue
		var d := Vector2(pos.x, pos.z).distance_to(_ent_xz(e))
		if d < bd:
			bd = d
			best = int(e.id)
	return best


func _item_near(pos: Vector3) -> int:
	var best := -1
	var bd := REACH
	var carried: Array = (data.carry as Dictionary).values()
	for e in data.ents:
		if not (str(e.k) in ["item", "npc"]) or str(e.st) != "on" or carried.has(int(e.id)):
			continue
		var d := Vector2(pos.x, pos.z).distance_to(_ent_xz(e))
		if d < bd:
			bd = d
			best = int(e.id)
	return best


func _pest_reach() -> float:
	return float(_stage().get("repel_reach", REACH + 0.6))


func _on_interact(peer: int) -> void:
	var a := actor(peer)
	if a == null or data.is_empty():
		return
	var st := _stage()
	var pos := a.global_position
	var pid := _pest_near(pos, _pest_reach()) if st.has("pests") or str(st.kind) == "defend" else -1
	if pid >= 0:
		var pe := _ent(pid)
		var sp: Dictionary = st.pests[int(pe.spec)]
		data.hits = int(data.hits) + 1
		if str(st.kind) != "defend":
			pass
		_log(str(sp.get("repel_text", "%s repoussé !" % str(pe.lab))))
		bark("%s_repel" % dialogue_prefix(), 8.0)
		_remove_ent(pid)
		_mark()
		return
	if van != null and bool(st.get("drive", false)):
		if int(data.driver) == peer:
			_exit_vehicle(peer)
			return
		if int(data.driver) == 0 and _near_vehicle(pos):
			_enter_vehicle(peer)
			return
	match str(st.kind):
		"collect", "stealth":
			_interact_collect(peer, pos, st)
		"rhythm":
			_interact_rhythm(st)
		"chase":
			var r := _runner_near(pos)
			if r >= 0:
				var re := _ent(r)
				data.count = int(data.count) + 1
				_log(str(st.get("catch_text", "%s attrapé !" % str(re.lab))))
				bark("%s_catch" % dialogue_prefix(), 6.0)
				_remove_ent(r)
				_mark()
		"shoot":
			_interact_shoot(st)


func _near_vehicle(pos: Vector3) -> bool:
	return van != null and Vector2(pos.x, pos.z).distance_to(Vector2(van.global_position.x, van.global_position.z)) <= BOARD_REACH


func _enter_vehicle(peer: int) -> void:
	data.driver = peer
	van.driver = peer
	van.controller = peer
	_log("%s monte dans le tracteur." % actor_name(peer))
	_mark()


func _exit_vehicle(peer: int) -> void:
	var player := actor(peer)
	var spot := van.global_position - van.global_transform.basis.x * 2.6
	var world := get_parent()
	if world.has_method("find_free_spawn"):
		spot = world.find_free_spawn(spot)
	data.driver = 0
	van.driver = 0
	van.controller = 0
	if player != null:
		player.global_position = spot
		player.velocity = Vector3.ZERO
	_mark()


func _eject_driver() -> void:
	if van != null and not data.is_empty() and int(data.get("driver", 0)) != 0:
		_exit_vehicle(int(data.driver))


func on_player_left(peer: int) -> void:
	if is_server() and van != null and not data.is_empty() and int(data.get("driver", 0)) == peer:
		data.driver = 0
		van.driver = 0
		van.controller = 0
		_mark()


func actor_name(peer: int) -> String:
	var a := actor(peer)
	return str(a.get("display_name")) if a != null and a.get("display_name") != null else "Quelqu'un"


func _runner_near(pos: Vector3) -> int:
	var best := -1
	var bd := REACH + 0.6
	for e in data.ents:
		if str(e.k) != "runner":
			continue
		var d := Vector2(pos.x, pos.z).distance_to(_ent_xz(e))
		if d < bd:
			bd = d
			best = int(e.id)
	return best


func _interact_collect(peer: int, pos: Vector3, st: Dictionary) -> void:
	var carry: Dictionary = data.carry
	if st.has("deliver"):
		if carry.has(peer):
			if Vector2(pos.x, pos.z).distance_to(_goal_xz()) <= REACH + 1.4:
				var id: int = carry[peer]
				carry.erase(peer)
				_remove_ent(id)
				data.count = int(data.count) + 1
				_log("%s livré (%d/%d)." % [str(st.deliver.get("what", "Objet")), int(data.count), int(data.need)])
				_mark()
			return
		var it := _item_near(pos)
		if it >= 0:
			carry[peer] = it
			(_ent(it) as Dictionary).st = "held"
			_mark()
		return
	var it2 := _item_near(pos)
	if it2 >= 0:
		var e := _ent(it2)
		data.count = int(data.count) + 1
		_log(str(e.get("act", "")) if str(e.get("act", "")) != "" else "%s : fait (%d/%d)." % [str(e.lab), int(data.count), int(data.need)])
		bark("%s_item" % dialogue_prefix(), 6.0)
		_remove_ent(it2)
		_mark()


func _interact_rhythm(st: Dictionary) -> void:
	var b: Dictionary = data.beat
	if int(b.n) >= int(b.k):
		return
	var period := float(st.get("period", 0.9))
	var window := float(st.get("window", 0.32))
	var off := absf(float(b.t) - float(int(b.n)) * period)
	if off <= window:
		b.hits = int(b.hits) + 1
		b.n = int(b.n) + 1
		data.count = int(b.hits)
		_mark()


func _interact_shoot(st: Dictionary) -> void:
	if int(data.ammo) <= 0:
		return
	data.ammo = int(data.ammo) - 1
	var e := _ent(int(_rt.runner))
	if not e.is_empty() and _ent_xz(e).distance_to(_goal_xz()) <= float(st.get("radius", 3.2)):
		data.hits = int(data.hits) + 1
		data.count = int(data.hits)
		_log(str(st.get("hit_text", "Touché !")))
		bark("%s_hit" % dialogue_prefix(), 4.0)
	else:
		_log("Raté…")
	_mark()


# --- Fin d'étape et de mission ---------------------------------------------------------------------------------------------------------------

func _stage_done() -> void:
	var st := _stage()
	if st.has("done_log"):
		_log(str(st.done_log))
	var next := int(data.si) + 1
	if next >= _stages.size():
		_finish_all()
	else:
		set_step(str(steps_order[next]))


func _budget() -> float:
	var t := 0.0
	for s in _stages:
		t += float(s.get("time", 0.0))
	return maxf(t, 1.0)


func _finish_all() -> void:
	var frac := float(data.used) / _budget()
	var m := medal_for(gp.get("medals", {}), int(data.mist), frac)
	data.final = {"mist": int(data.mist), "frac": snappedf(frac, 0.01), "medal": m}
	_log("Mission accomplie : %d erreur(s)." % int(data.mist))
	finish(true, m)


# --- HUD --------------------------------------------------------------------------------------------------------------------------------------

func _interact_target(peer: int, pos: Vector3) -> Dictionary:
	if data.is_empty() or _stages.is_empty():
		return {}
	var st := _stage()
	if st.has("pests") and _pest_near(pos, _pest_reach()) >= 0:
		return {"kind": "repel", "label": str(st.get("repel_label", "Repousser"))}
	if van != null and bool(st.get("drive", false)):
		if int(data.driver) == peer:
			return {"kind": "exit", "label": "Descendre du tracteur"}
		if int(data.driver) == 0 and _near_vehicle(pos):
			return {"kind": "enter", "label": "Monter dans le tracteur"}
	match str(st.kind):
		"collect", "stealth":
			if st.has("deliver"):
				if (data.carry as Dictionary).has(peer):
					if Vector2(pos.x, pos.z).distance_to(_goal_xz()) <= REACH + 1.4:
						return {"kind": "load", "label": "Livrer : %s" % str(st.deliver.get("label", ""))}
					return {"kind": "none", "label": "Portez-le jusqu'à : %s" % str(st.deliver.get("label", ""))}
			var it := _item_near(pos)
			if it >= 0:
				var e := _ent(it)
				return {"kind": "take", "label": "%s : %s" % [str(st.get("verb", "Prendre")), str(e.lab)]}
		"rhythm":
			return {"kind": "beat", "label": str(st.get("verb", "Au rythme !"))}
		"chase":
			var r := _runner_near(pos)
			if r >= 0:
				return {"kind": "grab", "label": "%s : %s" % [str(st.get("verb", "Attraper")), str(_ent(r).lab)]}
		"shoot":
			return {"kind": "fire", "label": "%s (%d)" % [str(st.get("verb", "Tirer")), int(data.ammo)]}
	return {}


func _objective_text() -> String:
	if step == "done":
		return str(gp.get("done_text", "Mission accomplie."))
	if step == "failed":
		return str(gp.get("failed_text", "Mission ratée."))
	if data.is_empty() or _stages.is_empty():
		return ""
	var st := _stage()
	var base := str(st.get("text", ""))
	if _needs_boarding():
		base = "Montez dans le tracteur (E) — " + base
	match str(st.kind):
		"collect", "stealth", "chase":
			if int(data.need) > 0:
				base += " (%d/%d)" % [int(data.count), int(data.need)]
		"goto":
			base += " (%d/%d)" % [int(data.points_done), int(data.need)]
		"rhythm":
			base += " (%d/%d)" % [int((data.beat as Dictionary).get("hits", 0)), int(data.need)]
		"defend", "shoot":
			base += " (%d/%d)" % [int(data.hits), int(data.need)]
	return base


func _gauges() -> Array:
	if data.is_empty() or _stages.is_empty():
		return []
	var st := _stage()
	var out := []
	if float(data.t_total) > 0.0:
		out.append(gauge("temps", "Temps", float(data.t_left) / float(data.t_total), C_GOAL, format_time(float(data.t_left)), {"low_is_bad": true}))
	if str(st.kind) == "stealth":
		out.append(gauge("alerte", "Alerte", float(data.alert) / 100.0, C_DANGER, "%d %%" % int(data.alert), {"danger": true}))
	if str(st.kind) == "rhythm":
		out.append(gauge("rythme", "Tempo", beat_phase(), C_OK, "TOP !" if beat_phase() > 0.85 else ""))
	if str(st.kind) == "defend":
		out.append(gauge("passages", "Passages", float(data.leaks) / float(maxi(int(st.get("max_leaks", 5)), 1)), C_DANGER, "%d / %d" % [int(data.leaks), int(st.get("max_leaks", 5))], {"danger": true}))
	if int(data.mist) > 0:
		out.append(gauge("fautes", "Erreurs", float(data.mist) / float(maxi(int(gp.get("max_mistakes", 5)), 1)), C_DANGER, "%d" % int(data.mist), {"danger": true}))
	return out


## Étape à conduire alors que le joueur local n'est pas au volant.
func _needs_boarding() -> bool:
	return van != null and not data.is_empty() and not _stages.is_empty() and bool(_stage().get("drive", false)) and int(data.get("driver", 0)) != local_peer()


func _markers() -> Array:
	if data.is_empty() or _stages.is_empty():
		return []
	var st := _stage()
	var out := []
	if _needs_boarding():
		return [marker(van.global_position, str(gp.get("vehicle", {}).get("label", "Véhicule")), C_ITEM)]
	var goal_ok := (data.goal as Array).size() == 2
	match str(st.kind):
		"collect", "stealth":
			var carrying: bool = (data.carry as Dictionary).has(local_peer())
			if (st.has("deliver") and carrying) or (int(data.count) >= int(data.need) and goal_ok):
				out.append(_goal_marker(str(st.get("deliver", st.get("goal", {})).get("label", "Arrivée"))))
			else:
				var best := Vector3.ZERO
				var bd := INF
				var me := actor(local_peer())
				for e in data.ents:
					if str(e.k) in ["item", "npc"] and str(e.st) == "on":
						var p := Vector3(float(e.x), ground_y(Vector3(float(e.x), 0, float(e.z))), float(e.z))
						var d := p.distance_to(me.global_position) if me else 0.0
						if d < bd:
							bd = d
							best = p
							bd = d
				if bd < INF:
					out.append(marker(best, str(st.get("verb", "Objectif")), C_ITEM))
		"goto", "defend", "rhythm", "shoot":
			if goal_ok:
				var lbl := ""
				for e in data.ents:
					if str(e.k) == "goal":
						lbl = str(e.lab)
				out.append(_goal_marker(lbl if lbl != "" else "Ici"))
		"chase":
			for e in data.ents:
				if str(e.k) == "runner":
					out.append(marker(Vector3(float(e.x), ground_y(Vector3(float(e.x), 0, float(e.z))), float(e.z)), str(e.lab), C_ITEM))
					break
	return out


func _goal_marker(label: String) -> Dictionary:
	return marker(Vector3(float(data.goal[0]), ground_y(Vector3(float(data.goal[0]), 0, float(data.goal[1]))), float(data.goal[1])), label, C_GOAL)


func result_text() -> String:
	if step == "done":
		return "Mission accomplie — %s" % medal_text(medal if medal != "" else "bronze")
	if step == "failed":
		return "Mission ratée"
	return ""


# --- Visuels (tous les pairs) ----------------------------------------------------------------------------------------------------------------

func _after_sync() -> void:
	if van != null and not data.is_empty():
		van.driver = int(data.get("driver", 0))
		van.controller = van.driver
	_refresh_visuals(0.0)


func _process(delta: float) -> void:
	super._process(delta)
	_refresh_visuals(delta)
	if _players_root and not data.is_empty():
		for p in _players_root.get_children():
			if p is Player:
				(p as Player).carrying = (data.get("carry", {}) as Dictionary).has((p as Player).peer_id)


func _refresh_visuals(delta: float) -> void:
	if _ents_root == null or data.is_empty():
		return
	var seen := {}
	for e in data.ents:
		var id := int(e.id)
		seen[id] = true
		var n: Node3D = _ent_nodes.get(id)
		var gy := ground_y(Vector3(float(e.x), 0.0, float(e.z)))
		var target := Vector3(float(e.x), gy, float(e.z))
		if n == null:
			n = _make_ent_node(e)
			n.position = target
			_ents_root.add_child(n)
			_ent_nodes[id] = n
		n.visible = str(e.st) == "on"
		n.position = n.position.lerp(target, 1.0 if delta <= 0.0 else minf(delta * 8.0, 1.0)) if n.position.distance_to(target) < 12.0 else target
		if str(e.k) in ["guard", "pest", "runner", "npc"]:
			n.rotation.y = lerp_angle(n.rotation.y, float(e.f), 1.0 if delta <= 0.0 else minf(delta * 8.0, 1.0))
	for id in _ent_nodes.keys():
		if not seen.has(id):
			(_ent_nodes[id] as Node3D).queue_free()
			_ent_nodes.erase(id)


func _make_ent_node(e: Dictionary) -> Node3D:
	var col := Color.html(str(e.col))
	var root := Node3D.new()
	match str(e.k):
		"goal":
			var mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 1.4
			cyl.bottom_radius = 1.4
			cyl.height = 12.0
			mi.mesh = cyl
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(col.r, col.g, col.b, 0.22)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.material_override = mat
			mi.position.y = 6.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
			return root
		"item":
			var k := PropKit.new()
			if str(e.get("shp", "")) == "fut":
				_barrel(k, Vector3.ZERO, col, 1.0)
			else:
				k.add_box(Vector3(0.8, 0.5, 0.6), Vector3(0, 0.25, 0), Color(0.55, 0.4, 0.25))
				k.add_box(Vector3(0.62, 0.1, 0.46), Vector3(0, 0.55, 0), col)
			root.add_child(k.build())
			_add_label(root, str(e.lab), 1.5 if str(e.get("shp", "")) == "fut" else 1.2, col)
		_:
			var m := CharacterModel.make(col, Color(0.2, 0.22, 0.3), col.darkened(0.3), {"headgear": "none", "hair": Color(0.25, 0.18, 0.12)})
			m.rotation.y = PI          # le visage d'un CharacterModel regarde -Z ; ce nœud tourne de `f` pour que +Z (le cône de vision, le sens de marche) soit devant : le PNJ marche face à lui
			root.add_child(m)
			_add_label(root, str(e.lab), 2.4, col.lightened(0.45))
			if str(e.k) == "guard":
				root.add_child(_cone_mesh(float(e.range), float(e.cone)))
	return root


# --- Décors propres à une mission (statiques, construits à l'identique chez tous les pairs) -----------------------------------------------------

## Décor d'après sa fiche {"kind", "at", "yaw", …}. Repère local : l'avant (côté des joueurs) est -Z, les jurés sont assis côté +Z.
func _make_decor(d: Dictionary) -> Node3D:
	match str(d.get("kind", "")):
		"jury":
			return _make_jury_stand(d)
		"cave":
			return _make_cave(d)
	return null


## Un fût debout (cuvelage de bois, trois cercles de fer) posé en `pos`, à l'échelle `sc`.
func _barrel(k: PropKit, pos: Vector3, col: Color, sc: float) -> void:
	k.add_cyl(0.36 * sc, 0.4 * sc, 0.45 * sc, pos + Vector3(0, 0.22 * sc, 0), col, Vector3.ZERO, 10)
	k.add_cyl(0.4 * sc, 0.4 * sc, 0.4 * sc, pos + Vector3(0, 0.65 * sc, 0), col, Vector3.ZERO, 10)
	k.add_cyl(0.36 * sc, 0.4 * sc, 0.4 * sc, pos + Vector3(0, 1.05 * sc, 0), col.darkened(0.08), Vector3.ZERO, 10)
	for y in [0.18, 0.65, 1.1]:
		k.add_cyl(0.405 * sc, 0.405 * sc, 0.05 * sc, pos + Vector3(0, y * sc, 0), Color(0.2, 0.2, 0.22), Vector3.ZERO, 10)


## Cave d'affinage au fond de la carrière : portail de pierre taillée, porte sombre entrebâillée, enseigne, lanternes et racks de fûts. L'entrée regarde -Z (côté des joueurs).
func _make_cave(d: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "CaveAffinage"
	var stone := Color(0.62, 0.6, 0.55)
	var dark := Color(0.14, 0.12, 0.11)
	var wood := Color(0.5, 0.33, 0.2)
	var k := PropKit.new()
	k.add_box(Vector3(9.0, 4.6, 2.0), Vector3(0, 2.3, 3.5), stone.darkened(0.25))            # le front de taille, derrière
	for sx in [-1.0, 1.0]:
		k.add_box(Vector3(1.3, 3.6, 1.3), Vector3(sx * 2.3, 1.8, 2.4), stone)                  # piédroits
		k.add_box(Vector3(0.6, 0.5, 0.6), Vector3(sx * 2.3, 3.85, 2.4), stone.lightened(0.1))
	k.add_box(Vector3(5.8, 0.9, 1.4), Vector3(0, 3.95, 2.4), stone)                            # linteau
	k.add_box(Vector3(3.3, 3.4, 0.3), Vector3(0, 1.7, 2.7), dark)                              # l'ouverture
	k.add_box(Vector3(1.6, 3.2, 0.12), Vector3(-0.85, 1.6, 2.55), wood, Vector3(0, 0.9, 0))     # battant entrouvert
	for sx in [-1.0, 1.0]:
		k.add_cyl(0.12, 0.12, 0.7, Vector3(sx * 3.3, 2.6, 1.6), Color(0.15, 0.15, 0.17), Vector3.ZERO, 6, false)
		k.add_sphere(0.22, Vector3(sx * 3.3, 3.0, 1.6), Color(1.0, 0.85, 0.45), Vector3.ONE, 8, true)   # lanterne allumée
	# Racks de fûts couchés de part et d'autre, fûts debout devant.
	for sx in [-1.0, 1.0]:
		for row in 2:
			for i in 3:
				k.add_cyl(0.38, 0.38, 1.0, Vector3(sx * (4.6 + 0.8 * i), 0.4 + 0.8 * row, 1.4), wood.darkened(0.1 * row), Vector3(PI / 2.0, 0, 0), 10)
	_barrel(k, Vector3(-3.4, 0, -0.4), wood, 1.0)
	_barrel(k, Vector3(3.4, 0, -0.4), wood, 1.0)
	root.add_child(k.build())
	var ban := Label3D.new()
	ban.text = str(d.get("titre", "CAVE"))
	ban.font_size = 56
	ban.pixel_size = 0.0058
	ban.modulate = Color(0.96, 0.85, 0.5)
	ban.outline_size = 8
	ban.outline_modulate = Color(0.1, 0.07, 0.04)
	ban.double_sided = false
	ban.position = Vector3(0, 3.98, 1.68)
	ban.rotation.y = PI
	root.add_child(ban)
	var sub := Label3D.new()
	sub.text = str(d.get("sous_titre", ""))
	sub.font_size = 34
	sub.pixel_size = 0.0045
	sub.modulate = Color(0.9, 0.9, 0.85)
	sub.outline_size = 6
	sub.double_sided = false
	sub.position = Vector3(0, 3.55, 1.68)
	sub.rotation.y = PI
	root.add_child(sub)
	var sb := StaticBody3D.new()                 # le front de taille ne se traverse pas
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(9.0, 4.6, 2.0)
	cs.shape = box
	cs.position = Vector3(0, 2.3, 3.5)
	sb.add_child(cs)
	root.add_child(sb)
	return root


## Stand du jury : auvent rayé, nappe, plateaux de camemberts, bannière, et les jurés ASSIS sur des chaises derrière la table.
func _make_jury_stand(d: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "StandJury"
	var red := Color(0.8, 0.2, 0.16)
	var cream := Color(0.97, 0.93, 0.8)
	var wood := Color(0.5, 0.35, 0.22)
	var k := PropKit.new()
	# Table : plateau, nappe qui tombe devant, pieds.
	k.add_box(Vector3(5.2, 0.08, 1.2), Vector3(0, 0.82, 0), cream)
	k.add_box(Vector3(5.2, 0.7, 0.05), Vector3(0, 0.45, -0.6), red)
	for sx in [-1.0, 1.0]:
		k.add_box(Vector3(0.08, 0.8, 0.08), Vector3(sx * 2.5, 0.4, 0.5), wood)
	# Plateaux de camemberts (un par juré) + petites assiettes de dégustation.
	for i in 3:
		var x := -1.5 + 1.5 * i
		k.add_cyl(0.3, 0.3, 0.03, Vector3(x, 0.88, -0.1), Color(0.85, 0.85, 0.82), Vector3.ZERO, 12)
		k.add_cyl(0.2, 0.2, 0.09, Vector3(x, 0.94, -0.1), Color(0.95, 0.9, 0.7), Vector3.ZERO, 12)
		k.add_cyl(0.205, 0.205, 0.02, Vector3(x, 0.99, -0.1), Color(0.97, 0.97, 0.94), Vector3.ZERO, 12)
	# Auvent : quatre poteaux, toit rayé rouge et crème légèrement incliné.
	for sx in [-1.0, 1.0]:
		for z in [-1.1, 2.3]:
			k.add_box(Vector3(0.12, 2.9, 0.12), Vector3(sx * 2.9, 1.45, z), wood)
	for i in 10:
		k.add_box(Vector3(0.58, 0.07, 3.7), Vector3(-2.61 + 0.58 * i, 3.0, 0.6), red if i % 2 == 0 else cream, Vector3(0.07, 0, 0))
	k.add_box(Vector3(6.0, 0.4, 0.06), Vector3(0, 2.62, -1.12), cream)       # bandeau de la bannière
	# Chaises : assise, dossier, pieds.
	for i in 3:
		var x := -1.5 + 1.5 * i
		k.add_box(Vector3(0.55, 0.06, 0.55), Vector3(x, 0.44, 1.2), wood)
		k.add_box(Vector3(0.55, 0.55, 0.06), Vector3(x, 0.75, 1.5), wood)
		for dx in [-0.24, 0.24]:
			for dz in [0.96, 1.44]:
				k.add_box(Vector3(0.06, 0.42, 0.06), Vector3(x + dx, 0.21, dz), wood)
	root.add_child(k.build())
	# Bannière (lisible côté joueurs : texte retourné de 180°) et pancartes devant chaque juré.
	var ban := Label3D.new()
	ban.text = str(d.get("titre", "JURY"))
	ban.font_size = 64
	ban.pixel_size = 0.0058
	ban.modulate = red.darkened(0.2)
	ban.outline_size = 0
	ban.double_sided = false
	ban.position = Vector3(0, 2.62, -1.16)
	ban.rotation.y = PI
	root.add_child(ban)
	var jures: Array = d.get("jures", [])
	for i in mini(jures.size(), 3):
		var x := -1.5 + 1.5 * i
		var jc := Color.html(str(jures[i].get("col", "#c0392b")))
		var m := CharacterModel.make(jc, Color(0.22, 0.22, 0.3), jc.darkened(0.3), {"headgear": "none", "hair": Color(0.3, 0.22, 0.16)})
		m.seated = true
		m.position = Vector3(x, 0.0, 1.2)
		root.add_child(m)
		var pl := Label3D.new()
		pl.text = "%s\nJURY" % str(jures[i].get("nom", ""))
		pl.font_size = 36
		pl.pixel_size = 0.0042
		pl.modulate = Color(0.98, 0.93, 0.8)
		pl.outline_size = 0
		pl.double_sided = false
		pl.position = Vector3(x, 0.45, -0.63)
		pl.rotation.y = PI
		root.add_child(pl)
	# Collision : la table ne se traverse pas.
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5.2, 1.0, 1.2)
	cs.shape = box
	cs.position = Vector3(0, 0.5, 0)
	sb.add_child(cs)
	root.add_child(sb)
	return root


func _add_label(parent: Node3D, text: String, h: float, col: Color) -> void:
	if text == "":
		return
	var lb := Label3D.new()
	lb.text = text
	lb.font_size = 42
	lb.pixel_size = 0.006
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.no_depth_test = true
	lb.position = Vector3(0, h, 0)
	lb.modulate = col
	parent.add_child(lb)


## Cône de vision d'un garde : triangle rouge translucide à plat, devant lui.
func _cone_mesh(range_m: float, cone: float) -> MeshInstance3D:
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	var verts := PackedVector3Array([Vector3.ZERO])
	var steps := 8
	for i in range(steps + 1):
		var a := -cone * 0.5 + cone * float(i) / float(steps)
		verts.append(Vector3(sin(a) * range_m, 0.0, cos(a) * range_m))
	var idx := PackedInt32Array()
	for i in range(1, steps + 1):
		idx.append_array([0, i + 1, i])
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.15, 0.1, 0.22)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.position.y = 0.12
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
