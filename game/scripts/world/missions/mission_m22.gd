class_name MissionM22
extends MissionGeneric
## Mission 22 « Pastèque en piqué » : la fronde géante de la Cindy (son soutien-gorge rose tendu entre deux tilleuls), sur la terrasse du jardin de la mairie.
## Étape 1 (données, « collect ») : rapporter trois pastèques de l'étal du primeur à la fronde ; elles deviennent les munitions.
## Étape 2 (« sling », propre à cette mission) : un tir à la fronde façon jeu de physique, version beauf.
##   - On saisit la poche (E) près de la fronde : la caméra se tourne vers la vallée.
##   - On RECULE pour tendre (la distance à la fronde donne la tension), on se DÉCALE pour viser (la poche part à l'opposé du joueur).
##   - On lâche (E) : la pastèque suit une vraie trajectoire (gravité), ~3 s de vol jusqu'à la rue des Fontaines, 28 m plus bas.
##   - La voiture de Dylan fait des allers-retours ; il faut viser avec de l'avance. Chaque touche change son manège :
##     1re touche : pare-brise rose, essuie-glaces, il accélère ; 2e : il panique (coups de frein, demi-tours) ; puis il cale et SORT de sa voiture
##     (chiffon à la main) : la 3e pastèque doit lui arriver en pleine figure, sous une cinématique (scène « visage »), et la mission est gagnée.
##   - Le barnum de son rassemblement tuning (pyramide de packs, flamant gonflable, barbecue) se renverse si on le touche : bonus, pas une faute.
##   - Les pastèques de la fronde sont comptées ; l'étal en garde d'autres. Paulo (PNJ du serveur) recharge quand il en reste une ; un joueur peut aussi le faire.
## Tout est décidé par le serveur au moment du lâcher (trajectoire et voiture sont déterministes) : chaque pair rejoue le même vol, la même fin.
## Fonctions pures testées : qa/unit/run_m22_tests.gd ; partie complète : qa/integration/m22_flow.gd.

const POCKET_H := 1.9               # hauteur de la poche au repos (m au-dessus du sol)
const ANCHOR_X := 3.1               # demi-écart des deux tilleuls (assez large pour voir la vallée entre eux)
const GRAB_R := 3.2                 # distance max à la fronde pour saisir la poche ou la recharger
const PULL_DEAD := 0.9              # recul sans effet (m)
const PULL_MAX := 4.6               # recul pour la tension maximale (m, au-delà de la zone morte)
const SLIP_R := 8.5                 # au-delà, la poche échappe des mains
const AIM_SPAN := deg_to_rad(55.0)  # visée possible de part et d'autre de l'axe de la fronde
const V_MIN := 9.0                  # vitesse de sortie à tension nulle (m/s)
const V_MAX := 31.0                 # à pleine tension
const ELEV := deg_to_rad(30.0)      # angle de tir (fixe : la portée se règle à la tension)
const SIM_DT := 1.0 / 60.0
const SIM_MAX := 7.0
const MELON_R := 0.42
const CAR_HALF := Vector2(0.95, 2.25)     # demi-largeur, demi-longueur de la berline
const CAR_TOP := 1.75
const TARGET_R := 1.4
const HIT_PAD := 1.2                # marge de tolérance autour de la voiture (m) : une pastèque qui passe tout près éclabousse quand même
const HIT_PAD_UP := 0.7             # idem en hauteur
const SPEEDS := [5.0, 8.0, 0.0, 0.0]      # vitesse de croisière de Dylan selon le nombre de touches (2 = panique, voir legs)
const PANIC_T := 7.0               # s de panique avant que Dylan cale et sorte de sa voiture
const DYLAN_OFF := 2.5              # m : où il se tient, à côté de sa portière
const DYLAN_R := 0.55               # rayon du corps de Dylan (m) ; la zone de tir ajoute MELON_R et DYLAN_PAD
const DYLAN_PAD := 0.6
const DYLAN_H := 2.1                # hauteur de la zone qui compte comme « en pleine figure » (m)
const STOP_PAD := 0.3               # une voiture calée n'éclabousse plus que de près : Dylan, debout à côté, doit rester la cible
const SCENE_T := 9.0                # durée de la scène « visage » (s) si elle est jouée sans rendu
const END_PAUSE := 3.0              # s pour voir Dylan caler avant la fin de l'étape
const KR_SPEED := 3.2               # Paulo recharge en marchant vite

const AIM_CAM_DIST := 15.0           # m : recul de la caméra pendant la visée
var _aim_rig = null
var _sl_nodes := {}                 # visuels de la fronde : {"root", "pocket", "melon", "el_l", "el_r", "anchor_l", "anchor_r"}
var _preview: Array = []            # points de la trajectoire prévue (tireur local)
var _ring: MeshInstance3D
var _fly_seen := 0
var _fly_node: Node3D
var _fly_t := 0.0
var _fly: Dictionary = {}
var _cam_snapped := false
var _wipe_t := 0.0
var _stains: Array = []
var _cleared := []                  # arbres masqués dans l'axe du tir : [MultiMesh, indice, transformée d'origine]
var _clear_done := false


func _init() -> void:
	mission_id = "m22_pasteque_en_pique"
	title = "Pastèque en piqué"


# --- Fonctions pures (testées) ----------------------------------------------------------------------------------------------------------------

## Tension (0..1) et cap de tir d'après la position du tireur : la poche part à l'opposé du joueur. `face` = axe de la fronde (rad, 0 = +Z).
## Renvoie {"t": tension, "yaw": cap (rad), "ok": vrai si le joueur est bien derrière la fronde}.
static func pull_state(station: Vector2, player: Vector2, face: float) -> Dictionary:
	var pull := station - player
	var d := pull.length()
	if d < 0.05:
		return {"t": 0.0, "yaw": face, "ok": false}
	var yaw := atan2(pull.x, pull.y)
	var off := wrapf(yaw - face, -PI, PI)
	var ok := absf(off) <= PI * 0.5
	yaw = face + clampf(off, -AIM_SPAN, AIM_SPAN)
	var t := clampf((d - PULL_DEAD) / PULL_MAX, 0.0, 1.0) if ok else 0.0
	return {"t": t, "yaw": yaw, "ok": ok}


## Point de la route de Dylan ([[x, z], ...]) le plus proche de la fronde (pure, testée).
static func road_point(station: Vector2, path: Array) -> Vector2:
	var best := Vector2(float(path[0][0]), float(path[0][1]))
	for i in path.size() - 1:
		var a := Vector2(float(path[i][0]), float(path[i][1]))
		var b := Vector2(float(path[i + 1][0]), float(path[i + 1][1]))
		var q := Geometry2D.get_closest_point_to_segment(station, a, b)
		if q.distance_to(station) < best.distance_to(station):
			best = q
	return best


## Vitesse initiale de la pastèque (m/s, vecteur monde) pour une tension et un cap donnés.
static func launch_velocity(t: float, yaw: float) -> Vector3:
	var v := lerpf(V_MIN, V_MAX, clampf(t, 0.0, 1.0))
	return Vector3(sin(yaw) * cos(ELEV) * v, sin(ELEV) * v, cos(yaw) * cos(ELEV) * v)


## Position de la pastèque `t` s après le lâcher.
static func melon_at(p0: Vector3, v0: Vector3, t: float) -> Vector3:
	return p0 + v0 * t + Vector3(0, -0.5 * GRAVITY * t * t, 0)


## Étapes du manège de Dylan quand il panique (2e touche) : [durée (s), vitesse signée (m/s)], déterministes d'après `seed`.
## Coups d'accélérateur, coups de frein (vitesse nulle) et demi-tours (vitesse négative).
static func panic_legs(seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := []
	var sgn := 1.0
	for i in 8:
		var kind := i % 4
		match kind:
			0:
				out.append([rng.randf_range(1.6, 2.8), sgn * rng.randf_range(9.0, 12.0)])       # il fonce
			1:
				out.append([rng.randf_range(0.6, 1.1), 0.0])                                    # il pile
			2:
				sgn = -sgn                                                                     # demi-tour
				out.append([rng.randf_range(1.4, 2.4), sgn * rng.randf_range(6.0, 9.0)])
			3:
				out.append([rng.randf_range(0.8, 1.6), sgn * rng.randf_range(2.5, 4.5)])       # il hésite
	return out


## Distance parcourue (signée) `dt` s après le dernier changement de manège.
static func car_travel(mode: int, legs: Array, dt: float) -> float:
	if mode < 2:
		return float(SPEEDS[mode]) * dt
	if mode >= 3 or legs.is_empty():
		return 0.0
	var total := 0.0
	for l in legs:
		total += float(l[0])
	var s := 0.0
	var tt := fmod(dt, total)
	s += floorf(dt / total) * _legs_dist(legs, total)
	for l in legs:
		var d := minf(tt, float(l[0]))
		s += d * float(l[1])
		tt -= d
		if tt <= 0.0:
			break
	return s


static func _legs_dist(legs: Array, _total: float) -> float:
	var s := 0.0
	for l in legs:
		s += float(l[0]) * float(l[1])
	return s


## Sens de marche de Dylan à `dt` s du dernier changement (+1, -1 ; 0 à l'arrêt).
static func car_sign(mode: int, legs: Array, dt: float) -> float:
	if mode < 2:
		return 1.0
	if mode >= 3 or legs.is_empty():
		return 0.0
	var total := 0.0
	for l in legs:
		total += float(l[0])
	var tt := fmod(dt, total)
	for l in legs:
		if tt <= float(l[0]):
			return signf(float(l[1]))
		tt -= float(l[0])
	return 1.0


## Position et cap de la voiture sur le trajet aller-retour `path` (Vector2) à la distance signée `s` ; `sgn` inverse le cap (demi-tour).
static func car_pose(path: Array, s: float, sgn: float, last_f := 0.0) -> Dictionary:
	var total := 0.0
	for i in range(path.size() - 1):
		total += (path[i + 1] - path[i]).length()
	var m := fposmod(s, total * 2.0)
	var a := along(path, m)
	var dir: Vector2 = a.dir
	if sgn < 0.0:
		dir = -dir
	var f := last_f if sgn == 0.0 else atan2(dir.x, dir.y)
	return {"pos": a.pos, "f": f}


## La pastèque (centre `p`) touche-t-elle la voiture posée en `c` (cap `f`, sol `gy`) ? Zone généreuse : la boîte de la voiture + HIT_PAD.
static func hits_car(p: Vector3, c: Vector2, f: float, gy: float, pad := HIT_PAD) -> bool:
	if p.y > gy + CAR_TOP + MELON_R + HIT_PAD_UP or p.y < gy - 0.3:
		return false
	var rel := Vector2(p.x - c.x, p.z - c.y).rotated(f)          # repère de la voiture : x = largeur, y = longueur (avant en +y)
	return absf(rel.x) <= CAR_HALF.x + MELON_R + pad and absf(rel.y) <= CAR_HALF.y + MELON_R + pad


## Point d'éclaboussure : le point de la vraie carrosserie le plus proche de la pastèque (la tolérance ne doit pas faire éclater la pastèque dans le vide).
static func car_splash(p: Vector3, c: Vector2, f: float, gy: float) -> Vector3:
	var rel := Vector2(p.x - c.x, p.z - c.y).rotated(f)
	rel = Vector2(clampf(rel.x, -CAR_HALF.x, CAR_HALF.x), clampf(rel.y, -CAR_HALF.y, CAR_HALF.y)).rotated(-f)
	return Vector3(c.x + rel.x, minf(p.y, gy + CAR_TOP), c.y + rel.y)


# --- Lieux de l'étape -------------------------------------------------------------------------------------------------------------------------

func _station_xz() -> Vector2:
	var s: Array = data.get("sl_st", [])
	return Vector2(float(s[0]), float(s[1])) if s.size() == 2 else Vector2(INF, INF)


func _etal_xz() -> Vector2:
	var s: Array = data.get("sl_etal", [])
	return Vector2(float(s[0]), float(s[1])) if s.size() == 2 else Vector2(INF, INF)


func _pocket_rest() -> Vector3:
	var s := _station_xz()
	return Vector3(s.x, ground_y(Vector3(s.x, 0, s.y)) + POCKET_H, s.y)


## Direction de tir (cap, radians) : celle de l'étape de tir, connue dès la première étape pour orienter le modèle de la fronde
## (les deux tilleuls de part et d'autre de l'axe, la poche entre les deux).
func _sling_face() -> float:
	if data.has("sl_face"):
		return float(data.sl_face)
	for st in _stages:
		if str(st.get("kind", "")) == "sling":
			var sp := _xz(place_pos(st.station, false))
			var pts := []
			for pl in st.path:
				var q := _xz(place_pos(pl, false))
				pts.append([q.x, q.y])
			var near := road_point(sp, pts)
			return atan2(near.x - sp.x, near.y - sp.y)
	return 0.0


func _path2() -> Array:
	var out := []
	for p in data.get("sl_path", []):
		out.append(Vector2(float(p[0]), float(p[1])))
	return out


func _is_sling() -> bool:
	return not data.is_empty() and not _stages.is_empty() and str(_stage().get("kind", "")) == "sling"


# --- Entrée dans l'étape ----------------------------------------------------------------------------------------------------------------------

func _enter_stage(i: int) -> void:
	var delivered := int(data.get("count", 0))
	super._enter_stage(i)
	var st: Dictionary = _stages[i]
	if str(st.kind) != "sling":
		return
	var sp := _xz(place_pos(st.station, false))
	var ep := _xz(place_pos(st.etal, false))
	var path := []
	for pl in st.path:
		var q := _xz(place_pos(pl, false))
		path.append([q.x, q.y])
	var near := road_point(sp, path)          # la fronde vise le point de la route de Dylan le plus proche : tir face à la route
	var face := atan2(near.x - sp.x, near.y - sp.y)
	data["sl_st"] = [sp.x, sp.y]
	data["sl_etal"] = [ep.x, ep.y]
	data["sl_face"] = face
	data["sl_path"] = path
	data["sl_holder"] = 0
	data["sl_t"] = 0.0
	data["sl_yaw"] = face
	data.ammo = maxi(delivered, 1)
	data["reserve"] = int(st.get("reserve", 5))
	data.need = int(st.get("need", 3))
	data.hits = 0
	data["fly"] = {"n": 0}
	data["car"] = {"t0": 0.0, "s0": 0.0, "mode": 0, "legs": [], "f": 0.0}
	data["end_t"] = -1.0
	data.erase("dylan")
	var sl := _add_ent("sling22", sp, "La fronde géante", "#ff8fb1")
	sl["f"] = face
	var et := _add_ent("etal", ep, "L'étal du primeur", "#2ecc71")
	et["f"] = face + PI * 0.5
	var p0 := Vector2(float(path[0][0]), float(path[0][1]))
	var car := _add_ent("runner", p0, str(st.get("label", "Voiture de Dylan")), str(st.get("col", "#e74c3c")), {"shp": "voiture", "dmg": 0})
	_rt["runner"] = int(car.id)
	var j := 0
	for tg in st.get("targets", []):
		var tp := _xz(place_pos(tg, false))
		var te := _add_ent("cible", tp, str(tg.get("label", "")), "#f39c12", {"shp": str(tg.get("shape", "")), "down": false, "j": j})
		te["f"] = face + PI
		j += 1
	var kr := _add_ent("kr", ep + Vector2(1.6, 0.0), "Paulo", "#4ba3a3", {"held": false, "task": "idle"})
	_rt["kr"] = int(kr.id)
	_tick_car(0.0)
	_mark()


# --- Boucle serveur ---------------------------------------------------------------------------------------------------------------------------

func _server_tick(delta: float) -> void:
	super._server_tick(delta)
	if not _is_sling() or step in ["scene", "done", "failed"]:
		return
	_tick_car(delta)
	_tick_dylan()
	_tick_holder()
	_tick_flight()
	_tick_kevin(delta)
	if step in ["done", "failed"]:
		return
	if float(data.end_t) >= 0.0:
		if float(data.used) >= float(data.end_t):
			data.end_t = -1.0
			_stage_done()
		return
	var fly: Dictionary = data.fly
	var flying := fly.has("t0") and not bool(fly.get("done", true))
	var kr := _ent(int(_rt.get("kr", -1)))
	if int(data.ammo) <= 0 and int(data.reserve) <= 0 and (data.carry as Dictionary).is_empty() and not flying and not bool(kr.get("held", false)) and int(data.hits) < int(data.need):
		_log("Plus une seule pastèque, ni à la fronde ni à l'étal. Dylan repart en klaxonnant.")
		finish(false)


## Voiture de Dylan : pose calculée d'après le manège en cours (fonction du temps, la même que pour prévoir un tir).
func _tick_car(_delta: float) -> void:
	var e := _ent(int(_rt.get("runner", -1)))
	if e.is_empty():
		return
	var pose := car_at(float(data.used))
	e.x = (pose.pos as Vector2).x
	e.z = (pose.pos as Vector2).y
	e.f = float(pose.f)


## À l'heure dite, la voiture cale et Dylan en descend : il apparaît à côté de la portière, chiffon à la main, et regarde la fronde.
func _tick_dylan() -> void:
	if not data.has("dylan"):
		return
	var d: Dictionary = data.dylan
	if bool(d.get("out", false)) or float(data.used) < float(d.t):
		return
	d["out"] = true
	_car_mode(3)
	var de := _add_ent("dylan", Vector2(float(d.x), float(d.z)), "Dylan", "#e74c3c", {"f": float(d.f), "hit": false})
	_rt["dylan"] = int(de.id)
	_log("La voiture cale. Dylan descend, le chiffon à la main, et se met à frotter son pare-brise. Il est là, debout, de face : la dernière pastèque, c'est pour lui.")
	bark("%s_hit" % dialogue_prefix(), 3.0)
	_mark()


## Prépare la sortie de Dylan : où sa voiture finira son manège de panique (calculé d'avance, donc prévisible pour les tirs), et où il se tiendra.
func _plan_dylan() -> void:
	var t_exit := float(data.used) + PANIC_T
	var cp := car_at(t_exit)
	var c: Vector2 = cp.pos
	var f := float(cp.f)
	var side := Vector2(cos(f), -sin(f))
	var spot := c + side * DYLAN_OFF
	_ensure_nav()
	if _walls != null and _walls._inside(spot):
		spot = c - side * DYLAN_OFF
	var st := _station_xz()
	data["dylan"] = {"t": t_exit, "x": spot.x, "z": spot.y, "f": atan2(st.x - spot.x, st.y - spot.y), "out": false}


func car_at(t: float) -> Dictionary:
	if data.has("dylan"):
		t = minf(t, float(data.dylan.t))          # calée : la voiture ne bouge plus une fois Dylan sorti (même pour les tirs déjà en l'air)
	var c: Dictionary = data.car
	var dt := maxf(t - float(c.t0), 0.0)
	var mode := int(c.mode)
	var s := float(c.s0) + car_travel(mode, c.legs, dt)
	return car_pose(_path2(), s, car_sign(mode, c.legs, dt), float(c.get("f", 0.0)))


## Nouveau manège à partir de maintenant (la voiture repart de là où elle est).
func _car_mode(mode: int) -> void:
	var c: Dictionary = data.car
	var now := float(data.used)
	var dt := maxf(now - float(c.t0), 0.0)
	var s := float(c.s0) + car_travel(int(c.mode), c.legs, dt)
	var pose := car_at(now)
	data.car = {"t0": now, "s0": s, "mode": mode, "legs": panic_legs(int(now * 1000.0) + 22) if mode == 2 else [], "f": float(pose.f)}


## Le tireur garde la poche tant qu'il reste à portée ; la tension et le cap suivent sa position.
func _tick_holder() -> void:
	var h := int(data.sl_holder)
	if h == 0:
		data.sl_t = 0.0
		return
	var a := actor(h)
	if a == null:
		data.sl_holder = 0
		return
	var ps := pull_state(_station_xz(), Vector2(a.global_position.x, a.global_position.z), float(data.sl_face))
	data.sl_t = float(ps.t)
	data.sl_yaw = float(ps.yaw)
	if Vector2(a.global_position.x, a.global_position.z).distance_to(_station_xz()) > SLIP_R:
		data.sl_holder = 0
		data.sl_t = 0.0
		_log("La poche vous échappe des mains et revient en claquant. La pastèque est toujours dedans.")
		_mark()


## Fin du vol : on applique ce qui a été décidé au lâcher.
func _tick_flight() -> void:
	var fly: Dictionary = data.fly
	if not fly.has("t0") or bool(fly.get("done", true)):
		return
	if float(data.used) < float(fly.t0) + float(fly.T):
		return
	fly["done"] = true
	match str(fly.end):
		"car":
			if data.has("dylan") and float(data.used) >= float(data.dylan.t):
				_log("SPLOTCH sur le capot de la voiture calée ! Ce n'est pas elle qu'il faut viser : Dylan est debout, à côté.")
			else:
				_hit_car()
		"dylan":
			_hit_dylan()
		"cible":
			var te := _target_by_j(int(fly.j))
			if not te.is_empty() and not bool(te.down):
				te["down"] = true
				te["t0"] = float(data.used)
				_log(_target_text(str(te.get("shp", ""))))
				bark("%s_item" % dialogue_prefix(), 4.0)
		"mur":
			_mistake("Splotch sur une façade. Dylan n'a rien vu, la façade si.")
		_:
			_mistake("Plouf… la pastèque s'écrase dans le talus. Pensez à l'avance : Dylan roule.")
	_mark()


func _target_by_j(j: int) -> Dictionary:
	for e in data.ents:
		if str(e.k) == "cible" and int(e.get("j", -1)) == j:
			return e
	return {}


static func _target_text(shp: String) -> String:
	match shp:
		"packs":
			return "BADABOUM ! La pyramide de packs du barnum s'écroule. Les potes de Dylan pleurent leurs canettes."
		"flamant":
			return "PFFFFT ! Le flamant gonflable se dégonfle en sifflant. Sa majesté s'effondre."
		"barbecue":
			return "PSCHHH ! Le barbecue se renverse, les merguez roulent dans le fossé."
	return "Touché dans le barnum !"


## La pastèque l'attrape en pleine figure : la scène « visage » (cinématique) s'ouvre, la mission est gagnée à sa fin.
func _hit_dylan() -> void:
	var e := _ent(int(_rt.get("dylan", -1)))
	data.hits = int(data.need)
	data.count = int(data.hits)
	if not e.is_empty():
		e["hit"] = true
		e["hit_t"] = float(data.used)
	_log("SPLAAAASH ! La pastèque s'écrase en pleine figure de Dylan.")
	begin_scene("visage", SCENE_T)


func _scene_done(scene: String) -> void:
	if scene == "visage":
		_finish_all()


## Ancres de la cinématique : Dylan, là où il se tient (+Z = la direction où il regarde, vers la fronde).
func cinematic_anchors() -> Dictionary:
	if not data.has("dylan"):
		return {}
	var d: Dictionary = data.dylan
	return {"dylan": {"pos": Vector3(float(d.x), ground_y(Vector3(float(d.x), 0, float(d.z))), float(d.z)), "facing": float(d.f)}}


func _hit_car() -> void:
	var e := _ent(int(_rt.get("runner", -1)))
	data.hits = int(data.hits) + 1
	data.count = int(data.hits)
	if not e.is_empty():
		e["dmg"] = int(data.hits)
		e["hit_t"] = float(data.used)
	bark("%s_hit" % dialogue_prefix(), 3.0)
	match int(data.hits):
		1:
			_log("SPLASH ! Pare-brise rose. Dylan met les essuie-glaces à fond… et accélère pour faire le malin.")
			_car_mode(1)
		2:
			_log("SPLOTCH ! Dylan panique : coups de frein, demi-tours, il ne sait plus où aller. Il finira bien par caler…")
			_car_mode(2)
			_plan_dylan()
		_:
			_log("SPLAAASH ! Dylan cale au milieu de la rue, le pare-brise tout rose.")
			_car_mode(3)
			if int(data.hits) >= int(data.need):
				data.end_t = float(data.used) + END_PAUSE


## Paulo recharge la fronde quand elle n'a plus qu'une pastèque (ou plus du tout) : étal → fronde, à pied.
func _tick_kevin(delta: float) -> void:
	var e := _ent(int(_rt.get("kr", -1)))
	if e.is_empty():
		return
	_ensure_nav()
	var here := _ent_xz(e)
	var spot := _station_xz() + Vector2(cos(float(data.sl_face)), -sin(float(data.sl_face))) * 2.6         # à côté de la fronde, pas dans la ligne de tir
	if bool(e.held):
		if here.distance_to(spot) > 1.2:
			_walk(e, spot, KR_SPEED, delta)
			e["task"] = "porte"
		else:
			e.held = false
			data.ammo = int(data.ammo) + 1
			_log("Paulo : « Et une pastèque de plus dans le soutif ! »")
			e["task"] = "idle"
			_mark()
		return
	if int(data.ammo) <= 1 and int(data.reserve) > 0 and int(data.hits) < int(data.need):
		var et := _etal_xz()
		if here.distance_to(et) > 1.6:
			_walk(e, et, KR_SPEED, delta)
			e["task"] = "va"
		else:
			data.reserve = int(data.reserve) - 1
			e.held = true
			_mark()
		return
	e["task"] = "idle"
	var home := _etal_xz() + Vector2(1.6, 0.0)
	if here.distance_to(home) > 1.0:
		_walk(e, home, KR_SPEED * 0.6, delta)
	else:
		e.f = float(data.sl_face)


# --- Le tir (serveur) -------------------------------------------------------------------------------------------------------------------------

## Simule le vol d'une pastèque lâchée à `now` : le premier obstacle rencontré (voiture, élément du barnum, façade, sol) décide de la fin.
## Renvoie {"T": durée, "end": "car" | "cible" | "mur" | "sol", "x", "y", "z", "j" (cible)}.
func simulate(p0: Vector3, v0: Vector3, now: float) -> Dictionary:
	var t := 0.0
	while t < SIM_MAX:
		t += SIM_DT
		var p := melon_at(p0, v0, t)
		var vy := v0.y - GRAVITY * t
		var gy := ground_y(p)
		var cp := car_at(now + t)
		var cxz: Vector2 = cp.pos
		if data.has("dylan") and now + t >= float(data.dylan.t):
			var dz: Dictionary = data.dylan
			var dxz := Vector2(float(dz.x), float(dz.z))
			var dgy := ground_y(Vector3(dxz.x, 0, dxz.y))
			if Vector2(p.x, p.z).distance_to(dxz) <= DYLAN_R + MELON_R + DYLAN_PAD and p.y >= dgy + 0.2 and p.y <= dgy + DYLAN_H:
				return {"T": t, "end": "dylan", "x": p.x, "y": p.y, "z": p.z}
		var cgy := ground_y(Vector3(cxz.x, 0, cxz.y))
		if hits_car(p, cxz, float(cp.f), cgy, STOP_PAD if (data.has("dylan") and now + t >= float(data.dylan.t)) else HIT_PAD):
			var sp := car_splash(p, cxz, float(cp.f), cgy)
			return {"T": t, "end": "car", "x": sp.x, "y": sp.y, "z": sp.z}
		for e in data.ents:
			if str(e.k) == "cible" and not bool(e.down):
				var tg := _ent_xz(e)
				if Vector2(p.x, p.z).distance_to(tg) <= TARGET_R + MELON_R and p.y <= ground_y(Vector3(tg.x, 0, tg.y)) + 1.9:
					return {"T": t, "end": "cible", "j": int(e.get("j", -1)), "x": p.x, "y": p.y, "z": p.z}
		if vy < 0.0 and _walls != null and _walls._inside(Vector2(p.x, p.z)) and p.y < gy + 7.0:
			return {"T": t, "end": "mur", "x": p.x, "y": p.y, "z": p.z}
		if vy < 0.0 and p.y <= gy + MELON_R * 0.8:
			return {"T": t, "end": "sol", "x": p.x, "y": gy, "z": p.z}
	var pe := melon_at(p0, v0, SIM_MAX)
	return {"T": SIM_MAX, "end": "sol", "x": pe.x, "y": ground_y(pe), "z": pe.z}


func _fire(peer: int) -> void:
	var t := float(data.sl_t)
	data.sl_holder = 0
	data.sl_t = 0.0
	if t < 0.06:
		_log("La poche revient en place : reculez avec elle pour tendre le soutif avant de lâcher.")
		_mark()
		return
	_ensure_nav()
	var p0 := _pocket_rest()
	var v0 := launch_velocity(t, float(data.sl_yaw))
	var r := simulate(p0, v0, float(data.used))
	data.ammo = int(data.ammo) - 1
	var n := int((data.fly as Dictionary).get("n", 0)) + 1
	data.fly = {"n": n, "t0": float(data.used), "p": [p0.x, p0.y, p0.z], "v": [v0.x, v0.y, v0.z], "T": float(r.T), "end": str(r.end), "j": int(r.get("j", -1)),
		"x": float(r.x), "y": float(r.y), "z": float(r.z), "done": false, "by": peer}
	_mark()


# --- Interaction ------------------------------------------------------------------------------------------------------------------------------

func _on_interact(peer: int) -> void:
	if not _is_sling():
		super._on_interact(peer)
		return
	var a := actor(peer)
	if a == null:
		return
	var here := Vector2(a.global_position.x, a.global_position.z)
	var carry: Dictionary = data.carry
	if int(data.sl_holder) == peer:
		_fire(peer)
		return
	if carry.has(peer):
		if here.distance_to(_station_xz()) <= GRAB_R + 0.6:
			carry.erase(peer)
			data.ammo = int(data.ammo) + 1
			_log("Pastèque chargée (%d à la fronde)." % int(data.ammo))
			_mark()
		return
	if here.distance_to(_etal_xz()) <= REACH + 0.4 and int(data.reserve) > 0:
		carry[peer] = true
		data.reserve = int(data.reserve) - 1
		_mark()
		return
	if here.distance_to(_station_xz()) <= GRAB_R and int(data.sl_holder) == 0 and int(data.ammo) > 0 and not _flying() and float(data.end_t) < 0.0:
		data.sl_holder = peer
		data.sl_t = 0.0
		_mark()


func _flying() -> bool:
	var fly: Dictionary = data.get("fly", {})
	return fly.has("t0") and not bool(fly.get("done", true))


func _interact_target(peer: int, pos: Vector3) -> Dictionary:
	if not _is_sling():
		return super._interact_target(peer, pos)
	var here := Vector2(pos.x, pos.z)
	if int(data.sl_holder) == peer:
		var t := float(data.sl_t)
		if t < 0.06:
			return {"kind": "fire", "label": "Reculez pour tendre (E : reposer la poche)"}
		return {"kind": "fire", "label": "Lâcher la pastèque ! (tension %d %%)" % int(round(t * 100.0))}
	if (data.carry as Dictionary).has(peer):
		if here.distance_to(_station_xz()) <= GRAB_R + 0.6:
			return {"kind": "load", "label": "Charger la fronde"}
		return {"kind": "none", "label": "Portez la pastèque jusqu'à la fronde"}
	if here.distance_to(_etal_xz()) <= REACH + 0.4:
		if int(data.reserve) > 0:
			return {"kind": "take", "label": "Prendre une pastèque (%d sur l'étal)" % int(data.reserve)}
		return {"kind": "none", "label": "L'étal est vide"}
	if here.distance_to(_station_xz()) <= GRAB_R:
		if int(data.sl_holder) != 0:
			return {"kind": "none", "label": "Quelqu'un tient déjà la poche"}
		if _flying():
			return {"kind": "none", "label": "La pastèque est en vol…"}
		if int(data.ammo) <= 0:
			return {"kind": "none", "label": "Plus de pastèque à la fronde : allez à l'étal"}
		return {"kind": "grab", "label": "Saisir la poche (le soutif rose)"}
	return {}


# --- HUD --------------------------------------------------------------------------------------------------------------------------------------

func _objective_text() -> String:
	if not _is_sling() or step in ["done", "failed"]:
		return super._objective_text()
	return "%s (%d/%d) · pastèques : %d à la fronde, %d à l'étal" % [str(_stage().get("text", "")), int(data.hits), int(data.need), int(data.ammo), int(data.reserve)]


func _gauges() -> Array:
	var out := super._gauges()
	if _is_sling() and step not in ["done", "failed"]:
		if int(data.sl_holder) == local_peer() and local_peer() != 0:
			out.append(gauge("tension", "Tension", float(data.sl_t), Color(1.0, 0.56, 0.69), "%d %%" % int(round(float(data.sl_t) * 100.0))))
		out.append(gauge("pasteques", "Pastèques", float(int(data.ammo)) / 12.0, C_OK, "%d + %d" % [int(data.ammo), int(data.reserve)]))
	return out


func _markers() -> Array:
	if not _is_sling() or step in ["done", "failed", "scene"]:
		return super._markers()
	var out := []
	var me := actor(local_peer())
	var here := Vector2(me.global_position.x, me.global_position.z) if me != null else Vector2.ZERO
	var st := _station_xz()
	if (data.carry as Dictionary).has(local_peer()) or (int(data.ammo) > 0 and here.distance_to(st) > GRAB_R):
		out.append(marker(Vector3(st.x, ground_y(Vector3(st.x, 0, st.y)), st.y), "La fronde géante", C_GOAL))
	elif int(data.ammo) <= 0 and int(data.reserve) > 0:
		var et := _etal_xz()
		out.append(marker(Vector3(et.x, ground_y(Vector3(et.x, 0, et.y)), et.y), "L'étal du primeur", C_ITEM))
	var car := _ent(int(_rt.get("runner", -1))) if is_server() else _ent_by_k("runner")
	if not car.is_empty():
		out.append(marker(Vector3(float(car.x), ground_y(Vector3(float(car.x), 0, float(car.z))) + 1.0, float(car.z)), "Dylan", C_DANGER))
	return out


func _ent_by_k(k: String) -> Dictionary:
	for e in data.ents:
		if str(e.k) == k:
			return e
	return {}


## Ce que porte un joueur (modèle tenu à bout de bras).
func carried_kind(_peer: int) -> String:
	return "pasteque"


# --- Visuels (tous les pairs) -----------------------------------------------------------------------------------------------------------------

func _make_ent_node(e: Dictionary) -> Node3D:
	match str(e.k):
		"sling22":
			var root := Node3D.new()
			var fm := _fronde_model()          # le nœud de l'entité est déjà tourné de `f` (le cap de tir) : ne pas tourner le modèle une seconde fois
			root.add_child(fm)
			return root
		"etal":
			var r2 := Node3D.new()
			r2.add_child(_etal_model())
			_add_label(r2, str(e.lab), 2.4, Color(0.6, 0.95, 0.6))
			return r2
		"cible":
			var r3 := Node3D.new()
			var m := _target_model(str(e.get("shp", "")))
			m.name = "Cible"
			r3.add_child(m)
			if int(e.get("j", -1)) == 0:
				var b := _barnum_model()
				b.position = Vector3(0, 0, -2.6)
				r3.add_child(b)
			return r3
		"kr":
			var r4 := Node3D.new()
			var o: Dictionary = Player.OUTFITS[-3]
			var mk := CharacterModel.make(o.shirt, o.trousers, o.hat, o.get("style", {}))
			mk.rotation.y = PI
			r4.set_meta("model", mk)
			r4.add_child(mk)
			return r4
		"dylan":
			var r7 := Node3D.new()
			var mk7 := CharacterModel.make(Color(0.15, 0.15, 0.17), Color(0.2, 0.22, 0.3), Color(0.12, 0.12, 0.14), {"hair": Color(0.15, 0.1, 0.08), "detail": 2})
			mk7.rotation.y = PI
			r7.set_meta("model", mk7)
			r7.add_child(mk7)
			_add_label(r7, "Dylan", 2.4, Color(1.0, 0.7, 0.7))
			return r7
		"item":
			if str(e.lab).begins_with("Pastèque"):
				var r5 := Node3D.new()
				var mel := melon_model()
				mel.position.y = MELON_R * 0.9
				r5.add_child(mel)
				_add_label(r5, str(e.lab), 1.3, Color.html(str(e.col)))
				return r5
		"goal":
			if str(e.get("shp", "")) == "fronde":
				var r6 := Node3D.new()
				var fm6 := _fronde_model()
				fm6.rotation.y = _sling_face()
				r6.add_child(fm6)
				return r6
	return super._make_ent_node(e)


## Une pastèque : voir PropKit.watermelon.
static func melon_model() -> Node3D:
	return PropKit.watermelon(MELON_R)          # sphère lisse, légèrement ovale, rayures (même modèle sur l'étal, dans la poche, en vol et dans les bras)


## La fronde : deux tilleuls, colliers d'accroche ; les élastiques et la poche (le soutien-gorge) sont des nœuds à part, animés.
func _fronde_model() -> Node3D:
	var root := Node3D.new()
	root.name = "Fronde22"
	var k := PropKit.new()
	for sx in [-ANCHOR_X, ANCHOR_X]:
		k.add_cyl(0.28, 0.38, 4.4, Vector3(sx, 2.2, 0), Color(0.42, 0.3, 0.2), Vector3.ZERO, 9)
		k.add_sphere(1.7, Vector3(sx, 5.2, 0.1), Color(0.3, 0.58, 0.28), Vector3(1.0, 0.85, 1.0), 9)
		k.add_sphere(1.15, Vector3(sx * 1.12, 6.0, -0.3), Color(0.36, 0.66, 0.32), Vector3.ONE, 8)
		k.add_sphere(0.9, Vector3(sx * 0.8, 5.9, 0.6), Color(0.33, 0.62, 0.3), Vector3.ONE, 7)
		k.add_box(Vector3(0.7, 0.16, 0.7), Vector3(sx, 3.5, 0), Color(0.86, 0.5, 0.62))            # collier rose (la bretelle nouée)
	# Pancarte peinte à la main, bien droite : « TIR AUX DYLAN 1 € »
	k.add_cyl(0.05, 0.05, 1.3, Vector3(-4.3, 0.65, -0.6), Color(0.45, 0.32, 0.2), Vector3.ZERO, 5)
	k.add_box(Vector3(0.9, 0.5, 0.04), Vector3(-4.3, 1.35, -0.6), Color(0.95, 0.9, 0.75), Vector3(0, 0.3, 0))
	root.add_child(k.build())
	var sign := Label3D.new()
	sign.text = "TIR AU DYLAN\n1 €"
	sign.font_size = 28
	sign.pixel_size = 0.008
	sign.modulate = Color(0.75, 0.15, 0.25)
	sign.outline_size = 0
	sign.position = Vector3(-4.3, 1.36, -0.63)
	sign.rotation = Vector3(0, PI + 0.3, 0)
	root.add_child(sign)
	var pocket := Node3D.new()
	pocket.name = "Poche"
	var kp := PropKit.new()
	var pink := Color(1.0, 0.56, 0.69)
	for sx in [-0.3, 0.3]:
		kp.add_sphere(0.36, Vector3(sx, 0.0, 0.05), pink, Vector3(1.0, 0.9, 0.55), 9)            # bonnets
		kp.add_sphere(0.08, Vector3(sx, 0.02, 0.24), pink.lightened(0.3), Vector3.ONE, 5)          # petit nœud
	kp.add_box(Vector3(0.22, 0.12, 0.08), Vector3(0, -0.02, 0.1), pink.darkened(0.1))              # pont
	pocket.add_child(kp.build())
	var mel := melon_model()
	mel.name = "Pasteque"
	mel.position = Vector3(0, 0.12, -0.15)
	pocket.add_child(mel)
	root.add_child(pocket)
	for nm in ["ElastiqueG", "ElastiqueD"]:
		var el := MeshInstance3D.new()
		el.name = nm
		var bm := BoxMesh.new()
		bm.size = Vector3(0.09, 0.09, 1.0)
		el.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = pink.darkened(0.12)
		el.material_override = mat
		root.add_child(el)
	return root


## L'étal du primeur : tréteaux, planche, cagettes ; les pastèques visibles suivent la réserve.
func _etal_model() -> Node3D:
	var root := Node3D.new()
	var k := PropKit.new()
	for sx in [-0.9, 0.9]:
		for sz in [-0.35, 0.35]:
			k.add_box(Vector3(0.07, 0.8, 0.07), Vector3(sx, 0.4, sz), Color(0.55, 0.42, 0.28))
	k.add_box(Vector3(2.2, 0.06, 1.0), Vector3(0, 0.82, 0), Color(0.72, 0.58, 0.38))
	k.add_box(Vector3(2.3, 0.04, 1.1), Vector3(0, 1.9, 0), Color(0.95, 0.95, 0.92))                 # bâche
	k.add_box(Vector3(2.3, 0.3, 0.03), Vector3(0, 1.77, 0.55), Color(0.2, 0.55, 0.3))
	for sx in [-1.1, 1.1]:
		k.add_cyl(0.03, 0.03, 1.1, Vector3(sx, 1.35, 0.5), Color(0.6, 0.6, 0.62), Vector3.ZERO, 5)
	k.add_box(Vector3(0.6, 0.3, 0.4), Vector3(-1.5, 0.15, 0.2), Color(0.7, 0.55, 0.35))             # cagette au sol
	root.add_child(k.build())
	var pile := Node3D.new()
	pile.name = "Pile"
	for i in 12:
		var m := melon_model()
		m.position = Vector3(-0.7 + float(i % 4) * 0.46 + (0.23 if i >= 8 else 0.0), 1.25 if i < 8 else 1.58, (-0.2 if i < 4 else 0.2) if i < 8 else 0.0)
		m.rotation.y = float(i) * 0.9
		m.scale = Vector3.ONE * 0.85
		pile.add_child(m)
	root.add_child(pile)
	return root


## Éléments du barnum de Dylan qu'on peut renverser.
func _target_model(shp: String) -> Node3D:
	var k := PropKit.new()
	match shp:
		"packs":
			# Pyramide de packs de canettes (sans marque) : 3 + 2 + 1, film plastique brillant.
			var row := 0
			for n in [3, 2, 1]:
				for i in n:
					var x := (float(i) - float(n - 1) * 0.5) * 0.62
					k.add_box(Vector3(0.58, 0.3, 0.4), Vector3(x, 0.15 + float(row) * 0.31, 0), Color(0.78, 0.8, 0.84))
					k.add_box(Vector3(0.6, 0.08, 0.42), Vector3(x, 0.2 + float(row) * 0.31, 0), Color(0.75, 0.15, 0.18))
				row += 1
		"flamant":
			k.add_cyl(0.75, 0.75, 0.32, Vector3(0, 0.3, 0), Color(1.0, 0.55, 0.7), Vector3.ZERO, 14)          # bouée
			k.add_cyl(0.13, 0.16, 1.2, Vector3(0, 0.95, -0.4), Color(1.0, 0.55, 0.7), Vector3(-0.25, 0, 0), 8)   # cou
			k.add_sphere(0.24, Vector3(0, 1.55, -0.25), Color(1.0, 0.55, 0.7), Vector3.ONE, 8)
			k.add_box(Vector3(0.1, 0.1, 0.3), Vector3(0, 1.5, 0.0), Color(0.15, 0.12, 0.12))                  # bec
		"barbecue":
			k.add_sphere(0.5, Vector3(0, 0.95, 0), Color(0.12, 0.12, 0.14), Vector3(1.0, 0.6, 1.0), 10)
			k.add_cyl(0.5, 0.5, 0.05, Vector3(0, 1.0, 0), Color(0.5, 0.5, 0.52), Vector3.ZERO, 10)
			for a in 3:
				var ang := TAU * float(a) / 3.0
				k.add_cyl(0.03, 0.03, 0.9, Vector3(cos(ang) * 0.3, 0.42, sin(ang) * 0.3), Color(0.3, 0.3, 0.32), Vector3(sin(ang) * 0.3, 0, -cos(ang) * 0.3), 4)
			for i in 4:
				k.add_cyl(0.04, 0.04, 0.3, Vector3(-0.2 + float(i) * 0.13, 1.06, 0), Color(0.6, 0.25, 0.15), Vector3(PI / 2.0, 0, 0), 5)   # merguez
		_:
			k.add_box(Vector3(0.8, 0.8, 0.8), Vector3(0, 0.4, 0), Color(0.6, 0.5, 0.3))
	return k.build()


## Le barnum du rassemblement tuning : quatre poteaux, toit rayé, table pliante, deux chaises en plastique, un nain de jardin.
func _barnum_model() -> Node3D:
	var k := PropKit.new()
	for sx in [-2.0, 2.0]:
		for sz in [-1.6, 1.6]:
			k.add_cyl(0.04, 0.04, 2.3, Vector3(sx, 1.15, sz), Color(0.85, 0.85, 0.88), Vector3.ZERO, 5)
	for i in 6:
		k.add_box(Vector3(0.68, 0.06, 3.5), Vector3(-1.7 + float(i) * 0.68, 2.32, 0), Color(0.95, 0.95, 0.95) if i % 2 == 0 else Color(0.2, 0.35, 0.75))
	k.add_box(Vector3(1.6, 0.05, 0.7), Vector3(0, 0.75, 0.5), Color(0.92, 0.92, 0.9))
	for sx in [-0.7, 0.7]:
		k.add_box(Vector3(0.04, 0.72, 0.6), Vector3(sx, 0.38, 0.5), Color(0.55, 0.55, 0.58))
	for sx in [-1.2, 1.2]:
		k.add_box(Vector3(0.45, 0.05, 0.45), Vector3(sx, 0.45, -0.4), Color(0.97, 0.97, 0.97))
		k.add_box(Vector3(0.45, 0.5, 0.05), Vector3(sx, 0.72, -0.62), Color(0.97, 0.97, 0.97))
		for lx in [-0.18, 0.18]:
			for lz in [-0.18, 0.18]:
				k.add_box(Vector3(0.04, 0.45, 0.04), Vector3(sx + lx, 0.22, -0.4 + lz), Color(0.97, 0.97, 0.97))
	k.add_cyl(0.14, 0.18, 0.4, Vector3(2.4, 0.2, 1.0), Color(0.2, 0.4, 0.75), Vector3.ZERO, 8)          # nain de jardin
	k.add_sphere(0.12, Vector3(2.4, 0.5, 1.0), Color(0.96, 0.8, 0.68), Vector3.ONE, 6)
	k.add_cyl(0.0, 0.13, 0.3, Vector3(2.4, 0.72, 1.0), Color(0.85, 0.15, 0.15), Vector3.ZERO, 6)
	return k.build()


func _refresh_visuals(delta: float) -> void:
	super._refresh_visuals(delta)
	if not _clear_done:
		_clear_done = true
		_clear_line_of_fire()
	if not _is_sling():
		_clear_preview()
		return
	_refresh_fronde()
	_refresh_preview()
	_refresh_flight(delta)
	_refresh_targets(delta)
	_refresh_car(delta)
	_refresh_kevin()
	_refresh_dylan()
	_refresh_etal()


## Trouée dans le bois du talus : les arbres entre la fronde et la rue (triangle fronde – bouts du trajet, élargi de 5 m) sont masqués chez chaque pair,
## pour qu'on voie Dylan depuis la terrasse et que la pastèque ne traverse pas de feuillage. Rétablis à la sortie de la mission.
func _clear_line_of_fire() -> void:
	var tri := PackedVector2Array()
	for st in _stages:
		if str(st.get("kind", "")) == "sling":
			tri = PackedVector2Array([_place_xz(st.station), _place_xz(st.path[0]), _place_xz(st.path[1])])
	if tri.size() < 3:
		return
	var w := get_parent()
	if w == null:
		return
	var grown := Geometry2D.offset_polygon(tri, 5.0)
	if grown.is_empty():
		return
	var poly: PackedVector2Array = grown[0]
	var box := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		box = box.expand(q)
	var stack: Array = [w]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is MultiMeshInstance3D):
			continue
		var mmi := n as MultiMeshInstance3D
		var mm := mmi.multimesh
		if mm == null or mm.transform_format != MultiMesh.TRANSFORM_3D:
			continue
		var gt := mmi.global_transform
		for i in mm.instance_count:
			var tr := mm.get_instance_transform(i)
			var o := gt * tr.origin
			var p := Vector2(o.x, o.z)
			if box.has_point(p) and Geometry2D.is_point_in_polygon(p, poly) and o.y > ground_y(o) - 2.0:
				_cleared.append([mm, i, tr])
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), tr.origin))


func _exit_tree() -> void:
	for c in _cleared:
		if is_instance_valid(c[0]):
			(c[0] as MultiMesh).set_instance_transform(int(c[1]), c[2])
	_cleared.clear()


func _node_of_k(k: String) -> Node3D:
	for e in data.ents:
		if str(e.k) == k:
			return _ent_nodes.get(int(e.id))
	return null


## Élastiques des colliers à la poche ; la poche suit les mains du tireur, sinon elle pend au repos.
func _refresh_fronde() -> void:
	var sn := _node_of_k("sling22")
	if sn == null:
		return
	var fr := sn.get_node_or_null("Fronde22") as Node3D
	if fr == null:
		return
	var pocket := fr.get_node("Poche") as Node3D
	var rest := fr.to_global(Vector3(0, POCKET_H, 0))
	var target := rest
	var h := int(data.get("sl_holder", 0))
	var holder := actor(h) if h != 0 else null
	_pull_face(holder)
	if holder != null:
		var hp := holder.global_position
		var to_f := Vector3(rest.x - hp.x, 0, rest.z - hp.z)
		target = hp + Vector3(0, 1.05, 0) + (to_f.normalized() * 0.75 if to_f.length() > 0.1 else Vector3.ZERO)
		if h == local_peer() and not _cam_snapped:
			_snap_camera(holder)
	if h != local_peer():
		_cam_snapped = false
		if _aim_rig != null and is_instance_valid(_aim_rig):
			_aim_rig.distance = 4.5          # poche lâchée : caméra de marche
			_aim_rig.pitch = -0.25
		_aim_rig = null
	pocket.global_position = pocket.global_position.lerp(target, 0.5) if pocket.global_position.distance_to(target) < 6.0 else target
	# Repère de la poche : X le long de la ligne des deux colliers (bretelle gauche à gauche, droite à droite : jamais croisées),
	# Z de la ligne des colliers vers la poche (côté tireur), la pastèque dans le creux côté vallée.
	var a_l := fr.to_global(Vector3(-ANCHOR_X, 3.5, 0))
	var a_r := fr.to_global(Vector3(ANCHOR_X, 3.5, 0))
	var ax := (a_r - a_l).normalized()
	var mid_a := (a_l + a_r) * 0.5
	var az := pocket.global_position - mid_a
	az -= ax * az.dot(ax)
	var back := -fr.global_basis.z.normalized()
	if az.length() < 0.3 or az.dot(back) < 0.0:
		az = back * 0.6 + az * 0.1
	az = az.normalized()
	var ay := az.cross(ax).normalized()
	pocket.global_basis = Basis(ax, ay, ax.cross(ay).normalized())
	(pocket.get_node("Pasteque") as Node3D).visible = int(data.get("ammo", 0)) > 0 and not (_fly_node != null and is_instance_valid(_fly_node)) and float(data.get("end_t", -1.0)) < 0.0
	for side in [["ElastiqueG", -ANCHOR_X], ["ElastiqueD", ANCHOR_X]]:
		var el := fr.get_node(str(side[0])) as MeshInstance3D
		var a := fr.to_global(Vector3(float(side[1]), 3.5, 0))
		var b := pocket.to_global(Vector3(signf(float(side[1])) * 0.62, 0.0, 0.0))        # bord extérieur du bonnet
		var len := a.distance_to(b)
		el.global_position = (a + b) * 0.5
		if len > 0.01:
			el.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.RIGHT)
		var thin := clampf(1.6 / maxf(len, 0.5), 0.35, 1.0)          # il s'affine en s'étirant
		el.scale = Vector3(thin, thin, len)


## Quand le joueur local saisit la poche : la caméra se tourne vers la vallée, un peu plongeante.
## Le tireur tend les bras sur la poche et grimace d'effort ; relâché, il retrouve son visage et sa pose normale.
var _pull_cm: CharacterModel = null

func _pull_face(holder: Node3D) -> void:
	var cm: CharacterModel = null
	if holder != null and holder.get("model") is CharacterModel:
		cm = holder.get("model") as CharacterModel
	if _pull_cm != null and _pull_cm != cm and is_instance_valid(_pull_cm):
		_pull_cm.mood = "normal"
		_pull_cm.expression_manual = ""
	_pull_cm = cm
	if cm != null:
		cm.mood = "pull"
		cm.expression_manual = "haine"


func _snap_camera(holder: Node3D) -> void:
	_cam_snapped = true
	var rig = holder.get("camera_rig")
	if rig == null:
		return
	var face := float(data.get("sl_face", 0.0))
	rig.yaw = atan2(-sin(face), -cos(face))
	rig.pitch = -0.5                     # vue plongeante, haute et en retrait : la route et l'arrivée de Dylan sont dans le champ
	rig.distance = AIM_CAM_DIST
	_aim_rig = rig


## Trajectoire prévue (tireur local seulement) : pointillés jusqu'au sol et anneau à l'impact.
func _refresh_preview() -> void:
	var h := int(data.get("sl_holder", 0))
	var me := actor(local_peer())
	if h == 0 or h != local_peer() or me == null:
		_clear_preview()
		return
	var st := _station_xz()
	var ps := pull_state(st, Vector2(me.global_position.x, me.global_position.z), float(data.sl_face))
	if float(ps.t) < 0.04:
		_clear_preview()
		return
	var p0 := _pocket_rest()
	var v0 := launch_velocity(float(ps.t), float(ps.yaw))
	if _preview.is_empty():
		for i in 36:
			var mi := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.24
			sm.height = 0.48
			sm.radial_segments = 6
			sm.rings = 3
			mi.mesh = sm
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(1.0, 0.45, 0.7)
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			get_parent().add_child(mi)
			_preview.append(mi)
		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.0
		tm.outer_radius = 1.35
		_ring.mesh = tm
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(1.0, 0.3, 0.45)
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring.material_override = rm
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(_ring)
	var t_end := 0.0
	var t := 0.0
	while t < SIM_MAX:
		t += 0.05
		var p := melon_at(p0, v0, t)
		if v0.y - GRAVITY * t < 0.0 and p.y <= ground_y(p) + 0.2:
			break
	t_end = t
	for i in _preview.size():
		var u := t_end * float(i + 1) / float(_preview.size() + 1)
		var mi: MeshInstance3D = _preview[i]
		mi.visible = true
		mi.global_position = melon_at(p0, v0, u)
	var land := melon_at(p0, v0, t_end)
	_ring.visible = true
	_ring.global_position = Vector3(land.x, ground_y(land) + 0.15, land.z)


func _clear_preview() -> void:
	for mi in _preview:
		if is_instance_valid(mi):
			(mi as Node3D).visible = false
	if _ring != null and is_instance_valid(_ring):
		_ring.visible = false


## Vol de la pastèque : chaque pair rejoue la trajectoire décidée par le serveur, puis l'éclaboussure à l'endroit prévu.
func _refresh_flight(delta: float) -> void:
	var fly: Dictionary = data.get("fly", {})
	if int(fly.get("n", 0)) != _fly_seen and fly.has("t0"):
		_fly_seen = int(fly.n)
		_fly = fly.duplicate(true)
		_fly_t = maxf(float(data.get("used", 0.0)) - float(fly.t0), 0.0) if is_server() else 0.0
		if _fly_node != null and is_instance_valid(_fly_node):
			_fly_node.queue_free()
		_fly_node = melon_model()
		get_parent().add_child(_fly_node)
		Sfx.say_onoma("FLOING !", Vector3(float(fly.p[0]), float(fly.p[1]) + 1.0, float(fly.p[2])), "loud")
	if _fly_node == null or not is_instance_valid(_fly_node) or _fly.is_empty():
		return
	_fly_t += delta
	var T := float(_fly.T)
	var p0 := Vector3(float(_fly.p[0]), float(_fly.p[1]), float(_fly.p[2]))
	var v0 := Vector3(float(_fly.v[0]), float(_fly.v[1]), float(_fly.v[2]))
	_fly_node.global_position = melon_at(p0, v0, minf(_fly_t, T))
	_fly_node.rotation += Vector3(7.0, 3.0, 0.0) * delta
	if _fly_t >= T:
		_burst(Vector3(float(_fly.x), float(_fly.y), float(_fly.z)), str(_fly.end))
		_fly_node.queue_free()
		_fly_node = null
		_fly = {}


## Éclatement : jus rose-rouge, morceaux d'écorce, onomatopée ; une tache reste quelques secondes au sol.
func _burst(at: Vector3, end: String) -> void:
	var root := Node3D.new()
	get_parent().add_child(root)
	root.global_position = at
	var pieces := []
	for i in 10:
		var k := PropKit.new()
		if i % 2 == 0:
			k.add_box(Vector3(0.28, 0.08, 0.22), Vector3.ZERO, Color(0.16, 0.46, 0.2))
		else:
			k.add_sphere(0.16, Vector3.ZERO, Color(0.95, 0.25, 0.35), Vector3(1.0, 0.7, 1.0), 6)
		var n := k.build()
		root.add_child(n)
		var a := TAU * float(i) / 10.0
		pieces.append([n, Vector3(cos(a) * 3.5, 4.0 + float(i % 3), sin(a) * 3.5)])
	var splash := MeshInstance3D.new()
	var ss := SphereMesh.new()
	ss.radius = 1.0
	ss.height = 1.2
	splash.mesh = ss
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(1.0, 0.3, 0.42)
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	splash.material_override = sm
	root.add_child(splash)
	var tw := root.create_tween()
	tw.tween_method(func(u: float):
		if not is_instance_valid(splash):
			return
		splash.scale = Vector3(1.0 + u * 1.4, maxf(1.0 - u * 1.6, 0.15), 1.0 + u * 1.4)
		for pc in pieces:
			var nn: Node3D = pc[0]
			var vv: Vector3 = pc[1]
			nn.position = vv * u * 0.9 + Vector3(0, -0.5 * GRAVITY * u * u * 0.8, 0)
			nn.rotation = Vector3(u * 9.0, u * 5.0, 0), 0.0, 1.0, 0.9)
	tw.tween_callback(root.queue_free)
	var stain := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.3 if end == "car" else 1.0
	cm.bottom_radius = cm.top_radius
	cm.height = 0.03
	stain.mesh = cm
	var stm := StandardMaterial3D.new()
	stm.albedo_color = Color(0.92, 0.28, 0.4)
	stain.material_override = stm
	get_parent().add_child(stain)
	stain.global_position = Vector3(at.x, ground_y(at) + 0.04, at.z)
	stain.set_meta("t", 12.0)
	_stains.append(stain)
	match end:
		"car":
			Sfx.say_onoma("SPLASH !", at + Vector3(0, 1.8, 0), "good")
			Sfx.play_at("klaxon", at, -4.0)
		"cible":
			Sfx.say_onoma("BADABOUM !", at + Vector3(0, 1.8, 0), "good")
			Sfx.play_at("thud", at, -2.0)
		"mur":
			Sfx.say_onoma("SPLOTCH !", at + Vector3(0, 1.8, 0), "bad")
		_:
			Sfx.say_onoma("PLOUF…", at + Vector3(0, 1.2, 0), "bad")


## Éléments du barnum renversés : la pyramide s'écroule, le flamant se dégonfle, le barbecue se couche.
func _refresh_targets(delta: float) -> void:
	for e in data.ents:
		if str(e.k) != "cible" or not bool(e.get("down", false)):
			continue
		var n: Node3D = _ent_nodes.get(int(e.id))
		if n == null:
			continue
		var m := n.get_node_or_null("Cible") as Node3D
		if m == null:
			continue
		var k := minf(delta * 4.0, 1.0)
		match str(e.get("shp", "")):
			"packs":
				m.rotation.z = lerpf(m.rotation.z, 1.2, k)
				m.scale = m.scale.lerp(Vector3(1.6, 0.35, 1.4), k)
			"flamant":
				m.scale = m.scale.lerp(Vector3(1.25, 0.18, 1.25), k * 0.5)
			_:
				m.rotation.x = lerpf(m.rotation.x, 1.45, k)
	for s in _stains.duplicate():
		if not is_instance_valid(s):
			_stains.erase(s)
			continue
		var left := float((s as Node3D).get_meta("t")) - delta
		(s as Node3D).set_meta("t", left)
		if left <= 0.0:
			(s as Node3D).queue_free()
			_stains.erase(s)


## Dégâts sur la voiture de Dylan : taches roses sur le pare-brise et le toit, essuie-glaces affolés.
func _refresh_car(delta: float) -> void:
	var e := _ent_by_k("runner")
	if e.is_empty():
		return
	var n: Node3D = _ent_nodes.get(int(e.id))
	if n == null:
		return
	var dmg := int(e.get("dmg", 0))
	var dm := n.get_node_or_null("Degats") as Node3D
	if dm == null:
		dm = Node3D.new()
		dm.name = "Degats"
		n.add_child(dm)
		for side in [-1.0, 1.0]:
			var w := Node3D.new()
			w.name = "Essuie%s" % ("G" if side < 0.0 else "D")
			w.position = Vector3(side * 0.35, 0.98, 0.95)
			var kw := PropKit.new()
			kw.add_box(Vector3(0.03, 0.55, 0.03), Vector3(0, 0.27, 0), Color(0.08, 0.08, 0.1))
			var wn := kw.build()
			wn.rotation.x = deg_to_rad(-34.0)
			w.add_child(wn)
			w.visible = false
			dm.add_child(w)
	while dm.get_child_count() - 2 < mini(dmg, 3) * 3:
		var i := dm.get_child_count() - 2
		var ks := PropKit.new()
		var spots := [Vector3(-0.3, 1.25, 0.6), Vector3(0.35, 1.18, 0.68), Vector3(0.0, 1.46, 0.2), Vector3(-0.5, 1.45, -0.4), Vector3(0.45, 1.44, -0.6),
			Vector3(0.1, 1.3, 0.5), Vector3(-0.2, 0.95, 1.4), Vector3(0.5, 0.92, 1.6), Vector3(0.0, 1.47, -0.9)]
		ks.add_sphere(0.26 + 0.05 * float(i % 3), Vector3.ZERO, Color(0.97, 0.3, 0.45) if i % 2 == 0 else Color(1.0, 0.55, 0.7), Vector3(1.2, 0.25, 1.0), 7)
		if i % 3 == 0:
			ks.add_box(Vector3(0.22, 0.06, 0.16), Vector3(0.18, 0.05, 0.1), Color(0.16, 0.46, 0.2), Vector3(0, 0.7, 0))         # bout d'écorce
		var sn := ks.build()
		sn.position = spots[i % spots.size()]
		dm.add_child(sn)
	_wipe_t += delta
	for nm in ["EssuieG", "EssuieD"]:
		var w := dm.get_node(nm) as Node3D
		w.visible = dmg >= 1
		var rate := 9.0 if dmg >= 2 else 5.0
		w.rotation.z = (sin(_wipe_t * rate) * 0.9 + 0.9) * (-1.0 if nm == "EssuieG" else 1.0) if dmg < 3 else 0.0


## Dylan à pied : il frotte son pare-brise avec un chiffon ; pendant la cinématique du visage, c'est la marionnette de la scène qui le joue.
func _refresh_dylan() -> void:
	var n := _node_of_k("dylan")
	if n == null:
		return
	n.visible = step != "scene"
	var model = n.get_meta("model", null)
	if model != null:
		(model as CharacterModel).pose_override = {"speed": 0.0}


func _refresh_kevin() -> void:
	var e := _ent_by_k("kr")
	if e.is_empty():
		return
	var n: Node3D = _ent_nodes.get(int(e.id))
	if n == null:
		return
	var model = n.get_meta("model", null)
	if model == null:
		return
	var cm := model as CharacterModel
	cm.carrying = bool(e.get("held", false))
	cm.held_kind = "pasteque"
	cm.pose_override = {"speed": 0.0 if str(e.get("task", "idle")) == "idle" else KR_SPEED, "carrying": bool(e.get("held", false))}


func _refresh_etal() -> void:
	var n := _node_of_k("etal")
	if n == null:
		return
	var pile := n.get_node_or_null("Node3D/Pile")
	if pile == null:
		for c in n.get_children():
			if c.get_node_or_null("Pile") != null:
				pile = c.get_node("Pile")
	if pile == null:
		return
	var left := int(data.get("reserve", 0))
	for i in pile.get_child_count():
		(pile.get_child(i) as Node3D).visible = i < left
