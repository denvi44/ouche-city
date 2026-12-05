class_name Player
extends NetBody
## Joueur à pied (agent 05). La prédiction et la réplication viennent de `NetBody`.
## Quand le joueur conduit, il n'a plus de contrôleur propre : il suit le véhicule (invisible,
## sans collision) et les entrées vont au véhicule.

const WALK_SPEED := 4.2
const SPRINT_SPEED := 7.5
const CARRY_FACTOR := 0.7             # une caisse de calva, ça pèse
const JUMP_VELOCITY := 5.2
const GRAVITY := 18.0
## Sous cette altitude on est tombé sous la carte (le terrain descend jusqu'à −48 m : le seuil est fixé par le monde au chargement).
static var void_y := -150.0
static var void_respawn_y := 20.0
const MANTLE_RATIO := 2.0                          # on escalade un mur moins de 2 fois plus haut que soi (taille de la capsule)
const MANTLE_MIN := 0.45                           # en dessous (bordures, marches) le saut ou la montée de marche suffisent
const STEP_HEIGHT := 0.35                          # bordures, seuils, marches basses : franchis sans sauter
const ACCEL := 35.0
const PALETTE := [Color(0.85, 0.3, 0.25), Color(0.25, 0.5, 0.8), Color(0.95, 0.75, 0.2), Color(0.35, 0.65, 0.35),
	Color(0.65, 0.4, 0.75), Color(0.95, 0.55, 0.25), Color(0.3, 0.7, 0.7), Color(0.8, 0.45, 0.6)]

## Tenues des compagnons IA (identifiants négatifs) : identiques sur tous les pairs.
const OUTFITS := {
	-1: {"nom": "Tonton Gégé (IA)", "shirt": Color(0.72, 0.2, 0.15), "trousers": Color(0.3, 0.38, 0.55), "hat": Color(0.6, 0.5, 0.35), "role": "arrimeur",
		"style": {"hair": Color(0.78, 0.78, 0.75), "moustache": Color(0.8, 0.8, 0.77), "plaid": Color(0.11, 0.07, 0.06), "tshirt": Color(0.97, 0.97, 0.95), "belt": Color(0.3, 0.2, 0.12)}},      # veste à carreaux rouge et noir, T-shirt blanc, gros ventre
	-2: {"nom": "Ginette (IA)", "shirt": Color(0.78, 0.35, 0.5), "trousers": Color(0.35, 0.3, 0.38), "hat": Color(0.85, 0.75, 0.82), "role": "negociatrice",
		"style": {"hair": Color(0.88, 0.88, 0.92), "hair_style": "bun", "glasses": true, "headgear": "none", "apron": Color(0.95, 0.9, 0.7), "scarf": Color(0.85, 0.5, 0.6)}},
	-3: {"nom": "Paulo (IA)", "shirt": Color(0.3, 0.62, 0.62), "trousers": Color(0.22, 0.24, 0.32), "hat": Color(0.18, 0.2, 0.28), "role": "guetteur",
		"style": {"hair": Color(0.12, 0.1, 0.1), "headgear": "headphones", "glasses": true, "scarf": Color(0.95, 0.8, 0.3)}},
	-5: {"nom": "Mémé Odette", "shirt": Color(0.45, 0.55, 0.38), "trousers": Color(0.38, 0.3, 0.3), "hat": Color(0.3, 0.4, 0.68), "role": "",
		"style": {"hair": Color(0.9, 0.9, 0.92), "hair_style": "bun", "glasses": true, "headgear": "scarf", "apron": Color(0.95, 0.92, 0.8), "scarf": Color(0.8, 0.45, 0.35)}},
	-6: {"nom": "La Cindy", "shirt": Color(0.96, 0.36, 0.62), "trousers": Color(0.96, 0.8, 0.66), "hat": Color(0.2, 0.2, 0.25), "role": "",
		"style": {"hair": Color(0.96, 0.8, 0.42), "hair_style": "long", "headgear": "none", "feminine": true, "skirt": Color(0.88, 0.64, 0.3), "skirt_pattern": "leopard", "lips": Color(0.86, 0.12, 0.25),
			"sunglasses": true, "loupe": true, "shoes": Color(0.1, 0.1, 0.12), "footwear": "claquettes", "belt": Color(0.95, 0.85, 0.4)}},
	-4: {"nom": "Kévin (IA)", "shirt": Color(0.9, 0.78, 0.25), "trousers": Color(0.25, 0.25, 0.3), "hat": Color(0.78, 0.2, 0.18), "role": "diversion",
		"style": {"hair": Color(0.45, 0.28, 0.15), "headgear": "cap_back", "beard": Color(0.3, 0.2, 0.12), "belt": Color(0.1, 0.1, 0.12)}},
}

var peer_id := 1
## Héros incarné (identifiant négatif d'un personnage, voir Heroes) ; 0 = joueur ordinaire.
var hero_id := 0
## Plafond de vitesse imposé par la mission (m/s) : « 2 à l'heure » aux courses de la mission 06 ; INF = aucun.
var speed_cap := INF
var traction := 1.0                    # adhérence au sol (1 = normale) : une flaque de beurre la fait chuter, on glisse et on garde son élan
## Compagnon IA : identifiant négatif, simulé par le serveur via son cerveau.
var is_ai := false
var brain: CompanionBrain
var display_name := "Normand"
var facing := 0.0
## Porte une caisse (replicated par la mission).
var carrying := false
var carry_kind := "caisse"             # ce qui est porté (PropKit.carried) : chaque mission le règle avec `carrying`
var vehicle: Vehicle = null

var camera_rig: Node3D
var model: CharacterModel
var _gaze_t := 0.0
## Apparence : « humain » ou « oie » (mission 08). À fixer avant l'entrée dans l'arbre.
var avatar := "humain"
## Facteur sur les vitesses de marche et de course (l'oie est plus lente qu'un humain).
var speed_scale := 1.0

## Vol (mission 30, oie) : altitude fixe `fly_y`, cap tenu, virage gauche/droite, avant/arrière = vitesse ; aucune collision. Fixé par la mission (répliqué dans ses données).
var flying := false
var fly_y := 0.0
const FLY_SPEED := 11.0
const FLY_TURN := 1.25              # rad/s à fond de manette
const FLY_CLIMB := 5.0              # m/s de montée au décollage
## Vol libre (balade d'après mission, oie) : saut = monter, course = descendre ; `fly_alt` = hauteur visée au-dessus du sol (le monde
## en déduit `fly_y` d'après le relief). Mission 30 : vol en formation à altitude imposée, `free_flight` reste faux.
var free_flight := false
var fly_alt := 16.0
var fly_climb := 0.0                # −1 descente, 0 palier, +1 montée (pour l'animation)
const FLY_ALT_MIN := 0.0
const FLY_ALT_MAX := 60.0
const FLY_ALT_RATE := 6.0           # m/s de montée ou de descente à la commande

var _shape: CollisionShape3D
var _was_flying := false
var _last_yaw := 0.0
var _bot_t := 0.0
var _bot_yaw := 0.0
var _bot_stuck := 0.0
var _was_driving := false
## Escalade en cours : départ, arrivée (sur le dessus du mur), progression 0..1 et durée.
var mantling := false
var _mantle_from := Vector3.ZERO
var _mantle_to := Vector3.ZERO
var _mantle_t := 0.0
var _mantle_dur := 0.6


func _ready() -> void:
	peer_id = name.to_int()
	is_ai = peer_id < 0
	# Décor (couche 1) + mobilier de rue (couche 2) pour les humains ; les compagnons IA et les véhicules passent à travers le mobilier
	# (les trottoirs sont trop étroits pour qu'un compagnon contourne un banc sans se coincer).
	collision_mask = 1 if is_ai else (1 | 2 | SoloSolids.extra())      # en solo, les voitures et passants de décor et les PNJ de mission sont solides (couche 8)
	if is_ai:
		collision_layer = 4 | SoloSolids.extra()          # en solo les compagnons sont solides (couche 8 : joueur et camionnette les contournent) ; ils restent à leur poste et ne suivent pas le joueur
	controller = 0 if is_ai else peer_id
	_shape = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35 if avatar == "humain" else (0.3 if avatar == "oie" else 0.42)
	capsule.height = 1.8 if avatar == "humain" else (1.0 if avatar == "oie" else 1.0)
	_shape.shape = capsule
	_shape.position.y = 0.9 if avatar == "humain" else 0.5
	if avatar == "oie":
		speed_scale = 0.85
	elif avatar == "sanglier":
		speed_scale = 1.1
	add_child(_shape)
	_build_visual()
	if is_local() and Net.has_local_player() and DisplayServer.get_name() != "headless":
		camera_rig = preload("res://scripts/player/camera_rig.gd").new()
		camera_rig.name = "Camera"
		camera_rig.target = self
		add_child(camera_rig)
		if avatar == "oie":
			camera_rig.distance = 3.4
		elif avatar == "sanglier":
			camera_rig.distance = 4.0


func is_local() -> bool:
	return multiplayer.has_multiplayer_peer() and peer_id == multiplayer.get_unique_id()


func is_driving() -> bool:
	return vehicle != null and vehicle.driver == peer_id


func get_facing() -> float:
	return facing


func set_facing(f: float) -> void:
	facing = f


## Style des joueurs humains : cheveux et accessoire selon l'identifiant (stable d'un pair à l'autre).
static func default_style(id: int) -> Dictionary:
	var hairs := [Color(0.32, 0.22, 0.14), Color(0.12, 0.1, 0.1), Color(0.62, 0.42, 0.2), Color(0.55, 0.55, 0.52), Color(0.7, 0.3, 0.12)]
	var k := absi(id)
	return {"hair": hairs[k % hairs.size()], "hair_style": ["short", "short", "bun", "long"][k % 4] if k % 3 == 0 else "short",
		"scarf": Color(0.82, 0.25, 0.22) if k % 2 == 0 else Color(0.25, 0.45, 0.7), "glasses": k % 5 == 3}


func _build_visual() -> void:
	visual = Node3D.new()
	visual.name = "Visuel"
	add_child(visual)
	var color: Color = PALETTE[absi(peer_id) % PALETTE.size()]
	if avatar == "oie":
		model = GooseModel.make_goose(2 if peer_id == 1 else absi(peer_id) % 2)
	elif avatar == "sanglier":
		model = BoarModel.make_boar(absi(peer_id) % 2)
	elif hero_id != 0 and OUTFITS.has(hero_id):
		var oh: Dictionary = OUTFITS[hero_id]
		model = CharacterModel.make(oh.shirt, oh.trousers, oh.hat, oh.get("style", {}))
	elif OUTFITS.has(peer_id):
		var o: Dictionary = OUTFITS[peer_id]
		model = CharacterModel.make(o.shirt, o.trousers, o.hat, o.get("style", {}))
	else:
		model = CharacterModel.make(color, Color(0.2, 0.22, 0.3), Color(0.15, 0.17, 0.25), default_style(peer_id))
	visual.add_child(model)
	if is_local():
		model.step_taken.connect(func(_side): Sfx.play_at("step", global_position, 0.0, randf_range(0.9, 1.1)))
	# Pas de nom au-dessus des personnages (joueur, compagnons, PNJ) ; seuls les autres joueurs humains d'une partie en ligne en gardent un, pour s'y retrouver.
	if not is_ai and not is_local() and Net.mode != Net.Mode.SOLO:
		var label := Label3D.new()
		label.text = display_name
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.add_to_group("etiquettes")
		label.set_meta("prio", 3)
		label.position.y = 2.5 if avatar == "humain" else 1.7
		label.font_size = 48
		label.outline_size = 12
		label.pixel_size = 0.004
		label.no_depth_test = false
		add_child(label)


# --- Entrées ------------------------------------------------------------------------

var _bot_interacted := false
var _bot_last_ask := -10000


## Bot « conducteur » (QA) : va jusqu'à la camionnette, monte, puis Vehicle conduit tout droit.
func _bot_drive_input() -> Dictionary:
	var d := vehicle.global_position - global_position
	d.y = 0.0
	if d.length() < 3.2:
		# On redemande toutes les 1,5 s tant qu'on n'est pas au volant (la première demande peut arriver avant que le serveur ait créé le joueur).
		var now := Time.get_ticks_msec()
		if vehicle.driver != peer_id and now - _bot_last_ask > 1500:
			_bot_last_ask = now
			get_tree().current_scene.mission.request_interact()
		return neutral_input()
	d = d.normalized()
	return {"move": Vector2(0, -1), "yaw": atan2(-d.x, -d.z), "jump": false, "sprint": false}


## Pilote automatique (QA, audit de faisabilité) : si valide, fournit l'entrée du joueur à la place du clavier.
var bot_input := Callable()


func gather_input(delta: float) -> Dictionary:
	if CinematicPlayer.active and not is_ai:
		return {"move": Vector2.ZERO, "yaw": _last_yaw, "jump": false, "sprint": false}
	if bot_input.is_valid():
		return bot_input.call(delta)
	if Net.bot and Net.arg("bot-drive") != null and vehicle:
		return _bot_drive_input()
	if Net.bot:
		# Bot de playtest : marche tout droit, tourne quand un mur le bloque, sprinte une seconde sur quatre.
		_bot_t += delta
		_bot_stuck = _bot_stuck + delta if Vector2(velocity.x, velocity.z).length() < 1.0 else 0.0
		if _bot_stuck > 0.4:
			_bot_yaw += PI * 0.5 + fmod(_bot_t, 1.0)
			_bot_stuck = 0.0
		return {"move": Vector2(0, -1), "yaw": _bot_yaw, "jump": false, "sprint": fmod(_bot_t, 4.0) < 1.0}
	var mv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var yaw: float = camera_rig.yaw if camera_rig else 0.0
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.get_connected_joypads().size() > 0
	if not captured:
		mv = Vector2.ZERO
	return {"move": mv, "yaw": yaw, "jump": captured and Input.is_action_pressed("jump"), "sprint": Input.is_action_pressed("sprint")}


func neutral_input() -> Dictionary:
	return {"move": Vector2.ZERO, "yaw": _last_yaw, "jump": false, "sprint": false}


func server_input(delta: float) -> Dictionary:
	if brain:
		var inp := brain.think(delta)
		_last_yaw = inp.yaw
		return inp
	return neutral_input()


func pack_input(inp: Dictionary) -> PackedFloat32Array:
	return PackedFloat32Array([inp.move.x, inp.move.y, inp.yaw, 1.0 if inp.jump else 0.0, 1.0 if inp.sprint else 0.0])


func unpack_input(a: PackedFloat32Array) -> Dictionary:
	if a.size() < 5:
		return neutral_input()
	return {"move": Vector2(a[0], a[1]).limit_length(1.0), "yaw": a[2], "jump": a[3] > 0.5, "sprint": a[4] > 0.5}


func on_input_consumed(inp: Dictionary) -> void:
	_last_yaw = inp.yaw


## Simulation déterministe d'un pas de mouvement, partagée client/serveur.
func simulate(inp: Dictionary, delta: float) -> void:
	if flying:
		_simulate_flight(inp, delta)
		return
	var mv: Vector2 = (inp.move as Vector2).limit_length(1.0)
	var dir := Vector3(mv.x, 0.0, mv.y).rotated(Vector3.UP, float(inp.yaw))
	if mantling:
		_simulate_mantle(delta)
		return
	var speed := (SPRINT_SPEED if inp.sprint else WALK_SPEED) * speed_scale
	if carrying:
		speed *= CARRY_FACTOR
	speed = minf(speed, speed_cap)
	velocity.x = move_toward(velocity.x, dir.x * speed, ACCEL * traction * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, ACCEL * traction * delta)
	if is_on_floor():
		if inp.jump and not carrying:
			velocity.y = JUMP_VELOCITY
	else:
		velocity.y = maxf(velocity.y - GRAVITY * delta, -50.0)
	_step_up(delta)
	if dir.length_squared() > 0.25 and _try_mantle(dir.normalized()):
		return
	move_and_slide()
	if dir.length_squared() > 0.01:
		facing = atan2(-dir.x, -dir.z)
	# Filet de sécurité : retour au point de départ si l'on tombe sous la carte.
	if global_position.y < void_y:
		global_position = Vector3(global_position.x, void_respawn_y, global_position.z)
		velocity = Vector3.ZERO


## Un pas de vol : le cap (`facing`) tourne avec gauche/droite (même convention que le véhicule : droite = cap qui diminue), la vitesse varie de ±30 % avec avant/arrière, l'altitude monte vers `fly_y`.
func _simulate_flight(inp: Dictionary, delta: float) -> void:
	var mv: Vector2 = (inp.move as Vector2).limit_length(1.0)
	facing = wrapf(facing - mv.x * FLY_TURN * delta, -PI, PI)
	var spd := FLY_SPEED * (1.0 - 0.3 * mv.y) * (1.3 if free_flight else 1.0)
	var fwd := Vector3(-sin(facing), 0.0, -cos(facing))
	if free_flight:
		fly_climb = (1.0 if inp.jump else 0.0) - (1.0 if inp.sprint else 0.0)
		fly_alt = clampf(fly_alt + fly_climb * FLY_ALT_RATE * delta, FLY_ALT_MIN, FLY_ALT_MAX)
	var ny := move_toward(global_position.y, fly_y, (FLY_ALT_RATE + 2.0 if free_flight else FLY_CLIMB) * delta)
	velocity = Vector3(fwd.x * spd, (ny - global_position.y) / maxf(delta, 0.0001), fwd.z * spd)
	global_position += velocity * delta


## Montée de marche : si un obstacle vertical bas (≤ STEP_HEIGHT) bloque la marche, on se hisse dessus.
## Déterministe, donc identique sur le client (prédiction) et sur le serveur.
func _step_up(delta: float) -> void:
	if not is_on_floor() or velocity.y > 0.1:
		return
	var h := Vector3(velocity.x, 0.0, velocity.z) * delta
	if h.length_squared() < 1e-6:
		return
	h = h.normalized() * maxf(h.length(), 0.12)
	var t := global_transform
	var col := KinematicCollision3D.new()
	if not test_move(t, h, col) or col.get_normal().y > 0.8:
		return
	var up := Vector3.UP * STEP_HEIGHT
	if test_move(t, up):
		return
	if test_move(t.translated(up), h):
		return
	global_position += Vector3.UP * STEP_HEIGHT


## Escalade : si l'on marche contre un mur franchissable (dessus plat, hauteur entre MANTLE_MIN et 2 fois la taille, place pour se tenir dessus),
## on se hisse par-dessus. Déterministe (rayons et tests de mouvement seulement), donc identique client / serveur. Seuls le décor et le mobilier
## (couches 1 et 2) s'escaladent : ni voitures ni passants.
func _try_mantle(dir: Vector3) -> bool:
	if is_ai or not is_on_floor() or velocity.y > 0.1 or flying or is_driving():     # les compagnons IA ne grimpent pas : ils se retrouvaient coincés sur les toits (m03, Ginette)
		return false
	var t := global_transform
	var col := KinematicCollision3D.new()
	if not test_move(t, dir * 0.3, col):
		return false
	var n := col.get_normal()
	var wall_node := col.get_collider() as Node
	if wall_node != null and wall_node.has_meta("no_mantle"):      # barrière de mission ou de circuit : ne s'enjambe pas
		return false
	if n.y > 0.5 or n.dot(-dir) < 0.5:          # pente, sol ou mur pris de travers
		return false
	var cap := _shape.shape as CapsuleShape3D
	var max_h := cap.height * MANTLE_RATIO
	var space := get_world_3d().direct_space_state
	var feet := global_position
	var best := Vector3.INF
	for d: float in [0.3, 0.55, 0.85]:                  # le dessus du mur, juste derrière l'arête
		var from := feet + dir * (cap.radius + d) + Vector3.UP * (max_h + 0.2)
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (max_h + 0.7), 3)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var hp: Vector3 = hit.position
		if (hit.normal as Vector3).y < 0.8:
			continue
		var rise := hp.y - feet.y
		if rise < MANTLE_MIN or rise > max_h:
			continue
		best = hp
		break
	if best == Vector3.INF:
		return false
	var to := best + dir * 0.05
	to.y = best.y + 0.02
	var up := Vector3.UP * (to.y - feet.y)
	if test_move(t, up):                          # surplomb : pas la place de se hisser
		return false
	if test_move(Transform3D(t.basis, to + Vector3.UP * 0.05), Vector3.ZERO):      # pas la place de se tenir dessus
		return false
	_mantle_from = feet
	_mantle_to = to
	_mantle_t = 0.0
	_mantle_dur = 0.45 + 0.15 * (to.y - feet.y)
	mantling = true
	velocity = Vector3.ZERO
	facing = atan2(-dir.x, -dir.z)
	return true


func _simulate_mantle(delta: float) -> void:
	_mantle_t = minf(_mantle_t + delta / _mantle_dur, 1.0)
	var k := _mantle_t
	# D'abord on monte (60 % du temps), ensuite on se rétablit vers l'avant.
	var ky := smoothstep(0.0, 0.65, k)
	var kh := smoothstep(0.4, 1.0, k)
	global_position = Vector3(lerpf(_mantle_from.x, _mantle_to.x, kh), lerpf(_mantle_from.y, _mantle_to.y, ky), lerpf(_mantle_from.z, _mantle_to.z, kh))
	velocity = Vector3.ZERO
	if _mantle_t >= 1.0:
		mantling = false


func _physics_process(delta: float) -> void:
	if flying != _was_flying:
		_was_flying = flying
		_shape.disabled = flying
		collision_mask = 0 if flying else (1 if is_ai else (1 | 2 | SoloSolids.extra()))
		if not flying:
			velocity = Vector3.ZERO
		if camera_rig:
			camera_rig.distance = 7.5 if flying else (3.4 if avatar == "oie" else 4.5)
	var driving := is_driving()
	if driving != _was_driving:
		_was_driving = driving
		_shape.disabled = driving
		visual.visible = not driving
		velocity = Vector3.ZERO
		if camera_rig:
			camera_rig.call("set_target", vehicle if driving else self, 7.5 if driving else 4.5)
	if driving:
		controller = 0
		global_position = vehicle.global_position + Vector3(0, 0.6, 0)
		return
	controller = 0 if is_ai else peer_id
	super._physics_process(delta)


func _process(delta: float) -> void:
	if is_driving():
		return
	if model:
		model.carrying = carrying
		if model is CharacterModel:
			(model as CharacterModel).held_kind = carry_kind
		model.airborne = flying or mantling or (not is_on_floor() and absf(velocity.y) > 1.0)
		if model is GooseModel:
			(model as GooseModel).flying = flying
			(model as GooseModel).climb = fly_climb if free_flight else 0.0
	if flying and camera_rig:          # en vol, la caméra reste derrière l'oie, un peu au-dessus
		camera_rig.yaw = lerp_angle(camera_rig.yaw, facing, clampf(3.0 * delta, 0.0, 1.0))
		camera_rig.pitch = lerpf(camera_rig.pitch, -0.3, clampf(3.0 * delta, 0.0, 1.0))
	super._process(delta)
	visual.rotation.y = lerp_angle(visual.rotation.y, facing, clampf(12.0 * delta, 0.0, 1.0))
	if is_ai and model:
		_gaze_t -= delta
		if _gaze_t <= 0.0:
			_gaze_t = 0.2
			model.look_target = _gaze_target()


## Regard d'un compagnon IA : le joueur humain le plus proche (à moins de 9 m), sinon le point d'intérêt de la mission, sinon rien.
func _gaze_target() -> Vector3:
	var best := INF
	var out := Vector3.INF
	var root := get_parent()
	if root:
		for other in root.get_children():
			if other is Player and not (other as Player).is_ai and other != self:
				var d := global_position.distance_to((other as Player).global_position)
				if d < 9.0 and d < best:
					best = d
					out = (other as Player).global_position + Vector3(0, 1.6, 0)
	if out == Vector3.INF and root and root.get_parent():
		var m = root.get_parent().get("mission")
		if m != null and m.has_method("look_target"):
			var t: Vector3 = m.look_target()
			if t != Vector3.ZERO and t.distance_to(global_position) < 30.0:
				out = t + Vector3(0, 1.5, 0)
	return out
