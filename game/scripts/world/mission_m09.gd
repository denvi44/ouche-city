class_name MissionM09
extends MissionBase
## Mission 09 « Le siège des Bretons » : des Bretons en ciré jaune débarquent sous la pluie et lancent du beurre salé sur les façades.
## Il faut porter DIX camemberts, des étals à la catapulte de la Saint-Camembert, avant que le village ne soit englouti (temps imparti),
## puis tirer : une cinématique montre les dégâts (épaisse fumée verte et jaunâtre) et les Bretons s'enfuient vers leurs terres sous la pluie.
##
## Étapes : defend (porter / charger) -> launch (le tir, la cinématique ; ~15 s) -> done | failed (village englouti).
## Tout l'état de jeu vit côté serveur (camemberts portés et chargés, temps restant). Les Bretons sont DÉTERMINISTES (`breton_pos`, d'après `elapsed`).
## Le beurre est lancé SUR les joueurs : le serveur choisit une cible à chaque tir (un joueur à portée, avec un peu d'avance et d'erreur, sinon une façade),
## calcule une vraie trajectoire balistique (gravité) et la réplique (`bshots`) ; chaque pair rejoue le même vol et voit l'anneau d'impact pendant la chute.
## Au sol, le bloc fait une flaque (`slicks`) à l'endroit exact de l'impact. Une flaque de beurre GLISSE : l'adhérence chute (`Player.traction`),
## on garde son élan, on peine à tourner et à s'arrêter. Un bloc reçu de plein fouet beurre le joueur quelques secondes (il glisse partout).

const MISSION_FILE := "res://assets/missions/m09_siege_des_bretons.json"
const SYNC_PERIOD := 0.25
const START_HOUR := 14.0                           # en pleine journée, sous la pluie (le ciel reste gris, jamais de nuit)
const DAY_RATE := 0.1                              # minutes de jeu par seconde réelle : l'heure avance à peine (14 h → ~15 h) et la mission reste de jour
const NEAR_STOCK := 3.4
const NEAR_CATAPULT := 4.8
const NEAR_POST := 4.0
const SLICK_TRACTION := 0.07                       # adhérence dans une flaque de beurre (1 = normale) : on patine, on garde son élan
const BUTTERED_TRACTION := 0.12                    # adhérence d'un joueur beurré (bloc reçu sur lui)
const BUTTERED_TIME := 2.5                         # s
const SLICK_RADIUS := 2.6
const SHOT_FIRST := 3.0                            # s : premier tir de beurre
const FLIGHT := 1.5                                # s : vol d'un bloc vers une façade (tir de décor)
const BUTTER_SPEED := 24.0                         # m/s : vitesse horizontale moyenne d'un bloc lancé sur un joueur
const BUTTER_RANGE := 130.0                        # m : au-delà, le Breton vise une façade
const BUTTER_HIT_R := 1.3                          # m : rayon de l'impact sur un joueur
const BUTTER_LEAD := 0.8                           # part de la vitesse du joueur anticipée par le lanceur
const BUTTER_MISS := 2.2                           # m : erreur de visée maximale (on peut esquiver)
const SPLAT_LIFE := 12.0
const BRETON_COUNT := 12
const ADVANCE := 0.6                               # part du chemin vers les façades que les Bretons parcourent pendant le siège
# Chronologie du tir (s depuis le début de l'étape « launch », à vitesse 1) : le bras part, le camembert vole, impact, fuite.
const ARM_T0 := 0.35
const ARM_SWING := 0.9
const RELEASE_T := 0.95
const IMPACT_T := 4.2
const FLEE_T := 4.8
const FLEE_SPEED := 5.5
const LAUNCH_END := 15.0
const ARM_REST := -30.0                            # degrés
const ARM_END := 200.0
const ID_GEGE := -1
const ID_GINETTE := -2
const ID_KEVIN := -4
const GRAVITY := 9.8

# --- Paramètres lus dans le JSON ---
var mission_id := "m09_siege_des_bretons"
var needed := 10
var time_limit := 240.0
var butter_every := 2.4
var slick_life := 11.0
var thresholds := {"gold": 50, "silver": 25, "bronze": 1}
var rewards := {}

# --- État répliqué ---
var loaded := 0
var carriers: Dictionary = {}              # identifiant de joueur -> true (porte un camembert)
var time_left := 240.0
var launch_t := 0.0
var stop_t := -1.0                         # `elapsed` au moment où les Bretons cessent de lancer du beurre (-1 : ils lancent)
var bshots: Array = []                     # tirs de beurre en cours : {k, t0, p: [x, y, z], v: [x, y, z], T, wall (bool), done}
var slicks: Array = []                     # flaques nées des impacts : {i, c: [x, z], t0}
var buttered := {}                         # pair -> `elapsed` du bloc reçu de plein fouet
var _next_k := 0
var result := ""                           # "" | "win" | "lose"
var medal := ""

var zones := {}                            # catapult, landing -> Vector3 ; stocks : Array de Vector3
var stocks: Array = []
var stock_left: Array = []                  # camemberts restant à chaque étal (même ordre que `stocks`)
var facing_catapult := 0.0
var targets: Array = []                    # [{pos: Vector3 (point sur la façade), out: Vector3 (normale), front: Vector3}]
var day_night: DayNight
var _ground: Callable
var _spots := {}
var _sync_t := 0.0
var _dirty := true
var _snd := {}
var _clock := 0.0
var _world: Node
var _catapult_node: Node3D
var _arm: Node3D
var _pile: Node3D
var _pile_count := 0
var _breton_nodes: Array = []
var _flee_extra := 0.0
var _shot_nodes := {}                      # k -> {proj, splat, played}
var _slick_nodes := {}                     # i -> Node3D
var _smoke: SiegeSmoke
var _flying: Node3D
var _impact_done := false
var _lost_t := 0.0


# --- Fonctions pures (déterministes, testées) -------------------------------------------------------------------------------------------

## Nombre pseudo-aléatoire stable dans [0, 1[ pour (k, graine) : identique chez tous les pairs.
static func rnd(k: int, salt: int) -> float:
	var h := ((k + 1) * 73856093) ^ ((salt + 7) * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(absi(h) % 10000) / 10000.0


## Instant (s) du tir de beurre numéro k.
static func shot_time(k: int, every: float) -> float:
	return SHOT_FIRST + float(k) * every


## Indice du dernier tir lancé à l'instant t (-1 : aucun).
static func last_shot(t: float, every: float) -> int:
	return int(floor((t - SHOT_FIRST) / every)) if t >= SHOT_FIRST else -1


## Durée de vol d'un bloc de beurre lancé à `dist` m (lob : plus c'est loin, plus il monte).
static func butter_flight(dist: float) -> float:
	return clampf(dist / BUTTER_SPEED, 1.4, 4.6)


## Vitesse initiale pour aller de `from` à `to` en `T` s sous la gravité.
static func butter_launch(from: Vector3, to: Vector3, T: float) -> Vector3:
	return (to - from) / T + Vector3(0, 0.5 * GRAVITY * T, 0)


## Position du bloc `t` s après le lancer.
static func butter_at(p0: Vector3, v0: Vector3, t: float) -> Vector3:
	return p0 + v0 * t + Vector3(0, -0.5 * GRAVITY * t * t, 0)


## Point visé : le joueur, là où il sera (avance partielle), avec une erreur stable d'après k.
static func butter_aim(k: int, pos: Vector3, vel: Vector3, T: float) -> Vector3:
	var a := TAU * rnd(k, 6)
	var e := Vector3(cos(a), 0.0, sin(a)) * BUTTER_MISS * rnd(k, 7)
	return pos + Vector3(vel.x, 0.0, vel.z) * T * BUTTER_LEAD + e


## Adhérence (0..1) en (x, z) à l'instant t : faible dans une flaque encore fraîche, normale ailleurs.
static func traction_at(pos: Vector3, t: float, life: float, slick_list: Array) -> float:
	for sl in slick_list:
		var age := t - float(sl.t0)
		if age < 0.0 or age > life:
			continue
		if Vector2(pos.x - float(sl.c[0]), pos.z - float(sl.c[1])).length() < SLICK_RADIUS * minf(age / 0.4, 1.0):
			return SLICK_TRACTION
	return 1.0


## Position du Breton b à l'instant t : il part du débarquement et avance vers sa façade (ADVANCE du chemin au bout du temps imparti).
static func breton_pos(b: int, t: float, limit: float, landing: Vector3, front_list: Array) -> Vector3:
	var a := TAU * float(b) / float(BRETON_COUNT)
	var start := landing + Vector3(cos(a), 0.0, sin(a)) * (3.0 + 7.0 * rnd(b, 3))
	var front: Vector3 = front_list[b % front_list.size()] if not front_list.is_empty() else landing
	var p := clampf(t / limit, 0.0, 1.0) * ADVANCE
	var sway := Vector3(sin(t * 0.7 + float(b)), 0.0, cos(t * 0.6 + float(b) * 1.7)) * 0.8
	return start.lerp(front, p) + sway


## Centre du groupe de Bretons à l'instant t (avant la fuite) : là où s'écrase le camembert et où naît la fumée.
static func bretons_center(t: float, limit: float, landing: Vector3, front_list: Array) -> Vector3:
	var c := Vector3.ZERO
	for b in BRETON_COUNT:
		c += breton_pos(b, t, limit, landing, front_list)
	return c / float(BRETON_COUNT)


## Position d'arrivée du beurre du tir k (façade visée + petit décalage le long du mur).
static func shot_target(k: int, target_list: Array) -> Vector3:
	if target_list.is_empty():
		return Vector3.ZERO
	var tg: Dictionary = target_list[k % target_list.size()]
	var out_n: Vector3 = tg.out
	var along := Vector3(-out_n.z, 0.0, out_n.x)
	return (tg.pos as Vector3) + along * (rnd(k, 4) * 5.0 - 2.5) + Vector3(0, 1.4 + rnd(k, 5) * 1.8, 0)


## Angle du bras (degrés) à l'instant t de l'étape « launch » : repos, élan, puis léger rebond.
static func arm_angle(t: float) -> float:
	if t <= ARM_T0:
		return ARM_REST
	var u := clampf((t - ARM_T0) / ARM_SWING, 0.0, 1.0)
	var e := u * u * (3.0 - 2.0 * u)
	var a := lerpf(ARM_REST, ARM_END, e)
	if t > ARM_T0 + ARM_SWING:
		a += 6.0 * exp(-(t - ARM_T0 - ARM_SWING) * 2.5) * sin((t - ARM_T0 - ARM_SWING) * 9.0)
	return a


## Médaille d'après la part de village restante au moment du tir (0..1).
func medal_for(village_left: float) -> String:
	var pct := village_left * 100.0
	if pct >= float(thresholds.gold):
		return "gold"
	if pct >= float(thresholds.silver):
		return "silver"
	if pct >= float(thresholds.bronze):
		return "bronze"
	return ""


## Centre du groupe pendant le tir (il fuit vers ses terres à partir de FLEE_T) ; sert d'ancre vivante aux plans de la cinématique.
func group_center(view_t: float) -> Vector3:
	var t_ref: float = elapsed if stop_t < 0.0 else stop_t
	var c := bretons_center(t_ref, time_limit, zones.get("landing", Vector3.ZERO), _front_points())
	var away: Vector3 = zones.get("landing", Vector3.ZERO) - zones.get("catapult", Vector3.ZERO)
	away.y = 0.0
	away = away.normalized()
	var flee := maxf(view_t - FLEE_T, 0.0)
	c += away * (FLEE_SPEED * flee + 4.0)
	c.y = _ground_y(c)
	return c


## Ancres mobiles de la cinématique du tir : « bretons » (centre du groupe ; +Z = la direction de leur fuite).
func cinematic_anchors() -> Dictionary:
	if zones.is_empty() or step == "defend":
		return {}
	var vt := _view_launch_t() if step == "launch" else LAUNCH_END
	var away: Vector3 = zones.landing - zones.catapult
	return {"bretons": {"pos": group_center(vt), "facing": atan2(away.x, away.z)}}


## Vitesse de lecture des cinématiques (réglage « dialogues lents ») : le tir est chorégraphié pour durer autant que la scène.
func pace() -> float:
	if DisplayServer.get_name() == "headless":
		return 1.0
	var st := get_node_or_null("/root/Settings")
	return float(st.dialogue_pace) if st and bool(st.cinematics) else 1.0


# --- Mise en place -------------------------------------------------------------------------------------------------------------------------

func _ready() -> void:
	title = "Le siège des Bretons"
	step = "defend"
	var m = CityBuilder.read_json(MISSION_FILE)
	if m is Dictionary:
		mission_id = m.id
		title = m.title
		needed = int(m.siege.camemberts)
		time_limit = float(m.siege.timeLimitSec)
		butter_every = float(m.siege.butterEverySec)
		slick_life = float(m.siege.slick.lifeSec)
		for k in ["gold", "silver", "bronze"]:
			thresholds[k] = int(m.medals[k].villageLeftPct)
		rewards = m.rewards
	time_left = time_limit


func setup(pois: Array, ground: Callable, _vehicle: Vehicle, players_root: Node3D) -> void:
	_ground = ground
	_players_root = players_root
	_world = get_parent()
	day_night = _world.get("day_night")
	var tmp := {}
	for p in pois:
		var id: String = p.id
		if id == "catapulte" or id == "debarquement_bretons" or id.begins_with("stock_fromage_"):
			var x := float(p.position[0])
			var z := float(p.position[1])
			tmp[id] = Vector3(x, ground.call(x, z), z)
			if id == "catapulte":
				facing_catapult = float(p.get("facing", 0.0))
	zones = {"catapult": tmp.get("catapulte", Vector3.ZERO), "landing": tmp.get("debarquement_bretons", Vector3.ZERO)}
	stocks = []
	for i in 3:
		if tmp.has("stock_fromage_%d" % (i + 1)):
			stocks.append(tmp["stock_fromage_%d" % (i + 1)])
	var per := int(ceil(float(needed) / float(maxi(stocks.size(), 1))))
	stock_left = []
	for _i in stocks.size():
		stock_left.append(per)
	_pick_targets(RoadNav.footprints())
	_build_visuals.call_deferred()


## Façades visées : les bâtiments les plus proches de la catapulte (30 à 140 m), dispersés ; on vise le coin tourné vers le débarquement.
func _pick_targets(rings: Array) -> void:
	targets = []
	if not zones.has("catapult") or zones.catapult == Vector3.ZERO:
		return
	var cat := Vector2(zones.catapult.x, zones.catapult.z)
	var land := Vector2(zones.landing.x, zones.landing.z)
	var cands: Array = []
	for ring in rings:
		var r: PackedVector2Array = ring
		if r.size() < 3:
			continue
		var c := Vector2.ZERO
		for v in r:
			c += v
		c /= float(r.size())
		var d := c.distance_to(cat)
		if d > 30.0 and d < 140.0:
			cands.append({"d": d, "c": c, "r": r})
	cands.sort_custom(func(a, b): return a.d < b.d)
	var chosen: Array = []
	for cd in cands:
		var ok := true
		for o in chosen:
			if (o.c as Vector2).distance_to(cd.c) < 18.0:
				ok = false
				break
		if ok:
			chosen.append(cd)
		if chosen.size() >= 6:
			break
	for cd in chosen:
		var ring: PackedVector2Array = cd.r
		var best := ring[0]
		for v in ring:
			if v.distance_to(land) < best.distance_to(land):
				best = v
		var outn := (best - (cd.c as Vector2)).normalized()
		var wall := best + outn * 0.35
		var front := wall + (land - wall).normalized() * 16.0
		var gy := float(_ground.call(wall.x, wall.y)) if _ground.is_valid() else 0.0
		targets.append({"pos": Vector3(wall.x, gy, wall.y), "out": Vector3(outn.x, 0.0, outn.y),
			"front": Vector3(front.x, float(_ground.call(front.x, front.y)) if _ground.is_valid() else 0.0, front.y)})


func spawn_hint() -> Vector3:
	if not zones.has("catapult") or zones.catapult == Vector3.ZERO:
		return Vector3.ZERO
	return (zones.catapult as Vector3) + Basis(Vector3.UP, facing_catapult) * Vector3(7.0, 0.0, -9.0)


func companion_roles() -> Dictionary:
	return {ID_GEGE: "porteur", ID_KEVIN: "chargeur", ID_GINETTE: "guetteur"}


func look_target() -> Vector3:
	return zones.get("landing", Vector3.ZERO)


## Emplacements : « watch » (guetteuse, sur le côté de la catapulte), « catapult » (derrière le godet), « stock_N ».
func spot(name: String) -> Vector3:
	if _spots.has(name):
		return _spots[name]
	var base := Vector3.ZERO
	if not zones.has("catapult") or zones.catapult == Vector3.ZERO:
		return base
	match name:
		"watch":
			base = (zones.catapult as Vector3) + Basis(Vector3.UP, facing_catapult) * Vector3(7.0, 0.0, 3.0)
		"catapult":
			base = (zones.catapult as Vector3) + Basis(Vector3.UP, facing_catapult) * Vector3(0.0, 0.0, -3.4)
		_:
			if name.begins_with("stock_"):
				var i := int(name.substr(6)) - 1
				if i >= 0 and i < stocks.size():
					base = stocks[i]
	if base != Vector3.ZERO and _world and _world.has_method("find_free_spawn") and name == "watch":
		base = _world.find_free_spawn(base)
	_spots[name] = base
	return base


func _dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func at_post(id: int, name: String) -> bool:
	var a := actor(id)
	var s := spot(name)
	return a != null and s != Vector3.ZERO and _dist(a.global_position, s) < NEAR_POST


func humans() -> int:
	var n := 0
	if _players_root:
		for p in _players_root.get_children():
			if p is Player and not (p as Player).is_ai:
				n += 1
	return maxi(n, 1)


func nearest_stock(pos: Vector3) -> int:
	var best := -1
	var bd := INF
	for i in stocks.size():
		if i < stock_left.size() and int(stock_left[i]) <= 0:
			continue
		var d := _dist(pos, stocks[i])
		if d < bd:
			bd = d
			best = i
	return best


# --- Interaction ---------------------------------------------------------------------------------------------------------------------------

func resolve(peer: int, pos: Vector3) -> Dictionary:
	if step != "defend":
		return {}
	var near_cat: bool = zones.has("catapult") and _dist(pos, zones.catapult) < NEAR_CATAPULT
	if carriers.has(peer):
		if near_cat:
			return {"kind": "load", "label": "Charger le camembert dans la catapulte (%d/%d)" % [loaded, needed]}
		return {"kind": "none", "label": "Portez le camembert à la catapulte"}
	var i := nearest_stock(pos)
	if i >= 0 and _dist(pos, stocks[i]) < NEAR_STOCK:
		return {"kind": "take", "label": "Prendre un camembert (%d restants à cet étal, %d/%d dans la catapulte)" % [int(stock_left[i]), loaded, needed]}
	return {}


func interact(peer: int, allowed: Array = []) -> void:
	if not is_server():
		return
	var player := actor(peer) as Player
	if player == null:
		return
	var r := resolve(peer, player.global_position)
	var kind: String = r.get("kind", "")
	if kind == "" or kind == "none" or (not allowed.is_empty() and not (kind in allowed)):
		return
	match kind:
		"take":
			stock_left[nearest_stock(player.global_position)] -= 1
			carriers[peer] = true
			player.carrying = true
			player.carry_kind = "camembert"
			_log("%s prend un camembert." % player.display_name)
			bark("m09_take", 25.0)
		"load":
			carriers.erase(peer)
			player.carrying = false
			loaded += 1
			_log("Camembert chargé : %d sur %d." % [loaded, needed])
			if loaded >= needed:
				_fire()
			elif loaded == needed / 2:
				bark("m09_half", 60.0)
			else:
				bark("m09_load", 25.0)
	_mark()


func request_interact() -> void:
	if is_server():
		interact(multiplayer.get_unique_id())
	else:
		_request_interact.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _request_interact() -> void:
	if is_server():
		interact(multiplayer.get_remote_sender_id())


func _fire() -> void:
	stop_t = elapsed
	step = "launch"
	launch_t = 0.0
	medal = medal_for(time_left / time_limit)
	if medal == "":
		medal = "bronze"          # un village sauvé a toujours au moins le bronze
	_log("Dix camemberts à bord : FEU !")
	_mark()
	_push_state()


func _finish() -> void:
	result = "win"
	step = "done"
	_log("Les Bretons s'enfuient sous la pluie, dans la fumée verte : %s." % {"gold": "médaille d'or, le village est presque intact", "silver": "médaille d'argent", "bronze": "médaille de bronze, le village est très beurré", "": "village sauvé de justesse"}[medal])
	get_node("/root/Progress").complete(mission_id, medal if medal != "" else "bronze", rewards.get("reputation", {}), rewards.get("unlocks", []), [])
	_mark()
	_push_state()


func _fail() -> void:
	stop_t = elapsed
	result = "lose"
	step = "failed"
	time_left = 0.0
	_log("Le village est englouti sous le beurre salé : il faudra tout nettoyer au savon noir.")
	_mark()
	_push_state()


# --- Boucle serveur et horloge -----------------------------------------------------------------------------------------------------------

## Adhérence de chaque joueur (serveur et clients, pour la prédiction) : flaques répliquées, et joueur beurré de plein fouet.
func _apply_speed_caps() -> void:
	if _players_root == null:
		return
	for p in _players_root.get_children():
		if p is Player:
			var pl := p as Player
			var tr := 1.0
			if step == "defend":
				tr = traction_at(pl.global_position, elapsed, slick_life, slicks)
				if elapsed - float(buttered.get(pl.peer_id, -99.0)) < BUTTERED_TIME:
					tr = minf(tr, BUTTERED_TRACTION)
			pl.traction = tr


## Tirs de beurre (serveur) : un lancer tous les `butter_every` s, sur un joueur à portée sinon sur une façade ; impacts, flaques, joueurs beurrés.
func _tick_butter() -> void:
	if stop_t < 0.0 and step == "defend":
		while elapsed >= shot_time(_next_k, butter_every):
			_throw(_next_k)
			_next_k += 1
	for sh in bshots:
		if bool(sh.done) or elapsed < float(sh.t0) + float(sh.T):
			continue
		sh.done = true
		if bool(sh.wall):
			continue
		var land := butter_at(_v3(sh.p), _v3(sh.v), float(sh.T))
		slicks.append({"i": int(sh.k), "c": [land.x, land.z], "t0": elapsed})
		for p in _players_root.get_children():
			if p is Player and Vector2((p as Player).global_position.x - land.x, (p as Player).global_position.z - land.z).length() < BUTTER_HIT_R:
				buttered[(p as Player).peer_id] = elapsed
				if int(sh.k) % 3 == 0:
					_log("%s prend un bloc de beurre salé de plein fouet : ça glisse !" % (p as Player).display_name)
		_dirty = true
	bshots = bshots.filter(func(sh): return elapsed - float(sh.t0) - float(sh.T) < SPLAT_LIFE)
	slicks = slicks.filter(func(sl): return elapsed - float(sl.t0) < slick_life)


func _throw(k: int) -> void:
	var from := breton_pos(k % BRETON_COUNT, shot_time(k, butter_every), time_limit, zones.landing, _front_points()) + Vector3(0, 1.7, 0)
	var targets_pl: Array = []
	for p in _players_root.get_children():
		if p is Player and Vector2((p as Player).global_position.x - from.x, (p as Player).global_position.z - from.z).length() < BUTTER_RANGE:
			targets_pl.append(p)
	targets_pl.sort_custom(func(a, b): return (a as Player).peer_id < (b as Player).peer_id)
	var to: Vector3
	var wall := targets_pl.is_empty()
	var T := FLIGHT
	if wall:
		to = shot_target(k, targets)
	else:
		var pl := targets_pl[k % targets_pl.size()] as Player
		T = butter_flight(Vector2(pl.global_position.x - from.x, pl.global_position.z - from.z).length())
		to = butter_aim(k, pl.global_position, pl.velocity, T)
		to.y = _ground_y(to) + 0.3
	var v := butter_launch(from, to, T)
	bshots.append({"k": k, "t0": shot_time(k, butter_every), "p": [from.x, from.y, from.z], "v": [v.x, v.y, v.z], "T": T, "wall": wall, "done": false})
	_dirty = true


static func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _physics_process(delta: float) -> void:
	_apply_speed_caps()
	if not is_server():
		return
	if not started:
		if _players_root and _players_root.get_child_count() > 0:
			started = true
			get_node("/root/Progress").start(mission_id)
			if day_night:
				day_night.hour = START_HOUR
				day_night.minutes_per_second = DAY_RATE
			_log("Il pleut des Bretons en ciré jaune, et du beurre salé sur les façades ! Dix camemberts dans la catapulte, vite.")
			_mark()
		return
	if step in ["done", "failed"]:
		return
	elapsed += delta
	_tick_butter()
	if step == "defend":
		time_left -= delta
		if time_left <= 0.0:
			_fail()
			return
	elif step == "launch":
		launch_t += delta
		if launch_t >= LAUNCH_END * pace():
			_finish()
			return
	_sync_t += delta
	if _sync_t >= SYNC_PERIOD:
		_sync_t = 0.0
		_push_state()


func on_player_left(peer: int) -> void:
	carriers.erase(peer)
	_mark()


func _log(text: String) -> void:
	messages.append(text)
	if messages.size() > 6:
		messages.pop_front()


func _mark() -> void:
	_dirty = true
	changed.emit()


# --- Réplication -----------------------------------------------------------------------------------------------------------------------------

func state() -> Dictionary:
	return {"step": step, "started": started, "elapsed": elapsed, "loaded": loaded, "carriers": carriers, "sl": stock_left, "tl": time_left, "lt": launch_t,
		"st": stop_t, "result": result, "medal": medal, "messages": messages, "bs": bshots, "slk": slicks, "bt": buttered}


func _push_state() -> void:
	_dirty = false
	var s := state()
	for id in Net.ready_peers():
		_sync.rpc_id(id, s)


func send_full_state(peer: int) -> void:
	if is_server():
		_sync.rpc_id(peer, state())


@rpc("authority", "call_remote", "reliable")
func _sync(s: Dictionary) -> void:
	step = s.step
	started = s.started
	elapsed = s.elapsed
	loaded = s.loaded
	carriers = s.carriers
	stock_left = s.sl
	time_left = s.tl
	launch_t = s.lt
	stop_t = s.st
	bshots = s.get("bs", [])
	slicks = s.get("slk", [])
	buttered = s.get("bt", {})
	result = s.result
	medal = s.medal
	messages = s.messages
	changed.emit()


# --- Rendu local : catapulte, étals, Bretons, beurre, flaques, fumée, pluie ---------------------------------------------------------------

func _build_visuals() -> void:
	if _world == null:
		return
	_catapult_node = _world.find_child("Lieu_catapulte", true, false) as Node3D
	if _catapult_node:
		_arm = _catapult_node.find_child("Bras", true, false) as Node3D
		_pile = Node3D.new()
		_pile.name = "PileCamemberts"
		_pile.position = Vector3(2.0, 0.0, -1.4)
		_catapult_node.add_child(_pile)
	for i in stocks.size():
		var stand := _world.find_child("Lieu_stock_fromage_%d" % (i + 1), true, false) as Node3D
		if stand == null:
			continue
		for k in 6:
			var c := PropKit.camembert().build()
			c.scale = Vector3.ONE * 2.2          # bien visibles de loin
			c.position = Vector3(-1.2 + float(k % 3) * 1.2, 1.0 + float(k / 3) * 0.2, 0.0)
			c.rotation.y = float(k) * 0.9
			stand.add_child(c)
	if DisplayServer.get_name() == "headless":
		return
	for b in BRETON_COUNT:
		var n := CharacterModel.make(Color(0.97, 0.8, 0.1), Color(0.12, 0.17, 0.35), Color(0.97, 0.82, 0.12),
			{"hair": Color(0.8, 0.8, 0.82), "hair_style": "bald" if b % 3 == 0 else "short", "headgear": "souwester", "scarf": Color(0.95, 0.95, 0.98), "glasses": b % 5 == 0})
		n.name = "Breton_%d" % b
		_world.add_child(n)
		_breton_nodes.append(n)
	if RainFx.is_available() and _world.get_node_or_null("Pluie") == null:
		_world.add_child(RainFx.new())
		var env: Environment = _world.get("env")
		if env:
			env.fog_enabled = true
			env.fog_density = maxf(env.fog_density, 0.004)
			env.fog_light_color = Color(0.62, 0.66, 0.7)


func _sx(i: int) -> Vector3:
	return stocks[i % stocks.size()] if not stocks.is_empty() else Vector3.ZERO


func _front_points() -> Array:
	var out: Array = []
	for t in targets:
		out.append(t.front)
	return out


func _view_launch_t() -> float:
	return launch_t / pace()


func _ground_y(p: Vector3) -> float:
	return float(_ground.call(p.x, p.z)) if _ground.is_valid() else p.y


func _butter_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.88, 0.32)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.8, 0.2)
	m.emission_energy_multiplier = 0.8
	m.roughness = 0.55
	return m


func _process(delta: float) -> void:
	_clock += delta
	_audio_events()
	if not is_server():
		elapsed += delta if step != "done" and step != "failed" else 0.0
		if step == "defend":
			time_left = maxf(time_left - delta, 0.0)
		elif step == "launch":
			launch_t += delta
	for p in (_players_root.get_children() if _players_root else []):
		if p is Player:
			(p as Player).carrying = carriers.has((p as Player).peer_id)
			(p as Player).carry_kind = "camembert"
	if DisplayServer.get_name() == "headless" or _world == null or zones.is_empty():
		return
	_update_pile()
	_update_arm_and_flight()
	_update_bretons()
	_update_butter()
	_update_slicks()


func _update_pile() -> void:
	if _pile == null:
		return
	var shown := loaded if step in ["defend"] else 0
	while _pile_count < shown:
		var c := PropKit.camembert().build()
		c.position = Vector3(float(_pile_count % 4) * 0.42 - 0.6, 0.04 + float(_pile_count / 4) * 0.08, float(_pile_count % 3) * 0.1)
		_pile.add_child(c)
		_pile_count += 1
	while _pile_count > shown and _pile.get_child_count() > 0:
		_pile.get_child(_pile.get_child_count() - 1).queue_free()
		_pile_count -= 1


func _update_arm_and_flight() -> void:
	if _arm == null:
		return
	var t := _view_launch_t() if step != "defend" else -1.0
	var angle := arm_angle(t) if step in ["launch", "done"] else ARM_REST
	if step == "done":
		angle = arm_angle(LAUNCH_END)
	_arm.rotation.x = deg_to_rad(angle)
	if step in ["launch", "done"]:
		var vt := _view_launch_t() if step == "launch" else LAUNCH_END
		if vt >= RELEASE_T and vt < IMPACT_T:
			if _flying == null:
				_flying = PropKit.camembert().build()
				_flying.scale = Vector3.ONE * 4.0
				_world.add_child(_flying)
			var u := (vt - RELEASE_T) / (IMPACT_T - RELEASE_T)
			var from := _catapult_node.to_global(Vector3(0, 4.2, 1.0)) if _catapult_node else Vector3.ZERO
			var to: Vector3 = group_center(IMPACT_T) + Vector3(0, 1.5, 0)
			_flying.global_position = from.lerp(to, u) + Vector3(0, sin(u * PI) * 30.0, 0)
			_flying.rotation = Vector3(u * 14.0, u * 9.0, 0)
		elif _flying != null:
			_flying.queue_free()
			_flying = null
		if _smoke != null and is_instance_valid(_smoke):
			_smoke.global_position = group_center(vt) + Vector3(0, 1.0, 0)         # la fumée suit les Bretons et les enveloppe
		if vt >= IMPACT_T and not _impact_done:
			_impact_done = true
			_smoke = SiegeSmoke.new()
			_world.add_child(_smoke)
			_smoke.global_position = group_center(IMPACT_T) + Vector3(0, 1.0, 0)
			Sfx.play_at("firework", zones.landing, 0.0, 0.7)


func _update_bretons() -> void:
	if _breton_nodes.is_empty():
		return
	var fronts := _front_points()
	var t_ref: float = elapsed if stop_t < 0.0 else stop_t
	var away: Vector3 = (zones.landing - zones.catapult)
	away.y = 0.0
	away = away.normalized()
	var flee := 0.0
	if step in ["launch", "done"]:
		if step == "done":
			_flee_extra += get_process_delta_time()      # la fuite continue après la cinématique, jusqu'à ce qu'ils disparaissent
		flee = maxf((_view_launch_t() if step == "launch" else LAUNCH_END + _flee_extra) - FLEE_T, 0.0)
	for b in _breton_nodes.size():
		var n: Node3D = _breton_nodes[b]
		var p := breton_pos(b, t_ref, time_limit, zones.landing, fronts)
		if flee > 0.0:
			p += away * (FLEE_SPEED * flee + float(b % 4) * 1.5)
		var prev := n.global_position
		p.y = _ground_y(p)
		n.global_position = p
		n.visible = flee * FLEE_SPEED < 90.0
		(n as CharacterModel).mood = "panic" if flee > 0.0 else "normal"
		var dir := p - prev
		dir.y = 0.0
		var face := Vector3.ZERO
		if flee > 0.0:
			face = away
		elif dir.length() > 0.001:
			face = dir
		elif not targets.is_empty():
			face = ((targets[b % targets.size()].pos as Vector3) - p)
		if face.length() > 0.01:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(face.x, face.z), clampf(8.0 * get_process_delta_time(), 0.0, 1.0))


func _update_butter() -> void:
	var live := {}
	for sh in bshots:
		var k := int(sh.k)
		live[k] = true
		var entry: Dictionary = _shot_nodes.get(k, {})
		var age := elapsed - float(sh.t0)
		var T := float(sh.T)
		var p0 := _v3(sh.p)
		var v0 := _v3(sh.v)
		var land := butter_at(p0, v0, T)
		if age < 0.0:
			continue
		if age < T:
			if not entry.has("proj"):
				var pm := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.9, 0.5, 0.6)                 # une plaquette de beurre (taille généreuse pour qu'on la voie venir)
				bm.material = _butter_mat()
				pm.mesh = bm
				var wrap := MeshInstance3D.new()                 # papier d'emballage doré sur la moitié
				var wm := BoxMesh.new()
				wm.size = Vector3(0.5, 0.52, 0.62)
				var wmat := StandardMaterial3D.new()
				wmat.albedo_color = Color(0.85, 0.75, 0.45)
				wm.material = wmat
				wrap.mesh = wm
				wrap.position = Vector3(0.22, 0, 0)
				pm.add_child(wrap)
				_world.add_child(pm)
				entry["proj"] = pm
				if not bool(sh.wall):
					var ring := MeshInstance3D.new()             # anneau d'alerte à l'endroit de l'impact, qui se resserre pendant la chute
					var tm := TorusMesh.new()
					tm.inner_radius = BUTTER_HIT_R * 0.9
					tm.outer_radius = BUTTER_HIT_R * 1.15
					ring.mesh = tm
					var rm := StandardMaterial3D.new()
					rm.albedo_color = Color(1.0, 0.82, 0.2)
					rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					ring.material_override = rm
					ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					_world.add_child(ring)
					ring.global_position = Vector3(land.x, _ground_y(land) + 0.12, land.z)
					entry["ring"] = ring
			var pn: MeshInstance3D = entry.proj
			pn.global_position = butter_at(p0, v0, age)
			pn.rotation = Vector3(age * 5.0, age * 3.0, age * 1.5)
			if entry.has("ring"):
				var u := clampf(age / T, 0.0, 1.0)
				(entry.ring as Node3D).scale = Vector3.ONE * lerpf(2.2, 1.0, u)
		else:
			for key in ["proj", "ring"]:
				if entry.has(key):
					(entry[key] as Node3D).queue_free()
					entry.erase(key)
			if not entry.has("splat") and bool(sh.wall):
				var sm := MeshInstance3D.new()
				var sp := SphereMesh.new()
				sp.radius = 0.6
				sp.height = 1.2
				sp.radial_segments = 8
				sp.rings = 4
				sp.material = _butter_mat()
				sm.mesh = sp
				sm.scale = Vector3(1.4, 1.0, 0.3)
				_world.add_child(sm)
				sm.global_position = land
				var outn: Vector3 = targets[int(sh.k) % targets.size()].out if not targets.is_empty() else Vector3.FORWARD
				sm.rotation.y = atan2(outn.x, outn.z)
				entry["splat"] = sm
			if not entry.has("played"):
				entry["played"] = true
				var me := actor(local_peer())
				if me != null and me.global_position.distance_to(land) < 70.0:
					Sfx.play_at("crate", land, -3.0, 0.8)
					if not bool(sh.wall) and me.global_position.distance_to(land) < 25.0:
						Sfx.say_onoma("SPLOTCH !", land + Vector3(0, 1.2, 0), "bad")
			if entry.has("splat") and age > T + SPLAT_LIFE - 1.5:
				(entry.splat as Node3D).scale *= 0.985
		_shot_nodes[k] = entry
	for k in _shot_nodes.keys():
		if not live.has(k):
			for key in ["proj", "splat", "ring"]:
				if _shot_nodes[k].has(key) and is_instance_valid(_shot_nodes[k][key]):
					(_shot_nodes[k][key] as Node3D).queue_free()
			_shot_nodes.erase(k)


func _update_slicks() -> void:
	var live := {}
	if step == "defend":
		for sl in slicks:
			live[int(sl.i)] = {"center": Vector3(float(sl.c[0]), 0.0, float(sl.c[1])), "age": elapsed - float(sl.t0)}
	for i in live.keys():
		var node: Node3D = _slick_nodes.get(i)
		var s: Dictionary = live[i]
		if node == null:
			node = MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = SLICK_RADIUS
			cm.bottom_radius = SLICK_RADIUS
			cm.height = 0.05
			cm.radial_segments = 14
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(1.0, 0.9, 0.35, 0.85)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.roughness = 0.2
			cm.material = mat
			(node as MeshInstance3D).mesh = cm
			_world.add_child(node)
			_slick_nodes[i] = node
		var c: Vector3 = s.center
		node.global_position = Vector3(c.x, _ground_y(c) + 0.07, c.z)
		var grow := minf(float(s.age) / 0.6, 1.0)
		node.scale = Vector3(grow, 1.0, grow) * (1.0 - clampf((float(s.age) - (slick_life - 1.5)) / 1.5, 0.0, 1.0) * 0.8)
		node.scale.y = 1.0
	for i in _slick_nodes.keys():
		if not live.has(i):
			(_slick_nodes[i] as Node3D).queue_free()
			_slick_nodes.erase(i)


# --- Sons -----------------------------------------------------------------------------------------------------------------------------------------

func _audio_events() -> void:
	var now := {"loaded": loaded, "step": step, "carry": carriers.size()}
	if _snd.is_empty():
		_snd = now
		return
	if now.loaded > _snd.loaded:
		Sfx.play("chime")
	elif now.carry > _snd.carry:
		Sfx.play("crate")
	if now.step != _snd.step:
		match now.step:
			"launch":
				Sfx.play("thud")
			"done":
				Sfx.play("jingle_win")
			"failed":
				Sfx.play("jingle_fail")
	_snd = now


# --- HUD -------------------------------------------------------------------------------------------------------------------------------------------

func objective() -> String:
	match step:
		"defend":
			if carriers.has(local_peer()):
				return "Portez votre camembert à la catapulte (marqueur) et chargez-le (E) : %d sur %d." % [loaded, needed]
			return "Prenez un camembert à un étal (E), portez-le à la catapulte, chargez-le : %d sur %d. Fuyez les flaques de beurre !" % [loaded, needed]
		"launch":
			return "Feu ! Regardez la fumée verte faire fuir les Bretons."
		"done":
			return "Les Bretons sont repartis sous la pluie. Frouch est sauvée."
		"failed":
			return "Le village est englouti sous le beurre salé."
	return ""


func hud_lines() -> PackedStringArray:
	var lines: PackedStringArray = [title, objective()]
	for c in companions():
		lines.append("• %s : %s" % [c.display_name, companion_line(c)])
	for msg in messages.slice(maxi(messages.size() - 3, 0)):
		lines.append("• " + msg)
	return lines


func companion_status(c: Player) -> String:
	match companion_roles().get(c.peer_id, ""):
		"porteur", "chargeur":
			if carriers.has(c.peer_id):
				return "porte un camembert à la catapulte"
			return "file chercher un camembert à l'étal"
		"guetteur":
			return "guette les Bretons depuis la catapulte" if at_post(c.peer_id, "watch") else "gagne son poste de guet"
	return "attend"


func result_text() -> String:
	if step == "done":
		return "Village sauvé — médaille : %s" % {"gold": "OR", "silver": "ARGENT", "bronze": "BRONZE", "": "aucune"}.get(medal, "aucune")
	if step == "failed":
		return "Village englouti sous le beurre"
	return ""


func hud_gauges() -> Array:
	var out := []
	if step in ["defend", "launch"]:
		out.append(gauge("village", "Le village tient", time_left / time_limit, C_DANGER if time_left < time_limit * 0.25 else C_GOAL, format_time(time_left), {"low_is_bad": true}))
		out.append(gauge("camemberts", "Camemberts dans la catapulte", float(loaded) / float(needed), C_OK, "%d / %d" % [loaded, needed]))
	return out


func hud_markers() -> Array:
	var out := []
	if step != "defend":
		return out
	var me := actor(local_peer())
	if carriers.has(local_peer()):
		if zones.has("catapult"):
			out.append(marker(zones.catapult, "Catapulte : charger", C_GOAL))
	elif me != null:
		var i := nearest_stock(me.global_position)
		if i >= 0:
			out.append(marker(stocks[i], "Étal de camembert (%d)" % int(stock_left[i]), C_ITEM))
	if zones.has("landing") and zones.landing != Vector3.ZERO:
		out.append(marker(zones.landing, "Bretons", C_DANGER, true))
	for sh in bshots:
		var age := elapsed - float(sh.t0)
		if not bool(sh.wall) and age >= 0.0 and age < float(sh.T):
			out.append(marker(butter_at(_v3(sh.p), _v3(sh.v), float(sh.T)), "Beurre !", C_DANGER, true))
	return out
