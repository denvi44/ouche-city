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
const Bindings := preload("res://scripts/core/input_bindings.gd")
const COW_POST := 5.0               # distance max à Marguerite (mission 16) pour lui lever la queue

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
var _groan_cycle := {}           # victimes du tir de slip : dernier gémissement joué, par identifiant
var _wedgie_started := {}        # victimes du tir de slip dont le tirage a été lancé (animation victime + farceur), par identifiant
var _elastics := {}              # élastiques tendus entre la victime et la main du farceur, par identifiant
var _lamp_nodes := {}            # lanternes allumées (mission 13), par identifiant
var _rival_nodes := {}           # tracteurs rivaux de la course (mission 11), par identifiant
var _race_pts := PackedVector2Array()
var _race_len := 0.0
var _mud: MudTrack = null         # circuit de motocross boueux de la course (mission 11), construit sur chaque pair
var _laps := 1
var _rival_last := {}             # dernière position affichée de chaque rival (vitesse mesurée : éclaboussures)
var _flock_nodes := {}            # oies de la formation (mission 30), par identifiant
var _decor_by_kind := {}          # décors animés (usine qui fond), par genre
const GRAVITY := 9.8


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
## `place` : rang à l'arrivée d'une course (0 = pas de course) ; une médaille peut exiger un rang (`place`) en plus des fautes.
static func medal_for(rules: Dictionary, mistakes: int, time_frac: float, place := 0) -> String:
	var g: Dictionary = rules.get("gold", {})
	var s: Dictionary = rules.get("silver", {})
	var rank_ok_g: bool = place <= 0 or place <= int(g.get("place", 99))
	var rank_ok_s: bool = place <= 0 or place <= int(s.get("place", 99))
	if mistakes <= int(g.get("mistakes", 0)) and time_frac <= float(g.get("time", 0.7)) and rank_ok_g:
		return "gold"
	if mistakes <= int(s.get("mistakes", 2)) and rank_ok_s:
		return "silver"
	return "bronze"


## Un garde à (g, orientation f) voit-il le point p ? Cône de demi-angle cone/2 (rad), portée range. Plus près que `near`, il le sent même dans son dos
## (les victimes du tir de slip passent `near = 0` : on doit pouvoir se glisser juste derrière elles).
static func sees(g: Vector2, f: float, p: Vector2, range_m: float, cone: float, near := 1.2) -> bool:
	var d := p - g
	var dist := d.length()
	if dist > range_m:
		return false
	if dist < near:
		return true
	var fwd := Vector2(sin(f), cos(f))
	return acos(clampf(fwd.dot(d / dist), -1.0, 1.0)) <= cone * 0.5


## Le point p est-il dans le dos de quelqu'un placé en v et tourné vers f ? Secteur arrière de `rear` radians (centré sur le dos).
static func from_behind(v: Vector2, f: float, p: Vector2, rear := deg_to_rad(140.0)) -> bool:
	var d := p - v
	if d.length() < 0.05:
		return false
	var back := -Vector2(sin(f), cos(f))
	return acos(clampf(back.dot(d.normalized()), -1.0, 1.0)) <= rear * 0.5


## Cap d'une victime qui regarde autour d'elle : balayage lent de ±sweep/2 autour de son cap de base (sinusoïde de période `period` s).
static func victim_heading(base: float, sweep: float, period: float, t: float, phase := 0.0) -> float:
	return wrapf(base + sweep * 0.5 * sin(TAU * t / maxf(period, 0.1) + phase), -PI, PI)


## Saut de la victime du tir de slip (m), `age` s après le tirage : un grand bond (≈ 1 m), puis des rebonds de plus en plus petits, puis un frémissement.
## Hauteur toujours bornée (jamais plus de 1,2 m) : elle saute haut, elle ne s'envole pas.
static func victim_hop(age: float) -> float:
	if age < 0.0:
		return 0.0
	var h := absf(sin(age * 5.0)) * 1.55 * exp(-age * 1.2) + 0.04 * absf(sin(age * 14.0))
	return minf(h, 1.2)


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


## Tous les lieux nommés de la mission (balises, objets, livraisons, décors, véhicule) pour la grande carte.
func map_places() -> Array:
	var out: Array = []
	var seen := {}
	_collect_places(gp, "", out, seen)
	return out


func _collect_places(node: Variant, label: String, out: Array, seen: Dictionary) -> void:
	if node is Dictionary:
		var d: Dictionary = node
		var lab := str(d.get("label", label)) if d.get("label") is String else label
		if d.has("poi") and d.has("off"):
			var xz := _xz(place_pos(d, false))
			var key := Vector2i(roundi(xz.x / 3.0), roundi(xz.y / 3.0))
			if not seen.has(key):
				seen[key] = true
				out.append({"label": lab, "icon": "", "pos": xz})
			return
		for k in d:
			if str(k) in ["pests", "guards", "allies", "lines", "intro", "done", "failed", "race", "medals", "spawn"]:
				continue
			_collect_places(d[k], lab, out, seen)
	elif node is Array:
		for v in node:
			_collect_places(v, label, out, seen)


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


## Place de la remorque de Marguerite : vers 10 m du garage côté voleurs, mais jamais dans une maison (sinon elle est invisible et
## inatteignable, la riposte impossible) : on essaie d'autres distances et d'autres angles jusqu'à trouver une emprise libre.
func _cow_spot(goal: Vector2, from: Vector2) -> Vector2:
	_ensure_nav()
	var base := (from - goal).normalized()
	for dist in [10.0, 8.0, 12.0, 6.0, 14.0]:
		for ang in [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.57, -1.57]:
			var c: Vector2 = goal + base.rotated(ang) * dist
			var ok := not _walls.blocked(c)
			for k in 8:
				ok = ok and not _walls.blocked(c + Vector2.from_angle(k * PI / 4.0) * 2.3)
			if ok:
				return c
	return goal + base * 10.0


## Marguerite dans l'axe de la route (m16) : sur la ligne centrale de la chaussée la plus proche du garage, remorque alignée sur la route,
## croupe tournée vers l'arrivée des voleurs. `[position, cap]`, ou `[]` si aucune route carrossable n'est à moins de 40 m.
func _cow_on_road(goal: Vector2, from: Vector2) -> Array:
	var w := get_parent()
	var b = w.get("builder") if w else null
	if b == null:
		return []
	var best := 40.0
	var res := []
	for r in b.road_lines:
		if not (str(r.kind) in ["primary", "secondary", "tertiary", "residential", "unclassified", "living_street"]) or float(r.width) < 4.0:
			continue
		var pts: PackedVector2Array = r.pts
		for i in range(pts.size() - 1):
			if pts[i].distance_to(pts[i + 1]) < 0.01:
				continue
			var c := Geometry2D.get_closest_point_to_segment(goal, pts[i], pts[i + 1])
			var d := c.distance_to(goal)
			if d < best:
				best = d
				var t := (pts[mini(i + 3, pts.size() - 1)] - pts[maxi(i - 2, 0)]).normalized()          # cap lissé sur quelques segments : la chaussée est dessinée par petits tronçons
				var yaw := atan2(t.x, t.y)
				if t.dot(from - c) > 0.0:
					yaw += PI          # la croupe (-Z du nœud) regarde du côté des voleurs
				res = [c, yaw]
	return res


func _add_cow() -> void:
	var c: Array = data.cow
	_add_ent("cow", Vector2(float(c[0]), float(c[1])), "Marguerite", "#f4f0e6")["f"] = float(c[2])


func _ent(id: int) -> Dictionary:
	for e in data.ents:
		if int(e.id) == id:
			return e
	return {}


func _first_ent(kind: String) -> Dictionary:
	for e in data.ents:
		if str(e.k) == kind:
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
	data = {"si": 0, "ents": [], "carry": {}, "count": 0, "need": 1, "t_left": 0.0, "t_total": 1.0, "used": 0.0, "timed": 0.0, "mist": 0, "alert": 0.0, "hits": 0, "leaks": 0,
		"goal": [], "beat": {}, "ammo": 0, "points_done": 0, "stage_text": "", "final": {}, "driver": 0,
		"flock": [], "flying": false, "fly_y": 0.0, "fly_face": 0.0, "salvos": 0, "melt": 0.0, "rivals": [], "place": 0, "lamps": []}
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
	_build_circuit()
	_build_vehicle()
	_make_flock()


## Circuit boueux d'une étape de course (`race.circuit`) : même maillage et mêmes collisions sur tous les pairs (la prédiction du tracteur côté client reste
## d'accord avec le serveur). Le sol des PNJ, des balises et des rivaux devient la surface de la piste (`ground_y`).
func _build_circuit() -> void:
	for st in _stages:
		var race: Dictionary = st.get("race", {})
		if race.has("circuit"):
			_mud = MudTrack.new()
			_mud.setup(race.route, race.circuit, _ground)
			get_parent().add_child(_mud)
			_mud.build()
			_laps = maxi(int(race.get("laps", 1)), 1)
			return


## Sol de la mission : le terrain de la ville, ou la surface du circuit boueux quand on est dessus.
var _places: Node = null


func ground_y(p: Vector3) -> float:
	var y := super(p)
	# Lieux de mission posés sur un socle (place en pente) : les PNJ marchent sur le socle, pas dans la terre en dessous.
	if _places == null or not is_instance_valid(_places):
		var city = get_parent().get("city") if get_parent() else null
		_places = city.get_node_or_null("LieuxDeMission") if city is Node else null
	if _places != null:
		y = maxf(y, CityBuilder.plinth_surface(_places, p.x, p.z))
	if _mud != null:
		var t := _mud.surface_y(p.x, p.z)
		if not is_nan(t):
			return maxf(y, t)
	return y


## Le véhicule de la mission (tracteur de la course) : même nom « Van » sur tous les pairs, le monde l'adopte comme véhicule du joueur.
func _build_vehicle() -> void:
	var vs: Dictionary = gp.get("vehicle", {})
	if vs.is_empty():
		return
	var v: Vehicle = SoapboxCar.new() if str(vs.get("kind", "")) == "caisse_savon" else TractorCar.new()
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
		_end_flight()
		return
	var idx := steps_order.find(s)
	if idx >= 0:
		_enter_stage(idx)


func _enter_stage(i: int) -> void:
	var st: Dictionary = _stages[i]
	if not bool(st.get("drive", false)):
		_eject_driver()
	elif bool(gp.get("vehicle", {}).get("auto_board", false)) and van != null and int(data.get("driver", 0)) == 0 and _leader() != null:
		_enter_vehicle(_leader().peer_id)          # caisse à savon (m25) : la poussée finie, le pilote saute dedans, elle part toute seule dans la pente
	if bool(data.flying) and not (str(st.kind) in ["takeoff", "bombing"]):
		_end_flight()
	data.si = i
	_make_rivals(st)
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
				var ne := _add_ent(str(it.get("k", "item")), xz, str(it.get("label", "")), str(it.get("col", "#e8a33c")), {"act": str(it.get("act", "")), "shp": str(it.get("shape", "")), "pose": str(it.get("pose", "")), "look": it.get("look", {}), "f": deg_to_rad(float(it.get("yaw", 0.0))),
				"guilty": bool(it.get("coupable", false)), "ok": str(it.get("ok", "")), "ko": str(it.get("ko", "")), "bark": str(it.get("bark", ""))})
				if st.kind == "stealth" and st.has("victims") and str(ne.k) == "npc":
					_victim_radar(ne, it, st.victims)
			data.need = int(st.get("need", items.size()))
			if st.has("deliver"):
				var dp := place_pos(st.deliver.at)
				data.goal = [dp.x, dp.z]
				_add_ent("goal", Vector2(dp.x, dp.z), str(st.deliver.get("label", "")), "#f7c734", {"shp": str(st.deliver.get("shape", ""))})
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
			if data.has("cow"):
				_add_cow()
			var beats := int(st.get("beats", 16))
			data.need = int(ceil(float(beats) * float(st.get("need_frac", 0.6))))
			data.beat = {"t": -float(st.get("lead", 2.5)), "n": 0, "hits": 0, "miss": 0, "k": beats}
			if st.has("at"):
				var rp := place_pos(st.at)
				data.goal = [rp.x, rp.z]
				data.beat["w"] = true               # le tempo ne démarre (ni le chrono) qu'une fois un joueur arrivé sur place
			if data.has("cow"):
				# Salve de Marguerite (m16) : on la tire depuis sa remorque ; la balise jaune se pose à côté d'elle, pas au garage.
				var c: Array = data.cow
				var side := Vector2(cos(float(c[2])), -sin(float(c[2])))
				var spot := Vector2(float(c[0]), float(c[1])) + side * 3.0
				data.goal = [spot.x, spot.y]
				data.beat["w"] = true
				_add_ent("goal", spot, "Marguerite : salve finale", "#f7c734")
		"defend":
			data.need = int(st.get("need", 8))
			var tp := place_pos(st.target)
			data.goal = [tp.x, tp.z]
			_add_ent("goal", Vector2(tp.x, tp.z), str(st.target.get("label", "")), "#f7c734")
			if bool(st.get("cow", false)):
				# Marguerite, sur sa remorque, à 10 m du garage côté cour des voleurs (là où le joueur monte la garde) : elle fait face aux arrivants.
				var from := _xz(place_pos((st.pests as Array)[0].from))
				var mid := _cow_spot(Vector2(tp.x, tp.z), from)
				data["cow"] = [mid.x, mid.y, atan2(from.x - mid.x, from.y - mid.y) + PI]          # la croupe face aux voleurs : c'est par là qu'elle tire
				var on_road := _cow_on_road(Vector2(tp.x, tp.z), from)
				if not on_road.is_empty():          # dans l'axe de la route, remorque dans le sens de la chaussée
					var rp: Vector2 = on_road[0]
					data["cow"] = [rp.x, rp.y, float(on_road[1])]
				data["tail_t"] = -99.0
				_add_cow()
		"chase":
			var rs: Array = st.get("runners", [])
			for r in rs:
				var xz2 := _xz(place_pos(r.at))
				_add_ent("runner", xz2, str(r.get("label", "")), str(r.get("col", "#d94f7a")))
			data.need = int(st.get("need", rs.size()))
		"takeoff":
			var tp := place_pos(st.at)
			data.goal = [tp.x, tp.z]
			data.need = 1
			_add_ent("goal", Vector2(tp.x, tp.z), str(st.get("label", "Piste d'envol")), "#f7c734")
		"bombing":
			var bt := place_pos(st.target.at)
			data.goal = [bt.x, bt.z]
			data.salvos = int(st.get("ammo", 6))
			data.need = int(st.get("need", 12))
			data.hits = 0
			_rt["cool"] = 0.0
			_add_ent("goal", Vector2(bt.x, bt.z), str(st.target.get("label", "Cible")), "#e84393")
		"shoot":
			var a := _xz(place_pos(st.path[0]))
			var b := _xz(place_pos(st.path[1]))
			_rt["path"] = [a] + _legs(a, b)
			_rt["s"] = 0.0
			var rn := _add_ent("runner", a, str(st.get("label", "")), str(st.get("col", "#3a6fd9")), {"shp": str(st.get("shape", ""))})
			_rt["runner"] = int(rn.id)
			var ap := place_pos(st.aim)
			data.goal = [ap.x, ap.z]
			if st.has("station"):
				# La fronde géante (soutien-gorge de la Cindy, élastiques, deux tilleuls) : il faut être à côté pour tirer, face au repère.
				var sp0 := _xz(place_pos(st.station))
				data["station"] = [sp0.x, sp0.y]
				var sl := _add_ent("sling", sp0, "La fronde", "#ff8fb1")
				sl["f"] = atan2(ap.x - sp0.x, ap.z - sp0.y)
				data["shot"] = {"n": 0, "t": -99.0, "hit": false, "x": ap.x, "z": ap.z}
			data.ammo = int(st.get("ammo", 8))
			data.need = int(st.get("need", 4))
	if st.has("pests"):
		for j in (st.pests as Array).size():
			_spawn_t[j] = float((st.pests[j] as Dictionary).get("first", (st.pests[j] as Dictionary).get("every", 10.0) * 0.5))
			if (st.pests[j] as Dictionary).has("prefill"):
				_prefill_crowd(j, st.pests[j])
	if st.has("intro_log"):
		_log(key_text(str(st.intro_log)))
	bark("%s_%s" % [dialogue_prefix(), str(st.id)])
	_mark()


func _goto_goal(st: Dictionary) -> void:
	var pts: Array = st.get("points", [])
	var i := int(data.points_done)
	# On ne retire que les balises : les poursuivants de l'étape (Titine en m19…) restent en jeu d'un point de passage à l'autre
	# (avant, tout était effacé : la vache disparaissait au premier point et, n'ayant qu'une apparition, ne revenait jamais).
	data.ents = (data.ents as Array).filter(func(e): return not (str(e.k) in ["goal", "next"]))
	if i < pts.size():
		var p := place_pos(pts[i].at, _mud == null)          # sur le circuit, la porte reste au milieu de la piste (le recalage cherche un sol de terrain nu)
		data.goal = [p.x, p.z]
		_add_ent("goal", Vector2(p.x, p.z), str(pts[i].get("label", "")), "#f7c734")
		if i + 1 < pts.size():           # le repère suivant, esquissé (comme dans les jeux de course) ; les repères passés ont disparu
			var q := place_pos(pts[i + 1].at, _mud == null)
			_add_ent("next", Vector2(q.x, q.z), "", "#f7c734")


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


## Tir de slip : chaque victime (`k = npc`) d'une étape `stealth` qui porte `victims` reçoit un cône de vision (son « radar ») et regarde autour d'elle.
## `victims` = {"range", "cone" (degrés), "sweep" (degrés), "period" (s), "rate" (alerte/s), "rear" (degrés du secteur arrière où l'on peut la saisir)} ;
## chaque victime peut surcharger ces valeurs et porter son cap de base `face` (degrés, 0 = +Z).
func _victim_radar(e: Dictionary, it: Dictionary, v: Dictionary) -> void:
	var n := int(_rt.size())
	var base := deg_to_rad(float(it.get("face", fmod(float(e.id) * 137.5, 360.0))))
	e["f"] = base
	e["range"] = float(it.get("range", v.get("range", 6.0)))
	e["cone"] = deg_to_rad(float(it.get("cone", v.get("cone", 80.0))))
	_rt[int(e.id)] = {"base": base, "sweep": deg_to_rad(float(it.get("sweep", v.get("sweep", 90.0)))),
		"period": float(it.get("period", v.get("period", 8.0))), "phase": float(n) * 1.7}


## Les victimes balaient du regard ; si l'une voit un joueur, l'alerte monte (moins vite qu'avec un témoin). Renvoie vrai si quelqu'un est vu.
func _tick_victims(st: Dictionary, delta: float) -> bool:
	var v: Dictionary = st.get("victims", {})
	if v.is_empty():
		return false
	var seen := false
	var rate := float(v.get("rate", 40.0))
	for e in data.ents:
		if str(e.k) != "npc" or not e.has("cone"):
			continue
		var rt: Dictionary = _rt.get(int(e.id), {})
		if str(e.st) != "on" or rt.is_empty():
			continue
		e.f = victim_heading(float(rt.base), float(rt.sweep), float(rt.period), float(data.used), float(rt.phase))
		for pl in _players():
			var pp := Vector2(pl.global_position.x, pl.global_position.z)
			if sees(_ent_xz(e), float(e.f), pp, float(e.range), float(e.cone), 0.0) and not _walls.crosses(_ent_xz(e), pp):
				data.alert = minf(float(data.alert) + rate * delta, 100.0)
				seen = true
	return seen


# --- Boucle serveur ---------------------------------------------------------------------------------------------------------------------------

func _server_tick(delta: float) -> void:
	if data.is_empty() or _stages.is_empty() or step in ["scene", "done", "failed"]:
		return
	var st := _stage()
	data.used = float(data.used) + delta
	if str(st.kind) != "rhythm" or st.has("time"):
		data.timed = float(data.get("timed", 0.0)) + delta      # temps qui compte pour la médaille : un rythme sans chrono a une durée fixe, il n'entre ni ici ni dans le budget
	if str(st.kind) == "rhythm" and bool((data.beat as Dictionary).get("w", false)):
		if _any_near(_goal_xz(), float(st.get("arrive", 14.0))):
			data.beat["w"] = false
			_log(str(st.get("start_log", "On y est : au rythme !")))
		_dirty = true
		return
	if float(data.t_total) > 0.0:
		data.t_left = float(data.t_left) - delta
		if float(data.t_left) <= 0.0:
			_stage_timeout(st)
			return
	if st.has("pests"):
		_tick_pests(st, delta)
	if step in ["done", "failed"]:
		return
	_tick_flock(delta)
	_tick_rivals(st, delta)
	_tick_hour()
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
			if st.has("flair"):
				_tick_flair(st, delta)
		"chase":
			_tick_chase(st, delta)
		"shoot":
			_tick_shoot(st, delta)
		"takeoff":
			_tick_takeoff(st)
		"bombing":
			_tick_bombing(st, delta)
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
	var last := int(data.points_done) >= (st.points as Array).size() - 1
	if last and has_lure():
		# Dernier point d'une étape « drapeau » (m19) : c'est la bête qu'il faut y ramener, pas le joueur.
		if _lure_near(_goal_xz(), LURE_HOME):
			_log("Titine est rentrée dans l'enclos !")
			for e in (data.ents as Array).duplicate():
				if str(e.k) == "pest":
					_remove_ent(int(e.id))
			data.points_done = int(data.points_done) + 1
			data.count = int(data.points_done)
			_stage_done()
		return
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
	var seen_any := _tick_victims(st, delta)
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


# --- Flair (m24) ----------------------------------------------------------------------------------------------------------------------------------
## Étape « defend » avec `flair` : {range, time, cone, label}. Plus d'alerte à la main : on repère un voleur qui a empoché (le camembert dépasse de son manteau),
## on le VISE (il est à moins de `range` m et devant la caméra, à `cone` degrés près), et sa jauge de flair se remplit en `time` s ; pleine, la gendarmerie l'arrête.
## Le flair retombe vite dès qu'on ne le vise plus. Les clients honnêtes n'ont pas de jauge : aucune erreur possible sur eux.
## Un compagnon IA (identifiant négatif) n'a pas de caméra : il n'a besoin que de la portée.

const FLAIR_DECAY := 0.9            # par seconde, quand le voleur n'est plus visé


## Le point `target` est-il visé depuis `from` par une caméra de cap `yaw` (avant = (−sin yaw, −cos yaw)) : à moins de `rng` m et à `cone_deg` degrés près ?
static func aims_at(from: Vector2, yaw: float, target: Vector2, rng: float, cone_deg: float) -> bool:
	var d := target - from
	if d.length() > rng:
		return false
	if d.length() < 0.6:
		return true
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	return rad_to_deg(absf(fwd.angle_to(d))) <= cone_deg


## Nouvelle valeur d'une jauge de flair après `dt` s : monte de dt/time si le voleur est visé, retombe sinon.
static func flair_step(value: float, aimed: bool, dt: float, time: float) -> float:
	if aimed:
		return minf(value + dt / maxf(time, 0.1), 1.0)
	return maxf(value - FLAIR_DECAY * dt, 0.0)


func _tick_flair(st: Dictionary, delta: float) -> void:
	var fl: Dictionary = st.flair
	var rng := float(fl.get("range", 6.0))
	var cone := float(fl.get("cone", 40.0))
	var time := float(fl.get("time", 1.6))
	var best := 0.0
	var caught := []
	for e in data.ents:
		if str(e.k) != "pest" or str(e.get("role", "")) != "thief" or not bool(e.get("loot", false)):
			continue
		var aimed := false
		for pl in _players():
			var pid := int((pl as Player).peer_id)
			var pos := Vector2(pl.global_position.x, pl.global_position.z)
			var yaw := float((pl as Player)._last_yaw)
			if aims_at(pos, yaw, _ent_xz(e), rng, cone if pid > 0 else 360.0):
				aimed = true
		var v := flair_step(float(e.get("flair", 0.0)), aimed, delta, time)
		e["flair"] = v
		best = maxf(best, v)
		if v >= 1.0:
			caught.append(int(e.id))
	data["flair"] = best
	for id in caught:
		var pe := _ent(id)
		if pe.is_empty():
			continue
		var sp: Dictionary = st.pests[int(pe.spec)]
		data.hits = int(data.hits) + 1
		_log(str(sp.get("repel_text", "%s est démasqué !" % str(pe.lab))))
		bark("%s_repel" % dialogue_prefix(), 8.0)
		_remove_ent(id)
		_mark()


# --- Foule d'un magasin (m24) -------------------------------------------------------------------------------------------------------------------
## Un PNJ gênant qui porte une `route` est un client : il fait ses courses (chemin `route`, jusqu'au rayon où il s'attarde `browse` s), puis
##   - role « honest » : passe par `via`, fait la queue à la caisse (`slots` : la place 0 est au comptoir, `queue` : le nom de la file), paie `pay` s,
##     puis sort par `leave` et `to` sans que rien ne se passe ;
##   - role « thief » : empoche (`loot` = vrai) au rayon, puis file à la sortie sans passer en caisse : arrivé à `to`, c'est un passage (effet du PNJ).
## Les clients honnêtes ne sont pas interactifs (ni alerte, ni erreur) ; seul un voleur qui a empoché se démasque au flair (voir `_tick_flair`).

const SHOP_BROWSE := 2.4
const SHOP_PAY := 2.6
const SHOP_ARRIVE := 0.7


## Rang dans la file d'un client dont le numéro d'arrivée est `qid`, parmi les clients qui attendent (`waiting` : leurs numéros) : 0 = au comptoir.
static func queue_pos(waiting: Array, qid: int) -> int:
	var n := 0
	for w in waiting:
		if int(w) < qid:
			n += 1
	return n


func _spawn_pest(j: int, sp: Dictionary, at: Vector2) -> Dictionary:
	var e := _add_ent("pest", at, str(sp.get("label", "")), str(sp.get("col", "#e8c820")), {"spec": j, "shp": str(sp.get("shape", ""))})
	if sp.has("route"):
		e["role"] = str(sp.get("role", "honest"))
		e["loot"] = false
		e["paid"] = false
	_rt[int(e.id)] = {"spawn": at, "spec": j}
	_rt["spawned_%d" % j] = _pest_spawned(j) + 1
	return e


## La foule déjà là quand l'étape commence : `prefill` = {"route": n} clients à mi-parcours, {"queue": n} clients déjà en file à la caisse.
func _prefill_crowd(j: int, sp: Dictionary) -> void:
	var pre: Dictionary = sp.prefill
	var route: Array = sp.get("route", [])
	for k in int(pre.get("route", 0)):
		var i := k % maxi(route.size(), 1)
		var e := _spawn_pest(j, sp, _place_xz(route[i]))
		_rt[int(e.id)]["ri"] = i
	var slots: Array = sp.get("slots", [])
	for k in int(pre.get("queue", 0)):
		var e2 := _spawn_pest(j, sp, _place_xz(slots[mini(k, slots.size() - 1)]))
		_enter_queue(e2)


func _enter_queue(e: Dictionary) -> void:
	_rt["qn"] = int(_rt.get("qn", 0)) + 1
	e["qid"] = int(_rt.qn)
	var rt: Dictionary = _rt[int(e.id)]
	rt["st"] = "queue"
	rt["pay"] = 0.0


## Un pas d'un client. Rend « leak » (un voleur sort avec son butin), « gone » (un client honnête est sorti) ou « » (il est toujours là).
func _tick_shopper(e: Dictionary, sp: Dictionary, delta: float) -> String:
	var id := int(e.id)
	var rt: Dictionary = _rt.get(id, {})
	_rt[id] = rt
	var role := str(sp.get("role", "honest"))
	var speed := float(sp.get("speed", 1.5))
	var p := _ent_xz(e)
	match str(rt.get("st", "route")):
		"route":
			var route: Array = sp.route
			var i := mini(int(rt.get("ri", 0)), route.size() - 1)
			var goal := _place_xz(route[i])
			if p.distance_to(goal) <= SHOP_ARRIVE:
				if i + 1 < route.size():
					rt["ri"] = i + 1
				else:
					rt["st"] = "browse"
					rt["t"] = float(sp.get("browse", SHOP_BROWSE))
			else:
				_walk(e, goal, speed, delta)
		"browse":
			rt["t"] = float(rt.t) - delta
			if float(rt.t) <= 0.0:
				if role == "thief":
					e["loot"] = true          # il glisse l'article dans sa manche : on peut l'alerter
					if sp.has("loot_hint") and not _rt.has("hint_done"):
						_rt["hint_done"] = true
						_log(str(sp.loot_hint))          # la première fois, on dit clairement quoi faire
					rt["st"] = "exit"
				else:
					rt["st"] = "via"
					rt["vi"] = 0
		"via":
			var via: Array = sp.get("via", [])
			var vi := int(rt.get("vi", 0))
			if vi >= via.size():
				_enter_queue(e)
			else:
				var vg := _place_xz(via[vi])
				if p.distance_to(vg) <= SHOP_ARRIVE:
					rt["vi"] = vi + 1
				else:
					_walk(e, vg, speed, delta)
		"queue":
			var waiting := []
			for o in data.ents:
				if str(o.k) == "pest" and o.has("qid") and not bool(o.get("paid", false)) and str((_pest_spec(o)).get("queue", "")) == str(sp.get("queue", "")):
					waiting.append(int(o.qid))
			var idx := queue_pos(waiting, int(e.qid))
			var slots: Array = sp.slots
			var spot := _place_xz(slots[mini(idx, slots.size() - 1)])
			if p.distance_to(spot) > 0.3:
				_walk(e, spot, speed, delta)
			elif idx == 0:
				e["f"] = atan2(_place_xz(sp.get("counter", slots[0])).x - p.x, _place_xz(sp.get("counter", slots[0])).y - p.y)
				rt["pay"] = float(rt.get("pay", 0.0)) + delta
				if float(rt.pay) >= float(sp.get("pay", SHOP_PAY)):
					e["paid"] = true          # le sac remplace le panier
					rt["st"] = "exit"
					rt["li"] = 0
		"exit":
			var leave: Array = sp.get("leave", [])
			var li := int(rt.get("li", 0))
			if li < leave.size():
				var lg := _place_xz(leave[li])
				if p.distance_to(lg) <= SHOP_ARRIVE:
					rt["li"] = li + 1
				else:
					_walk(e, lg, speed, delta)
				return ""
			var out := _place_xz(sp.to)
			if p.distance_to(out) <= float(sp.get("touch", 1.4)):
				return "leak" if role == "thief" else "gone"
			_walk(e, out, speed, delta)
	return ""


func _pest_spec(e: Dictionary) -> Dictionary:
	var specs: Array = _stage().get("pests", [])
	var j := int(e.get("spec", -1))
	return specs[j] if j >= 0 and j < specs.size() else {}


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
			_spawn_pest(j, sp, _xz(place_pos(sp.from, false)))
	var gone := []
	for e in data.ents:
		if str(e.k) != "pest":
			continue
		var sp2: Dictionary = specs[int(e.spec)]
		if bool(sp2.get("lure", false)):
			_tick_lure(e, sp2, delta)
			continue
		if sp2.has("route"):
			var verdict := _tick_shopper(e, sp2, delta)
			if verdict == "leak":
				gone.append(int(e.id))
				_pest_effect(sp2, e)
			elif verdict == "gone":
				gone.append(int(e.id))
			continue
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
			if to_player and bool(sp2.get("only_carrying", false)) and not (data.carry as Dictionary).has(int((near.node as Player).peer_id)):
				_log(str(sp2.get("empty_text", "%s repart bredouille." % str(e.lab))))          # rien à chiper : pas de faute (l'espion de m10 ne goûte que ce qu'on porte)
				continue
			_pest_effect(sp2, e)
			continue
		_walk(e, goal, float(sp2.get("speed", 2.0)), delta)
	for id in gone:
		_remove_ent(id)
	_tick_fleeing(delta)


## Touches citées dans un texte de mission : « {wave} » devient la touche (remappable) qui brandit le drapeau.
static func key_text(t: String) -> String:
	var out := t.replace("{wave}", Bindings.key_text(Bindings.key_of("wave_flag")))
	return out


## Bête attirée par le drapeau rouge (m19, Titine). Sans drapeau, elle flâne vers le joueur le plus proche. Brandir le drapeau à moins de
## LURE_REACH m d'elle (pas besoin de la voir) la verrouille sur le porteur : elle le poursuit à LURE_SPEED (un peu plus que le trot du
## joueur, un peu moins que son sprint : il faut fuir en courant, elle rattrape celui qui traîne) tant qu'il reste à moins de LURE_LOSE m.
## Si elle le touche : faute, courte pause, puis elle reprend la poursuite. Rebrandir relance une poursuite perdue.
const LURE_REACH := 45.0
const LURE_LOSE := 60.0
const LURE_SPEED := 7.0
const LURE_WANDER := 1.6
const LURE_STUN := 2.0
const LURE_HOME := 8.0               # m : Titine est « rentrée » quand elle passe à moins de ça du dernier point (l'enclos)
func _tick_lure(e: Dictionary, sp: Dictionary, delta: float) -> void:
	var rt: Dictionary = _rt.get(int(e.id), {})
	_rt[int(e.id)] = rt
	if float(rt.get("stun", 0.0)) > 0.0:
		rt["stun"] = float(rt.stun) - delta
		return
	var p := _ent_xz(e)
	_ensure_nav()
	var target: Node3D = actor(int(e.get("lock", 0))) if int(e.get("lock", 0)) != 0 else null
	if target != null and Vector2(target.global_position.x, target.global_position.z).distance_to(p) > LURE_LOSE:
		target = null
		_log("Titine a perdu le drapeau de vue : brandissez-le de nouveau, plus près d'elle.")
	_lure_face(rt, target)
	if target == null:
		# Pas (ou plus) attirée : elle reste où elle est et broute sur place, à petits pas autour de ce point. Pas de retour au départ.
		e["lock"] = 0
		e["ch"] = false
		if not rt.has("home"):
			rt["home"] = p
		rt["graze_t"] = float(rt.get("graze_t", 0.0)) - delta
		if float(rt.graze_t) <= 0.0:
			rt["graze_t"] = randf_range(3.0, 6.0)
			rt["graze"] = (rt.home as Vector2) + Vector2.from_angle(randf() * TAU) * randf_range(0.5, 3.0)
		_moo_tick(e, rt, delta)
		var gz: Vector2 = rt.get("graze", p)
		if p.distance_to(gz) > 0.3:
			var np := p.move_toward(gz, LURE_WANDER * 0.6 * delta)
			if not _walls.blocked(np):
				e["f"] = atan2(gz.x - p.x, gz.y - p.y)
				e.x = np.x
				e.z = np.y
		return
	rt.erase("home")          # attirée : quand elle sera semée, elle broutera là où elle s'arrête
	var charging := true
	e["ch"] = charging
	_moo_tick(e, rt, delta)
	var goal := Vector2(target.global_position.x, target.global_position.z)
	_ensure_nav()
	if p.distance_to(goal) <= float(sp.get("touch", 1.8)) and not _walls.crosses(p, goal):
		_pest_effect(sp, e)
		rt["stun"] = LURE_STUN          # elle s'ébroue un instant, puis repart sur le même porteur
		return
	if charging and p.distance_to(goal) < 8.0 and not _walls.crosses(p, goal):
		# Dernière ligne droite : plus de détour par les rues, elle fonce droit sur le porteur (sinon elle le suivait à 3 m sans jamais le toucher).
		var np := p.move_toward(goal, LURE_SPEED * delta)
		e["f"] = atan2(goal.x - p.x, goal.y - p.y)
		e.x = np.x
		e.z = np.y
		return
	# Élastique : distancée, elle accélère (jusqu'à LURE_SPEED + 2,5 m/s au-delà de 30 m) pour suivre un porteur qui sprinte et ne pas
	# le perdre au premier virage ; de près, elle reste juste sous le sprint (on la garde derrière soi en courant, elle rattrape qui traîne).
	var spd := LURE_SPEED + clampf((p.distance_to(goal) - 20.0) / 10.0, 0.0, 1.0) * 2.5
	_walk(e, goal, spd, delta)


## Un « meuh » de temps en temps (4 à 8 s), joué chez tous les pairs (_refresh_visuals).
func _moo_tick(e: Dictionary, rt: Dictionary, delta: float) -> void:
	rt["moo_t"] = float(rt.get("moo_t", randf_range(2.0, 4.0))) - delta
	if float(rt.moo_t) <= 0.0:
		rt["moo_t"] = randf_range(4.0, 8.0)
		e["moo"] = int(e.get("moo", 0)) + 1


## La bête attirée (m19) est-elle à moins de `r` m de ce point ?
func _lure_near(xz: Vector2, r: float) -> bool:
	for e in data.ents:
		if str(e.k) == "pest" and _ent_xz(e).distance_to(xz) <= r:
			return true
	return false


## Touche « brandir le drapeau » (m19) : le serveur retient qui l'a agité et quand ; la bête attirée fonce sur lui.
func request_wave() -> void:
	if is_server():
		_wave(multiplayer.get_unique_id())
	else:
		_request_wave.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _request_wave() -> void:
	if is_server():
		_wave(multiplayer.get_remote_sender_id())


func has_lure() -> bool:
	if data.is_empty() or _stages.is_empty():
		return false
	for sp in _stage().get("pests", []):
		if bool(sp.get("lure", false)):
			return true
	return false


## Gégé (ou qui brandit le drapeau) a Titine aux trousses : visage de panique tant qu'elle le suit, retour à la normale quand elle le perd.
func _lure_face(rt: Dictionary, target: Node3D) -> void:
	var prev = rt.get("scared_node")
	if prev != null and prev != target and is_instance_valid(prev) and prev.get("model") is CharacterModel:
		(prev.get("model") as CharacterModel).expression_manual = ""
	rt["scared_node"] = target
	if target != null and target.get("model") is CharacterModel:
		(target.get("model") as CharacterModel).expression_manual = "panique"


func _wave(peer: int) -> void:
	var who := actor(peer)
	if not has_lure() or who == null:
		return
	data["wave"] = {"peer": peer, "t": float(data.used)}
	var locked := false
	for e in data.ents:
		if str(e.k) == "pest" and _ent_xz(e).distance_to(Vector2(who.global_position.x, who.global_position.z)) <= LURE_REACH:
			if int(e.get("lock", 0)) != peer:
				e["mc"] = int(e.get("mc", 0)) + 1          # meuglement de charge (joué chez tous les pairs)
				var rt: Dictionary = _rt.get(int(e.id), {})
				rt["moo_t"] = randf_range(4.0, 8.0)          # pas de « meuh » ordinaire juste par-dessus
				_rt[int(e.id)] = rt
			e["lock"] = peer
			locked = true
	if float(data.used) - float(data.get("wave_log", -99.0)) > 6.0:
		data["wave_log"] = float(data.used)
		_log("%s brandit le drapeau rouge : Titine charge, fuyez !" % actor_name(peer) if locked else "Titine est trop loin pour voir le drapeau : approchez-vous (moins de %d m)." % int(LURE_REACH))
	_mark()


## Meuglements de Titine (m19) : compteurs répliqués `mc` (charge) et `moo` (de temps en temps) ; chaque pair joue le son quand ils changent.
func _moo_sounds(e: Dictionary, n: Node3D) -> void:
	var sfx := get_node_or_null("/root/Sfx")
	for key in ["mc", "moo"]:
		var v := int(e.get(key, 0))
		var seen := int(n.get_meta(key, 0))
		if v != seen:
			n.set_meta(key, v)
			if sfx and seen != 0 or (sfx and v > 0 and not n.has_meta("born_" + key)):
				sfx.play_at("moo_charge" if key == "mc" else "moo", n.global_position + Vector3(0, 1.5, 0))
		n.set_meta("born_" + key, true)


## Drapeau rouge dans la main des joueurs pendant une étape « drapeau » ; il s'agite quand on le brandit.
func _refresh_flags() -> void:
	var on := has_lure()
	var wave: Dictionary = data.get("wave", {}) if not data.is_empty() else {}
	for pl in _players():
		var f := (pl as Node3D).get_node_or_null("DrapeauRouge") as Node3D
		if f == null:
			if not on:
				continue
			var k := PropKit.new()
			k.add_cyl(0.025, 0.025, 1.6, Vector3(0, 0.8, 0), Color(0.45, 0.3, 0.18), Vector3.ZERO, 6)
			k.add_box(Vector3(0.03, 0.5, 0.75), Vector3(0, 1.35, 0.38), Color(0.85, 0.1, 0.08))
			f = k.build()
			f.name = "DrapeauRouge"
			f.position = Vector3(0.35, 0.6, 0)
			(pl as Node3D).add_child(f)
		f.visible = on
		var waving := on and not wave.is_empty() and int(wave.peer) == int(pl.get("peer_id")) and float(data.used) - float(wave.t) < 1.5
		f.rotation.x = sin(Time.get_ticks_msec() * 0.02) * 0.9 if waving else 0.0
		f.rotation.z = -0.5 if waving else 0.0


## Voleurs gazés par Marguerite (m16) : ils courent jusqu'à la cour de Dylan, puis disparaissent (ou au bout de 40 s s'ils sont coincés).
const FLEE_SPEED := 4.5
const FLEE_TO := {"poi": "cour_dylan"}
func _tick_fleeing(delta: float) -> void:
	var done := []
	for e in data.ents:
		if str(e.k) != "flee":
			continue
		var rt: Dictionary = _rt.get(int(e.id), {"t": 0.0})
		rt["t"] = float(rt.get("t", 0.0)) + delta
		_rt[int(e.id)] = rt
		var goal := _place_xz(FLEE_TO)
		if _ent_xz(e).distance_to(goal) < 3.0 or float(rt.t) > 40.0:
			done.append(int(e.id))
			continue
		_walk(e, goal, FLEE_SPEED, delta)
		_rt[int(e.id)]["t"] = rt.t
	for id in done:
		_remove_ent(id)


# --- Vol, formation, largage et poules alliées (mission 30) ----------------------------------------------------------------------------------

## Les oies de la formation : au sol elles suivent le chef (premier joueur humain), en vol elles se rangent en V derrière lui. Positions calculées par le serveur et répliquées (`data.flock`).
func _make_flock() -> void:
	var fl: Dictionary = gp.get("flock", {})
	if fl.is_empty():
		return
	var c := _xz(place_pos(fl.at, false))
	for i in int(fl.get("n", 9)):
		var a := float(i) * 2.399963
		var r := 2.0 + 1.1 * sqrt(float(i))
		var px := c.x + cos(a) * r
		var pz := c.y + sin(a) * r
		(data.flock as Array).append({"id": 1000 + i, "x": px, "z": pz, "y": ground_y(Vector3(px, 0.0, pz)), "f": 0.0, "v": i % 3})


func _leader() -> Player:
	var best: Player = null
	for pl in _players():
		if not (pl as Player).is_ai and (best == null or (pl as Player).peer_id < best.peer_id):
			best = pl
	return best


func _tick_flock(delta: float) -> void:
	var flock: Array = data.flock
	var leader := _leader()
	if flock.is_empty() or leader == null:
		return
	_ensure_nav()
	var lp := Vector2(leader.global_position.x, leader.global_position.z)
	var fwd := Vector2(-sin(leader.facing), -cos(leader.facing))
	var right := Vector2(-fwd.y, fwd.x)
	var flying := bool(data.flying)
	for i in flock.size():
		var g: Dictionary = flock[i]
		var p := Vector2(float(g.x), float(g.z))
		var target: Vector2
		var ty: float
		if flying:
			var row := floorf(float(i) * 0.5) + 1.0
			var side := -1.0 if i % 2 == 0 else 1.0
			target = lp - fwd * row * 3.2 + right * side * row * 2.6                      # formation en V, le chef à la pointe
			ty = float(data.fly_y) + 0.35 * sin(float(data.used) * 1.7 + float(i))
		else:
			target = lp - fwd * (2.6 + 1.3 * floorf(float(i) / 3.0)) + right * (float(i % 3) - 1.0) * 1.7
			ty = NAN                     # au sol : la hauteur du relief là où l'oie se trouve (voir plus bas), pas celle du point visé
		var d := target - p
		var step_len := minf(d.length(), (15.0 if flying else 3.8) * delta)
		var np := p
		if d.length() > 0.05:
			np = p + d.normalized() * step_len if flying else _walls.step(p, d, step_len)
		g.x = np.x
		g.z = np.y
		if is_nan(ty):                   # (avant : la hauteur du point visé ; une oie bloquée en contrebas du chef flottait jusqu'à 2 m au-dessus de l'herbe)
			ty = ground_y(Vector3(np.x, 0.0, np.y))
		g.y = move_toward(float(g.y), ty, (7.0 if flying else 9.0) * delta)
		if flying:
			g.f = atan2(fwd.x, fwd.y)
		elif (np - p).length() > 0.5 * delta:
			g.f = atan2(np.x - p.x, np.y - p.y)      # au sol, l'oie regarde où elle va réellement (jamais de pas de côté) ; à l'arrêt (< 0,5 m/s) elle garde son cap


# --- Course de tracteurs (mission 11) ---------------------------------------------------------------------------------------------------------

## Heure du jour imposée par la mission (`gameplay.hour` : de `from` à `to` en `span` s de jeu) : la nuit peut tomber pendant la mission.
func _tick_hour() -> void:
	if not gp.has("hour"):
		return
	var dn = get_parent().get("day_night")
	if dn == null:
		return
	var h: Dictionary = gp.hour
	dn.running = false
	dn.hour = fposmod(lerpf(float(h.get("from", 12.0)), float(h.get("to", 12.0)), clampf(float(data.used) / maxf(float(h.get("span", 300.0)), 1.0), 0.0, 1.0)), 24.0)


## Rivaux de l'étape (`race: {route, rivals}`) : des tracteurs qui suivent le même parcours que le joueur, partent quand quelqu'un monte dans le tracteur,
## et dont le rang décide de la médaille. Positions calculées par le serveur et répliquées (`data.rivals`), comme la formation d'oies.
func _make_rivals(st: Dictionary) -> void:
	data.rivals = []
	data.place = 0
	_race_pts = PackedVector2Array()
	if not st.has("race"):
		return
	var race: Dictionary = st.race
	for p in race.get("route", []):
		_race_pts.append(Vector2(float(p[0]), float(p[1])))
	_race_len = 0.0
	for i in range(_race_pts.size() - 1):
		_race_len += _race_pts[i].distance_to(_race_pts[i + 1])
	if _mud != null and race.has("circuit"):
		if _race_pts.size() > 2:
			_race_pts.append(_race_pts[0])           # boucle fermée (vues, carte)
		_race_len = _mud.length * float(_laps)    # les rivaux font les tours complets ; l'arrivée est la ligne de départ
	var j := 0
	for r in race.get("rivals", []):
		(data.rivals as Array).append({"id": 2000 + j, "lab": str(r.get("label", "Rival")), "col": str(r.get("col", "#2e86c1")), "v": float(r.get("speed", 3.4)),
			"s": float(r.get("s0", 0.0)), "lat": float(r.get("lat", 0.0)), "lg": float(r.get("lat", 0.0)), "bl": 0.0, "x": 0.0, "z": 0.0, "f": 0.0, "done": false,
			"stall_at": float(r.get("stall_at", 2.0)), "stall": float(r.get("stall", 0.0)), "stalled": 0.0, "done_t": 0.0, "gone": false})
		j += 1
	data["race_go"] = false
	data["race_t"] = 0.0
	_rival_place_all(0.0)


func _rival_place_all(_delta: float) -> void:
	for r in data.rivals:
		if _mud != null:
			var q := _mud.xz_at(float(r.s), float(r.lat))
			var dd := _mud.dir_at(float(r.s))
			r.x = q.x
			r.z = q.y
			r.f = atan2(dd.x, dd.y)
			continue
		var sm := AmbientLife.sample(_race_pts, float(r.s))
		var pos: Vector2 = sm[0]
		var dir: Vector2 = sm[1]
		var normal := Vector2(-dir.y, dir.x)
		pos += normal * float(r.lat)
		r.x = pos.x
		r.z = pos.y
		r.f = atan2(dir.x, dir.y)


func _tick_rivals(st: Dictionary, delta: float) -> void:
	var rivals: Array = data.rivals
	if rivals.is_empty() or not st.has("race"):
		return
	if int(data.driver) != 0 or bool(data.get("race_go", false)):
		data["race_go"] = true            # le départ est donné dès que quelqu'un monte dans le tracteur
		data["race_t"] = float(data.get("race_t", 0.0)) + delta
	else:
		return
	for r in rivals:
		if bool(r.done):
			r.done_t = float(r.done_t) + delta
			if _mud != null:
				r.s = float(r.s) + _rival_on_circuit(r, 2.5, delta) * delta      # tour d'honneur au pas : il dégage la ligne sans disparaître (ni traverser personne)
				continue
			if float(r.done_t) > 3.0 and not bool(r.gone):
				r.gone = true               # le rival quitte la piste après la ligne : il ne doit pas barrer l'arrivée aux suivants
			continue
		var v := float(r.v)
		var frac := float(r.s) / maxf(_race_len, 1.0)
		if float(r.stall) > 0.0 and frac >= float(r.stall_at) and float(r.stalled) < float(r.stall):
			r.stalled = float(r.stalled) + delta          # le turbo à purin cale : le tracteur s'arrête un moment (clin d'œil de la mission)
			continue
		v *= 1.0 + 0.08 * sin(float(data.used) * 0.7 + float(r.id))
		v *= clampf(float(data.get("race_t", 0.0)) / 3.0, 0.2, 1.0)      # démarrage progressif
		if _mud != null:
			v = _rival_on_circuit(r, v, delta)
		r.s = minf(float(r.s) + v * delta, _race_len)
		if float(r.s) >= _race_len:
			r.done = true
			_log("%s a franchi la ligne !" % str(r.lab))
	_rival_place_all(delta)
	var place := _race_place()
	if place != int(data.place):
		data.place = place
		_dirty = true
	_dirty = true


## Rang du joueur : 1 + le nombre de rivaux plus avancés sur le parcours (ou déjà arrivés).
func _race_place() -> int:
	var rivals: Array = data.rivals
	if rivals.is_empty() or _race_pts.size() < 2:
		return 0
	var mine := 0.0
	var drv := _driver_node()
	if drv != null and _mud != null:
		mine = _circuit_progress(drv.global_position)
	elif drv != null:
		mine = AmbientLife.nearest_s(_race_pts, Vector2(drv.global_position.x, drv.global_position.z)).x
	if int(data.points_done) >= (_stage().get("points", []) as Array).size():
		mine = _race_len
	var ahead := 0
	for r in rivals:
		if bool(r.done) or float(r.s) > mine + 1.5:
			ahead += 1
	return 1 + ahead


## Rival sur le circuit boueux : il ralentit dans la boue et les flaques, ne traverse jamais un tracteur ni un joueur à pied qui le précède dans son couloir
## (il freine pour rester à distance), et, bloqué plus d'une seconde, se déporte vers un couloir libre. Rend la vitesse permise ce tic.
func _rival_on_circuit(r: Dictionary, v: float, delta: float) -> float:
	var s := float(r.s)
	var lat := float(r.lat)
	v *= _mud.speed_factor_sl(s, lat)
	var obstacles := _circuit_obstacles(int(r.id))
	var gap := INF
	for o in obstacles:
		var ds := _mud.delta_s(s, float(o.s))
		if ds > 0.0 and ds < 9.0 and absf(float(o.lat) - lat) < float(o.w):
			gap = minf(gap, ds - float(o.len))
	if gap < INF:
		v = minf(v, maxf(gap - 0.6, 0.0) * 1.8)          # garde 60 cm, s'arrête net s'il le faut
	if gap < 2.5:
		r.bl = float(r.bl) + delta
	else:
		r.bl = maxf(float(r.bl) - delta * 0.5, 0.0)
	if float(r.bl) > 1.0 and absf(float(r.lg) - lat) < 0.2:
		for cand in [lat + 2.8, lat - 2.8]:
			if absf(cand) > _mud.hw - 1.4:
				continue
			var free := true
			for o in obstacles:
				if absf(_mud.delta_s(s, float(o.s))) < 5.5 and absf(float(o.lat) - cand) < float(o.w):
					free = false
			if free:
				r.lg = cand
				r.bl = 0.0
				break
	if absf(float(r.lg) - lat) > 0.01:
		var step := 1.4 * delta
		var nl := move_toward(lat, float(r.lg), step)
		var blocked_side := false
		for o in obstacles:
			if absf(_mud.delta_s(s, float(o.s))) < 4.2 and absf(float(o.lat) - nl) < float(o.w) and absf(float(o.lat) - lat) >= float(o.w):
				blocked_side = true
		if not blocked_side:
			r.lat = nl
		else:
			r.lg = lat                                    # quelqu'un arrive à côté : il reste dans son couloir
	return v


## Ce qui occupe la piste pour un rival : {s, lat, w (demi-écart latéral minimal), len (distance minimale le long de la piste)}.
func _circuit_obstacles(self_id: int) -> Array:
	var out := []
	for o in data.rivals:
		if int(o.id) == self_id or bool(o.get("gone", false)):
			continue
		out.append({"s": _mud.wrap_s(float(o.s)), "lat": float(o.lat), "w": 2.5, "len": 3.7})
	if van != null:
		var sl := _mud.locate(van.global_position.x, van.global_position.z)
		if sl.y != INF:
			out.append({"s": sl.x, "lat": sl.y, "w": 2.6, "len": 3.8})
	for pl in _players():
		if int(data.get("driver", 0)) == int((pl as Player).peer_id):
			continue
		var sp := _mud.locate(pl.global_position.x, pl.global_position.z)
		if sp.y != INF:
			out.append({"s": sp.x, "lat": sp.y, "w": 1.6, "len": 2.4})
	return out


## Progression du pilote sur la course en tours : tour en cours (d'après les portes franchies, 4 par tour) + abscisse sur la boucle.
func _circuit_progress(p: Vector3) -> float:
	var sl := _mud.locate(p.x, p.z)
	var on := sl.x if sl.y != INF else 0.0
	var pts: Array = _stage().get("points", [])
	var per := maxi(pts.size() / maxi(_laps, 1), 1)
	var pd := int(data.points_done)
	var lap := pd / per
	var k := pd % per
	if k == 0 and on > _mud.length * 0.75:
		on -= _mud.length                                 # juste derrière la ligne : pas encore parti
	elif k == per - 1 and on < _mud.length * 0.25:
		on += _mud.length                                 # la ligne est passée mais la porte pas encore validée
	return float(lap) * _mud.length + on


## Rival sur la boue : assiette posée sur la piste (tangage, roulis), éclaboussures selon sa vitesse.
func _rival_on_mud(n: Node3D, r: Dictionary, delta: float) -> void:
	var s := _mud.wrap_s(float(r.s))
	var lat := float(r.lat)
	var front := _mud.height_at_sl(s + 1.4, lat)
	var back := _mud.height_at_sl(s - 1.4, lat)
	var left := _mud.height_at_sl(s, lat - 1.0)
	var right := _mud.height_at_sl(s, lat + 1.0)
	var k := 1.0 if delta <= 0.0 else minf(delta * 8.0, 1.0)
	n.rotation.x = lerp_angle(n.rotation.x, atan2(front - back, 2.8), k)          # l'avant (-Z) monte quand la piste monte
	n.rotation.z = lerp_angle(n.rotation.z, atan2(right - left, 2.0), k)           # +X = côté +lat
	var id := int(r.id)
	var last: Vector3 = _rival_last.get(id, n.position)
	var spd := 0.0 if delta <= 0.0 else Vector2(n.position.x - last.x, n.position.z - last.z).length() / delta
	_rival_last[id] = n.position
	var wet := _mud.puddle_index(s, lat) >= 0
	for fx in n.get_meta("splash", []):
		(fx as MudSplashFx).set_level(clampf(spd / 6.0, 0.0, 1.0), wet)


func _driver_node() -> Node3D:
	if int(data.driver) != 0 and _players_root != null:
		var n := _players_root.get_node_or_null(str(int(data.driver)))
		if n != null:
			return n
	return van


func _refresh_rivals(delta: float) -> void:
	var seen := {}
	for r in data.get("rivals", []):
		var id := int(r.id)
		seen[id] = true
		var n: Node3D = _rival_nodes.get(id)
		var target := Vector3(float(r.x), ground_y(Vector3(float(r.x), 0.0, float(r.z))), float(r.z))
		if n == null:
			n = _make_rival_node(r)
			n.position = target
			_ents_root.add_child(n)
			_rival_nodes[id] = n
		var k := 1.0 if delta <= 0.0 else minf(delta * 10.0, 1.0)
		n.position = n.position.lerp(target, k) if n.position.distance_to(target) < 20.0 else target
		n.rotation.y = lerp_angle(n.rotation.y, float(r.f) + PI, k)        # le tracteur a l'avant en -Z
		if _mud != null:
			_rival_on_mud(n, r, delta)
		n.visible = not bool(r.get("gone", false))
		if n is AnimatableBody3D:
			(n as AnimatableBody3D).collision_layer = 0 if bool(r.get("gone", false)) else 1
	for id in _rival_nodes.keys():
		if not seen.has(id):
			(_rival_nodes[id] as Node3D).queue_free()
			_rival_nodes.erase(id)


## Tracteur rival : même carrosserie que celui du joueur (sans physique de véhicule), fanion et nom à la couleur du pilote. Sur le serveur le nœud est un corps cinématique
## (le tracteur du joueur le heurte au lieu de le traverser).
func _make_rival_node(r: Dictionary) -> Node3D:
	var root: Node3D = AnimatableBody3D.new() if (is_server() or _mud != null) else Node3D.new()      # le nœud lui-même est le corps cinématique (un corps enfant ne suivrait pas) ; sur le circuit, aussi chez les clients : leur tracteur prédit bute sur les rivaux comme sur le serveur
	root.name = "Rival_%d" % int(r.id)
	var tc := TractorCar.new()
	tc._build_visual()
	var vis: Node3D = tc.visual
	tc.remove_child(vis)
	tc.free()
	root.add_child(vis)
	var col := Color.html(str(r.col))
	var kit := PropKit.new()
	kit.add_box(Vector3(1.5, 0.12, 1.6), Vector3(0, 2.68, 0.6), col)                      # toit de la couleur du pilote
	kit.add_box(Vector3(0.04, 0.9, 0.04), Vector3(0, 3.1, 0.2), Color(0.2, 0.2, 0.22))
	kit.add_box(Vector3(0.5, 0.32, 0.03), Vector3(0.27, 3.4, 0.2), col)                     # fanion
	root.add_child(kit.build())
	if _mud != null:
		root.set_meta("splash", MudSplashFx.attach_wheels(vis, Vector3(1.05, 0.15, 0.95)))
	if root is AnimatableBody3D:
		(root as AnimatableBody3D).sync_to_physics = false      # déplacé à chaque image par `_refresh_rivals` (synchroniser avec la physique figeait la collision au point de départ)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.3, 1.7, 3.6)
		cs.shape = box
		cs.position = Vector3(0, 0.95, 0)
		root.add_child(cs)
	return root


# --- Lanternes allumées (mission 13) ---------------------------------------------------------------------------------------------------------

## Une lanterne allumée par entrée de `data.lamps` : verre chaud, lumière qui monte en deux temps (éclair d'allumage puis flamme qui vacille) et gerbe d'étincelles.
func _refresh_lamps(_delta: float) -> void:
	var now := float(data.get("used", 0.0))
	for l in data.get("lamps", []):
		var id := int(l.id)
		var n: Node3D = _lamp_nodes.get(id)
		if n == null:
			n = Node3D.new()
			n.name = "Lanterne_%d" % id
			n.position = Vector3(float(l.x), ground_y(Vector3(float(l.x), 0.0, float(l.z))), float(l.z))
			var lv := PropKit.lantern(true).build()
			lv.scale = Vector3.ONE * 1.6
			n.add_child(lv)
			var light := OmniLight3D.new()
			light.name = "Lumiere"
			light.position = Vector3(0, 2.5, 0)          # à hauteur du verre (la lanterne mesure ~2,6 m) : elle éclaire le sol tout autour
			light.light_color = Color(1.0, 0.78, 0.42)
			light.omni_range = 34.0                      # lanternes dans les champs, loin des maisons : elles doivent vraiment éclairer la nuit
			light.omni_attenuation = 1.1
			light.shadow_enabled = false
			light.light_energy = 0.0
			n.add_child(light)
			var halo := MeshInstance3D.new()             # halo chaud autour du verre, visible de loin
			halo.name = "Halo"
			var hs := SphereMesh.new()
			hs.radius = 1.4          # assez gros pour se voir du sommet de la colline, à 60 m
			hs.height = 2.8
			var hm := StandardMaterial3D.new()
			hm.albedo_color = Color(1.0, 0.8, 0.42, 0.3)
			hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			hm.cull_mode = BaseMaterial3D.CULL_DISABLED
			hs.material = hm
			halo.mesh = hs
			halo.position = Vector3(0, 2.45, 0)
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(halo)
			var sparks := CPUParticles3D.new()               # étincelles de l'allumage
			sparks.name = "Etincelles"
			sparks.position = Vector3(0, 1.55, 0)
			sparks.one_shot = true
			sparks.amount = 16
			sparks.lifetime = 1.1
			sparks.explosiveness = 0.9
			sparks.direction = Vector3.UP
			sparks.spread = 70.0
			sparks.initial_velocity_min = 1.0
			sparks.initial_velocity_max = 2.4
			sparks.gravity = Vector3(0, -1.6, 0)
			sparks.scale_amount_min = 0.5
			sparks.scale_amount_max = 1.0
			var sm := QuadMesh.new()
			sm.size = Vector2(0.06, 0.06)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(1.0, 0.82, 0.4)
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			sm.material = mat
			sparks.mesh = sm
			n.add_child(sparks)
			_ents_root.add_child(n)
			_lamp_nodes[id] = n
			sparks.emitting = true
		var age := maxf(now - float(l.t0), 0.0)
		var t := Time.get_ticks_msec() / 1000.0
		var ramp := smoothstep(0.0, 1.2, age)                                   # la flamme prend
		var flash := 2.8 * exp(-age * 2.4) if age < 2.5 else 0.0                # éclair d'allumage, qui retombe
		var flicker := 1.0 + 0.07 * sin(t * 9.0 + float(id)) + 0.04 * sin(t * 23.0 + float(id) * 2.0)
		(n.get_node("Lumiere") as OmniLight3D).light_energy = (8.5 * ramp + flash * 3.0) * flicker
		var halo_n := n.get_node_or_null("Halo") as Node3D
		if halo_n != null:
			halo_n.scale = Vector3.ONE * (0.4 + 0.6 * ramp) * (1.0 + 0.05 * sin(t * 7.0 + float(id)))


# --- Le tir de slip (mission 14) : la victime gémit, saute sur place, et un gros plan accompagne le tirage ----------------------------------------

## Victime blessée : poings serrés, tremblante, petits bonds qui retombent, gémissement toutes les ~3 s tant qu'on est à portée ; le gros plan se joue une fois chez le farceur.
## La hauteur est posée (sol + bond), jamais ajoutée : avant, le « += » de chaque image s'accumulait contre le lissage de position et
## la victime finissait par s'envoler.
func _hurt_victim(e: Dictionary, n: Node3D, ground: float) -> void:
	var age := maxf(float(data.used) - float(e.get("t0", 0.0)), 0.0)
	var model = n.get_meta("model", null)
	if model != null:
		(model as CharacterModel).pose_override = {"speed": 0.0, "mood": "clench", "tremble": 1.0}
	# Bonds qui s'éteignent, puis frémissement : portés par le modèle (décalage absolu) et non par le nœud, que `_refresh_ents` rapproche en douceur
	# de sa cible ; ajoutés au nœud à chaque image, ils s'accumulaient et la victime montait à plusieurs mètres. Hauteur : `hurt_hop` (sauts hauts, bornés).
	if model != null:
		(model as Node3D).position.y = hurt_hop(age)
	var id := int(e.id)
	var puller := _players_root.get_node_or_null(str(int(e.get("by", 0)))) as Node3D if _players_root != null else null
	if not _wedgie_started.has(id):
		_wedgie_started[id] = true
		if age < 0.6:              # (un pair qui arrive en cours de route ne rejoue pas le tirage)
			if model != null:
				(model as CharacterModel).play_wedgie()
			if puller != null and puller.get("model") != null:
				(puller.model as CharacterModel).play_pull()
	_update_elastic(id, model, puller)
	var cycle := int(age / 3.1)
	if cycle != int(_groan_cycle.get(id, -1)):
		_groan_cycle[id] = cycle
		var me := _local_player_node()
		if me != null and me.global_position.distance_to(n.global_position) < 32.0 and DisplayServer.get_name() != "headless":
			Sfx.play_at("groan", n.global_position + Vector3(0, 1.7, 0), 0.0, randf_range(0.9, 1.12))
		if cycle == 0 and int(e.get("by", 0)) == local_peer() and DisplayServer.get_name() != "headless":
			_closeup(n)


## L'élastique du slip, du haut du slip (dans le dos de la victime) à la main du farceur : une bande blanche liserée qui s'affine en s'étirant.
## Visible chez tous les pairs tant que le farceur tire ; il claque (disparaît) quand il lâche.
func _update_elastic(id: int, victim_model, puller: Node3D) -> void:
	var band := _elastics.get(id) as Node3D
	var pm: CharacterModel = puller.model if puller != null and puller.get("model") != null else null
	var k := pm.pull_amount() if pm != null else 0.0
	if victim_model == null or pm == null or k <= 0.05 or not (victim_model as CharacterModel).is_wedgie_playing():
		if band != null:
			band.queue_free()
			_elastics.erase(id)
		return
	var a: Vector3 = (victim_model as CharacterModel).waistband_back_global()
	var b: Vector3 = pm.hand_global()
	if a.distance_to(b) > 3.2:
		if band != null:
			band.visible = false
		return
	if band == null:
		band = ElasticFx.make()
		get_parent().add_child(band)
		_elastics[id] = band
	band.visible = true
	ElasticFx.span(band, a, b)


## Bonds de la victime du tir de slip (m), `age` en secondes : de grands sauts de douleur (≈ 1,2 m au premier) qui s'éteignent,
## puis un frémissement. Toujours borné : jamais plus de 1,3 m au-dessus du sol.
static func hurt_hop(age: float) -> float:
	return minf(absf(sin(age * 4.2)) * 1.2 * exp(-age * 0.45) + 0.04 * absf(sin(age * 14.0)), 1.3)


## Personne photographiée (m18) : immobile, un petit saut de joie et un éclair de flash. Personne interrogée (m20) : elle répond en gesticulant quelques secondes.
func _posed_model(e: Dictionary, n: Node3D, ground: float) -> void:
	var age := maxf(float(data.used) - float(e.get("t0", 0.0)), 0.0)
	var model = n.get_meta("model", null)
	if model != null:
		(model as CharacterModel).pose_override = {"speed": 0.0}
		if not bool(e.get("photo", false)):
			(model as CharacterModel).talk = 1.0 if age < 3.5 else 0.0
	if not bool(e.get("photo", false)):
		return
	var hop := absf(sin(age * 6.0)) * 0.3 * exp(-age * 1.6)
	if n.has_meta("miss") and model != null:
		(model as Node3D).position.y = hop          # une Miss saute seule : son décor (piscine, tracteur…) reste au sol
	else:
		n.position.y = ground + hop
	var fl := n.get_node_or_null("Flash") as OmniLight3D
	if fl == null:
		fl = OmniLight3D.new()
		fl.name = "Flash"
		fl.position = Vector3(0, 1.6, -1.2)
		fl.omni_range = 7.0
		n.add_child(fl)
	fl.light_energy = 6.0 * exp(-age * 7.0)


## La fronde géante : deux tilleuls, deux élastiques roses et, en guise de poche, le soutien-gorge de la Cindy qui tient une pastèque. Avant = +Z (le tir part vers +Z).
func _sling_model() -> Node3D:
	var k := PropKit.new()
	var pink := Color(1.0, 0.56, 0.69)
	for sx in [-2.2, 2.2]:
		k.add_cyl(0.26, 0.34, 4.0, Vector3(sx, 2.0, 0), Color(0.45, 0.32, 0.2), Vector3.ZERO, 8)
		k.add_sphere(1.5, Vector3(sx, 4.8, 0), Color(0.32, 0.62, 0.3), Vector3(1.0, 0.85, 1.0), 8)
		k.add_sphere(1.0, Vector3(sx * 1.08, 5.5, 0.2), Color(0.38, 0.7, 0.33), Vector3.ONE, 7)
		k.add_box(Vector3(0.5, 0.12, 0.5), Vector3(sx, 3.6, 0), Color(0.3, 0.3, 0.32))              # fixation de l'élastique
	# Élastiques tendus vers la poche (reculée en -Z) ; poche = bonnets + bretelles du soutien-gorge.
	for sx in [-1.0, 1.0]:
		var a := Vector3(sx * 2.2, 3.6, 0.0)
		var b := Vector3(sx * 0.55, 2.0, -1.5)
		k.add_box(Vector3(0.1, 0.1, a.distance_to(b)), (a + b) * 0.5, pink.darkened(0.1), Basis.looking_at((b - a).normalized(), Vector3.UP).get_euler())
	for sx in [-0.38, 0.38]:
		k.add_sphere(0.45, Vector3(sx, 1.9, -1.5), pink, Vector3(1.0, 0.9, 0.7), 9)
		k.add_box(Vector3(0.05, 0.9, 0.05), Vector3(sx * 1.45, 2.4, -1.5), pink.darkened(0.2), Vector3(0, 0, sx * 0.9))
	k.add_box(Vector3(0.5, 0.12, 0.05), Vector3(0, 1.9, -1.55), pink.darkened(0.1))
	var node := k.build()
	node.name = "Fronde"
	var melon := PropKit.new()
	melon.add_sphere(0.42, Vector3.ZERO, Color(0.2, 0.62, 0.28), Vector3(1.0, 0.9, 1.1), 10)
	for ang in [0.0, 1.05, 2.1]:
		melon.add_box(Vector3(0.05, 0.8, 0.84), Vector3.ZERO, Color(0.08, 0.36, 0.14), Vector3(0, ang, 0))
	var mn := melon.build()
	mn.name = "Pasteque"
	mn.position = Vector3(0, 2.2, -1.45)
	node.add_child(mn)
	return node


var _shot_seen := 0

## Tir de pastèque : elle quitte la poche, vole en arc vers la voiture (1 s), éclate en rose si elle touche ; la poche se recharge ensuite.
func _refresh_shot() -> void:
	var sh: Dictionary = data.get("shot", {})
	if sh.is_empty() or int(sh.n) == _shot_seen:
		return
	_shot_seen = int(sh.n)
	var sling: Node3D = null
	for e in data.ents:
		if str(e.k) == "sling":
			sling = _ent_nodes.get(int(e.id))
	if sling == null or _ents_root == null:
		return
	var melon := sling.get_node_or_null("Fronde/Pasteque") as Node3D
	var from := sling.to_global(Vector3(0, 2.2, -1.45))
	var to := Vector3(float(sh.x), ground_y(Vector3(float(sh.x), 0, float(sh.z))) + 0.9, float(sh.z))
	if melon != null:
		melon.visible = false
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.42
	sm.height = 0.84
	ball.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.62, 0.28)
	ball.material_override = mat
	get_parent().add_child(ball)
	ball.global_position = from
	var tw := ball.create_tween()
	tw.tween_method(func(u: float):
		if is_instance_valid(ball):
			ball.global_position = from.lerp(to, u) + Vector3(0, sin(u * PI) * 6.0, 0), 0.0, 1.0, 1.0)
	tw.tween_callback(func():
		if bool(sh.get("hit", false)) and is_instance_valid(ball):
			var splash := MeshInstance3D.new()
			var ss := SphereMesh.new()
			ss.radius = 1.1
			ss.height = 1.2
			splash.mesh = ss
			var sm2 := StandardMaterial3D.new()
			sm2.albedo_color = Color(1.0, 0.35, 0.5)
			sm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			splash.material_override = sm2
			get_parent().add_child(splash)
			splash.global_position = to
			var tw2 := splash.create_tween()
			tw2.tween_property(splash, "scale", Vector3(1.8, 0.2, 1.8), 0.5)
			tw2.tween_callback(splash.queue_free)
			Sfx.say_onoma("SPLASH !", to + Vector3(0, 1.5, 0), "good")
		if is_instance_valid(ball):
			ball.queue_free()
		if is_instance_valid(melon):
			melon.visible = true)


var _insp_seen := 0

## Examen d'indice (m20) : pose « inspect » (loupe, buste penché, lunettes relevées) pendant 2,4 s chez celui qui examine, et gros plan pour lui seul.
func _refresh_inspect() -> void:
	var ins: Dictionary = data.get("insp", {})
	if ins.is_empty():
		return
	var a := actor(int(ins.p))
	var model = a.get("model") if a != null else null
	if model == null:
		return
	var age := float(data.used) - float(ins.t)
	var cm := model as CharacterModel
	if age >= 0.0 and age < 2.4:
		cm.pose_override = {"mood": "inspect"}
	elif str(cm.pose_override.get("mood", "")) == "inspect":
		cm.pose_override = {}
	if int(ins.n) != _insp_seen:
		_insp_seen = int(ins.n)
		if int(ins.p) == local_peer() and DisplayServer.get_name() != "headless":
			_inspect_closeup(a, Vector3(float(ins.x), 0.0, float(ins.z)))


func _inspect_closeup(who: Node3D, clue: Vector3) -> void:
	var prev := get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.fov = 46.0
	get_parent().add_child(cam)
	var dir := Vector3(clue.x - who.global_position.x, 0.0, clue.z - who.global_position.z)
	dir = dir.normalized() if dir.length() > 0.1 else Vector3(0, 0, -1)
	var side := Vector3(-dir.z, 0.0, dir.x)
	var look := who.global_position + Vector3(0, 1.25, 0)
	cam.global_position = who.global_position + dir * 3.4 + side * 1.2 + Vector3(0, 1.5, 0)
	cam.look_at(look)
	cam.make_current()
	var solo := Net.mode == Net.Mode.SOLO
	if solo:
		Engine.time_scale = 0.5
	var tw := cam.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.set_parallel(true)
	tw.tween_property(cam, "global_position", who.global_position + dir * 2.0 + side * 0.7 + Vector3(0, 1.45, 0), 1.2)
	tw.tween_property(cam, "fov", 36.0, 1.2)
	Sfx.say_onoma("HMMM…", who.global_position + Vector3(0, 2.3, 0), "soft")
	await get_tree().create_timer(1.7, true, false, true).timeout
	if solo:
		Engine.time_scale = 1.0
	if is_instance_valid(prev):
		prev.make_current()
	cam.queue_free()


func _local_player_node() -> Node3D:
	if _players_root == null:
		return null
	return _players_root.get_node_or_null(str(local_peer())) as Node3D


## Gros plan du tirage : caméra de profil sur le couple victime / farceur (on voit l'élastique partir du slip jusqu'à la main levée), qui s'approche
## (1,6 s), au ralenti en solo, puis rend la main au joueur. Le farceur se tourne vers le dos de sa victime.
func _closeup(victim: Node3D) -> void:
	var prev := get_viewport().get_camera_3d()
	var me := _local_player_node()
	var mid := victim.global_position
	var axis := Vector3(0, 0, 1)
	if me != null:
		var d := victim.global_position - me.global_position
		d.y = 0.0
		if d.length() > 0.1:
			axis = d.normalized()
			if me.get("facing") != null:
				me.set("facing", atan2(-axis.x, -axis.z))          # (convention du joueur : l'avant est -Z tourné de `facing`)
		mid = (victim.global_position + me.global_position) * 0.5
	var look := mid + Vector3(0, 1.45, 0)
	var view: Vector3 = closeup_view(axis, look, _closeup_ray)          # décalage caméra → point visé, de profil autant que possible
	var cam := Camera3D.new()
	cam.fov = 50.0
	get_parent().add_child(cam)
	cam.global_position = look + view * 1.45
	cam.look_at(look)
	cam.make_current()
	var solo := Net.mode == Net.Mode.SOLO
	if solo:
		Engine.time_scale = 0.4
	var tw := cam.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.set_parallel(true)
	tw.tween_property(cam, "global_position", look + view, 1.6)
	tw.tween_property(cam, "fov", 42.0, 1.6)
	Sfx.say_onoma("OUILLE !", victim.global_position + Vector3(0, 2.3, 0), "loud")
	await get_tree().create_timer(2.6 * Engine.time_scale, true).timeout          # 2,6 s à l'écran, ralenti compris (temps de jeu : reproductible avec --fixed-fps)
	if solo:
		Engine.time_scale = 1.0
	if is_instance_valid(prev):
		prev.make_current()
	cam.queue_free()


## Position de la caméra du gros plan, relative au point visé (vecteur d'environ 2,8 m) : de profil par rapport à l'axe farceur → victime, pour voir
## l'élastique tendu entre le dos de la victime et la main levée. À droite de préférence, sinon à gauche, sinon plus haut (plongée), sinon de trois quarts.
## `blocked(from, to)` renvoie vrai si un obstacle (mur, talus) coupe le segment.
static func closeup_view(axis: Vector3, look: Vector3, blocked: Callable) -> Vector3:
	var right := Vector3(-axis.z, 0.0, axis.x).normalized()
	var cands: Array[Vector3] = []
	for h in [0.2, 1.3]:
		for sd in [right, -right]:
			cands.append((sd as Vector3) * 2.7 + Vector3(0, h, 0))
	for sd in [right, -right]:
		cands.append(((sd as Vector3) - axis * 0.6).normalized() * 2.7 + Vector3(0, 0.9, 0))
	for c in cands:
		if not bool(blocked.call(look, look + c * 1.45)):
			return c
	return cands[0]


func _closeup_ray(from: Vector3, to: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return not get_viewport().find_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Décollage : tous les joueurs humains passent en vol, cap vers `heading_to`, les compagnons IA sont remplacés par la formation.
func _begin_flight(st: Dictionary) -> void:
	var from := _goal_xz()
	data.fly_y = ground_y(Vector3(from.x, 0.0, from.y)) + float(st.get("alt", 22.0))
	var h := _xz(place_pos(st.heading_to, false)) - from
	data.fly_face = atan2(-h.x, -h.y)
	data.flying = true
	for pl in _players():
		if not (pl as Player).is_ai:
			(pl as Player).facing = float(data.fly_face)
	_apply_flight()
	_log("Décollage en formation de guerre aérienne !")
	bark("%s_decollage" % dialogue_prefix(), 0.0)
	_mark()


func _end_flight() -> void:
	if not bool(data.get("flying", false)):
		return
	data.flying = false
	var leader := _leader()
	for pl in _players():
		if (pl as Player).is_ai and leader != null:
			pl.global_position = leader.global_position + Vector3(2.0, 0.0, 2.0)
	_apply_flight()
	_mark()


## Sur tous les pairs : les joueurs humains volent quand `data.flying` ; les compagnons IA disparaissent pendant le vol (la formation les remplace).
func _apply_flight() -> void:
	if data.is_empty() or _players_root == null:
		return
	var flying := bool(data.get("flying", false))
	for pl in _players():
		var p := pl as Player
		if p.is_ai:
			p.visible = not flying
		else:
			if flying and not p.flying:
				p.facing = float(data.get("fly_face", p.facing))
			p.flying = flying
			p.fly_y = float(data.get("fly_y", 0.0))


func _tick_takeoff(_st: Dictionary) -> void:
	if not bool(data.flying):
		return
	for pl in _players():
		if not (pl as Player).is_ai and pl.global_position.y < float(data.fly_y) - 1.5:
			return
	_stage_done()


## Une salve : une fiente du chef et une de chaque oie de la formation, qui tombent (gravité) sur ce qu'elles survolent.
func _interact_bombing(st: Dictionary, peer: int) -> void:
	var a := actor(peer)
	if a == null or not bool(data.flying) or int(data.salvos) <= 0 or float(_rt.get("cool", 0.0)) > 0.0:
		return
	data.salvos = int(data.salvos) - 1
	_rt["cool"] = float(st.get("cooldown", 0.9))
	_spawn_drop(Vector2(a.global_position.x, a.global_position.z), a.global_position.y)
	for g in data.flock:
		_spawn_drop(Vector2(float(g.x), float(g.z)), float(g.y))
	bark("%s_largage" % dialogue_prefix(), 6.0)
	_mark()


func _spawn_drop(xz: Vector2, y: float) -> void:
	_add_ent("drop", xz, "", "#a6d608", {"y": y, "vy": 0.0})


func _tick_bombing(st: Dictionary, delta: float) -> void:
	_rt["cool"] = maxf(float(_rt.get("cool", 0.0)) - delta, 0.0)
	if st.has("allies"):
		_tick_allies(st, delta)
	var c := _goal_xz()
	var tg: Dictionary = st.target
	var half := Vector2(float(tg.get("w", 24.0)) * 0.5, float(tg.get("d", 16.0)) * 0.5)
	var yaw := deg_to_rad(float(tg.get("yaw", 0.0)))
	var gone := []
	var airborne := 0
	for e in data.ents:
		match str(e.k):
			"drop":
				e.vy = float(e.vy) - GRAVITY * delta
				e.y = float(e.y) + float(e.vy) * delta
				if float(e.y) <= ground_y(Vector3(float(e.x), 0.0, float(e.z))):
					gone.append(int(e.id))
					var local := (_ent_xz(e) - c).rotated(yaw)
					if absf(local.x) <= half.x and absf(local.y) <= half.y:
						data.hits = int(data.hits) + 1
					else:
						var sp := _add_ent("splat", _ent_xz(e), "", "#a6d608")
						_rt["splat_%d" % int(sp.id)] = 5.0
				else:
					airborne += 1
			"splat":
				var key := "splat_%d" % int(e.id)
				_rt[key] = float(_rt.get(key, 5.0)) - delta
				if float(_rt[key]) <= 0.0:
					gone.append(int(e.id))
	for id in gone:
		_remove_ent(id)
	var was := float(data.melt)
	data.melt = clampf(float(data.hits) / float(maxi(int(data.need), 1)), 0.0, 1.0)
	if floorf(float(data.melt) * 4.0) > floorf(was * 4.0):
		_log("L'usine se met à couler… %d %%" % int(float(data.melt) * 100.0))
	if int(data.hits) >= int(data.need):
		_stage_done()
	elif int(data.salvos) <= 0 and airborne == 0:
		_log("Plus de fientes : l'usine tient encore debout.")
		finish(false)


## Poules alliées : elles partent de leur poulailler, contournent les murs et vont picorer le ruban de l'inauguration ; chacune qui arrive ajoute `bonus` impact(s) à l'assaut.
func _tick_allies(st: Dictionary, delta: float) -> void:
	var specs: Array = st.allies
	for j in specs.size():
		var sp: Dictionary = specs[j]
		var tk := "ally_t_%d" % j
		_rt[tk] = float(_rt.get(tk, float(sp.get("first", 3.0)))) - delta
		var nk := "ally_n_%d" % j
		if float(_rt[tk]) <= 0.0 and int(_rt.get(nk, 0)) < int(sp.get("total", 4)):
			_rt[tk] = float(sp.get("every", 8.0))
			_rt[nk] = int(_rt.get(nk, 0)) + 1
			var at := _xz(place_pos(sp.from, false))
			var e := _add_ent("ally", at, str(sp.get("label", "Poule alliée")), str(sp.get("col", "#f4f0e6")), {"spec": j, "shp": "poule"})
			_rt[int(e.id)] = {"spec": j}
	var arrived := []
	for e in data.ents:
		if str(e.k) != "ally":
			continue
		var sp2: Dictionary = specs[int(e.spec)]
		var goal := _place_xz(sp2.to)
		_ensure_nav()
		_walk(e, goal, float(sp2.get("speed", 3.6)), delta)
		if _ent_xz(e).distance_to(goal) < 2.5:
			arrived.append(int(e.id))
			data.hits = int(data.hits) + int(sp2.get("bonus", 1))
			_log(str(sp2.get("arrive_text", "Une poule alliée picore le ruban : +%d !" % int(sp2.get("bonus", 1)))))
	for id in arrived:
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


## PNJ coincé contre un obstacle que seule la sonde physique voit (clôture, décor sans contour) : itinéraire A* sur grille avec la sonde, sinon pas de côté de plus en plus large.
func _unstick(rt: Dictionary, p: Vector2, goal: Vector2, dir: Vector2) -> void:
	var gp: PackedVector2Array = _walls.grid_path(p, goal, 25.0, true)
	if gp.size() < 2:
		gp = _walls.grid_path(p, goal, 70.0, true)
	if gp.size() >= 2:
		var np: Array = [p]
		for i in range(1, gp.size()):
			np.append(gp[i])
		rt["path"] = np
		rt["pi"] = 1
		rt["replan"] = 5.0
		rt["detour_t"] = 0.0
		rt["phys"] = true
		return
	rt["replan"] = 0.0
	_start_detour(rt, p, dir)


## Point de contournement sur le côté du cap, de plus en plus loin à chaque blocage (le premier côté libre est gardé).
func _start_detour(rt: Dictionary, p: Vector2, dir: Vector2) -> void:
	var n := int(rt.get("detours", 0)) + 1
	rt["detours"] = n
	var fwd := dir.normalized()
	var sgn := float(rt.get("detour_side", 1.0))
	for k in 2:
		var cand: Vector2 = p + fwd.rotated(deg_to_rad(90.0) * sgn) * (4.0 * n) + fwd * 1.5
		if not _walls.blocked(cand):
			rt["detour"] = cand
			rt["detour_t"] = 3.0 + 1.0 * n
			rt["detour_side"] = sgn
			return
		sgn = -sgn


## Un PNJ marche vers `goal` en contournant les bâtiments : itinéraire par les rues recalculé toutes les secondes (le joueur bouge), et jamais un pas dans un mur.
func _walk(e: Dictionary, goal: Vector2, speed: float, delta: float) -> void:
	var rt: Dictionary = _rt.get(int(e.id), {})
	var p := _ent_xz(e)
	rt["replan"] = float(rt.get("replan", 0.0)) - delta
	var new_goal := (rt.get("goal", Vector2(INF, INF)) as Vector2).distance_to(goal) > 6.0
	if new_goal:
		rt["phys"] = false
	if float(rt.replan) <= 0.0 or new_goal:
		rt["replan"] = 1.0
		rt["goal"] = goal
		rt["path"] = [p] + _legs(p, goal)
		rt["pi"] = 1
		if bool(rt.get("phys", false)) and not new_goal:     # déjà coincé vers ce but : on garde l'itinéraire qui tient compte de la physique
			_unstick(rt, p, goal, goal - p)
	var path: Array = rt.path
	var pi := int(rt.pi)
	while pi < path.size() - 1 and (p.distance_to(path[pi]) < 1.2 or _walls.blocked(path[pi])):          # point atteint, ou pris dans un mur (collision plus large que le contour) : on passe au suivant
		pi += 1
	rt["pi"] = pi
	_rt[int(e.id)] = rt
	var tgt: Vector2 = path[mini(pi, path.size() - 1)]
	# Contournement d'un obstacle que seule la sonde physique voit (clôture, haie, décor : absent des contours de bâtiments, donc l'itinéraire est « direct ») :
	# on s'écarte de plus en plus loin sur le côté jusqu'à longer l'obstacle.
	if float(rt.get("detour_t", 0.0)) > 0.0:
		rt["detour_t"] = float(rt.detour_t) - delta
		var dv: Vector2 = rt.detour
		if p.distance_to(dv) < 1.2:
			rt["detour_t"] = 0.0
		else:
			tgt = dv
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
	# Il zigzague contre un obstacle sans avancer (le pas n'est jamais nul) : s'il a bougé de moins de 1,5 m en 3 s, même remède.
	rt["anchor_t"] = float(rt.get("anchor_t", 0.0)) + delta
	if not rt.has("anchor"):
		rt["anchor"] = p
	if float(rt.anchor_t) >= 3.0:
		rt["anchor_t"] = 0.0
		if p.distance_to(rt.anchor) < 1.5 and p.distance_to(goal) > 3.0 and float(rt.get("detour_t", 0.0)) <= 0.0:
			_unstick(rt, p, goal, goal - p)
		rt["anchor"] = p
	if float(rt.still) > 1.5:
		rt["still"] = 0.0
		_unstick(rt, p, goal, dir)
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


## D'où part la riposte : le joueur lui-même, ou Marguerite (mission 16) quand l'étape a une vache : c'est elle qui lève la queue, il faut donc être à côté
## d'elle, et la portée se mesure depuis sa remorque. `INF` en x : pas de riposte possible d'ici.
func _repel_origin(pos: Vector3) -> Vector3:
	var st := _stage()
	if bool(st.get("cow", false)) and data.has("cow"):
		var c: Array = data.cow
		var cp := Vector3(float(c[0]), pos.y, float(c[1]))
		if Vector2(pos.x, pos.z).distance_to(Vector2(cp.x, cp.z)) > COW_POST:
			return Vector3(INF, pos.y, INF)
		return cp
	return pos


func _away_from_cow(pos: Vector3) -> bool:
	return is_inf(_repel_origin(pos).x)


func _on_interact(peer: int) -> void:
	var a := actor(peer)
	if a == null or data.is_empty():
		return
	var st := _stage()
	var pos := a.global_position
	var pid := _pest_near(_repel_origin(pos), _pest_reach()) if st.has("pests") or str(st.kind) == "defend" else -1
	if pid >= 0:
		var pe := _ent(pid)
		var sp: Dictionary = st.pests[int(pe.spec)]
		data.hits = int(data.hits) + 1
		if str(st.kind) != "defend":
			pass
		_log(str(sp.get("repel_text", "%s repoussé !" % str(pe.lab))))
		data["tail_t"] = float(data.used)           # Marguerite lève la queue
		if bool(st.get("cow", false)) and data.has("cow"):
			# Le jet part vers le voleur visé (pas vers le côté du garage) : on retient sa position, et Marguerite pivote croupe vers lui.
			data["tail_to"] = [float(pe.x), float(pe.z)]
			var cw: Array = data.cow
			var cow_e := _first_ent("cow")
			if not cow_e.is_empty():
				cow_e["f"] = atan2(float(pe.x) - float(cw[0]), float(pe.z) - float(cw[1])) + PI
		bark("%s_repel" % dialogue_prefix(), 8.0)
		if bool(st.get("cow", false)):
			# Le voleur gazé vire au vert et file se réfugier chez Dylan en se bouchant le nez.
			var fl := _add_ent("flee", _ent_xz(pe), str(pe.lab), str(pe.col))
			fl["f"] = pe.f
			_rt[int(fl.id)] = {"t": 0.0}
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
			_interact_shoot(st, pos)
		"takeoff":
			if _any_near(_goal_xz(), float(st.get("radius", 5.0))) and not bool(data.flying):
				_begin_flight(st)
		"bombing":
			_interact_bombing(st, peer)


## « le tracteur », « la caisse à savon » : le véhicule de la mission dans les invites et le journal.
func _vehicle_article() -> String:
	return str(gp.get("vehicle", {}).get("article", "le tracteur"))


## « du tracteur », « de la caisse à savon ».
func _vehicle_from() -> String:
	var a := _vehicle_article()
	return "du " + a.substr(3) if a.begins_with("le ") else "de " + a


func _near_vehicle(pos: Vector3) -> bool:
	return van != null and Vector2(pos.x, pos.z).distance_to(Vector2(van.global_position.x, van.global_position.z)) <= BOARD_REACH


func _enter_vehicle(peer: int) -> void:
	data.driver = peer
	van.driver = peer
	van.controller = peer
	_log("%s monte dans %s." % [actor_name(peer), _vehicle_article()])
	_mark()


func _exit_vehicle(peer: int) -> void:
	var player := actor(peer)
	var spot := van.global_position - van.global_transform.basis.x * 2.6
	var world := get_parent()
	if world.has_method("find_free_spawn"):
		spot = world.find_free_spawn(spot)
	if _mud != null:
		var sy := _mud.surface_y(spot.x, spot.z)
		if not is_nan(sy):
			spot.y = maxf(spot.y, sy + 0.1)          # on descend SUR la boue, pas dans le champ sous la piste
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
		if str(e.k) == "npc" and e.has("cone") and st.has("victims"):
			var rear := deg_to_rad(float((st.victims as Dictionary).get("rear", 140.0)))
			if not from_behind(_ent_xz(e), float(e.f), Vector2(pos.x, pos.z), rear):
				# De face ou de côté : la victime voit venir le farceur, recule d'un air méfiant et tout le monde regarde.
				data.alert = minf(float(data.alert) + float((st.victims as Dictionary).get("front_alert", 35.0)), 100.0)
				_log(str((st.victims as Dictionary).get("front_text", "{nom} vous voit venir : passez par derrière !")).replace("{nom}", str(e.lab)))
				_mark()
				return
		if bool(st.get("verdict", false)) and str(e.get("shp", "")) in ["etendoir", "etendoir_soutif", "etendoir_vide", "tancarville", "tancarville_vide"]:
			# Enquête (m20) : on examine l'étendoir, puis on tranche avec deux touches (coupable / innocent) avant de passer à la suite.
			data["judge"] = {"id": int(e.id), "p": peer}
			_log(str(e.get("act", "")))
			_log("Le propriétaire est-il coupable ou innocent ?")
			_set_insp(peer, e)
			_mark()
			return
		data.count = int(data.count) + 1
		_log(str(e.get("act", "")) if str(e.get("act", "")) != "" else "%s : fait (%d/%d)." % [str(e.lab), int(data.count), int(data.need)])
		bark("%s_%s" % [dialogue_prefix(), str(e.get("bark", "")) if str(e.get("bark", "")) != "" else "item"], 6.0)
		if bool(st.get("inspect", false)):
			# Enquête (m20) : l'enquêtrice se penche, loupe à l'œil, et un gros plan accompagne l'examen.
			_set_insp(peer, e)
		if str(e.k) == "npc" and str(st.kind) == "collect":
			e["st"] = "posed"                      # photo prise ou interrogatoire : la personne reste là (elle ne s'en va plus)
			e["t0"] = float(data.used)
			e["photo"] = bool(st.get("photo", false))
			_mark()
			return
		if str(e.k) == "npc":
			e["st"] = "hurt"                       # la victime reste là, plantée, à gémir (elle ne disparaît plus) ; un gros plan accompagne le tirage chez celui qui l'a fait
			e["t0"] = float(data.used)
			e["by"] = peer
			_mark()
			return
		if str(e.get("shp", "")) == "lanterne":
			(data.lamps as Array).append({"id": 3000 + (data.lamps as Array).size(), "x": float(e.x), "z": float(e.z), "t0": float(data.used)})      # elle reste allumée pour le reste de la mission
		_remove_ent(it2)
		_mark()


var _jv_layer: CanvasLayer
var _jv_sel := 0
var _jv_boxes: Array = []


## Choix du verdict (m20) : deux cartes à l'écran, « Coupable » et « Innocent » ; gauche / droite (flèches, croix directionnelle, A/D) pour choisir, Entrée (ou A sur la manette) pour valider.
func _judging_here() -> bool:
	var j = data.get("judge", null) if not data.is_empty() else null
	return j is Dictionary and int((j as Dictionary).p) == local_peer() and step not in ["done", "failed", "scene"]


func _refresh_judge() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var on := _judging_here()
	if on and _jv_layer == null:
		_build_judge_ui()
	if _jv_layer != null:
		if on and not _jv_layer.visible:
			_jv_sel = 0
		_jv_layer.visible = on
		for i in _jv_boxes.size():
			var sb := StyleBoxFlat.new()
			sb.bg_color = (Color(0.96, 0.78, 0.2) if _jv_sel == i else Color(0.16, 0.16, 0.2, 0.92))
			sb.set_corner_radius_all(10)
			sb.set_border_width_all(4 if _jv_sel == i else 2)
			sb.border_color = Color.WHITE if _jv_sel == i else Color(0.6, 0.6, 0.65)
			sb.set_content_margin_all(14)
			(_jv_boxes[i] as PanelContainer).add_theme_stylebox_override("panel", sb)
			var lab := (_jv_boxes[i] as PanelContainer).get_child(0) as Label
			lab.add_theme_color_override("font_color", Color(0.1, 0.08, 0.05) if _jv_sel == i else Color.WHITE)


func _build_judge_ui() -> void:
	_jv_layer = CanvasLayer.new()
	_jv_layer.layer = 40
	add_child(_jv_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jv_layer.add_child(root)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	col.offset_bottom = -80
	col.add_theme_constant_override("separation", 12)
	root.add_child(col)
	var title := Label.new()
	title.text = "Votre verdict ?"
	title.add_theme_font_size_override("font_size", 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 8)
	col.add_child(title)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	col.add_child(row)
	_jv_boxes.clear()
	for t in ["Coupable", "Innocent"]:
		var pc := PanelContainer.new()
		var l := Label.new()
		l.text = t
		l.add_theme_font_size_override("font_size", 36)
		l.custom_minimum_size = Vector2(220, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pc.add_child(l)
		row.add_child(pc)
		_jv_boxes.append(pc)
	var hint := Label.new()
	hint.text = "%s / %s ou ← → pour choisir · Entrée (ou A manette) pour valider" % [Bindings.key_text(Bindings.key_of("move_left")), Bindings.key_text(Bindings.key_of("move_right"))]
	hint.add_theme_font_size_override("font_size", 22)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hint.add_theme_constant_override("outline_size", 6)
	col.add_child(hint)


func _input(event: InputEvent) -> void:
	if _jv_layer == null or not _jv_layer.visible or not _judging_here():
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		_jv_sel = 0
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
		_jv_sel = 1
	elif event.is_action_pressed("ui_accept"):
		request_verdict(_jv_sel == 0)
	else:
		return
	get_viewport().set_input_as_handled()


func _set_insp(peer: int, e: Dictionary) -> void:
	data["insp"] = {"p": peer, "t": float(data.used), "x": float(e.x), "z": float(e.z), "n": int((data.get("insp", {}) as Dictionary).get("n", 0)) + 1}


## Verdict de l'enquêtrice (m20) : deux touches (coupable / innocent). Le serveur tranche : bonne réponse = l'indice compte ; mauvaise = une erreur, et l'on réexamine.
func request_verdict(guilty: bool) -> void:
	if is_server():
		_verdict(multiplayer.get_unique_id(), guilty)
	else:
		_request_verdict.rpc_id(1, guilty)


@rpc("any_peer", "call_remote", "reliable")
func _request_verdict(guilty: bool) -> void:
	if is_server():
		_verdict(multiplayer.get_remote_sender_id(), guilty)


func _verdict(peer: int, guilty: bool) -> void:
	if data.is_empty() or not data.has("judge") or step in ["done", "failed", "scene"]:
		return
	var j: Dictionary = data.judge
	var a := actor(peer)
	var e := _ent(int(j.id))
	if e.is_empty() or a == null:
		data.erase("judge")
		return
	if Vector2(a.global_position.x, a.global_position.z).distance_to(_ent_xz(e)) > REACH + 4.0:
		return                                   # trop loin de l'étendoir : le verdict attend
	var st := _stage()
	if guilty and bool(e.get("guilty", false)) and st.has("solve"):
		# Enquête (m20) : accuser la bonne coupable règle l'affaire, à condition d'avoir réuni assez d'indices ; sinon, on le dit, sans erreur, et l'on poursuit l'enquête.
		var need_clues: int = int((st.solve as Dictionary).get("min", 0))
		var have: int = int(data.count)
		if have < need_clues:
			var left := need_clues - have
			_log(str((st.solve as Dictionary).get("short_text", "Pas assez de preuves : encore {n} indice(s) à examiner avant d'accuser.")).replace("{n}", str(left)))
			data.erase("judge")
			_mark()
			return
		data.erase("judge")
		_log(str(e.get("ok", "")))
		bark("%s_item" % dialogue_prefix(), 6.0)
		_remove_ent(int(e.id))
		data.count = int(data.need)                # la coupable est démasquée : l'enquête est bouclée, les indices restants n'ont plus d'importance
		_mark()
		return
	data.erase("judge")
	if guilty == bool(e.get("guilty", false)):
		data.count = int(data.count) + 1
		_log(str(e.get("ok", "")) if str(e.get("ok", "")) != "" else "Verdict juste (%d/%d)." % [int(data.count), int(data.need)])
		bark("%s_item" % dialogue_prefix(), 6.0)
		_remove_ent(int(e.id))
	else:
		_mistake(str(e.get("ko", "")) if str(e.get("ko", "")) != "" else "Mauvais verdict : on réexamine l'étendoir.")
	_mark()


func _interact_rhythm(st: Dictionary) -> void:
	var b: Dictionary = data.beat
	if int(b.n) >= int(b.k) or bool(b.get("w", false)):
		return
	var period := float(st.get("period", 0.9))
	var window := float(st.get("window", 0.32))
	var off := absf(float(b.t) - float(int(b.n)) * period)
	if off <= window:
		b.hits = int(b.hits) + 1
		b.n = int(b.n) + 1
		data.count = int(b.hits)
		if data.has("cow"):
			data["tail_t"] = float(data.used)           # salve de Marguerite : une bouffée par coup réussi
		_mark()


func _interact_shoot(st: Dictionary, pos: Vector3 = Vector3.ZERO) -> void:
	if int(data.ammo) <= 0:
		return
	if data.has("station") and Vector2(pos.x, pos.z).distance_to(Vector2(float(data.station[0]), float(data.station[1]))) > 5.5:
		_log("Retournez à la fronde : c'est le soutien-gorge rose qui lance les pastèques !")
		return
	data.ammo = int(data.ammo) - 1
	var e := _ent(int(_rt.runner))
	var hit := not e.is_empty() and _ent_xz(e).distance_to(_goal_xz()) <= float(st.get("radius", 3.2))
	if data.has("shot"):
		var sh: Dictionary = data.shot
		sh.n = int(sh.n) + 1
		sh.t = float(data.used)
		sh.hit = hit
		if not e.is_empty():
			sh.x = float(e.x)
			sh.z = float(e.z)
	if hit:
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
	if not (data.rivals as Array).is_empty():
		data.place = _race_place()
		_log("Vous franchissez la ligne en %s position sur %d !" % ["1re" if int(data.place) == 1 else "%de" % int(data.place), (data.rivals as Array).size() + 1])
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
	var frac := float(data.get("timed", data.used)) / _budget()
	var m := medal_for(gp.get("medals", {}), int(data.mist), frac, int(data.place))
	data.final = {"mist": int(data.mist), "frac": snappedf(frac, 0.01), "medal": m, "place": int(data.place)}
	_log("Mission accomplie : %d erreur(s)." % int(data.mist))
	finish(true, m)


# --- HUD --------------------------------------------------------------------------------------------------------------------------------------

func _interact_target(peer: int, pos: Vector3) -> Dictionary:
	if data.is_empty() or _stages.is_empty():
		return {}
	var st := _stage()
	if bool(st.get("cow", false)) and _away_from_cow(pos):
		return {"kind": "none", "label": "Rejoignez Marguerite sur sa remorque : c'est elle qui lève la queue"}
	if st.has("pests") and _pest_near(_repel_origin(pos), _pest_reach()) >= 0:
		return {"kind": "repel", "label": str(st.get("repel_label", "Repousser"))}
	if van != null and bool(st.get("drive", false)):
		if int(data.driver) == peer:
			return {"kind": "exit", "label": "Descendre %s" % _vehicle_from()}
		if int(data.driver) == 0 and _near_vehicle(pos):
			return {"kind": "enter", "label": "Monter dans %s" % _vehicle_article()}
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
			if bool((data.beat as Dictionary).get("w", false)):
				return {}
			return {"kind": "beat", "label": str(st.get("verb", "Au rythme !"))}
		"chase":
			var r := _runner_near(pos)
			if r >= 0:
				return {"kind": "grab", "label": "%s : %s" % [str(st.get("verb", "Attraper")), str(_ent(r).lab)]}
		"shoot":
			if data.has("station") and Vector2(pos.x, pos.z).distance_to(Vector2(float(data.station[0]), float(data.station[1]))) > 5.5:
				return {"kind": "none", "label": "Rejoignez la fronde (le soutif rose)"}
			return {"kind": "fire", "label": "%s (%d)" % [str(st.get("verb", "Tirer")), int(data.ammo)]}
		"takeoff":
			if not bool(data.flying) and Vector2(pos.x, pos.z).distance_to(_goal_xz()) <= float(st.get("radius", 5.0)):
				return {"kind": "takeoff", "label": str(st.get("verb", "Décoller en formation !"))}
		"bombing":
			if bool(data.flying):
				return {"kind": "drop", "label": "%s (%d)" % [str(st.get("verb", "Larguer !")), int(data.salvos)]}
	return {}


func _objective_text() -> String:
	if step == "done":
		return str(gp.get("done_text", "Mission accomplie."))
	if step == "failed":
		return str(gp.get("failed_text", "Mission ratée."))
	if data.is_empty() or _stages.is_empty():
		return ""
	var st := _stage()
	var base := key_text(str(st.get("text", "")))
	if _needs_boarding():
		base = "Montez dans le tracteur (E) — " + base
	match str(st.kind):
		"collect", "stealth", "chase":
			if int(data.need) > 0:
				base += " (%d/%d)" % [int(data.count), int(data.need)]
			if data.has("judge"):
				base += " — Coupable ou innocent ?"
		"goto":
			base += " (%d/%d)" % [int(data.points_done), int(data.need)]
			if not (data.rivals as Array).is_empty():
				base += " · %s place sur %d" % ["1re" if _race_place() == 1 else "%de" % _race_place(), (data.rivals as Array).size() + 1]
		"rhythm":
			var rb: Dictionary = data.beat
			if bool(rb.get("w", false)):
				if st.has("wait_text"):
					base = key_text(str(st.wait_text))
				else:
					base = base if base.contains("balise") else "Rendez-vous sur place (balise jaune) : " + base
			elif st.has("lead_text") and float(rb.get("t", 0.0)) < 0.0:
				base = key_text(str(st.lead_text)).replace("{n}", str(int(ceil(-float(rb.t)))))        # décompte de départ expliqué (« Départ dans 3… »)
			else:
				base += " (%d/%d)" % [int(rb.get("hits", 0)), int(data.need)]
		"defend", "shoot", "bombing":
			base += " (%d/%d)" % [int(data.hits), int(data.need)]
	return base


func _gauges() -> Array:
	if data.is_empty() or _stages.is_empty():
		return []
	var st := _stage()
	var out := []
	if float(data.t_total) > 0.0 and not (str(st.kind) == "rhythm" and not st.has("time")):        # un rythme sans chrono a une durée fixe : pas de jauge « Temps » qui se vide sans raison
		out.append(gauge("temps", "Temps", float(data.t_left) / float(data.t_total), C_GOAL, format_time(float(data.t_left)), {"low_is_bad": true}))
	if str(st.kind) == "stealth":
		out.append(gauge("alerte", "Alerte", float(data.alert) / 100.0, C_DANGER, "%d %%" % int(data.alert), {"danger": true}))
	if str(st.kind) == "rhythm":
		out.append(gauge("rythme", "Tempo", beat_phase(), C_OK, "TOP !" if beat_phase() > 0.85 else ""))
	if str(st.kind) == "defend" and st.has("flair") and float(data.get("flair", 0.0)) > 0.0:
		var fv := float(data.flair)
		out.append(gauge("flair", str(st.flair.get("label", "Flair")), fv, Color(0.95, 0.8, 0.3), "ça sent le camembert !" if fv > 0.6 else ""))
	if str(st.kind) == "defend":
		out.append(gauge("passages", "Passages", float(data.leaks) / float(maxi(int(st.get("max_leaks", 5)), 1)), C_DANGER, "%d / %d" % [int(data.leaks), int(st.get("max_leaks", 5))], {"danger": true}))
	if str(st.kind) == "bombing":
		out.append(gauge("fientes", "Fientes", float(data.salvos) / float(maxi(int(st.get("ammo", 6)), 1)), C_ITEM, "%d salves" % int(data.salvos)))
		out.append(gauge("usine", "Usine fondue", float(data.melt), C_GOAL, "%d %%" % int(float(data.melt) * 100.0)))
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
		"shoot":
			var me2 := actor(local_peer())
			if data.has("station") and me2 != null and Vector2(me2.global_position.x, me2.global_position.z).distance_to(Vector2(float(data.station[0]), float(data.station[1]))) > 5.5:
				var sx := float(data.station[0])
				var sz := float(data.station[1])
				out.append(marker(Vector3(sx, ground_y(Vector3(sx, 0, sz)), sz), "La fronde", C_ITEM))
			elif goal_ok:
				out.append(_goal_marker("Repère : lâchez ici"))
		"goto", "defend", "rhythm", "takeoff", "bombing":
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


## Une balise du moment (boussole, minicarte) se trouve-t-elle sur ce point (à 4 m près) ?
static func _is_focus(xz: Vector2, focus: Array) -> bool:
	for m in focus:
		if Vector2(m.pos.x, m.pos.z).distance_to(xz) < 4.0:
			return true
	return false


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
	_apply_flight()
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
				if (p as Player).carrying:
					(p as Player).carry_kind = carried_kind((p as Player).peer_id)


## Ce que porte ce joueur (modèle tenu à bout de bras) : d'après l'objet ramassé, ou ce que l'étape fait livrer.
func carried_kind(peer: int) -> String:
	var id = (data.get("carry", {}) as Dictionary).get(peer, null)
	if id is int or id is float:
		var e := _ent(int(id))
		if not e.is_empty():
			return PropKit.carried_kind_for(str(e.get("lab", "")), str(e.get("shp", "")))
	var st := _stage() if not _stages.is_empty() else {}
	return PropKit.carried_kind_for(str((st.get("deliver", {}) as Dictionary).get("what", "")))


func _refresh_visuals(delta: float) -> void:
	if _ents_root == null or data.is_empty():
		return
	var seen := {}
	var focus := focus_markers()
	for e in data.ents:
		var id := int(e.id)
		seen[id] = true
		var n: Node3D = _ent_nodes.get(id)
		var gy := float(e.y) if str(e.k) == "drop" else ground_y(Vector3(float(e.x), 0.0, float(e.z)))
		if str(e.k) == "pest" and str(e.get("shp", "")) == "client":
			gy = _floor_under(Vector3(float(e.x), gy, float(e.z)))
		var target := Vector3(float(e.x), gy, float(e.z))
		if n == null:
			n = _make_ent_node(e)
			n.position = target
			n.rotation.y = float(e.f)          # orientation finale dès la création : un décor solide ne pivote pas sous les pieds des joueurs
			_ents_root.add_child(n)
			_ent_nodes[id] = n
			if str(e.k) == "runner" and str(e.get("shp", "")) == "voiture":
				SoloSolids.attach_box(n, Vector3(1.9, 1.35, 4.2))          # une voiture : une boîte de sa taille, pas une capsule de piéton
			elif str(e.k) in ["guard", "pest", "runner", "npc", "ally"]:
				SoloSolids.attach_capsule(n)          # en solo, un PNJ ne se traverse pas
		n.visible = str(e.st) in ["on", "hurt", "posed"]
		if str(e.k) == "pest" and str(e.get("shp", "")) == "client":
			_refresh_client(n, e)
		if str(e.k) == "next" and str(step) in ["done", "failed"]:
			n.visible = false          # course finie : le repère esquissé ne reste pas planté
		if str(e.k) == "goal":
			# La bande du but ne se montre que si c'est bien le but du moment (la boussole le désigne) : avant, elle restait plantée
			# pendant toute l'étape, bien avant qu'on ait ramassé quoi que ce soit.
			var on_goal := not (str(step) in ["done", "failed"]) and _is_focus(Vector2(float(e.x), float(e.z)), focus)
			for part in ["Faisceau", "Anneau"]:
				var bp := n.get_node_or_null(part) as Node3D
				if bp != null:
					bp.visible = on_goal
		var sb := n.get_node_or_null("Solide") as CollisionObject3D
		if sb != null:
			sb.collision_layer = SoloSolids.LAYER if n.visible else 0
		var follow := 1.0 if (delta <= 0.0 or str(e.k) == "drop") else minf(delta * 8.0, 1.0)
		n.position = n.position.lerp(target, follow) if n.position.distance_to(target) < 12.0 else target
		if str(e.k) == "pest" and str(e.get("shp", "")) == "vache":
			_moo_sounds(e, n)
		if str(e.k) == "cow":
			var tail := n.get_node_or_null("QueueLevee") as Node3D
			if tail != null:
				tail.visible = float(data.used) - float(data.get("tail_t", -99.0)) < 0.9
			var tt := float(data.get("tail_t", -99.0))
			if tt > -50.0 and float(n.get_meta("tail_seen", -99.0)) != tt:
				n.set_meta("tail_seen", tt)
				var rear := n.global_transform * Vector3(0, 2.2, -2.4)
				if data.has("tail_to"):
					var tto: Array = data.tail_to
					FartFx.jet_to(n, rear, Vector3(float(tto[0]), ground_y(Vector3(float(tto[0]), 0.0, float(tto[1]))) + 0.9, float(tto[1])))          # jet de diarrhée visé sur le voleur
				else:
					FartFx.jet(n, rear, n.global_transform.basis * Vector3(0, 0.22, -1.0))          # salve finale : droit derrière la croupe
				var sfx := get_node_or_null("/root/Sfx")
				if sfx:
					sfx.play_at("cow_jet_%d" % (1 + int(absf(tt) * 7.0) % 2), rear)          # un des deux enregistrements, au hasard (même choix chez tous les pairs)
		if e.has("cone") and str(e.k) == "npc":
			var radar := n.get_node_or_null("Radar") as Node3D
			if radar == null:
				radar = _cone_mesh(float(e.range), float(e.cone), Color(1.0, 0.78, 0.1, 0.3))          # le « radar » d'une victime : ambre (les témoins sont en rouge)
				radar.name = "Radar"
				n.add_child(radar)
			radar.visible = str(e.st) == "on"
		if str(e.st) == "hurt":
			_hurt_victim(e, n, target.y)
		elif str(e.st) == "posed":
			_posed_model(e, n, target.y)
		if str(e.k) in ["guard", "pest", "runner", "npc", "ally", "cow", "sling", "flee"]:
			n.rotation.y = lerp_angle(n.rotation.y, float(e.f), 1.0 if delta <= 0.0 else minf(delta * 8.0, 1.0))
	for id in _ent_nodes.keys():
		if not seen.has(id):
			(_ent_nodes[id] as Node3D).queue_free()
			_ent_nodes.erase(id)
	_refresh_flock(delta)
	_refresh_inspect()
	_refresh_judge()
	_refresh_shot()
	_refresh_rivals(delta)
	_refresh_lamps(delta)
	_refresh_flags()
	_refresh_melt(delta)


## Formation d'oies : un modèle d'oie par entrée de `data.flock`, ailes ouvertes en vol.
func _refresh_flock(delta: float) -> void:
	var flying := bool(data.get("flying", false))
	for g in data.get("flock", []):
		var id := int(g.id)
		var n: Node3D = _flock_nodes.get(id)
		var target := Vector3(float(g.x), float(g.y), float(g.z))
		if n == null:
			n = Node3D.new()
			var m := GooseModel.make_goose(int(g.v))
			m.rotation.y = 0.0               # `make_goose` tourne le modèle de π (il avance vers -Z) ; ici le nœud avance vers +Z
			n.add_child(m)
			n.set_meta("model", m)
			n.position = target
			_ents_root.add_child(n)
			_flock_nodes[id] = n
		var k := 1.0 if delta <= 0.0 else minf(delta * 10.0, 1.0)
		n.position = n.position.lerp(target, k) if n.position.distance_to(target) < 25.0 else target
		n.rotation.y = lerp_angle(n.rotation.y, float(g.f), k)
		var gm := n.get_meta("model") as GooseModel
		gm.flying = flying
		gm.airborne = flying


## L'usine qui fond : plus elle est touchée (`data.melt`, 0 à 1), plus elle s'affaisse et s'étale, couverte d'une nappe verte ; une flaque grandit à son pied.
func _refresh_melt(_delta: float) -> void:
	var f: Node3D = _decor_by_kind.get("fabrique")
	if f == null or data.is_empty():
		return
	var melt := clampf(float(data.get("melt", 0.0)), 0.0, 1.0)
	var corps := f.get_node("Corps") as Node3D
	corps.scale = Vector3(1.0 + 0.12 * melt, lerpf(1.0, 0.18, melt), 1.0 + 0.12 * melt)
	var nappe := corps.get_node("Nappe") as MeshInstance3D
	nappe.visible = melt > 0.02
	(nappe.material_override as StandardMaterial3D).albedo_color = Color(0.45, 0.8, 0.1, 0.1 + 0.5 * melt)
	var flaque := f.get_node("Flaque") as Node3D
	flaque.visible = melt > 0.02
	flaque.scale = Vector3(0.2 + 1.1 * melt, 1.0, 0.2 + 1.1 * melt)


func _make_ent_node(e: Dictionary) -> Node3D:
	var col := Color.html(str(e.col))
	var root := Node3D.new()
	match str(e.k):
		"sling":
			root.add_child(_sling_model())
			return root
		"goal":
			if str(e.get("shp", "")) == "fronde":
				root.add_child(_sling_model())
			var mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 1.4
			cyl.bottom_radius = 1.4
			cyl.height = 12.0
			mi.mesh = cyl
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(col.r, col.g, col.b, PoiBeacon.BAND_ALPHA)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.material_override = mat
			mi.position.y = 6.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.name = "Faisceau"
			PoiBeacon.style(mi)
			root.add_child(mi)
			var ring := TorusMesh.new()           # anneau au sol : on roule ou on marche à travers (aucune collision)
			ring.inner_radius = 2.6
			ring.outer_radius = 3.1
			ring.rings = 32
			ring.ring_segments = 6
			var rm := StandardMaterial3D.new()
			rm.albedo_color = Color(col.r, col.g, col.b, 0.7)
			rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ring.material = rm
			var ri := MeshInstance3D.new()
			ri.mesh = ring
			ri.scale = Vector3(1.0, 0.12, 1.0)
			ri.position.y = 0.12
			ri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ri.name = "Anneau"
			PoiBeacon.style(ri)
			root.add_child(ri)
			return root
		"next":
			var nm := MeshInstance3D.new()
			var nc := CylinderMesh.new()
			nc.top_radius = 1.0
			nc.bottom_radius = 1.0
			nc.height = 9.0
			nm.mesh = nc
			var nmat := StandardMaterial3D.new()
			nmat.albedo_color = Color(col.r, col.g, col.b, 0.09)
			nmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			nmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			nmat.cull_mode = BaseMaterial3D.CULL_DISABLED
			nm.material_override = nmat
			nm.position.y = 4.5
			nm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			PoiBeacon.style(nm)
			root.add_child(nm)
			return root
		"item":
			var k := PropKit.new()
			var scale_item := 1.0
			if str(e.get("shp", "")) == "fut":
				_barrel(k, Vector3.ZERO, col, 1.0)
			elif str(e.get("shp", "")) == "lanterne":
				k = PropKit.lantern(false)
				scale_item = 1.6
			elif str(e.get("shp", "")) == "fil_soutif":
				# Le fil à linge du lavoir : deux poteaux, la corde, le soutien-gorge rose qui pend, une pince manquante.
				for sx in [-1.4, 1.4]:
					k.add_cyl(0.06, 0.07, 2.1, Vector3(sx, 1.05, 0), Color(0.45, 0.32, 0.2), Vector3.ZERO, 6)
				k.add_box(Vector3(2.8, 0.02, 0.02), Vector3(0, 1.95, 0), Color(0.85, 0.82, 0.75))
				for sx in [-0.5, 0.5]:
					k.add_sphere(0.17, Vector3(sx * 0.5 + (-0.05 if sx < 0 else 0.05), 1.62, 0.0), col, Vector3(1.0, 0.85, 0.7), 8)
					k.add_box(Vector3(0.025, 0.3, 0.02), Vector3(sx * 0.62, 1.8, 0.0), col.darkened(0.2))
					k.add_cyl(0.035, 0.035, 0.08, Vector3(sx * 0.62, 1.9, 0.0), Color(0.5, 0.35, 0.2), Vector3.ZERO, 5)
				k.add_box(Vector3(0.7, 0.07, 0.03), Vector3(0, 1.58, 0.0), col.darkened(0.1))
				k.add_box(Vector3(0.2, 0.16, 0.02), Vector3(-1.0, 1.82, 0.0), Color(0.9, 0.9, 0.95))     # une chemise
				k.add_box(Vector3(0.2, 0.16, 0.02), Vector3(1.0, 1.82, 0.0), Color(0.5, 0.7, 0.9))
				scale_item = 1.0
			elif str(e.get("shp", "")) in ["etendoir", "etendoir_vide", "etendoir_soutif"]:
				k = _etendoir_kit(str(e.get("shp", "")) == "etendoir_vide", col, str(e.get("shp", "")) == "etendoir_soutif")
			elif str(e.get("shp", "")) in ["tancarville", "tancarville_vide"]:
				k = _tancarville_kit(col, str(e.get("shp", "")) == "tancarville_vide")
			elif str(e.get("shp", "")) in PropKit.CAR_PARTS:
				k = PropKit.car_part(str(e.get("shp", "")), col)          # pièce de la Sapristi GT de Dylan (m15) : aileron, pot, néons, jantes… chacune reconnaissable
				scale_item = 1.7
			elif str(e.get("shp", "")) == "botte":
				k.append(PropKit.hay_bale(), Transform3D(Basis(Vector3.UP, 0.4), Vector3.ZERO))
			elif str(e.get("shp", "")) == "ticket":
				# Ticket de caisse géant sur son piquet : papier blanc, lignes grises, trois pinces à linge dessinées.
				k.add_cyl(0.04, 0.04, 1.1, Vector3(0, 0.55, 0), Color(0.45, 0.32, 0.2), Vector3.ZERO, 5)
				k.add_box(Vector3(0.45, 0.75, 0.02), Vector3(0, 1.2, 0), Color(0.97, 0.97, 0.94))
				for ly in [1.45, 1.3, 1.15, 1.0]:
					k.add_box(Vector3(0.3, 0.025, 0.025), Vector3(0, ly, -0.012), Color(0.45, 0.45, 0.5))
				for lx in [-0.12, 0.0, 0.12]:
					k.add_box(Vector3(0.04, 0.09, 0.03), Vector3(lx, 0.86, -0.02), Color(0.55, 0.38, 0.2))
			elif str(e.get("shp", "")) == "camembert":
				k.add_cyl(0.42, 0.42, 0.16, Vector3(0, 0.1, 0), Color(0.97, 0.94, 0.8), Vector3.ZERO, 12)
				k.add_cyl(0.43, 0.43, 0.05, Vector3(0, 0.1, 0), Color(0.86, 0.78, 0.55), Vector3.ZERO, 12)
				k.add_box(Vector3(0.3, 0.2, 0.02), Vector3(0, 0.12, 0.42), Color(0.3, 0.6, 0.25))
			else:
				k.add_box(Vector3(0.8, 0.5, 0.6), Vector3(0, 0.25, 0), Color(0.55, 0.4, 0.25))
				k.add_box(Vector3(0.62, 0.1, 0.46), Vector3(0, 0.55, 0), col)
			var kn := k.build()
			kn.scale = Vector3.ONE * scale_item
			root.add_child(kn)
			_add_label(root, str(e.lab), (2.6 if str(e.get("shp", "")) in ["fil_soutif", "ticket", "botte", "etendoir", "etendoir_vide", "etendoir_soutif"] else (1.8 if str(e.get("shp", "")) in ["tancarville", "tancarville_vide"] else 1.5 if str(e.get("shp", "")) in ["fut", "camembert"] else 1.2)) + (1.2 if scale_item > 1.0 else 0.0), col if not (str(e.get("shp", "")) in PropKit.CAR_PARTS) else Color(0.97, 0.95, 0.85))
		"drop":
			var kd := PropKit.new()
			kd.add_sphere(0.2, Vector3.ZERO, Color(0.66, 0.84, 0.03), Vector3(0.8, 1.2, 0.8), 6)
			kd.add_sphere(0.1, Vector3(0, 0.22, 0), Color(0.97, 0.96, 0.92), Vector3.ONE, 5)
			root.add_child(kd.build())
		"splat":
			var ks := PropKit.new()
			ks.add_cyl(0.5, 0.5, 0.03, Vector3(0, 0.03, 0), Color(0.66, 0.84, 0.03), Vector3.ZERO, 8)
			ks.add_cyl(0.25, 0.25, 0.05, Vector3(0.2, 0.04, 0.1), Color(0.97, 0.96, 0.92), Vector3.ZERO, 6)
			root.add_child(ks.build())
		"ally":
			root.add_child(PropKit.hen(col).build())
		"cow":
			# Marguerite sur une remorque de ferme ; la queue levée (nœud « QueueLevee ») n'apparaît que quand elle tire.
			var kt := PropKit.new()
			kt.add_box(Vector3(2.6, 0.18, 4.0), Vector3(0, 0.62, 0), Color(0.5, 0.36, 0.22))
			for sx in [-1.0, 1.0]:
				kt.add_cyl(0.42, 0.42, 0.22, Vector3(sx * 1.3, 0.42, -0.6), Color(0.15, 0.15, 0.17), Vector3(0, 0, PI / 2.0), 10)
				kt.add_box(Vector3(0.1, 0.5, 4.0), Vector3(sx * 1.25, 0.9, 0), Color(0.42, 0.3, 0.18))
			kt.add_box(Vector3(2.5, 0.5, 0.1), Vector3(0, 0.9, -2.0), Color(0.42, 0.3, 0.18))
			kt.add_box(Vector3(0.2, 0.15, 1.4), Vector3(0, 0.55, 2.6), Color(0.3, 0.3, 0.32))
			root.add_child(kt.build())
			var kc := PropKit.cow(1).build()
			kc.position = Vector3(0, 0.7, 0)
			kc.scale = Vector3.ONE * 1.4
			root.add_child(kc)
			var kq := PropKit.new()
			kq.add_cyl(0.07, 0.1, 1.5, Vector3(0, 2.6, -1.5), Color(0.95, 0.93, 0.88), Vector3(-0.15, 0, 0), 6)
			kq.add_sphere(0.2, Vector3(0, 3.4, -1.65), Color(0.32, 0.2, 0.12), Vector3(1, 1.5, 1), 6)
			var kqn := kq.build()
			kqn.name = "QueueLevee"
			kqn.visible = false
			root.add_child(kqn)
			_add_label(root, "Marguerite", 3.0, Color(0.96, 0.94, 0.9))
		_:
			if str(e.get("shp", "")) == "voiture":
				var kcar := PropKit.traffic_car(col, 1).build()           # l'avant du modèle est +Z, comme le nœud : elle roule dans le sens de `f`
				root.add_child(kcar)
				_add_label(root, str(e.lab), 2.4, Color(0.97, 0.9, 0.5))
				return root
			if str(e.get("shp", "")) == "poule":
				root.add_child(PropKit.hen(col).build())
				return root
			if str(e.get("shp", "")) == "vache":          # Titine (m19) : une vraie vache, pas un figurant
				var kv := PropKit.cow(1).build()
				kv.scale = Vector3.ONE * 1.3
				root.add_child(kv)
				_add_label(root, str(e.lab), 2.6, Color(0.96, 0.94, 0.9))
				return root
			if str(e.get("shp", "")) == "client":
				return _make_client(e, root)
			var style := {"headgear": "none", "hair": Color(0.25, 0.18, 0.12)}
			var known := {"gege": -1, "kevin": -4}
			if known.has(str(e.get("shp", ""))):          # un personnage connu : sa propre tenue
				var o: Dictionary = (load("res://scripts/player/player.gd") as GDScript).OUTFITS[int(known[str(e.get("shp", ""))])]
				var mk := CharacterModel.make(o.shirt, o.trousers, o.hat, o.get("style", {}))
				root.set_meta("model", mk)
				mk.rotation.y = PI
				root.add_child(mk)
				return root
			if str(e.get("shp", "")) == "mamie" and str(e.get("pose", "")) != "":
				return _make_miss(e, col, root)
			if str(e.get("shp", "")) == "mamie":      # une Miss du village : cheveux blancs en chignon, lunettes, foulard
				style = {"headgear": "none", "hair": Color(0.86, 0.86, 0.9), "hair_style": "bun", "glasses": true, "scarf": col.lightened(0.5)}
			var m := CharacterModel.make(col, Color(0.2, 0.22, 0.3), col.darkened(0.3), style)
			root.set_meta("model", m)
			m.rotation.y = PI          # le visage d'un CharacterModel regarde -Z ; ce nœud tourne de `f` pour que +Z (le cône de vision, le sens de marche) soit devant : le PNJ marche face à lui
			root.add_child(m)
			if str(e.k) == "flee":
				_splash_stains(root)          # éclaboussé par le jet de Marguerite : taches brunes sur le devant, le visage reste normal
			if str(e.k) == "guard":
				root.add_child(_cone_mesh(float(e.range), float(e.cone)))
	return root


## Sol réel sous un client : le plancher du magasin est relevé au-dessus du terrain (jusqu'à 50 cm, plus que `ground_y`), sinon les clients s'enfoncent dedans.
## Rayon court depuis 80 cm au-dessus du terrain, sur le décor seulement (couche 1) : ni les gondoles, ni les autres PNJ.
func _floor_under(p: Vector3) -> float:
	var w := get_parent() as Node3D
	if w == null or not w.is_inside_tree():
		return p.y
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 0.8, p.z), Vector3(p.x, p.y - 0.3, p.z), 1)
	var hit := w.get_world_3d().direct_space_state.intersect_ray(q)
	return maxf(p.y, float(hit.position.y)) if not hit.is_empty() else p.y


const CLIENT_SHIRTS := [Color(0.25, 0.5, 0.75), Color(0.35, 0.65, 0.4), Color(0.8, 0.45, 0.25), Color(0.6, 0.4, 0.7), Color(0.42, 0.34, 0.62), Color(0.3, 0.6, 0.65), Color(0.75, 0.3, 0.35), Color(0.55, 0.55, 0.62)]
const CLIENT_TROUSERS := [Color(0.2, 0.22, 0.3), Color(0.38, 0.32, 0.25), Color(0.25, 0.3, 0.42)]
const CLIENT_HAIRS := [Color(0.25, 0.18, 0.12), Color(0.55, 0.38, 0.2), Color(0.12, 0.1, 0.1), Color(0.82, 0.82, 0.86), Color(0.7, 0.45, 0.2)]


## Un client du magasin (m24) : tenue variée d'après son numéro (voleurs et honnêtes se ressemblent), panier à la main ; le panier devient un sac une fois payé,
## et un voleur qui a empoché laisse dépasser un fromage de sa manche (`Butin`). Visibilité mise à jour par `_refresh_client`.
func _make_client(e: Dictionary, root: Node3D) -> Node3D:
	var id := int(e.id)
	var style := {"headgear": "cap" if id % 5 == 0 else "none", "hair": CLIENT_HAIRS[id % CLIENT_HAIRS.size()], "glasses": id % 4 == 1}
	if id % 3 == 2:
		style["hair_style"] = "bun"
	var shirt: Color = CLIENT_SHIRTS[id % CLIENT_SHIRTS.size()]
	var m := CharacterModel.make(shirt, CLIENT_TROUSERS[(id / 2) % CLIENT_TROUSERS.size()], shirt.darkened(0.3), style)
	root.set_meta("model", m)
	m.rotation.y = PI
	root.add_child(m)
	var basket := PropKit.new()
	basket.add_box(Vector3(0.36, 0.2, 0.26), Vector3.ZERO, Color(0.85, 0.2, 0.2))
	basket.add_box(Vector3(0.3, 0.05, 0.2), Vector3(0, 0.12, 0), Color(0.95, 0.85, 0.5))
	var bn := basket.build()
	bn.name = "Panier"
	bn.position = Vector3(0.33, 0.78, 0.22)
	root.add_child(bn)
	var bag := PropKit.new()
	bag.add_box(Vector3(0.3, 0.38, 0.2), Vector3(0, 0.0, 0), Color(0.72, 0.55, 0.34))
	bag.add_cyl(0.05, 0.05, 0.5, Vector3(0.06, 0.38, 0), Color(0.88, 0.7, 0.35), Vector3(0.0, 0, 0.3), 6)
	var gn := bag.build()
	gn.name = "Sac"
	gn.position = Vector3(0.33, 0.85, 0.2)
	gn.visible = false
	root.add_child(gn)
	var loot := PropKit.new()
	loot.add_sphere(0.2, Vector3(0, 1.1, 0.17), shirt.darkened(0.15), Vector3(1.5, 1.1, 0.8), 8)          # le manteau qui bombe
	loot.add_cyl(0.22, 0.22, 0.1, Vector3(0, 1.22, 0.33), Color(0.62, 0.42, 0.22), Vector3(1.45, 0, 0), 14)          # la boîte en bois du camembert, bien visible entre les pans du manteau
	loot.add_cyl(0.19, 0.19, 0.06, Vector3(0, 1.22, 0.37), Color(0.98, 0.95, 0.82), Vector3(1.45, 0, 0), 14)          # le fromage, crème
	loot.add_cyl(0.08, 0.08, 0.02, Vector3(0, 1.22, 0.405), Color(0.85, 0.2, 0.2), Vector3(1.45, 0, 0), 10)          # l'étiquette rouge
	var ln := loot.build()
	ln.name = "Butin"
	ln.visible = false
	root.add_child(ln)
	return root


## Panier, sac et butin d'un client selon ce qu'il porte (même état chez tous les pairs : `role`, `paid`, `loot` sont dans les données répliquées).
func _refresh_client(n: Node3D, e: Dictionary) -> void:
	var thief := str(e.get("role", "honest")) == "thief"
	var paid := bool(e.get("paid", false))
	var loot := bool(e.get("loot", false))
	var basket := n.get_node_or_null("Panier") as Node3D
	var bag := n.get_node_or_null("Sac") as Node3D
	var swag := n.get_node_or_null("Butin") as Node3D
	if basket != null:
		basket.visible = (not thief and not paid) or (thief and not loot)
	if bag != null:
		bag.visible = not thief and paid
	if swag != null:
		swag.visible = thief and loot


## Taches brunes sur le devant d'un voleur touché par le jet de Marguerite (m16) : torse, jambes, une coulure ; ni visage ni peau teintés.
func _splash_stains(root: Node3D) -> void:
	var k := PropKit.new()
	var brown := Color(0.36, 0.25, 0.1)
	var wet := Color(0.46, 0.33, 0.12)
	var dark := Color(0.27, 0.18, 0.07)
	# Enduit de la tête aux pieds : devant, dos, flancs, jambes, bras, cheveux/couvre-chef ; seul le visage reste dégagé.
	for sgn in [1.0, -1.0]:
		k.add_sphere(0.26, Vector3(0.0, 1.15, 0.12 * sgn), brown, Vector3(1.5, 1.5, 0.7), 8)          # torse, devant et dos
		k.add_sphere(0.15, Vector3(0.0, 1.38, 0.1 * sgn), dark, Vector3(1.7, 0.9, 0.6), 6)          # épaules
		k.add_sphere(0.12, Vector3(0.2 * sgn, 1.0, 0.0), wet, Vector3(0.7, 1.6, 1.2), 6)          # flancs
		k.add_sphere(0.14, Vector3(0.12 * sgn, 0.55, 0.05), brown, Vector3(1.0, 2.6, 1.0), 6)          # jambes
		k.add_sphere(0.1, Vector3(0.3 * sgn, 1.15, 0.0), dark, Vector3(0.8, 2.2, 0.9), 6)          # bras
		k.add_sphere(0.1, Vector3(0.12 * sgn, 0.12, 0.08), dark, Vector3(1.2, 0.8, 1.6), 6)          # chaussures
	k.add_sphere(0.17, Vector3(0.0, 1.78, -0.05), brown, Vector3(1.3, 0.7, 1.2), 7)          # le dessus de la tête
	k.add_sphere(0.07, Vector3(0.1, 1.62, 0.2), wet, Vector3(1.4, 1.0, 0.5), 6)          # un paquet sur la joue
	k.add_sphere(0.05, Vector3(-0.12, 1.52, 0.21), dark, Vector3(1.0, 2.2, 0.5), 5)          # une coulure sur le menton
	k.add_sphere(0.05, Vector3(0.15, 0.85, 0.24), dark, Vector3(1.0, 2.4, 0.5), 5)          # coulures sur le ventre
	k.add_sphere(0.05, Vector3(-0.1, 0.75, 0.24), dark, Vector3(1.0, 2.4, 0.5), 5)
	root.add_child(k.build())


## Une Miss du calendrier (m18) : mamie en maillot une pièce rétro, figée dans sa pose de mannequin sur une serviette de plage rayée.
## `look` (fiche de mission) : motif, bonnet, capeline, lunettes, perles, bouée, et l'accessoire posé à côté (`prop` : "transat", "poule", "thermos", "parasol").
func _make_miss(e: Dictionary, col: Color, root: Node3D) -> Node3D:
	var look: Dictionary = e.get("look", {}) if e.get("look", {}) is Dictionary else {}
	var style := {"headgear": "none", "hair": Color(0.88, 0.88, 0.92), "hair_style": "bun", "glasses": not bool(look.get("lunettes", false)),
		"swimsuit": col, "swim_pattern": str(look.get("motif", "")), "footwear": "tongs", "shoes": col.lightened(0.35),
		"pearls": bool(look.get("perles", false)), "sunglasses": bool(look.get("lunettes", false)), "skin": Color(0.97, 0.82, 0.7)}
	var bonnet := str(look.get("bonnet", ""))
	if bonnet == "noel":
		style["swim_cap"] = "noel"
	elif bonnet != "":
		style["swim_cap"] = Color.html(bonnet)
	if str(look.get("capeline", "")) != "":
		style["capeline"] = Color.html(str(look.capeline))
	if str(look.get("bouee", "")) != "":
		style["ring"] = Color.html(str(look.bouee))
	var pose := str(e.get("pose", ""))
	# Serviette de plage sous la Miss (rayures blanches), un peu plus longue quand elle est allongée.
	var k := PropKit.new()
	var lying := pose in ["allongee", "phoque"]
	var tw := Vector3(2.0 if pose == "allongee" else 1.1, 0.03, 1.2 if pose == "allongee" else (2.1 if lying else 1.3))
	var tcol := col.lightened(0.45)
	k.add_box(tw, Vector3(0, 0.015, 0), tcol)
	for i in 3:
		var t := (float(i) - 1.0) * 0.3
		if pose == "allongee":
			k.add_box(Vector3(0.14, 0.034, tw.z), Vector3(t * tw.x, 0.016, 0), Color(0.98, 0.97, 0.93))
		else:
			k.add_box(Vector3(tw.x, 0.034, 0.14), Vector3(0, 0.016, t * tw.z), Color(0.98, 0.97, 0.93))
	root.add_child(k.build())
	var decor: Array = (look.get("decor", []) as Array).duplicate() if look.get("decor", []) is Array else []
	if str(look.get("prop", "")) != "":
		decor.append(str(look.prop))
	for item in decor:
		var dn := _miss_decor(str(item), col)
		if dn != null:
			root.add_child(dn)
		_miss_solids(str(item), root)
	root.set_meta("miss", true)
	var m := CharacterModel.make(col, col, col.darkened(0.3), style)
	m.pose = pose
	m.pose_override = {"speed": 0.0}
	root.set_meta("model", m)
	m.rotation.y = PI          # le visage regarde -Z : le nœud tourne de `f`, +Z (vers l'objectif) devant
	root.add_child(m)
	return root


## Décor de séance photo d'une Miss (repère de la Miss : elle est à l'origine, l'objectif est devant elle, en +Z ; le décor va derrière et sur les côtés).
## Tout est construit à l'identique chez chaque pair, à partir du seul nom du décor : rien n'est répliqué en plus.
func _miss_decor(kind: String, col: Color) -> Node3D:
	var k := PropKit.new()
	var white := Color(0.98, 0.97, 0.93)
	var wood := Color(0.62, 0.45, 0.28)
	match kind:
		"transat":
			# Transat en bois et toile rayée, retourné : son dossier est dans le dos de la Miss.
			for sx in [-1.0, 1.0]:
				k.add_box(Vector3(0.06, 0.06, 1.5), Vector3(sx * 0.33, 0.28, 0.1), wood, Vector3(-0.12, 0, 0))
				k.add_box(Vector3(0.06, 1.1, 0.06), Vector3(sx * 0.33, 0.7, 0.62), wood, Vector3(0.85, 0, 0))      # montants du dossier : le haut part vers l'arrière
				k.add_box(Vector3(0.06, 0.4, 0.06), Vector3(sx * 0.33, 0.2, -0.55), wood)
			k.add_box(Vector3(0.62, 0.03, 0.7), Vector3(0, 0.33, -0.15), Color(0.95, 0.5, 0.2), Vector3(-0.1, 0, 0))
			# Toile du dossier, inclinée vers l'arrière (bas contre l'assise, haut derrière la tête) : la Miss s'y adosse au lieu d'avoir la tête dedans.
			k.add_box(Vector3(0.62, 0.9, 0.03), Vector3(0, 0.68, 0.64), Color(0.95, 0.5, 0.2), Vector3(0.85, 0, 0))
			for i in 3:
				k.add_box(Vector3(0.1, 0.92, 0.035), Vector3(-0.2 + 0.2 * float(i), 0.68, 0.645), white, Vector3(0.85, 0, 0))
			var tn := k.build()
			tn.rotation.y = PI
			return tn
		"thermos":
			k.add_cyl(0.07, 0.07, 0.34, Vector3(0.75, 0.17, -0.3), Color(0.2, 0.45, 0.75))
			k.add_cyl(0.075, 0.075, 0.08, Vector3(0.75, 0.38, -0.3), Color(0.85, 0.85, 0.88))
			k.add_cyl(0.06, 0.05, 0.08, Vector3(0.55, 0.04, -0.45), Color(0.85, 0.85, 0.88))
		"parasol":
			# Parasol de plage planté derrière elle : mât un peu penché, toile en cône ouvert vers le bas (pointe en haut), bordure festonnée bicolore.
			var top := Vector3(-1.25, 2.45, -0.7)
			k.add_cyl(0.03, 0.03, 2.45, Vector3(-1.1, 1.22, -0.7), Color(0.9, 0.9, 0.88), Vector3(0, 0, 0.12))
			k.add_cyl(0.06, 1.25, 0.42, top + Vector3(0, -0.12, 0), col.lightened(0.3), Vector3.ZERO, 8)
			for i in 16:         # festons
				var a := TAU * float(i) / 16.0
				k.add_sphere(0.09, top + Vector3(cos(a) * 1.22, -0.34, sin(a) * 1.22), col.lightened(0.3) if i % 2 == 0 else white, Vector3(1, 0.6, 1), 5)
			k.add_sphere(0.07, top + Vector3(0, 0.12, 0), col, Vector3.ONE, 6)
		"projecteur":
			# Matériel de studio : trépied, parapluie réflecteur argenté tourné vers la Miss, et un flash.
			var px := 2.1
			var pz := -0.2          # sur le côté, un peu en retrait : il éclaire la Miss sans boucher la vue
			for i in 3:
				var a := TAU * float(i) / 3.0
				k.add_cyl(0.015, 0.015, 1.5, Vector3(px + cos(a) * 0.25, 0.7, pz + sin(a) * 0.25), Color(0.15, 0.15, 0.17), Vector3(sin(a) * 0.18, 0, -cos(a) * 0.18), 4)
			k.add_cyl(0.02, 0.02, 0.9, Vector3(px, 1.75, pz), Color(0.15, 0.15, 0.17), Vector3.ZERO, 4)
			k.add_box(Vector3(0.22, 0.16, 0.2), Vector3(px, 2.2, pz), Color(0.12, 0.12, 0.14))
			var face := Basis.looking_at(Vector3(-px, -1.0, -pz).normalized(), Vector3.UP)
			var um := k.build()
			var ku := PropKit.new()
			ku.add_cyl(0.04, 0.5, 0.28, Vector3(0, 0, 0.0), Color(0.86, 0.88, 0.92), Vector3(-PI / 2.0, 0, 0), 10)
			ku.add_cyl(0.02, 0.02, 0.7, Vector3(0, 0, -0.35), Color(0.15, 0.15, 0.17), Vector3(PI / 2.0, 0, 0), 4)
			var un := ku.build()
			un.position = Vector3(px, 2.35, pz) + face.z * 0.45
			un.basis = face
			um.add_child(un)
			return um
		"fond":
			# Fond de studio : deux pieds, une barre, un rouleau de papier pastel qui descend et s'étale sous ses pieds.
			var paper := col.lightened(0.7)
			for sx in [-1.0, 1.0]:
				k.add_cyl(0.025, 0.025, 2.9, Vector3(sx * 1.9, 1.45, -1.4), Color(0.2, 0.2, 0.22), Vector3.ZERO, 4)
				k.add_box(Vector3(0.6, 0.03, 0.06), Vector3(sx * 1.9, 0.02, -1.4), Color(0.2, 0.2, 0.22))
			k.add_cyl(0.07, 0.07, 3.9, Vector3(0, 2.85, -1.4), paper.darkened(0.1), Vector3(0, 0, PI / 2.0), 8)
			k.add_box(Vector3(3.6, 2.6, 0.02), Vector3(0, 1.55, -1.42), paper)
			k.add_box(Vector3(3.6, 0.02, 2.2), Vector3(0, 0.012, -0.3), paper)
			k.add_cyl(0.25, 0.25, 3.6, Vector3(0, 0.25, -1.17), paper, Vector3(0, 0, PI / 2.0), 8)
		"fleurs":
			var pots: Array = [_arch(col)]
			for p in [Vector3(-1.1, 0, -0.5), Vector3(1.1, 0, -0.5), Vector3(-0.6, 0, -1.1), Vector3(0.6, 0, -1.1)]:
				var fp := PropKit.flowerpot().build()
				fp.position = p
				fp.scale = Vector3.ONE * 1.4
				pots.append(fp)
			return _miss_bundle(pots)
		"caddie":
			var cd := PropKit.caddie().build()
			cd.position = Vector3(1.3, 0, -0.5)
			cd.rotation.y = 0.5
			var kc := PropKit.new()
			for i in 4:      # rempli de surgelés et d'une bouée de rechange
				kc.add_box(Vector3(0.22, 0.12, 0.3), Vector3(1.3 + 0.1 * float(i % 2) - 0.05, 0.5 + 0.12 * float(i / 2), -0.5 + 0.12 * float(i % 2)), [Color(0.5, 0.8, 0.95), Color(0.95, 0.95, 1.0), Color(0.3, 0.5, 0.85), Color(0.9, 0.4, 0.3)][i])
			return _miss_bundle([cd, kc.build()])
		"piscine":
			# Piscine hors-sol ronde derrière elle : paroi bleue, margelle blanche, eau turquoise, flamant rose gonflable.
			var c := Vector3(0, 0, -3.3)
			k.add_cyl(2.1, 2.1, 0.85, c + Vector3(0, 0.425, 0), Color(0.25, 0.55, 0.85), Vector3.ZERO, 20)
			k.add_cyl(2.18, 2.18, 0.08, c + Vector3(0, 0.88, 0), white, Vector3.ZERO, 20)
			k.add_cyl(2.02, 2.02, 0.04, c + Vector3(0, 0.89, 0), Color(0.35, 0.85, 0.9), Vector3.ZERO, 20)
			var pink := Color(1.0, 0.5, 0.7)
			k.add_cyl(0.5, 0.5, 0.18, c + Vector3(0.7, 0.95, 0.3), pink, Vector3.ZERO, 12)
			k.add_cyl(0.07, 0.09, 0.8, c + Vector3(0.7, 1.35, -0.1), pink, Vector3(-0.3, 0, 0), 6)
			k.add_sphere(0.14, c + Vector3(0.7, 1.75, -0.18), pink, Vector3.ONE, 8)
			k.add_box(Vector3(0.07, 0.07, 0.2), c + Vector3(0.7, 1.72, -0.02), Color(0.15, 0.12, 0.12))
			for sx in [-1.0, 1.0]:      # échelle
				k.add_box(Vector3(0.04, 1.1, 0.04), c + Vector3(1.3 + sx * 0.22, 0.55, 1.75), Color(0.85, 0.86, 0.88), Vector3(0.25, 0, 0))
		"etang":
			# Petit étang : eau sombre, berge, roseaux, nénuphars, et trois oies qui jugent la séance.
			var c2 := Vector3(0, 0, -3.6)
			k.add_cyl(3.1, 3.1, 0.04, c2 + Vector3(0, 0.03, 0), Color(0.42, 0.36, 0.25), Vector3.ZERO, 20)
			k.add_cyl(2.8, 2.8, 0.05, c2 + Vector3(0, 0.05, 0), Color(0.25, 0.5, 0.62), Vector3.ZERO, 20)
			for i in 12:
				var a := float(i) * 0.53 + 0.3
				var r := 2.9 + 0.2 * sin(float(i) * 2.1)
				if absf(sin(a) * r) > 2.0 and sin(a) > 0.0:
					continue          # pas de roseaux entre elle et l'eau
				k.add_cyl(0.025, 0.03, 1.2 + 0.3 * sin(float(i)), c2 + Vector3(cos(a) * r, 0.6, sin(a) * r), Color(0.45, 0.6, 0.3), Vector3.ZERO, 4)
				k.add_sphere(0.05, c2 + Vector3(cos(a) * r, 1.25 + 0.3 * sin(float(i)), sin(a) * r), Color(0.5, 0.35, 0.2), Vector3(1, 2.2, 1), 5)
			for p in [Vector3(-1.0, 0.08, 0.6), Vector3(0.9, 0.08, -0.7), Vector3(0.2, 0.08, 1.2)]:
				k.add_cyl(0.25, 0.25, 0.02, c2 + p, Color(0.3, 0.6, 0.3), Vector3.ZERO, 8)
			var nodes: Array = [k.build()]
			for g in [[Vector3(-2.2, 0.0, -1.2), 0.5, 0], [Vector3(1.0, 0.0, -3.4), -0.4, 1], [Vector3(2.4, 0.0, -1.6), -1.2, 2]]:
				var goose := GooseModel.make_goose(int(g[2]))
				var gn := Node3D.new()
				gn.add_child(goose)
				gn.position = g[0]
				gn.rotation.y = float(g[1]) + PI
				nodes.append(gn)
			var pond := _miss_bundle(nodes)
			pond.scale = Vector3.ONE * 0.8          # tient dans la zone libre de 5,5 m choisie pour elle
			return pond
		"tracteur":
			# Vieux tracteur garé de profil derrière elle : capot vert, cabine, grandes roues arrière, gyrophare.
			var vert := Color(0.25, 0.55, 0.3)
			var dark := Color(0.15, 0.13, 0.12)
			var t := Vector3(0.3, 0, -2.4)
			k.add_box(Vector3(2.2, 1.0, 1.3), t + Vector3(-0.8, 1.05, 0), vert)
			k.add_box(Vector3(0.3, 0.5, 1.0), t + Vector3(-1.95, 0.75, 0), Color(0.78, 0.22, 0.18))
			k.add_box(Vector3(1.3, 1.5, 1.6), t + Vector3(0.9, 1.8, 0), vert)
			k.add_box(Vector3(1.1, 0.75, 1.62), t + Vector3(0.95, 2.05, 0), Color(0.55, 0.72, 0.82))
			k.add_box(Vector3(1.5, 0.12, 1.9), t + Vector3(0.9, 2.62, 0), Color(0.78, 0.22, 0.18))
			k.add_sphere(0.1, t + Vector3(0.9, 2.75, 0), Color(1.0, 0.6, 0.1), Vector3.ONE, 6)
			k.add_cyl(0.07, 0.07, 1.0, t + Vector3(-1.4, 2.0, -0.4), Color(0.3, 0.3, 0.32), Vector3.ZERO, 6)
			for w in [[1.0, 0.85, 0.5], [-1.3, 0.45, 0.32]]:
				for sz in [-1.0, 1.0]:
					k.add_cyl(float(w[1]), float(w[1]), float(w[2]), t + Vector3(float(w[0]), float(w[1]), sz * 0.95), dark, Vector3(PI / 2.0, 0, 0), 14)
					k.add_cyl(float(w[1]) * 0.45, float(w[1]) * 0.45, float(w[2]) + 0.02, t + Vector3(float(w[0]), float(w[1]), sz * 0.95), Color(0.9, 0.75, 0.2), Vector3(PI / 2.0, 0, 0), 10)
			return _miss_bundle([k.build(), _hay(Vector3(-1.7, 0, -0.5), 0.3), _hay(Vector3(1.8, 0, -0.4), 1.2)])      # deux bottes de foin pour la pose
		"foin":
			return _miss_bundle([_hay(Vector3(1.4, 0, -0.9), 0.4), _hay(Vector3(-1.6, 0, -1.1), -0.3), _hay(Vector3(-1.0, 1.3, -1.3), 1.4)])
		"poule":
			var hen := PropKit.hen(Color(0.96, 0.94, 0.88)).build()
			hen.position = Vector3(-0.15, 0.03, 0.6)
			hen.rotation.y = 0.6
			return hen
		"fanions":
			for sx in [-1.0, 1.0]:
				k.add_cyl(0.04, 0.05, 2.8, Vector3(sx * 2.4, 1.4, -1.3), wood, Vector3.ZERO, 6)
			var bn := PropKit.bunting(4.8).build()
			bn.position = Vector3(-2.4, 2.7, -1.3)
			return _miss_bundle([k.build(), bn])
		"paravent":
			# Paravent de plage rayé, planté contre le vent de novembre.
			for i in 5:
				var x := -1.6 + 0.8 * float(i)
				k.add_cyl(0.025, 0.025, 1.5, Vector3(x, 0.65, -1.2 - 0.15 * sin(float(i))), wood, Vector3.ZERO, 4)
				if i < 4:
					k.add_box(Vector3(0.8, 1.1, 0.02), Vector3(x + 0.4, 0.75, -1.2 - 0.15 * sin(float(i) + 0.5)), col.lightened(0.25) if i % 2 == 0 else white)
		"sapin":
			# Sapin de Noël garni : trois cônes, boules, étoile.
			var st := Vector3(1.4, 0, -0.9)
			k.add_cyl(0.1, 0.12, 0.4, st + Vector3(0, 0.2, 0), Color(0.45, 0.3, 0.18), Vector3.ZERO, 6)
			for j in 3:
				k.add_cyl(0.05, 0.75 - 0.18 * float(j), 0.9, st + Vector3(0, 0.75 + 0.5 * float(j), 0), Color(0.18, 0.45, 0.25), Vector3.ZERO, 10)
			for i in 9:
				var a := float(i) * 2.1
				var hgt := 0.55 + 0.17 * float(i)
				var rr := 0.62 - 0.065 * float(i)
				k.add_sphere(0.07, st + Vector3(cos(a) * rr, hgt, sin(a) * rr), [Color(0.85, 0.15, 0.2), Color(0.95, 0.8, 0.2), Color(0.3, 0.5, 0.9)][i % 3], Vector3.ONE, 6)
			k.add_sphere(0.12, st + Vector3(0, 2.25, 0), Color(1.0, 0.85, 0.2), Vector3(1, 1, 0.4), 5, true)
			for i in 3:      # cadeaux au pied
				k.add_box(Vector3(0.3, 0.25, 0.3), st + Vector3(-0.5 + 0.35 * float(i), 0.125, 0.55), [Color(0.85, 0.15, 0.2), Color(0.3, 0.5, 0.9), Color(0.95, 0.8, 0.2)][i])
		_:
			return null
	return k.build()


## Collisions des décors de séance photo : formes simples, immobiles, construites à l'identique chez tous les pairs (serveur compris), sur la couche
## des murs (1), comme la halle de la fabrique : on ne traverse ni la piscine, ni l'étang, ni le tracteur, en solo comme en ligne.
## Même repère que `_miss_decor` (la Miss à l'origine, l'objectif en +Z). Chaque forme : [type, taille, position, lacet].
const MISS_SOLIDS := {
	"transat": [["box", Vector3(0.75, 0.6, 1.5), Vector3(0, 0.3, -0.05), 0.0]],
	"thermos": [["cyl", Vector2(0.12, 0.45), Vector3(0.75, 0.22, -0.3), 0.0]],
	"parasol": [["cyl", Vector2(0.08, 2.4), Vector3(-1.1, 1.2, -0.7), 0.0]],
	"projecteur": [["cyl", Vector2(0.32, 2.4), Vector3(2.1, 1.2, -0.2), 0.0]],
	"fond": [["box", Vector3(3.9, 2.9, 0.3), Vector3(0, 1.45, -1.4), 0.0]],
	"fleurs": [["box", Vector3(0.15, 2.4, 0.15), Vector3(-1.2, 1.2, -1.0), 0.0], ["box", Vector3(0.15, 2.4, 0.15), Vector3(1.2, 1.2, -1.0), 0.0],
		["cyl", Vector2(0.34, 0.6), Vector3(-1.1, 0.3, -0.5), 0.0], ["cyl", Vector2(0.34, 0.6), Vector3(1.1, 0.3, -0.5), 0.0],
		["cyl", Vector2(0.34, 0.6), Vector3(-0.6, 0.3, -1.1), 0.0], ["cyl", Vector2(0.34, 0.6), Vector3(0.6, 0.3, -1.1), 0.0]],
	"caddie": [["box", Vector3(0.6, 1.0, 1.05), Vector3(1.3, 0.5, -0.5), 0.5]],
	"piscine": [["cyl", Vector2(2.2, 1.0), Vector3(0, 0.5, -3.3), 0.0], ["box", Vector3(0.6, 1.1, 0.4), Vector3(1.3, 0.55, -1.5), 0.0]],
	# Étang (décor réduit à 0,8) : l'eau ne se traverse pas (pas de baignade), les oies non plus.
	"etang": [["cyl", Vector2(2.3, 0.6), Vector3(0, 0.3, -2.88), 0.0], ["cyl", Vector2(0.35, 1.0), Vector3(-1.76, 0.5, -0.96), 0.0],
		["cyl", Vector2(0.35, 1.0), Vector3(0.8, 0.5, -2.72), 0.0], ["cyl", Vector2(0.35, 1.0), Vector3(1.92, 0.5, -1.28), 0.0]],
	"tracteur": [["box", Vector3(4.3, 2.8, 2.1), Vector3(0.1, 1.4, -2.4), 0.0], ["box", Vector3(1.4, 1.4, 1.4), Vector3(-1.7, 0.7, -0.5), 0.3],
		["box", Vector3(1.4, 1.4, 1.4), Vector3(1.8, 0.7, -0.4), 1.2]],
	"foin": [["box", Vector3(1.4, 1.4, 1.4), Vector3(1.4, 0.7, -0.9), 0.4], ["box", Vector3(1.4, 2.7, 1.4), Vector3(-1.4, 1.35, -1.15), -0.3]],
	"poule": [["cyl", Vector2(0.25, 0.6), Vector3(-0.15, 0.3, 0.6), 0.0]],
	"fanions": [["cyl", Vector2(0.08, 2.8), Vector3(-2.4, 1.4, -1.3), 0.0], ["cyl", Vector2(0.08, 2.8), Vector3(2.4, 1.4, -1.3), 0.0]],
	"paravent": [["box", Vector3(3.4, 1.5, 0.35), Vector3(0, 0.75, -1.25), 0.0]],
	"sapin": [["cyl", Vector2(0.75, 2.3), Vector3(1.4, 1.15, -0.9), 0.0], ["box", Vector3(1.1, 0.3, 0.35), Vector3(1.25, 0.15, -0.35), 0.0]],
}


func _miss_solids(kind: String, root: Node3D) -> void:
	for spec in MISS_SOLIDS.get(kind, []):
		var sb := StaticBody3D.new()
		sb.name = "Solide_" + kind
		var cs := CollisionShape3D.new()
		if str(spec[0]) == "box":
			var bs := BoxShape3D.new()
			bs.size = spec[1]
			cs.shape = bs
		else:
			var cy := CylinderShape3D.new()
			cy.radius = (spec[1] as Vector2).x
			cy.height = (spec[1] as Vector2).y
			cs.shape = cy
		sb.position = spec[2]
		sb.rotation.y = float(spec[3])
		sb.add_child(cs)
		root.add_child(sb)


func _miss_bundle(nodes: Array) -> Node3D:
	var b := Node3D.new()
	for n in nodes:
		if (n as Node).get_parent() != null:
			(n as Node).get_parent().remove_child(n)
		b.add_child(n)
	return b


func _hay(pos: Vector3, yaw: float) -> Node3D:
	var hb := PropKit.hay_bale().build()
	hb.position = pos
	hb.rotation.y = yaw
	return hb


## Arche fleurie derrière la Miss (décor « fleurs »).
func _arch(col: Color) -> Node3D:
	var k := PropKit.new()
	var wood := Color(0.92, 0.9, 0.86)
	for sx in [-1.0, 1.0]:
		k.add_box(Vector3(0.1, 2.3, 0.1), Vector3(sx * 1.2, 1.15, -1.0), wood)
	for i in 9:
		var a := PI * float(i) / 8.0
		var p := Vector3(-cos(a) * 1.2, 2.3 + sin(a) * 0.5, -1.0)
		k.add_sphere(0.16, p, [Color(1.0, 0.55, 0.7), Color(1.0, 0.95, 0.95), col.lightened(0.4)][i % 3], Vector3.ONE, 6)
		k.add_sphere(0.12, p + Vector3(0, -0.12, 0.05), Color(0.35, 0.6, 0.3), Vector3.ONE, 5)
	return k.build()


# --- Décors propres à une mission (statiques, construits à l'identique chez tous les pairs) -----------------------------------------------------

## Décor d'après sa fiche {"kind", "at", "yaw", …}. Repère local : l'avant (côté des joueurs) est -Z, les jurés sont assis côté +Z.
## Étendoir de jardin (m20) : deux poteaux, deux fils, du linge de campagne sur les deux fils. Chaque étendoir du village est plein, ou porte
## déjà son propre soutien-gorge rose (`soutif`) ; seul celui de la coupable (`vide`) garde une place vide sur le fil du haut, avec une pince
## seule : c'est là que manque le soutien-gorge rose. `col` : couleur de la fausse piste (serviette ou chaussette) sur le fil du bas.
func _etendoir_kit(vide: bool, col: Color, soutif := false) -> PropKit:
	var k := PropKit.new()
	for sx in [-1.3, 1.3]:
		k.add_cyl(0.05, 0.06, 1.9, Vector3(sx, 0.95, 0), Color(0.45, 0.32, 0.2), Vector3.ZERO, 6)
	for ly in [1.8, 1.45]:
		k.add_box(Vector3(2.6, 0.02, 0.02), Vector3(0, ly, 0), Color(0.85, 0.82, 0.75))
	var linge := [Color(0.5, 0.7, 0.9), Color(0.96, 0.96, 0.92), Color(0.35, 0.45, 0.35), Color(0.9, 0.8, 0.3), Color(0.96, 0.96, 0.92), Color(0.55, 0.35, 0.3)]
	for i in 6:
		var lx := -1.0 + 0.4 * float(i)
		if i == 2 and vide:
			k.add_cyl(0.03, 0.03, 0.08, Vector3(lx, 1.78, 0), Color(0.5, 0.35, 0.2), Vector3.ZERO, 5)     # la pince est restée, le soutif non
			continue
		if i == 2 and soutif:
			_soutif_rose(k, Vector3(lx, 1.8, 0))                                                         # son soutif à elle, bien en place
			continue
		k.add_box(Vector3(0.3, 0.32 if i % 2 == 0 else 0.22, 0.02), Vector3(lx, 1.62 if i % 2 == 0 else 1.67, 0), linge[i])
	# Fil du bas : plein lui aussi (torchons, chaussettes), la pièce de couleur au bout.
	var bas := [Color(0.96, 0.96, 0.92), Color(0.62, 0.3, 0.3), Color(0.45, 0.55, 0.75), Color(0.96, 0.96, 0.92), Color(0.4, 0.4, 0.42)]
	for i in 5:
		var bh := 0.26 if i % 2 == 0 else 0.18
		k.add_box(Vector3(0.28, bh, 0.02), Vector3(-1.0 + 0.4 * float(i), 1.45 - bh * 0.5 - 0.01, 0), bas[i])
	k.add_sphere(0.1, Vector3(1.0, 1.33, 0), col, Vector3(1.0, 0.7, 0.4), 6)             # serviette ou chaussette de couleur : fausse piste
	return k


## Soutien-gorge rose suspendu à un fil (centre du fil en `at`) : deux pinces, deux bretelles, deux bonnets, la bande.
func _soutif_rose(k: PropKit, at: Vector3) -> void:
	var rose := Color(1.0, 0.36, 0.62)
	for sx in [-1.0, 1.0]:
		k.add_cyl(0.03, 0.03, 0.09, at + Vector3(sx * 0.17, 0.0, 0.0), Color(0.5, 0.35, 0.2), Vector3.ZERO, 5)
		k.add_box(Vector3(0.03, 0.17, 0.02), at + Vector3(sx * 0.17, -0.1, 0.0), rose.darkened(0.15))
		k.add_sphere(0.14, at + Vector3(sx * 0.12, -0.3, 0.0), rose, Vector3(1.0, 0.85, 0.6), 8)
	k.add_box(Vector3(0.6, 0.07, 0.04), at + Vector3(0, -0.4, 0.0), rose.darkened(0.08))


## « Tancarville » (m20) : petit étendoir pliant en accordéon, quatre pieds et trois barres de chaque côté, plein de linge menu, avec une pièce
## de couleur (fausse piste). `vide` (la coupable) : une place vide au milieu de la barre du haut, une pince seule, un fil rose qui pend jusqu'au sol.
func _tancarville_kit(col: Color, vide := false) -> PropKit:
	var k := PropKit.new()
	for sz in [-0.3, 0.3]:
		for sx in [-0.4, 0.4]:
			k.add_box(Vector3(0.03, 1.0, 0.03), Vector3(sx, 0.5, sz), Color(0.62, 0.5, 0.32), Vector3(0, 0, 0.0))
	for by in [0.95, 0.7, 0.45]:
		k.add_box(Vector3(0.9, 0.025, 0.025), Vector3(0, by, 0.3), Color(0.7, 0.58, 0.38))
		k.add_box(Vector3(0.9, 0.025, 0.025), Vector3(0, by, -0.3), Color(0.7, 0.58, 0.38))
	var menu := [Color(0.96, 0.96, 0.92), Color(0.5, 0.7, 0.9), Color(0.9, 0.8, 0.3), Color(0.7, 0.7, 0.72), Color(0.96, 0.96, 0.92), Color(0.55, 0.35, 0.3)]
	var n := 0
	for sz in [0.3, -0.3]:
		for by in [0.95, 0.7, 0.45]:
			for sx in [-0.27, 0.0, 0.27]:
				n += 1
				var trou: bool = vide and by == 0.95 and sx == 0.0
				if trou:
					if sz > 0.0:
						k.add_cyl(0.022, 0.022, 0.06, Vector3(sx, by - 0.01, sz), Color(0.5, 0.35, 0.2), Vector3.ZERO, 5)     # la pince seule
						k.add_box(Vector3(0.012, by - 0.02, 0.012), Vector3(sx + 0.02, (by - 0.02) * 0.5, sz + 0.02), col)     # le fil rose qui pend
						k.add_box(Vector3(0.9, 0.012, 0.012), Vector3(sx + 0.47, 0.01, sz + 0.06), col, Vector3(0, -0.25, 0))  # puis file dans l'herbe
					continue
				if not vide and sz < 0.0 and by == 0.7 and sx == 0.27:
					k.add_sphere(0.08, Vector3(sx, by - 0.08, sz), col, Vector3(1.0, 0.7, 0.4), 6)   # la pièce de couleur : fausse piste
					continue
				var h := 0.16 if n % 2 == 0 else 0.12
				k.add_box(Vector3(0.2, h, 0.02), Vector3(sx, by - h * 0.5 - 0.015, sz), menu[n % menu.size()])
	return k


func _make_decor(d: Dictionary) -> Node3D:
	match str(d.get("kind", "")):
		"etendoir":
			var ek := _etendoir_kit(bool(d.get("vide", false)), Color(str(d.get("col", "#ff8fb1"))))
			var en := ek.build()
			en.name = "Etendoir"
			return en
		"jury":
			return _make_jury_stand(d)
		"cave":
			return _make_cave(d)
		"fabrique":
			return _make_fabrique(d)
		"pnj":
			return _make_pnj(d)
		"plage":
			return _make_plage(d)
		"paille":
			return _make_paille(d)
	return null


## Piste balisée de bottes de paille (descente de caisses à savon, m25) : une rangée continue de chaque côté d'une ligne médiane lissée (spline de Catmull-Rom
## passant par `path`, décalages en mètres depuis `at`), `half` = demi-largeur roulable. Les bottes sont solides (calque 1, pas d'escalade) : la caisse rebondit dessus
## au lieu de quitter la piste. Les écarts `gaps` ([s0, s1] en m le long de la piste) ménagent des ouvertures.
func _make_paille(d: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "PistePaille"
	var c := place_pos(d.at, false)
	var ctrl: Array[Vector2] = []
	for q in d.get("path", []):
		ctrl.append(Vector2(float(q[0]), float(q[1])))
	var half := float(d.get("half", 3.0))
	var line: Array[Vector2] = []
	for i in ctrl.size() - 1:
		var p0 := ctrl[maxi(i - 1, 0)]
		var p1 := ctrl[i]
		var p2 := ctrl[i + 1]
		var p3 := ctrl[mini(i + 2, ctrl.size() - 1)]
		var n := maxi(int(p1.distance_to(p2) / 0.5), 2)
		for k in n:
			var t := float(k) / float(n)
			line.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
	if not ctrl.is_empty():
		line.append(ctrl[ctrl.size() - 1])
	var xfs: Array[Transform3D] = []
	var gaps: Array = d.get("gaps", [])
	for side in [-1.0, 1.0]:
		var last := Vector2(INF, INF)
		var s_acc := 0.0
		for i in line.size():
			if i > 0:
				s_acc += line[i].distance_to(line[i - 1])
			var dir: Vector2 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
			var pos: Vector2 = line[i] + Vector2(-dir.y, dir.x) * side * (half + 0.7)
			if last.x != INF and pos.distance_to(last) < 1.3:
				continue
			var open := false
			for g in gaps:
				open = open or (s_acc >= float(g[0]) and s_acc <= float(g[1]))
			last = pos
			if open:
				continue
			var ax := Vector3(dir.x, 0, dir.y)
			var basis := Basis(ax, Vector3.UP, ax.cross(Vector3.UP))
			var y := ground_y(Vector3(c.x + pos.x, 0, c.z + pos.y)) - c.y - 0.06
			xfs.append(Transform3D(basis, Vector3(pos.x, y, pos.y)))
	var kit := PropKit.hay_bale()
	var mm_body := MultiMesh.new()
	mm_body.transform_format = MultiMesh.TRANSFORM_3D
	mm_body.mesh = kit.mesh()
	mm_body.instance_count = xfs.size()
	var mm_line := MultiMesh.new()
	mm_line.transform_format = MultiMesh.TRANSFORM_3D
	mm_line.mesh = kit.outline_mesh()
	mm_line.instance_count = xfs.size()
	for i in xfs.size():
		mm_body.set_instance_transform(i, xfs[i])
		mm_line.set_instance_transform(i, xfs[i])
	var a := MultiMeshInstance3D.new()
	a.name = "BottesDePaille"
	a.multimesh = mm_body
	root.add_child(a)
	var b := MultiMeshInstance3D.new()
	b.name = "BottesContour"
	b.multimesh = mm_line
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(b)
	var walls := StaticBody3D.new()
	walls.name = "Bottes"
	walls.set_meta("no_mantle", true)
	walls.collision_layer = 1
	root.add_child(walls)
	var box := BoxShape3D.new()
	box.size = Vector3(1.25, 1.4, 1.36)
	for xf in xfs:
		var cs := CollisionShape3D.new()
		cs.shape = box
		cs.transform = Transform3D(xf.basis, xf.origin + Vector3(0, 0.7, 0))
		walls.add_child(cs)
	root.set_meta("bales", xfs.size())
	var wl := PackedVector2Array()
	for q in line:
		wl.append(Vector2(c.x + q.x, c.z + q.y))
	root.set_meta("axe", wl)          # ligne médiane en coordonnées du monde (les testeurs et les compagnons IA la suivent)
	return root


## Plage autour de la mare (Frouch Beach) : une couronne de sable plaquée sur le relief (du bord de l'eau à `r` m, bord irrégulier) et quelques parasols,
## sans collision (rien sur quoi se percher), et l'eau de la mare au milieu.
func _make_plage(d: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Plage"
	var c := place_pos(d.at, false)
	var city = get_parent().get("city") if get_parent() != null else null
	var pond: Node = city.get_node_or_null("LieuxDeMission/Lieu_%s" % str(d.at.get("poi", ""))) if city is Node else null
	var r_in := float(d.get("r_in", 7.9 if pond != null else 7.2))
	var r_out := float(d.get("r", 24.0))
	var rings := 16
	var segs := 72
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	for ri in rings + 1:
		var row := []
		for si in segs:
			var a := TAU * float(si) / float(segs)
			var edge := r_out * (1.0 + 0.12 * sin(a * 3.0 + 0.7) + 0.06 * sin(a * 7.0 + 2.1))     # bord de plage irrégulier
			var r := lerpf(r_in, edge, float(ri) / float(rings))
			var x := cos(a) * r
			var z := sin(a) * r
			row.append(Vector3(x, ground_y(Vector3(c.x + x, 0.0, c.z + z)) - c.y + 0.12, z))
		pts.append(row)
	for ri in rings:
		for si in segs:
			var sj := (si + 1) % segs
			var p00: Vector3 = pts[ri][si]
			var p01: Vector3 = pts[ri][sj]
			var p10: Vector3 = pts[ri + 1][si]
			var p11: Vector3 = pts[ri + 1][sj]
			for v in [p00, p10, p11, p00, p11, p01]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var sand := MeshInstance3D.new()
	sand.name = "Sable"
	sand.mesh = st.commit()
	sand.material_override = PropKit.material_for(Color(0.86, 0.71, 0.44))      # sable (le toon éclaircit : plus soutenu que le sable réel)
	sand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sand)
	# L'eau : un disque juste au-dessus du point le plus haut du fond.
	var r_w := r_in + 0.4
	var top := -INF
	for k in 25:
		var a := TAU * float(k) / 24.0
		var rr := 0.0 if k == 24 else r_w * (0.5 if k % 2 == 0 else 1.0)
		top = maxf(top, ground_y(Vector3(c.x + cos(a) * rr, 0.0, c.z + sin(a) * rr)))
	# Aplat bleu (toon) et non le shader d'eau : celui-ci blanchit tout en écume quand le fond est à quelques centimètres (pas de bassin creusé ici).
	if pond != null:                     # la mare est déjà là (son eau, ses roseaux) : pas de second plan d'eau
		return _plage_parasols(root, d, c)
	var wk := PropKit.new()
	wk.add_cyl(r_w, r_w, 0.04, Vector3(0, top - c.y + 0.1, 0), Color(0.24, 0.5, 0.72), Vector3.ZERO, 36)
	wk.add_cyl(r_w * 0.55, r_w * 0.55, 0.04, Vector3(0, top - c.y + 0.11, 0), Color(0.2, 0.42, 0.64), Vector3.ZERO, 28)
	var water := wk.build(false)
	water.name = "Eau"
	root.add_child(water)
	return _plage_parasols(root, d, c)


func _plage_parasols(root: Node3D, d: Dictionary, c: Vector3) -> Node3D:
	var cols := [Color(0.9, 0.25, 0.25), Color(0.2, 0.55, 0.85), Color(0.95, 0.8, 0.2), Color(0.3, 0.7, 0.45)]
	var i := 0
	for off in d.get("parasols", []):
		var x := float(off[0])
		var z := float(off[1])
		var k := PropKit.new()
		k.add_cyl(0.04, 0.04, 2.2, Vector3(0, 1.1, 0), Color(0.92, 0.92, 0.9))
		k.add_cyl(0.05, 1.5, 0.45, Vector3(0, 2.2, 0), cols[i % cols.size()], Vector3.ZERO, 8)
		var n := k.build()
		n.position = Vector3(x, ground_y(Vector3(c.x + x, 0.0, c.z + z)) - c.y, z)
		root.add_child(n)
		i += 1
	return root


## Un personnage immobile (Mémé Odette, invités) : modèle humain, étiquette, face à -Z local (le décor tourne de `yaw`).
func _make_pnj(d: Dictionary) -> Node3D:
	var root := Node3D.new()
	var col := Color.html(str(d.get("col", "#8e44ad")))
	var m := CharacterModel.make(col, Color(0.22, 0.22, 0.3), col.darkened(0.3), {"headgear": str(d.get("headgear", "none")), "hair": Color(0.72, 0.72, 0.7), "hair_style": str(d.get("hair_style", "bun"))})
	root.add_child(m)
	return root


## Usine de fast fashion « VITEFRINGUE » (inauguration) : halle à toit en dents de scie, enseigne rose, cheminées, quai, estrade avec ruban rouge et le maire, invités et ballons.
## Trois nœuds animés par la mission : `Corps` (s'affaisse), `Nappe` (voile vert) et `Flaque` (grandit). Repère local : l'entrée (côté ruban) est -Z.
func _make_fabrique(d: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Fabrique"
	var w := float(d.get("w", 26.0))
	var dd := float(d.get("d", 16.0))
	var h := 9.0
	var slate := Color(0.4, 0.43, 0.48)
	var pink := Color(0.93, 0.27, 0.58)
	var corps := Node3D.new()
	corps.name = "Corps"
	root.add_child(corps)
	var k := PropKit.new()
	k.add_box(Vector3(w, h, dd), Vector3(0, h / 2.0, 0), slate)
	k.add_box(Vector3(w + 0.3, 0.6, dd + 0.3), Vector3(0, h + 0.3, 0), slate.darkened(0.25))
	k.add_box(Vector3(w + 0.1, 1.1, 0.2), Vector3(0, 6.2, -dd / 2.0 - 0.05), pink)                       # bandeau rose
	for i in int(floorf(w / 5.0)):                                                                      # toit en dents de scie
		var x := -w / 2.0 + 2.5 + float(i) * 5.0
		k.add_box(Vector3(4.8, 0.2, dd + 0.4), Vector3(x, h + 1.6, 0), Color(0.55, 0.57, 0.6), Vector3(0, 0, -0.42))
		k.add_box(Vector3(0.12, 1.8, dd + 0.4), Vector3(x + 2.3, h + 1.2, 0), Color(0.6, 0.8, 0.9))
	for sx in [-1.0, 1.0]:                                                                              # cheminées
		k.add_cyl(1.0, 1.4, 13.0, Vector3(sx * (w / 2.0 - 3.0), h + 6.0, dd / 4.0), Color(0.55, 0.3, 0.25), Vector3.ZERO, 10)
		k.add_cyl(1.2, 1.2, 0.5, Vector3(sx * (w / 2.0 - 3.0), h + 12.4, dd / 4.0), pink, Vector3.ZERO, 10)
	for i in 4:                                                                                         # portes de quai
		k.add_box(Vector3(3.0, 3.6, 0.2), Vector3(-w / 2.0 + 4.0 + float(i) * 5.0, 1.8, dd / 2.0 + 0.1), Color(0.3, 0.32, 0.36))
	k.add_box(Vector3(5.0, 3.8, 0.3), Vector3(0, 1.9, -dd / 2.0 - 0.1), Color(0.2, 0.22, 0.26))         # grande porte d'entrée
	corps.add_child(k.build())
	var sign_l := Label3D.new()
	sign_l.text = str(d.get("titre", "VITEFRINGUE"))
	sign_l.font_size = 120
	sign_l.pixel_size = 0.012
	sign_l.modulate = Color(1.0, 1.0, 1.0)
	sign_l.outline_size = 14
	sign_l.outline_modulate = pink
	sign_l.double_sided = false
	sign_l.position = Vector3(0, 7.4, -dd / 2.0 - 0.25)
	sign_l.rotation.y = PI
	corps.add_child(sign_l)
	var sub := Label3D.new()
	sub.text = str(d.get("sous_titre", "La mode jetable à 2 €"))
	sub.font_size = 56
	sub.pixel_size = 0.01
	sub.modulate = Color(1.0, 0.92, 0.4)
	sub.outline_size = 8
	sub.double_sided = false
	sub.position = Vector3(0, 6.1, -dd / 2.0 - 0.27)
	sub.rotation.y = PI
	corps.add_child(sub)
	# Voile vert qui recouvre la halle quand elle fond, et flaque à son pied.
	var nappe := MeshInstance3D.new()
	nappe.name = "Nappe"
	var nb := BoxMesh.new()
	nb.size = Vector3(w + 0.6, h + 0.8, dd + 0.6)
	nappe.mesh = nb
	nappe.position = Vector3(0, h / 2.0 + 0.2, 0)
	var nm := StandardMaterial3D.new()
	nm.albedo_color = Color(0.45, 0.8, 0.1, 0.3)
	nm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nappe.material_override = nm
	nappe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nappe.visible = false
	corps.add_child(nappe)
	var flaque := Node3D.new()
	flaque.name = "Flaque"
	flaque.add_child(PropKit.new().add_cyl(w * 0.75, w * 0.75, 0.08, Vector3(0, 0.05, 0), Color(0.55, 0.78, 0.12), Vector3.ZERO, 20).build())
	flaque.visible = false
	root.add_child(flaque)
	# Inauguration : estrade, tapis rouge, ruban, maire et invités, ballons.
	var ki := PropKit.new()
	ki.add_box(Vector3(7.0, 0.5, 3.5), Vector3(0, 0.25, -dd / 2.0 - 4.2), Color(0.55, 0.38, 0.24))
	ki.add_box(Vector3(2.4, 0.04, 9.0), Vector3(0, 0.04, -dd / 2.0 - 8.5), Color(0.75, 0.1, 0.12))
	ki.add_box(Vector3(5.2, 0.12, 0.05), Vector3(0, 1.4, -dd / 2.0 - 2.4), Color(0.85, 0.1, 0.1))        # le ruban à couper
	for sx in [-2.6, 2.6]:
		ki.add_cyl(0.04, 0.04, 1.5, Vector3(sx, 0.75, -dd / 2.0 - 2.4), Color(0.9, 0.9, 0.88), Vector3.ZERO, 5)
	ki.add_box(Vector3(0.5, 1.1, 0.4), Vector3(0, 1.05, -dd / 2.0 - 4.2), Color(0.45, 0.32, 0.2))          # pupitre
	for i in 7:
		var a := float(i) * 0.9
		ki.add_sphere(0.34, Vector3(-w / 2.0 + 1.0 + sin(a) * 0.5, 2.6 + float(i % 3) * 0.7, -dd / 2.0 - 3.0 + cos(a) * 0.5), pink if i % 2 == 0 else Color(0.95, 0.95, 0.95), Vector3(0.9, 1.1, 0.9), 6)
	root.add_child(ki.build())
	var maire := CharacterModel.make(Color(0.15, 0.2, 0.45), Color(0.15, 0.15, 0.2), Color(0.1, 0.1, 0.12), {"headgear": "none", "hair": Color(0.2, 0.2, 0.22), "scarf": Color(0.15, 0.35, 0.75), "moustache": Color(0.25, 0.22, 0.2)})
	maire.position = Vector3(0, 0.5, -dd / 2.0 - 4.9)
	maire.rotation.y = 0.0                      # le visage d'un CharacterModel regarde -Z local, côté invités
	root.add_child(maire)
	var cols := [Color(0.85, 0.3, 0.3), Color(0.3, 0.6, 0.4), Color(0.9, 0.7, 0.2), Color(0.5, 0.35, 0.65), Color(0.25, 0.5, 0.8)]
	for i in 5:
		var gst := CharacterModel.make(cols[i], Color(0.2, 0.22, 0.3), cols[i].darkened(0.3), {"headgear": "none", "hair": Color(0.3 + 0.1 * float(i % 3), 0.22, 0.15)})
		gst.position = Vector3(-4.0 + 2.0 * float(i), 0.0, -dd / 2.0 - 11.0 - float(i % 2) * 1.2)
		gst.rotation.y = PI
		root.add_child(gst)
	# Collision : la halle ne se traverse pas.
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w, h, dd)
	cs.shape = box
	cs.position = Vector3(0, h / 2.0, 0)
	sb.add_child(cs)
	root.add_child(sb)
	_decor_by_kind["fabrique"] = root
	return root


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
func _cone_mesh(range_m: float, cone: float, col := Color(0.9, 0.15, 0.1, 0.22)) -> MeshInstance3D:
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
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true                  # toujours lisible, même sur un sol en pente (sinon le relief le mange)
	mat.render_priority = -1
	mi.material_override = mat
	mi.position.y = 0.12
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
