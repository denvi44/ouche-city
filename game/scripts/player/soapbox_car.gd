class_name SoapboxCar
extends Vehicle
## La caisse à savon de Kévin (mission 25, « Savonnette les Bains ») : une caisse de pommes sur quatre roues de brouette, un volant de tracteur.
## Pas de moteur : on la lance en poussant (étape de rythme), puis c'est la pente qui fait le travail. Le pilote peut encore « pousser avec les pieds »
## jusqu'à PUSH_CAP (pour repartir s'il cale sur le plat), freiner et braquer. Même conduite arcade et même prédiction réseau que les autres véhicules :
## la pente se lit sur la normale du sol, dans `simulate`, donc elle est rejouée à l'identique côté client.

const SLOPE_G := 22.0             # m/s² : la même gravité arcade que la chute des véhicules (Vehicle.GRAVITY) ; une pente de 7 % donne ≈ 1,5 m/s²
const PUSH_CAP := 4.5             # m/s : au-delà, les pieds ne servent plus à rien, seule la pente accélère
const WOOD := Color(0.78, 0.6, 0.36)
const WOOD_DARK := Color(0.55, 0.38, 0.2)
const RED := Color(0.86, 0.2, 0.16)
const DARK := Color(0.13, 0.13, 0.15)

var _pilot: Node3D


func _init() -> void:
	max_speed = 14.0              # ≈ 50 km/h en bas de la rue des Fontaines
	max_reverse = 1.0
	accel = 3.0
	brake_force = 9.0
	coast_decel = 0.35            # roulement : une caisse lancée garde son élan
	wheelbase = 1.5
	max_steer = 0.55
	hull_size = Vector3(1.2, 1.0, 2.1)
	vehicle_name = "Caisse à savon de Kévin"
	exhaust_pos = Vector3(0, -10, 0)
	max_tilt = 0.28
	soft_cap = true


func _ready() -> void:
	super._ready()
	if _exhaust:                  # pas de moteur, pas de fumée
		_exhaust.queue_free()
		_exhaust = null


## Accélération des pieds : seulement au départ (sous PUSH_CAP) ; le frein (arrière) reste géré par Vehicle.
func current_accel() -> float:
	return accel if absf(speed) < PUSH_CAP else 0.0


func simulate(inp: Dictionary, delta: float) -> void:
	# Comme la voiture, mais « arrière » (S) ne fait que FREINER : pas de marche arrière. Une fois arrêtée, la caisse reste arrêtée.
	if not hold and (inp.move as Vector2).y > 0.05 and speed <= 0.2:
		inp = inp.duplicate()
		inp.move = Vector2((inp.move as Vector2).x, 0.0)
		speed = maxf(speed, 0.0)
	if is_on_floor() and not hold:
		speed += SLOPE_G * get_floor_normal().dot(forward()) * delta        # en descente, la normale penche vers l'avant : on prend de la vitesse
	super.simulate(inp, delta)
	if speed < 0.0:
		speed = 0.0                              # jamais de marche arrière (rebond contre une botte compris)


## Silence : ni moteur, ni klaxon. On entend juste le vent (et Kévin).
func _update_engine_sound() -> void:
	if _engine and _engine.playing:
		_engine.stop()


func _process(delta: float) -> void:
	super._process(delta)
	if _pilot:
		_pilot.visible = driver != 0


func _build_visual() -> void:
	visual = Node3D.new()
	visual.name = "Visuel"
	add_child(visual)
	_body_visual = Node3D.new()
	_body_visual.name = "Caisse"
	visual.add_child(_body_visual)
	var kit := PropKit.new()
	kit.add_box(Vector3(1.0, 0.08, 1.9), Vector3(0, 0.32, 0.0), WOOD_DARK)                       # plancher
	for side in [-1.0, 1.0]:
		kit.add_box(Vector3(0.05, 0.36, 1.9), Vector3(side * 0.48, 0.54, 0.0), WOOD)             # flancs (planches de caisse à pommes)
		kit.add_box(Vector3(0.06, 0.05, 1.92), Vector3(side * 0.48, 0.66, 0.0), WOOD_DARK)
		kit.add_box(Vector3(0.06, 0.05, 1.92), Vector3(side * 0.48, 0.44, 0.0), WOOD_DARK)
	kit.add_box(Vector3(1.0, 0.36, 0.05), Vector3(0, 0.54, 0.93), WOOD)                           # dossier arrière
	kit.add_rbox(Vector3(0.9, 0.3, 0.45), Vector3(0, 0.55, -0.85), RED, 0.06)                     # nez peint en rouge
	kit.add_box(Vector3(0.36, 0.2, 0.02), Vector3(0, 0.57, -1.08), Color(0.97, 0.95, 0.88))       # plaque de course
	kit.add_cyl(0.025, 0.025, 0.5, Vector3(0, 0.78, -0.45), DARK, Vector3(0.9, 0, 0), 6)          # colonne de direction
	kit.add_cyl(0.2, 0.2, 0.04, Vector3(0, 0.98, -0.3), DARK, Vector3(0.9, 0, 0), 12)             # volant de tracteur, trop grand
	kit.add_box(Vector3(1.3, 0.05, 0.05), Vector3(0, 0.26, -0.7), DARK)                           # essieux
	kit.add_box(Vector3(1.3, 0.05, 0.05), Vector3(0, 0.26, 0.7), DARK)
	_body_visual.add_child(kit.build())
	var num := Label3D.new()
	num.text = "27"
	num.font_size = 48
	num.pixel_size = 0.004
	num.modulate = RED
	num.outline_size = 0
	num.position = Vector3(0, 0.57, -1.095)
	num.rotation.y = PI
	_body_visual.add_child(num)
	for z in [-0.7, 0.7]:
		for side in [-1.0, 1.0]:
			_wheel(side * 0.66, 0.26, z, z < 0.0)
	var o: Dictionary = Player.OUTFITS[-4]
	var m := CharacterModel.make(o.shirt, o.trousers, o.hat, o.get("style", {}))
	m.seated = true
	m.position = Vector3(0, 0.36, 0.25)          # assis dans la caisse, face à l'avant (-Z), comme les jurés de m10 face au public
	m.visible = false
	_body_visual.add_child(m)
	_pilot = m


## Roue de brouette : pivot (braquage) → rotation (tour de roue) → pneu et jante.
func _wheel(x: float, y: float, z: float, front: bool) -> void:
	var r := 0.26
	var pivot := Node3D.new()
	pivot.position = Vector3(x, y, z)
	pivot.set_meta("r", r)
	_body_visual.add_child(pivot)
	var spin := Node3D.new()
	pivot.add_child(spin)
	var tyre := CylinderMesh.new()
	tyre.top_radius = r
	tyre.bottom_radius = r
	tyre.height = 0.1
	tyre.radial_segments = 14
	var tm := _toon(Color(0.14, 0.13, 0.12), 0.0)
	tm.next_pass = preload("res://assets/materials/contour_personnage.tres")
	tyre.material = tm
	var ti := MeshInstance3D.new()
	ti.mesh = tyre
	ti.rotation.z = PI / 2.0
	spin.add_child(ti)
	var hub := BoxMesh.new()
	hub.size = Vector3(0.12, r * 0.9, 0.06)
	hub.material = _toon(Color(0.9, 0.82, 0.3), 0.2)
	var hi := MeshInstance3D.new()
	hi.mesh = hub
	spin.add_child(hi)
	_wheels.append(pivot)
	if front:
		_front_wheels.append(pivot)
