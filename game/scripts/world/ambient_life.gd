class_name AmbientLife
extends Node3D
## Vie ambiante (décor) : des passants qui marchent sur les trottoirs et des voitures qui circulent lentement, pour que le village ne soit pas désert.
## Tout est LOCAL à chaque joueur et sans collision : rien n'est répliqué, rien n'influe sur une mission (le serveur n'en sait rien).
## Les figurants naissent et disparaissent autour du joueur (budget : PED_MAX passants et CAR_MAX voitures à la fois, jamais d'apparition à moins
## de PED_SPAWN_MIN / CAR_SPAWN_MIN mètres). Les voitures s'arrêtent (et klaxonnent) devant un joueur, la camionnette ou une autre voiture.
## Absent en headless (serveur dédié, tests) sauf `AmbientLife.force` ; désactivable (Settings.ambient_life).

const PED_MAX := 24
const CAR_MAX := 6
const PED_SPAWN_MIN := 28.0
const PED_SPAWN_MAX := 100.0
const PED_OUT := 135.0
const CAR_SPAWN_MIN := 70.0
const CAR_SPAWN_MAX := 170.0
const CAR_OUT := 230.0
const TICK := 0.5
const PATH_STEP := 1.0          # contrôle du trajet d'un passant : un point par mètre
const RAMP := 0.6                # un passant accélère / ralentit en 0,6 s au départ et au bout de son tronçon
const BODY_MARGIN := 0.45       # demi-largeur du corps (capsule 0,35 m) + jeu
const KINDS_PED := ["residential", "tertiary", "secondary", "unclassified", "living_street", "primary"]
const KINDS_CAR := ["residential", "tertiary", "secondary", "unclassified", "primary"]
const CAR_COLORS := [Color(0.62, 0.2, 0.18), Color(0.25, 0.4, 0.62), Color(0.82, 0.78, 0.66), Color(0.3, 0.45, 0.35), Color(0.75, 0.75, 0.78), Color(0.9, 0.7, 0.2), Color(0.35, 0.33, 0.38)]
const SHIRTS := [Color(0.75, 0.3, 0.25), Color(0.3, 0.45, 0.65), Color(0.85, 0.75, 0.4), Color(0.4, 0.6, 0.4), Color(0.6, 0.4, 0.6), Color(0.9, 0.9, 0.85), Color(0.5, 0.35, 0.25)]
const TROUSERS := [Color(0.2, 0.22, 0.3), Color(0.35, 0.3, 0.25), Color(0.25, 0.3, 0.25), Color(0.4, 0.4, 0.45)]

static var force := false
const ENGINE_RANGE := 75.0      # m : au-delà, le moteur d'une voiture de décor ne s'entend plus


## Hauteur (pitch) du moteur d'une voiture de décor selon sa vitesse (m/s) : ralenti grave, monte en roulant (fonction pure, testée).
static func engine_pitch(speed: float) -> float:
	return 0.55 + 0.45 * clampf(speed / 8.5, 0.0, 1.0)


## Niveau (dB) du moteur d'une voiture de décor : discret au ralenti, plus présent en roulant (fonction pure, testée).
static func engine_db(speed: float) -> float:
	return -22.0 + 8.0 * clampf(speed / 8.5, 0.0, 1.0)

var world: Node
var builder: CityBuilder
var peds: Array = []
var cars: Array = []
var _rng := RandomNumberGenerator.new()
var _tick := 0.0
var _ped_roads: Array = []
var _car_roads: Array = []
var enabled := true
var ped_serial := 0


static func is_available() -> bool:
	return force or DisplayServer.get_name() != "headless"


## Fonctions pures (testées) --------------------------------------------------------------------------------------------------------

## Triangle 0 → 1 → 0 de période 1 : va-et-vient sur un tronçon.
## Direction de fuite (2D) d'un passant devant un véhicule qui lui fonce dessus, ZERO s'il n'a rien à craindre : véhicule rapide, passant devant lui
## à moins de 14 m et à moins de 5 m de sa trajectoire ; on s'écarte sur le côté, loin de la ligne du véhicule (fonction pure, testée).
static func panic_dir(ped: Vector2, veh: Vector2, fwd: Vector2, speed: float, reach := 14.0, width := 5.0, min_speed := 3.5) -> Vector2:
	if speed < min_speed or fwd.length() < 0.01:
		return Vector2.ZERO
	var f := fwd.normalized()
	var rel := ped - veh
	var ahead := rel.dot(f)
	if ahead < -1.0 or ahead > reach:
		return Vector2.ZERO
	var lateral := rel - f * ahead
	if lateral.length() > width:
		return Vector2.ZERO
	return lateral.normalized() if lateral.length() > 0.2 else Vector2(-f.y, f.x)


static func triangle(x: float) -> float:
	var f := fposmod(x, 1.0)
	return f * 2.0 if f < 0.5 else 2.0 - f * 2.0


## Point et direction (unitaire) à l'abscisse curviligne `s` d'une polyligne ; `s` est borné à [0, longueur].
static func sample(pts: PackedVector2Array, s: float) -> Array:
	var acc := 0.0
	for i in range(pts.size() - 1):
		var seg := pts[i].distance_to(pts[i + 1])
		if seg < 1e-4:
			continue
		if acc + seg >= s or i == pts.size() - 2:
			var t := clampf((s - acc) / seg, 0.0, 1.0)
			return [pts[i].lerp(pts[i + 1], t), (pts[i + 1] - pts[i]) / seg]
		acc += seg
	return [pts[0], Vector2(1, 0)]


## Abscisse curviligne du point de la polyligne le plus proche de `p`, et sa distance.
static func nearest_s(pts: PackedVector2Array, p: Vector2) -> Vector2:
	var acc := 0.0
	var best := Vector2(0.0, INF)
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var seg := a.distance_to(b)
		if seg < 1e-4:
			continue
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := q.distance_to(p)
		if d < best.y:
			best = Vector2(acc + a.distance_to(q), d)
		acc += seg
	return best


## Mise en place ---------------------------------------------------------------------------------------------------------------------

func setup(p_world: Node, p_builder: CityBuilder) -> void:
	name = "VieAmbiante"
	world = p_world
	builder = p_builder
	_rng.seed = 20261121
	for r in builder.road_lines:
		if float(r.len) < 45.0:
			continue
		if str(r.kind) in KINDS_PED:
			_ped_roads.append(r)
		if str(r.kind) in KINDS_CAR and float(r.width) >= 4.0 and float(r.len) >= 70.0:
			_car_roads.append(r)
	_index_rings()
	enabled = bool(get_node("/root/Settings").ambient_life)
	if enabled:
		for ci in CAR_COLORS.size():          # carrosseries construites ici, derrière l'écran de chargement : en partie, une voiture qui naît ne coûte plus 90 ms
			for kd in 3:
				_car_body(ci, kd)


func set_enabled(on: bool) -> void:
	enabled = on
	if not on:
		clear()


func clear() -> void:
	for p in peds:
		if is_instance_valid(p.node):
			p.node.queue_free()
	for c in cars:
		if is_instance_valid(c.node):
			c.node.queue_free()
	peds.clear()
	cars.clear()


func _focus() -> Vector3:
	var pr = world.get("players_root")
	if pr:
		var me = pr.get_node_or_null(str(multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1))
		if me:
			return (me as Node3D).global_position
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam.global_position if cam else Vector3.ZERO


## Le point (2D) est-il dans un bâtiment (ou à moins de `margin` m de ses murs) ?
const RING_CELL := 16.0
var _ring_cells := {}                    # Vector2i (case de 16 m) -> contours de bâtiments dont la boîte (agrandie de 0,5 m) touche la case


func _index_rings() -> void:
	_ring_cells.clear()
	for ring: PackedVector2Array in builder.building_rings:
		if ring.is_empty():
			continue
		var box := Rect2(ring[0], Vector2.ZERO)
		for v in ring:
			box = box.expand(v)
		box = box.grow(0.5)
		for cx in range(int(floor(box.position.x / RING_CELL)), int(floor(box.end.x / RING_CELL)) + 1):
			for cz in range(int(floor(box.position.y / RING_CELL)), int(floor(box.end.y / RING_CELL)) + 1):
				var key := Vector2i(cx, cz)
				if not _ring_cells.has(key):
					_ring_cells[key] = []
				_ring_cells[key].append(ring)


## Le point touche-t-il un bâtiment (ou passe-t-il à moins de `margin` d'un mur) ? Seuls les contours de la case du point sont examinés (jusqu'ici : les 1 360, ce qui coûtait ~6 ms par appel).
func _blocked(p: Vector2, margin := 0.3) -> bool:
	var rings: Array = _ring_cells.get(Vector2i(int(floor(p.x / RING_CELL)), int(floor(p.y / RING_CELL))), [])
	for ring: PackedVector2Array in rings:
		if Geometry2D.is_point_in_polygon(p, ring):
			return true
		if margin > 0.0:
			for i in ring.size():
				if Geometry2D.get_closest_point_to_segment(p, ring[i], ring[(i + 1) % ring.size()]).distance_to(p) < margin:
					return true
	return false


func _process(delta: float) -> void:
	if not enabled:
		return
	_tick += delta
	if _tick >= TICK:
		_tick = 0.0
		_maintain()
	_update_peds(delta)
	_update_cars(delta)


## Naissance / disparition autour du joueur -------------------------------------------------------------------------------------------

func _maintain() -> void:
	var f3 := _focus()
	var f := Vector2(f3.x, f3.z)
	for i in range(peds.size() - 1, -1, -1):
		var pos2 := _ped_pos(peds[i])
		if pos2.distance_to(f) > PED_OUT:
			peds[i].node.queue_free()
			peds.remove_at(i)
	for i in range(cars.size() - 1, -1, -1):
		var pos2: Vector2 = _car_pos(cars[i])[0]
		if pos2.distance_to(f) > CAR_OUT:
			cars[i].node.queue_free()
			cars.remove_at(i)
	# Au plus 2 passants et 1 voiture par tick : le budget se remplit en quelques secondes au lieu d'un seul coup (chaque naissance coûte ~10 ms, un tick groupé gelait l'image).
	var tries := 0
	var born := 0
	while peds.size() < PED_MAX and tries < 6 and born < 2:
		tries += 1
		var before := peds.size()
		_spawn_ped(f)
		born += peds.size() - before
	tries = 0
	born = 0
	while cars.size() < CAR_MAX and tries < 4 and born < 1:
		tries += 1
		var before := cars.size()
		_spawn_car(f)
		born += cars.size() - before


## Route tirée au hasard dont un point est à [dmin, dmax] m du joueur ; renvoie [route, abscisse] ou [].
func _pick_road(roads: Array, f: Vector2, dmin: float, dmax: float) -> Array:
	var cand: Array = []
	for r in roads:
		var ns := nearest_s(r.pts, f)
		if ns.y > dmin and ns.y < dmax + 40.0:
			cand.append([r, ns.x])
	if cand.is_empty():
		return []
	return cand[_rng.randi() % cand.size()]


func _spawn_ped(f: Vector2) -> void:
	var pick := _pick_road(_ped_roads, f, PED_SPAWN_MIN, PED_SPAWN_MAX)
	if pick.is_empty():
		return
	var r: Dictionary = pick[0]
	var length := minf(_rng.randf_range(40.0, 95.0), float(r.len))
	var s0 := clampf(float(pick[1]) - length * 0.5, 0.0, float(r.len) - length)
	var ped := {"off": Vector2.ZERO, "flee": 0.0, "fdir": Vector2.ZERO, "road": r, "s0": s0, "len": length, "side": 1.0 if _rng.randf() < 0.5 else -1.0, "speed": _rng.randf_range(1.0, 1.5),
		"pause": _rng.randf_range(1.0, 2.0), "turn": 1.0 if _rng.randf() < 0.5 else -1.0, "phase": _rng.randf(), "t": 0.0, "node": null, "id": ped_serial}
	ped_serial += 1
	if _ped_pos(ped).distance_to(f) < PED_SPAWN_MIN:
		return
	# Tout son va-et-vient doit rester dans le rayon de vie : sinon il serait retiré au tick suivant (naissance gâchée, apparition visible).
	for end_s in [s0, s0 + length]:
		if (sample(r.pts, end_s)[0] as Vector2).distance_to(f) > PED_OUT - 3.0:
			return
	# Tout le parcours doit être libre (aucun mur sur le trottoir) ; sinon on essaie l'autre côté de la rue.
	if not _path_free(ped):
		ped.side = -float(ped.side)
		if not _path_free(ped):
			return
	var style := {"hair": Color(_rng.randf_range(0.1, 0.8), _rng.randf_range(0.1, 0.6), _rng.randf_range(0.1, 0.5)), "hair_style": ["short", "bun", "long"][_rng.randi() % 3],
		"headgear": ["none", "none", "beret", "cap"][_rng.randi() % 4], "glasses": _rng.randf() < 0.2}
	var m: CharacterModel
	var job := TradeFolk.street_outfit(ped.id, _rng.randf())          # un passant sur trois porte une tenue de métier (facteur, gendarme, agriculteur…)
	if job.is_empty():
		m = CharacterModel.make(SHIRTS[_rng.randi() % SHIRTS.size()], TROUSERS[_rng.randi() % TROUSERS.size()], SHIRTS[_rng.randi() % SHIRTS.size()].darkened(0.3), style)
	else:
		m = CharacterModel.make(job[0], job[1], job[2], job[3])
	m.pose_override = {"speed": float(ped.speed)}
	m.name = "Passant%d" % ped.id
	add_child(m)
	SoloSolids.attach_capsule(m)
	ped.node = m
	peds.append(ped)
	_place_ped(ped)


func _path_free(p: Dictionary) -> bool:
	var save := float(p.t)
	var ok := true
	# Un point par mètre, avec la demi-largeur du corps en marge : à 3 m d'écart, un angle de bâtiment passait entre deux points.
	var steps := int(ceil(float(p.len) / PATH_STEP)) + 1
	for i in steps + 1:
		var s := float(p.s0) + float(p.len) * float(i) / float(steps)
		var sm := sample(p.road.pts, s)
		var q: Vector2 = (sm[0] as Vector2) + Vector2(-(sm[1] as Vector2).y, (sm[1] as Vector2).x) * float(p.side) * (float(p.road.width) * 0.5 + 0.6)
		if _blocked(q, BODY_MARGIN):
			ok = false
			break
	p.t = save
	return ok


## Où en est le passant dans son va-et-vient : [u (0 → 1 le long du tronçon), sens de marche (+1 / -1), avancement du demi-tour (-1 s'il marche), vitesse (m/s)].
## Aller à sa vitesse de marche (il accélère et ralentit sur RAMP s), arrêt de `pause` s au bout pendant lequel il se retourne, retour, arrêt, etc.
## (avant : `triangle()` parcourait l'aller en une demi-période, soit deux fois la vitesse des jambes, et le demi-tour se faisait d'une image à l'autre).
static func walk_state(p: Dictionary) -> Array:
	var length := maxf(float(p.len), 1.0)
	var v := maxf(float(p.speed), 0.1)
	var one := length / v + RAMP           # durée d'un trajet, rampes comprises (vitesse de croisière `v`)
	var pause := float(p.get("pause", 1.5))
	var cycle := 2.0 * (one + pause)
	var tc := fposmod(float(p.phase) * cycle + float(p.t), cycle)
	if tc < one:
		var r := _ramp(tc, one, v, length)
		return [r.x, 1.0, -1.0, r.y]
	if tc < one + pause:
		return [1.0, 1.0, (tc - one) / pause, 0.0]
	if tc < 2.0 * one + pause:
		var r := _ramp(tc - one - pause, one, v, length)
		return [1.0 - r.x, -1.0, -1.0, r.y]
	return [0.0, -1.0, (tc - 2.0 * one - pause) / pause, 0.0]


## Trajet de `length` m en `dur` s à vitesse `v`, avec accélération et freinage sur RAMP s : (fraction parcourue, vitesse instantanée).
static func _ramp(t: float, dur: float, v: float, length: float) -> Vector2:
	var d := 0.0
	var spd := v
	if t < RAMP:
		d = 0.5 * v * t * t / RAMP
		spd = v * t / RAMP
	elif t > dur - RAMP:
		var rest := dur - t
		d = length - 0.5 * v * rest * rest / RAMP
		spd = v * rest / RAMP
	else:
		d = 0.5 * v * RAMP + v * (t - RAMP)
	return Vector2(clampf(d / length, 0.0, 1.0), spd)


func _ped_pos(p: Dictionary) -> Vector2:
	var u: float = walk_state(p)[0]
	var sm := sample(p.road.pts, float(p.s0) + u * float(p.len))
	var pos: Vector2 = sm[0]
	var dir: Vector2 = sm[1]
	return pos + Vector2(-dir.y, dir.x) * float(p.side) * (float(p.road.width) * 0.5 + 0.6)


func _place_ped(p: Dictionary) -> void:
	var st := walk_state(p)
	var sm := sample(p.road.pts, float(p.s0) + float(st[0]) * float(p.len))
	var dir: Vector2 = sm[1] * float(st[1])
	var pos := _ped_pos(p) + (p.off as Vector2)
	var node: Node3D = p.node
	node.global_position = Vector3(pos.x, builder.height_at(pos.x, pos.y), pos.y)
	var yaw := atan2(-dir.x, -dir.y)
	if float(st[2]) >= 0.0:            # demi-tour sur place, adouci (il pivote d'un demi-tour pendant la pause, toujours du même côté)
		yaw += PI * float(p.get("turn", 1.0)) * smoothstep(0.15, 0.85, float(st[2]))
	if float(p.flee) > 0.0:
		yaw = atan2(-(p.fdir as Vector2).x, -(p.fdir as Vector2).y)
	node.rotation.y = yaw


## Vitesse de marche affichée par les jambes : celle du déplacement (nulle pendant l'arrêt au bout du tronçon).
static func gait_speed(p: Dictionary) -> float:
	if float(p.flee) > 0.0:
		return 4.6
	return float(walk_state(p)[3])


func _update_peds(delta: float) -> void:
	var vehicles := get_tree().get_nodes_in_group("vehicles")
	for p in peds:
		p.t += delta
		var base := _ped_pos(p)
		for v in vehicles:
			var spd := maxf(absf(float(v.get("speed"))), float(v.get("measured_speed")))
			var vf: Vector3 = v.forward()
			var dir := panic_dir(base + (p.off as Vector2), Vector2(v.global_position.x, v.global_position.z), Vector2(vf.x, vf.z), spd)
			if dir != Vector2.ZERO:
				p.flee = 2.5
				p.fdir = dir
		for pl in (world.get("players_root") as Node).get_children() if world.get("players_root") != null else []:     # un joueur à pied qui fonce (sprint) sur un passant : il s'écarte aussi
			var pv: Vector3 = (pl as CharacterBody3D).velocity if pl is CharacterBody3D else Vector3.ZERO
			var pd := panic_dir(base + (p.off as Vector2), Vector2(pl.global_position.x, pl.global_position.z), Vector2(pv.x, pv.z), Vector2(pv.x, pv.z).length(), 6.0, 2.2, 5.0)
			if pd != Vector2.ZERO:
				p.flee = 1.8
				p.fdir = pd
		if float(p.flee) > 0.0:             # il s'écarte en courant, puis revient tranquillement à sa promenade
			p.flee = float(p.flee) - delta
			var moved: Vector2 = (p.off as Vector2) + (p.fdir as Vector2) * 5.0 * delta
			if moved.length() <= 6.0 and not _blocked(base + moved, 0.3):
				p.off = moved
		else:
			p.off = (p.off as Vector2).move_toward(Vector2.ZERO, 2.5 * delta)
		(p.node as CharacterModel).pose_override = {"speed": gait_speed(p)}
		_place_ped(p)


## Voitures ---------------------------------------------------------------------------------------------------------------------------

static var _car_meshes := {}


## Carrosserie (couleur, gabarit) : maillages construits une seule fois, partagés par toutes les voitures du même type (même nœuds que `PropKit.build`).
static func _car_body(color_i: int, kind: int) -> Node3D:
	var key := Vector2i(color_i, kind)
	if not _car_meshes.has(key):
		var k := PropKit.traffic_car(CAR_COLORS[color_i], kind)
		_car_meshes[key] = [k.mesh(), k.outline_mesh()]
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.name = "Corps"
	body.mesh = _car_meshes[key][0]
	root.add_child(body)
	var hull := MeshInstance3D.new()
	hull.name = "Contour"
	hull.mesh = _car_meshes[key][1]
	hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(hull)
	return root


func _spawn_car(f: Vector2) -> void:
	var pick := _pick_road(_car_roads, f, CAR_SPAWN_MIN, CAR_SPAWN_MAX)
	if pick.is_empty():
		return
	var r: Dictionary = pick[0]
	var dir := 1.0 if _rng.randf() < 0.5 else -1.0
	var car := {"road": r, "s": clampf(float(pick[1]), 6.0, float(r.len) - 6.0), "dir": dir, "speed": 0.0, "cruise": _rng.randf_range(5.0, 8.5),
		"node": null, "honk": 0.0, "level": 0.0, "engine": null}
	var posdir: Array = _car_pos(car)
	if (posdir[0] as Vector2).distance_to(f) < CAR_SPAWN_MIN:
		return
	for o in cars:        # pas deux voitures l'une sur l'autre
		if (_car_pos(o)[0] as Vector2).distance_to(posdir[0]) < 12.0:
			return
	for dd in [-1.0, 1.0]:                # la file de la voiture ne traverse aucun mur sur 30 m dans les deux sens
		for st in 11:
			var sm := sample(r.pts, clampf(float(car.s) + dd * float(st) * 3.0, 0.0, float(r.len)))
			var qq: Vector2 = (sm[0] as Vector2) + Vector2(-(sm[1] as Vector2).y, (sm[1] as Vector2).x) * float(dir) * float(r.width) * 0.25
			if _blocked(qq, 0.0):
				return
	var kind := _rng.randi() % 3
	var color_i := _rng.randi() % CAR_COLORS.size()
	var holder := Node3D.new()
	holder.name = "Voiture%d" % ped_serial
	ped_serial += 1
	var body := _car_body(color_i, kind)
	body.rotation.y = PI                      # le gabarit a l'avant en +Z ; ici l'avant est -Z comme les véhicules du jeu
	holder.add_child(body)
	ExhaustFx.attach(holder, Vector3(0.55, 0.3, 2.1), Vector3(0, 0.25, 1))
	SoloSolids.attach_box(holder, Vector3(1.9, 1.35, 4.2))      # en solo, une voiture de décor est un obstacle
	add_child(holder)
	var sfx = get_node_or_null("/root/Sfx")
	if sfx:                                    # son du moteur porté par la voiture : on n'entend une voiture que s'il y en a une, là où elle roule
		var eng: AudioStreamPlayer3D = sfx.make_loop("engine", engine_db(0.0))
		if eng:
			eng.name = "Moteur"
			eng.bus = "Ambiance"
			eng.unit_size = 6.0
			eng.max_distance = ENGINE_RANGE
			eng.pitch_scale = engine_pitch(0.0)
			holder.add_child(eng)
			eng.play(randf() * 0.5)
			car.engine = eng
	car.node = holder
	cars.append(car)
	_place_car(car)


## [position 2D, direction de marche 2D] d'une voiture (décalée dans sa file, à droite de son sens de marche).
func _car_pos(c: Dictionary) -> Array:
	var sm := sample(c.road.pts, float(c.s))
	var dir: Vector2 = (sm[1] as Vector2) * float(c.dir)
	var right := Vector2(-dir.y, dir.x)
	return [(sm[0] as Vector2) + right * float(c.road.width) * 0.25, dir]


func _place_car(c: Dictionary) -> void:
	var pd := _car_pos(c)
	var pos: Vector2 = pd[0]
	var dir: Vector2 = pd[1]
	var node: Node3D = c.node
	node.global_position = Vector3(pos.x, builder.height_at(pos.x, pos.y), pos.y)
	node.rotation.y = atan2(-dir.x, -dir.y)


## Points (2D) devant lesquels une voiture doit s'arrêter : joueurs, camionnette, autres voitures.
## Les voitures qui viennent en face (autre file) ne sont pas des obstacles : elles se croisent. Avant, deux voitures face à face dans la même rue s'attendaient
## l'une l'autre pour toujours (les deux files sont à moins de 2,3 m latéralement). Une voiture « fantôme » (patience épuisée) ignore aussi les autres voitures.
func _obstacles(except: Dictionary) -> Array:
	var out: Array = []
	var pr = world.get("players_root")
	if pr:
		for p in pr.get_children():
			if p is Node3D and (p as Node3D).global_position.y > -400.0:
				out.append(Vector3((p as Node3D).global_position.x, 0.0, (p as Node3D).global_position.z))
	var van = world.get("van")
	if van != null and is_instance_valid(van):
		out.append(Vector3(van.global_position.x, 1.0, van.global_position.z))
	var seen := {}
	for grp in ["vehicles", "blocks_traffic"]:           # autres véhicules (Dylan…), tracteur, vaches, barrière fermée : les voitures ambiantes s'arrêtent derrière
		for n in get_tree().get_nodes_in_group(grp):
			if n is Node3D and not seen.has(n) and n != van and (n as Node3D).global_position.y > -400.0:
				seen[n] = true
				out.append(Vector3((n as Node3D).global_position.x, 1.0, (n as Node3D).global_position.z))
	if float(except.get("ghost", 0.0)) > 0.0:
		return out
	var my_dir: Vector2 = _car_pos(except)[1]
	for o in cars:
		if o != except:
			var po := _car_pos(o)
			if (po[1] as Vector2).dot(my_dir) < 0.3:          # en face ou en travers : on se croise / on passe (un carrefour ne bloque plus tout le monde)
				continue
			var q: Vector2 = po[0]
			out.append(Vector3(q.x, 2.0, q.y))
	return out


func _update_cars(delta: float) -> void:
	for c in cars:
		var pd := _car_pos(c)
		var pos: Vector2 = pd[0]
		var dir: Vector2 = pd[1]
		var right := Vector2(-dir.y, dir.x)
		var blocked_by := -1
		var gap := 99.0
		for o: Vector3 in _obstacles(c):
			var rel := Vector2(o.x, o.z) - pos
			var ahead := rel.dot(dir)
			if ahead > 0.5 and ahead < 11.0 and absf(rel.dot(right)) < 2.3 and ahead < gap:
				gap = ahead
				blocked_by = int(o.y)
		var target := float(c.cruise)
		if blocked_by >= 0:
			target = 0.0 if gap < 10.0 else float(c.cruise) * 0.4
		# Patience : arrêtée depuis plus de 7 s derrière une autre voiture, elle redémarre (5 s en « fantôme »), sinon elle reste plantée.
		c.ghost = maxf(float(c.get("ghost", 0.0)) - delta, 0.0)
		if float(c.speed) < 0.3 and blocked_by == 2:
			c.stuck_t = float(c.get("stuck_t", 0.0)) + delta
			if float(c.stuck_t) > 7.0:
				c.stuck_t = 0.0
				c.ghost = 5.0
		else:
			c.stuck_t = 0.0
		if float(c.ghost) > 0.0 and blocked_by == 2:
			target = float(c.cruise) * 0.5
		var len := float(c.road.len)
		var to_end := (len - float(c.s)) if float(c.dir) > 0.0 else float(c.s)
		if to_end < 14.0:
			target = minf(target, 2.5)
		var rate := 3.0 if target > float(c.speed) else 10.0
		c.speed = move_toward(float(c.speed), target, rate * delta)
		c.s = float(c.s) + float(c.dir) * float(c.speed) * delta
		if float(c.s) <= 1.0 or float(c.s) >= len - 1.0:
			c.dir = -float(c.dir)            # demi-tour au bout de la route (l'autre file)
			c.s = clampf(float(c.s), 1.5, len - 1.5)
		c.honk = maxf(float(c.honk) - delta, 0.0)
		if blocked_by == 0 and float(c.speed) < 0.3 and gap < 7.0 and float(c.honk) <= 0.0:
			c.honk = 14.0
			var sfx = get_node_or_null("/root/Sfx")
			if sfx:
				sfx.play_at("car_horn", (c.node as Node3D).global_position, -2.0)
		_place_car(c)
		var eng = c.get("engine")
		if eng != null and is_instance_valid(eng):
			eng.pitch_scale = engine_pitch(float(c.speed))
			eng.volume_db = engine_db(float(c.speed))
		for ch in (c.node as Node3D).get_children():
			if ch is ExhaustFx:
				(ch as ExhaustFx).set_level(0.15 + 0.85 * clampf(float(c.speed) / 8.0, 0.0, 1.0))
