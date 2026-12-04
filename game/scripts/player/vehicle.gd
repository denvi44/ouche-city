class_name Vehicle
extends NetBody
## Véhicule arcade (agent 05) : la camionnette de Tonton Gégé.
##
## Modèle « vélo » simplifié : accélération conique, freinage, frein à main, braquage qui se
## ferme avec la vitesse, aucune dérive. Corps cinématique (`move_and_slide`) : mêmes règles
## que le joueur, donc même prédiction / réconciliation (`NetBody`).
## Les chocs (perte de vitesse brutale) sont signalés côté serveur : la cargaison fragile
## de la mission en dépend.

## Perte de vitesse (m/s) lors d'un choc ; émis seulement par le serveur, hors rejeu client.
signal impact(strength: float)

const MAX_SPEED := 17.0          # 61 km/h : on transporte du calva, pas un record
const MAX_REVERSE := 5.0
const ACCEL := 8.5
const BRAKE := 16.0
const COAST_DECEL := 2.6
const HANDBRAKE_DECEL := 24.0
const WHEELBASE := 2.9
const MAX_STEER := 0.6           # rad aux roues, à l'arrêt
const GRAVITY := 22.0
const MAX_TILT := 0.2                  # rad : inclinaison visuelle maximale de la caisse (≈ 11°)
const SEAT_OFFSET := Vector3(-1.9, 0.0, -0.4)   # côté conducteur, pour descendre

## Caractéristiques (initialisées aux constantes ; les voitures les surchargent).
var max_speed := MAX_SPEED
var max_reverse := MAX_REVERSE
var accel := ACCEL
var brake_force := BRAKE
var coast_decel := COAST_DECEL
var wheelbase := WHEELBASE
var max_steer := MAX_STEER
## Inclinaison visuelle maximale de la caisse (rad).
var max_tilt := MAX_TILT
## Limite de vitesse « douce » : au-dessus de `current_max_speed()` (flaque, boue), le véhicule est freiné progressivement au lieu d'être bridé net.
var soft_cap := false
## Fonction d'entrée pour un véhicule sans conducteur (IA) : (véhicule, delta) -> entrée.
var ai_script := Callable()
## Maintenu immobile (départ de course) : aucune entrée n'est prise en compte.
var hold := false
## Moteur allumé sans conducteur (voiture IA de course) ; multiplicateur de hauteur du son moteur.
var engine_on := false
var engine_pitch_mult := 1.0

var driver := 0
var speed := 0.0                 # vitesse signée le long de l'axe avant (m/s)
var vehicle_name := "Camionnette de Gégé"
## Boîte de collision (largeur, hauteur, longueur) ; les sous-classes la surchargent dans `_init`.
var hull_size := Vector3(2.0, 1.5, 4.4)

var _body_visual: Node3D
var _wheels: Array[Node3D] = []
var _front_wheels: Array[Node3D] = []
var _steer_visual := 0.0
var _last_input := {"move": Vector2.ZERO, "jump": false}
## Entrée imposée (tests QA) : remplace celle du clavier.
var forced_input := {}
var _engine: AudioStreamPlayer3D
var _last_pos := Vector3.ZERO
## Vitesse mesurée sur le déplacement visible (utile aux pairs qui ne simulent pas ce véhicule).
var measured_speed := 0.0
var _jolt := 0.0                 # secousse visuelle (nid-de-poule), décroît seule
var _exhaust: ExhaustFx
## Position locale du pot d'échappement (repère de la caisse, avant = -Z) : à l'arrière.
var exhaust_pos := Vector3(0.62, 0.3, 2.3)


func _ready() -> void:
	add_to_group("vehicles")
	floor_snap_length = 0.7
	floor_max_angle = deg_to_rad(50.0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = hull_size
	shape.shape = box
	shape.position.y = hull_size.y * 0.5 + 0.02             # le dessous de la boîte est à 2 cm du sol : les roues (bas à y = 0) posent sur la route, elles ne s'y enfoncent plus
	add_child(shape)
	_update_solo_mask()          # en solo, la camionnette heurte aussi les voitures et passants de décor
	_build_visual()
	if _body_visual:
		_exhaust = ExhaustFx.attach(_body_visual, exhaust_pos)
	_engine = Sfx.make_loop("engine", -9.0)
	if _engine:
		add_child(_engine)


func forward() -> Vector3:
	return Vector3(-sin(rotation.y), 0.0, -cos(rotation.y))


func speed_kmh() -> float:
	return absf(speed) * 3.6


# --- Entrées -------------------------------------------------------------------------

func gather_input(_delta: float) -> Dictionary:
	if not forced_input.is_empty():
		return forced_input.duplicate()
	if Net.bot and Net.arg("bot-drive") != null:
		return {"move": Vector2(0, -1), "jump": false}   # bot conducteur (QA) : tout droit
	var mv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var active := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.get_connected_joypads().size() > 0
	if not active:
		mv = Vector2.ZERO
	return {"move": mv, "jump": active and Input.is_action_pressed("jump")}


func neutral_input() -> Dictionary:
	return {"move": Vector2.ZERO, "jump": false}


func server_input(delta: float) -> Dictionary:
	if ai_script.is_valid():
		return ai_script.call(self, delta)
	return neutral_input()


## Adhérence du sol sous le véhicule (1 = route ; moins = ça glisse). Les véhicules qui roulent hors route la surchargent.
func surface_grip() -> float:
	return 1.0


## Limite de vitesse du moment (une voiture peut la modifier : turbo, panne).
func current_max_speed() -> float:
	return max_speed


func current_accel() -> float:
	return accel


func pack_input(inp: Dictionary) -> PackedFloat32Array:
	return PackedFloat32Array([inp.move.x, inp.move.y, 1.0 if inp.jump else 0.0])


func unpack_input(a: PackedFloat32Array) -> Dictionary:
	if a.size() < 3:
		return neutral_input()
	return {"move": Vector2(a[0], a[1]).limit_length(1.0), "jump": a[2] > 0.5}


## Ajoute (ou retire) la couche des figurants solides au masque, sans toucher aux autres bits.
func _update_solo_mask() -> void:
	collision_mask = (collision_mask & ~SoloSolids.LAYER) | SoloSolids.extra()
	# Mobilier de rue (couche 2 : poteaux, lampadaires, troncs, haies, boîtes aux lettres…) : un véhicule conduit par un joueur le heurte comme le piéton.
	# Les véhicules menés par un script de mission (poursuites, circuits) l'ignorent : un lampadaire ne doit pas bloquer une mission.
	if ai_script.is_valid():
		collision_mask &= ~StreetFurniture.LAYER_FURNITURE
	else:
		collision_mask |= StreetFurniture.LAYER_FURNITURE


## Pas de conduite déterministe. move.y < 0 = avant (même convention que la marche).
func simulate(inp: Dictionary, delta: float) -> void:
	if Engine.get_physics_frames() % 30 == 0:
		_update_solo_mask()          # le mode n'est pas toujours connu quand la camionnette naît : on le relit deux fois par seconde
	var mv: Vector2 = inp.move if not hold else Vector2.ZERO
	var throttle := -mv.y
	var steer := mv.x
	var handbrake: bool = inp.jump and not hold
	_last_input = inp
	# Longitudinal : poussée conique, freinage si on inverse, ralentissement moteur sinon.
	if absf(throttle) > 0.05:
		if throttle * speed >= -0.1:
			var limit := current_max_speed() if throttle > 0.0 else max_reverse
			speed += throttle * current_accel() * delta * clampf(1.0 - absf(speed) / limit, 0.12, 1.0)
		else:
			speed += throttle * brake_force * delta
	else:
		speed = move_toward(speed, 0.0, coast_decel * delta)
	if handbrake:
		speed = move_toward(speed, 0.0, HANDBRAKE_DECEL * delta)
	var cap := current_max_speed()
	if soft_cap and speed > cap:
		speed = maxf(cap, speed - 9.0 * delta)
		cap = maxf(speed, cap)
	speed = clampf(speed, -max_reverse, cap)
	# Direction : braquage réduit avec la vitesse, modèle vélo.
	var steer_angle := steer * max_steer * lerpf(1.0, 0.3, clampf(absf(speed) / max_speed, 0.0, 1.0))
	rotation.y -= (speed / wheelbase) * tan(steer_angle) * delta
	_steer_visual = steer_angle
	var f := forward()
	var grip := surface_grip()
	if grip >= 0.999:
		velocity.x = f.x * speed
		velocity.z = f.z * speed
	else:
		# Sol glissant (boue) : la vitesse réelle ne rejoint le cap qu'avec retard, le véhicule chasse en virage. `velocity` fait partie de l'état
		# répliqué et rejoué : la glisse est donc prédite et réconciliée comme le reste.
		var hv := Vector2(velocity.x, velocity.z)
		hv = hv.lerp(Vector2(f.x, f.z) * speed, 1.0 - exp(-(2.0 + 28.0 * grip * grip) * delta))
		velocity.x = hv.x
		velocity.z = hv.y
	if is_on_floor():
		velocity.y = -2.0
	else:
		velocity.y = maxf(velocity.y - GRAVITY * delta, -50.0)
	var before := speed
	move_and_slide()
	# La vitesse réelle après collision : un mur coupe l'élan.
	var after := Vector3(velocity.x, 0.0, velocity.z).dot(f)
	# Seul un obstacle de côté (mur, voiture, botte de paille) coupe l'élan et compte comme un choc. Le contact avec le sol ne le fait pas :
	# sur route plate, il cassait les bouteilles de la mission 1 sans raison.
	var wall := false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y < 0.6:
			wall = true
	if wall or (get_slide_collision_count() == 0 and grip >= 0.999 and absf(after - before) > 0.01):
		speed = after
	var loss := absf(before) - absf(speed)
	if wall and loss > 1.5 and multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		impact.emit(loss)
	if global_position.y < Player.void_y:
		global_position = Vector3(global_position.x, Player.void_respawn_y, global_position.z)
		velocity = Vector3.ZERO
		speed = 0.0


## Le moteur ronronne quand quelqu'un conduit ; la hauteur suit la vitesse (réelle ou mesurée).
func _update_engine_sound() -> void:
	if _engine == null:
		return
	var running := driver != 0 or engine_on
	if running and not _engine.playing:
		_engine.play()
	elif not running and _engine.playing:
		_engine.stop()
	var spd := absf(speed) if (is_local_controller() or (multiplayer.has_multiplayer_peer() and multiplayer.is_server())) else measured_speed
	var k := clampf(spd / max_speed, 0.0, 1.0)
	_engine.pitch_scale = lerpf(0.75, 2.1, k) * engine_pitch_mult
	_engine.volume_db = lerpf(-12.0, -5.0, k)


## Secousse de la caisse (nid-de-poule) : visuel seulement.
func jolt() -> void:
	_jolt = 1.0


func _process(delta: float) -> void:
	super._process(delta)
	_light_t -= delta
	if _light_t <= 0.0:
		_light_t = 0.4
		var on := night_level() > 0.05
		for l in _headlights:
			(l as Node3D).visible = on
	var dp := global_position - _last_pos
	_last_pos = global_position
	measured_speed = lerpf(measured_speed, Vector2(dp.x, dp.z).length() / maxf(delta, 0.0001), clampf(8.0 * delta, 0.0, 1.0))
	_update_engine_sound()
	if _exhaust:
		var running := driver != 0 or engine_on
		_exhaust.set_level(0.0 if not running else 0.2 + 0.8 * clampf(absf(speed) / maxf(max_speed, 1.0), 0.0, 1.0))
	if _body_visual:
		_jolt = maxf(_jolt - delta * 2.5, 0.0)
		_body_visual.position.y = sin(Time.get_ticks_msec() * 0.045) * 0.13 * _jolt
	# Roues avant braquées, roues qui tournent (cosmétique).
	for w in _front_wheels:
		w.rotation.y = lerp_angle(w.rotation.y, -_steer_visual, clampf(10.0 * delta, 0.0, 1.0))
	for w in _wheels:
		w.get_child(0).rotation.x += speed * delta / float(w.get_meta("r", 0.38))
	# Assiette : la caisse suit la pente (visuel seulement) et se penche un peu en virage / freinage.
	if _body_visual:
		var target_pitch := 0.0
		var target_roll := 0.0
		if is_on_floor():
			var n := get_floor_normal()
			var local := global_transform.basis.inverse() * n
			target_pitch = atan2(-local.z, local.y) * 0.9
			target_roll = atan2(local.x, local.y) * 0.9
			target_pitch = clampf(target_pitch, -max_tilt, max_tilt)       # rue de vallée très inclinée : la caisse ne se couche pas
			target_roll = clampf(target_roll, -max_tilt, max_tilt)
		target_roll += _steer_visual * absf(speed) / max_speed * 0.12
		_body_visual.rotation.x = lerp_angle(_body_visual.rotation.x, target_pitch, clampf(8.0 * delta, 0.0, 1.0))
		_body_visual.rotation.z = lerp_angle(_body_visual.rotation.z, target_roll, clampf(8.0 * delta, 0.0, 1.0))


# --- Carrosserie ----------------------------------------------------------------------

func _toon(color: Color, reflet := 0.55) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/toon.gdshader")
	m.set_shader_parameter("couleur", color)
	m.set_shader_parameter("reflet_force", reflet)
	m.set_shader_parameter("reflet_taille", 0.035)
	return m


var _headlights: Array = []
var _light_t := 0.0


## Obscurité de la ville (0 = plein jour, 1 = nuit) : le même réglage global que les fenêtres allumées.
static func night_level() -> float:
	return DayNight.night_now


## Deux phares (projecteurs) à l'avant, allumés dès que la nuit tombe.
func _build_headlights(x: float, y: float, z: float) -> void:
	for side in [-1.0, 1.0]:
		var l := SpotLight3D.new()
		l.name = "Phare"
		l.position = Vector3(side * x, y, z)
		l.rotation.x = deg_to_rad(-4.0)
		l.spot_range = 34.0
		l.spot_angle = 34.0
		l.spot_attenuation = 0.8
		l.light_energy = 3.2
		l.light_color = Color(1.0, 0.95, 0.78)
		l.shadow_enabled = false
		l.visible = false
		_body_visual.add_child(l)
		_headlights.append(l)


func _build_visual() -> void:
	visual = Node3D.new()
	visual.name = "Visuel"
	add_child(visual)
	_body_visual = Node3D.new()
	_body_visual.name = "Caisse"
	visual.add_child(_body_visual)
	var tris := []
	# Pièces : [taille, position, couleur, reflet]. Avant du véhicule = -Z.
	var vitre := Color(0.16, 0.22, 0.28)
	var bleu := Color(0.27, 0.47, 0.72)
	var creme := Color(0.96, 0.9, 0.76)
	# Pièces : [taille, position, couleur, reflet, chanfrein (m), inclinaison X (°)]. Avant du véhicule = -Z.
	var parts := [
		[Vector3(2.0, 0.8, 4.3), Vector3(0, 0.75, 0), bleu, 0.55, 0.16, 0.0],             # soubassement
		[Vector3(2.0, 1.25, 2.55), Vector3(0, 1.78, 0.75), creme, 0.35, 0.2, 0.0],        # caisse arrière
		[Vector3(1.9, 1.0, 1.55), Vector3(0, 1.62, -1.35), bleu, 0.6, 0.2, 0.0],          # cabine
		[Vector3(1.7, 0.62, 0.07), Vector3(0, 1.9, -2.12), vitre, 0.9, 0.02, 24.0],        # pare-brise incliné
		[Vector3(0.07, 0.5, 1.05), Vector3(-0.96, 1.86, -1.3), vitre, 0.9, 0.02, 0.0],    # vitre latérale gauche
		[Vector3(0.07, 0.5, 1.05), Vector3(0.96, 1.86, -1.3), vitre, 0.9, 0.02, 0.0],     # vitre latérale droite
		[Vector3(1.05, 0.34, 0.1), Vector3(0, 0.93, -2.18), Color(0.13, 0.13, 0.15), 0.3, 0.04, 0.0],   # calandre
		[Vector3(2.12, 0.24, 0.3), Vector3(0, 0.45, -2.2), Color(0.88, 0.86, 0.82), 0.4, 0.1, 0.0],      # pare-chocs avant
		[Vector3(2.12, 0.24, 0.3), Vector3(0, 0.45, 2.2), Color(0.88, 0.86, 0.82), 0.4, 0.1, 0.0],       # pare-chocs arrière
		[Vector3(0.28, 0.2, 0.08), Vector3(-0.8, 0.95, 2.17), Color(0.8, 0.15, 0.12), 0.0, 0.03, 0.0],   # feu gauche
		[Vector3(0.28, 0.2, 0.08), Vector3(0.8, 0.95, 2.17), Color(0.8, 0.15, 0.12), 0.0, 0.03, 0.0],    # feu droit
	]
	for p in parts:
		var mesh := BodyMesh.rounded_box(p[0], p[4])
		mesh.surface_set_material(0, _toon(p[2], p[3]))
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = p[1]
		mi.rotation.x = deg_to_rad(p[5])
		_body_visual.add_child(mi)
		tris.append_array(HullOutline.tris_of(mesh, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(p[5])), p[1])))
	var hull := MeshInstance3D.new()
	hull.name = "Contours"
	hull.mesh = HullOutline.build(tris)
	hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body_visual.add_child(hull)
	# Livrée « street » : bandeau crème sur le soubassement, disque rouge à cercle crème sur la caisse, rétroviseurs, galerie de toit.
	var livery := PropKit.new()
	for side in [-1.0, 1.0]:
		livery.add_box(Vector3(0.05, 0.16, 4.0), Vector3(side * 1.012, 0.86, 0.05), Color(0.97, 0.93, 0.8))
		livery.add_box(Vector3(0.05, 0.07, 4.0), Vector3(side * 1.012, 1.04, 0.05), Color(0.82, 0.2, 0.16))
		livery.add_cyl(0.5, 0.5, 0.04, Vector3(side * 1.02, 1.82, -0.55), Color(0.97, 0.93, 0.8), Vector3(0, 0, PI / 2.0), 16)
		livery.add_cyl(0.4, 0.4, 0.05, Vector3(side * 1.025, 1.82, -0.55), Color(0.82, 0.2, 0.16), Vector3(0, 0, PI / 2.0), 16)
		livery.add_box(Vector3(0.12, 0.2, 0.28), Vector3(side * 1.1, 1.72, -1.75), Color(0.15, 0.15, 0.17))          # rétroviseur
	for side in [-1.0, 1.0]:
		livery.add_cyl(0.17, 0.17, 0.08, Vector3(side * 0.72, 0.95, -2.2), Color(1.0, 0.93, 0.55), Vector3(PI / 2.0, 0, 0), 14)    # phare rond
		livery.add_cyl(0.2, 0.2, 0.05, Vector3(side * 0.72, 0.95, -2.19), Color(0.85, 0.85, 0.82), Vector3(PI / 2.0, 0, 0), 14)   # entourage chromé
		livery.add_box(Vector3(0.03, 0.9, 0.04), Vector3(side * 1.0, 1.5, -1.0), Color(0.12, 0.14, 0.2))                            # joint de portière
		livery.add_box(Vector3(0.05, 0.05, 0.16), Vector3(side * 1.02, 1.5, -1.25), Color(0.85, 0.85, 0.82))                      # poignée
	for k in 4:
		livery.add_box(Vector3(0.95, 0.03, 0.03), Vector3(0, 0.84 + 0.085 * k, -2.24), Color(0.8, 0.8, 0.78))                       # barres de calandre
	for z in [-0.4, 0.5, 1.4]:
		livery.add_box(Vector3(2.0, 0.06, 0.07), Vector3(0, 2.46, z), Color(0.2, 0.2, 0.23))                           # galerie de toit
	for side in [-1.0, 1.0]:
		livery.add_box(Vector3(0.06, 0.06, 2.0), Vector3(side * 0.95, 2.46, 0.5), Color(0.2, 0.2, 0.23))
	_body_visual.add_child(livery.build())
	# Enseigne peinte sur les flancs de la caisse arrière.
	for side in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = "Gégé & Fils\nCalva du Pays de Frouch"
		l.font_size = 40
		l.pixel_size = 0.0038
		l.modulate = Color(0.45, 0.17, 0.12)
		l.outline_size = 0
		l.double_sided = false
		l.position = Vector3(side * 1.011, 1.82, 0.75)
		l.rotation.y = side * PI / 2.0
		_body_visual.add_child(l)
	# Roues : cylindre sombre, contour par coque classique (normales lisses).
	for wx in [-1.0, 1.0]:
		for wz in [-1.45, 1.45]:
			var arch := CylinderMesh.new()      # passage de roue : disque sombre derrière le pneu
			arch.top_radius = 0.52
			arch.bottom_radius = 0.52
			arch.height = 0.12
			arch.radial_segments = 16
			arch.material = _toon(Color(0.07, 0.07, 0.08), 0.0)
			var ai := MeshInstance3D.new()
			ai.mesh = arch
			ai.rotation.z = PI / 2.0
			ai.position = Vector3(wx * 0.97, 0.45, wz)
			_body_visual.add_child(ai)
			var pivot := Node3D.new()
			pivot.position = Vector3(wx * 1.0, 0.38, wz)
			_body_visual.add_child(pivot)
			var spin := Node3D.new()
			pivot.add_child(spin)
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.38
			cyl.bottom_radius = 0.38
			cyl.height = 0.3
			cyl.radial_segments = 14
			var wm := _toon(Color(0.16, 0.14, 0.13), 0.0)
			wm.next_pass = preload("res://assets/materials/contour_personnage.tres")
			cyl.material = wm
			var wi := MeshInstance3D.new()
			wi.mesh = cyl
			wi.rotation.z = PI / 2.0
			spin.add_child(wi)
			var jante := CylinderMesh.new()
			jante.top_radius = 0.23
			jante.bottom_radius = 0.23
			jante.height = 0.32
			jante.radial_segments = 12
			jante.material = _toon(Color(0.78, 0.78, 0.76), 0.5)
			var ji := MeshInstance3D.new()
			ji.mesh = jante
			ji.rotation.z = PI / 2.0
			spin.add_child(ji)
			# Moyeu clair : permet de voir la roue tourner.
			var hub := BoxMesh.new()
			hub.size = Vector3(0.32, 0.12, 0.12)
			hub.material = _toon(Color(0.85, 0.83, 0.78), 0.0)
			var hi := MeshInstance3D.new()
			hi.mesh = hub
			spin.add_child(hi)
			_wheels.append(pivot)
			if wz < 0.0:
				_front_wheels.append(pivot)
	_build_headlights(0.72, 0.95, -2.25)
