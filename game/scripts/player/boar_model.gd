class_name BoarModel
extends CharacterModel
## Sanglier jouable (mission 23 « Les sangliers contre-attaquent ») : même interface que le personnage humain et que l'oie (portage, saut, humeur…),
## mais un corps de sanglier articulé : quatre pattes qui trottent, tête et groin qui oscillent, queue en tire-bouchon, crinière hérissée, défenses.
## Animation procédurale pilotée par la vitesse mesurée (valable pour un corps que ce pair ne simule pas) :
##  - trot : pattes en diagonale, corps qui tangue légèrement, tête basse ;
##  - charge (course) : tête baissée, groin en avant, crinière hérissée, foulée allongée ;
##  - « GROIN ! » (`grunt()`) : tête relevée, gueule ouverte, un petit bond sur place ;
##  - coup de défenses (`gore()`) : la tête fouette vers l'avant et vers le bas.
## Hauteur ≈ 0,85 m pour 1,6 m de long ; modelé tête vers +Z, comme l'oie.

const CHARGE_SPEED := 5.5            # m/s : au-delà, c'est une charge

var _body_b: Node3D
var _head_b: Node3D
var _jaw_b: Node3D
var _tail_b: Node3D
var _mane_b: Node3D
var _legs: Array[Node3D] = []        # avant gauche, avant droit, arrière gauche, arrière droit
var _grunt_t := 0.0
var _gore_t := 0.0
var _bphase := 0.0
var charging := false                # vrai quand la vitesse dépasse CHARGE_SPEED (lecture seule, pour la mission et les tests)


static func make_boar(variant := 0) -> BoarModel:
	var m := BoarModel.new()
	m.name = "Modele"
	m.scale = Vector3.ONE * 1.1
	m.rotation.y = PI                 # modèle modelé tête vers +Z ; le joueur avance vers −Z
	m._build_boar(variant)
	return m


func _kit_node(k: PropKit) -> Node3D:
	return k.build()


func _build_boar(variant: int) -> void:
	var fur := Color(0.34, 0.27, 0.22) if variant == 0 else Color(0.42, 0.33, 0.25)
	var dark := Color(0.2, 0.16, 0.14)
	var snout := Color(0.52, 0.4, 0.36)
	var ivory := Color(0.96, 0.93, 0.82)
	# Corps (pivot au centre de gravité).
	_body_b = Node3D.new()
	_body_b.name = "Corps"
	add_child(_body_b)
	var kb := PropKit.new()
	kb.add_sphere(0.34, Vector3(0, 0.62, 0.0), fur, Vector3(0.95, 0.95, 1.55), 9)           # tronc
	kb.add_sphere(0.3, Vector3(0, 0.66, 0.34), fur, Vector3(1.0, 1.0, 1.0), 8)              # épaules massives
	kb.add_sphere(0.26, Vector3(0, 0.58, -0.38), fur, Vector3(0.95, 0.9, 1.0), 8)           # croupe
	kb.add_sphere(0.2, Vector3(0, 0.5, 0.05), Color(0.62, 0.5, 0.42), Vector3(0.9, 0.5, 1.4), 7)        # ventre clair
	_body_b.add_child(_kit_node(kb))
	# Crinière hérissée sur l'échine (se dresse à la charge).
	_mane_b = Node3D.new()
	_mane_b.position = Vector3(0, 0.95, 0.05)
	_body_b.add_child(_mane_b)
	var km := PropKit.new()
	for i in 7:
		var z := 0.5 - float(i) * 0.19
		km.add_box(Vector3(0.05, 0.16, 0.12), Vector3(0, 0.0 - 0.015 * float(i), z), dark, Vector3(-0.35 + 0.1 * float(i), 0, 0))
	_mane_b.add_child(_kit_node(km))
	# Queue en tire-bouchon.
	_tail_b = Node3D.new()
	_tail_b.position = Vector3(0, 0.72, -0.62)
	_body_b.add_child(_tail_b)
	var kt := PropKit.new()
	kt.add_cyl(0.025, 0.03, 0.2, Vector3(0, 0.06, -0.04), dark, Vector3(-0.7, 0, 0), 5)
	kt.add_sphere(0.04, Vector3(0.03, 0.13, -0.1), dark, Vector3.ONE, 5)
	_tail_b.add_child(_kit_node(kt))
	# Tête (pivot à la base du cou) : crâne, groin, oreilles, yeux, défenses ; mâchoire inférieure à part.
	_head_b = Node3D.new()
	_head_b.name = "Tete"
	_head_b.position = Vector3(0, 0.72, 0.6)
	_body_b.add_child(_head_b)
	var kh := PropKit.new()
	kh.add_sphere(0.24, Vector3(0, 0.0, 0.14), fur, Vector3(0.95, 0.95, 1.1), 8)
	kh.add_cyl(0.1, 0.15, 0.34, Vector3(0, -0.05, 0.4), snout, Vector3(PI / 2.0 - 0.2, 0, 0), 8)      # museau
	kh.add_cyl(0.115, 0.115, 0.05, Vector3(0, -0.1, 0.59), Color(0.78, 0.55, 0.52), Vector3(PI / 2.0 - 0.2, 0, 0), 8)      # disque du groin
	for sx in [-1.0, 1.0]:
		kh.add_sphere(0.028, Vector3(sx * 0.07, -0.1, 0.62), Color(0.1, 0.06, 0.06), Vector3.ONE, 4)          # narines
		kh.add_sphere(0.03, Vector3(sx * 0.15, 0.08, 0.26), Color(0.04, 0.03, 0.03), Vector3.ONE, 5)          # yeux
		kh.add_box(Vector3(0.14, 0.2, 0.05), Vector3(sx * 0.17, 0.26, 0.08), dark, Vector3(0.1, 0, sx * 0.35))    # oreilles
		kh.add_cyl(0.0, 0.03, 0.2, Vector3(sx * 0.12, -0.14, 0.46), ivory, Vector3(0.4, 0, sx * 0.35), 5)          # défenses
	_head_b.add_child(_kit_node(kh))
	_jaw_b = Node3D.new()
	_jaw_b.position = Vector3(0, -0.14, 0.3)
	_head_b.add_child(_jaw_b)
	var kj := PropKit.new()
	kj.add_cyl(0.07, 0.1, 0.26, Vector3(0, -0.01, 0.12), snout.darkened(0.15), Vector3(PI / 2.0, 0, 0), 7)
	_jaw_b.add_child(_kit_node(kj))
	# Pattes (pivots aux épaules et aux hanches).
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var front := i < 2
		var hip := Node3D.new()
		hip.position = Vector3(side * 0.2, 0.42, 0.36 if front else -0.38)
		add_child(hip)
		var kl := PropKit.new()
		kl.add_cyl(0.065, 0.05, 0.38, Vector3(0, -0.19, 0), fur, Vector3.ZERO, 6)
		kl.add_cyl(0.07, 0.07, 0.08, Vector3(0, -0.4, 0.01), dark, Vector3.ZERO, 6)         # sabot
		hip.add_child(_kit_node(kl))
		_legs.append(hip)
	detail_parts = 30


## Cri de la harde : tête relevée, gueule ouverte.
func grunt() -> void:
	_grunt_t = 0.8


## Coup de défenses : la tête fouette vers l'avant.
func gore() -> void:
	_gore_t = 0.35


func _process(delta: float) -> void:
	var pos := global_position
	var measured := Vector2(pos.x - _last_pos.x, pos.z - _last_pos.z).length() / maxf(delta, 0.0001)
	_last_pos = pos
	var target_speed: float = pose_override.get("speed", minf(measured, 14.0))
	airborne = pose_override.get("airborne", airborne)
	mood = pose_override.get("mood", mood)
	animate(delta, target_speed)


func animate(delta: float, speed: float) -> void:
	_t += delta
	_speed = lerpf(_speed, speed, clampf(12.0 * delta, 0.0, 1.0))
	_grunt_t = maxf(_grunt_t - delta, 0.0)
	_gore_t = maxf(_gore_t - delta, 0.0)
	charging = _speed >= CHARGE_SPEED
	var run := clampf(_speed / 6.0, 0.0, 1.0)
	var prev := _bphase
	_bphase += delta * (2.5 + _speed * 2.6) if _speed > 0.15 else 0.0
	if int(floor(_bphase / PI)) != int(floor(prev / PI)):
		step_taken.emit(int(floor(_bphase / PI)) % 2)
	var air := 1.0 if airborne else 0.0
	_air_blend = lerpf(_air_blend, air, clampf(14.0 * delta, 0.0, 1.0))
	var sw := sin(_bphase)
	var amp := lerpf(0.55, 0.95, clampf((_speed - 3.0) / 4.0, 0.0, 1.0)) * run
	# Trot en diagonale : avant gauche + arrière droit, puis l'inverse ; en l'air, pattes tendues.
	_legs[0].rotation.x = lerpf(sw * amp, -0.5, _air_blend)
	_legs[3].rotation.x = lerpf(sw * amp, 0.5, _air_blend)
	_legs[1].rotation.x = lerpf(-sw * amp, -0.5, _air_blend)
	_legs[2].rotation.x = lerpf(-sw * amp, 0.5, _air_blend)
	# Corps : tangage, rebond, léger roulis.
	_body_b.position.y = absf(sin(_bphase)) * 0.06 * run + 0.1 * _air_blend
	_body_b.rotation.z = sw * 0.06 * run
	var g := sin(clampf(_grunt_t / 0.8, 0.0, 1.0) * PI)
	var gr := sin(clampf(_gore_t / 0.35, 0.0, 1.0) * PI)
	var charge_k := clampf((_speed - CHARGE_SPEED + 1.0) / 2.0, 0.0, 1.0)
	_body_b.rotation.x = lerpf(_body_b.rotation.x, -0.04 * charge_k + 0.08 * g, clampf(10.0 * delta, 0.0, 1.0))
	# Tête : basse et groin en avant à la charge, relevée au cri, fouettée au coup de défenses.
	var head_x := 0.1 * sin(_t * 1.5) * (1.0 - run) + 0.32 * charge_k - 0.55 * g + 0.6 * gr
	_head_b.rotation.x = lerpf(_head_b.rotation.x, head_x, clampf(14.0 * delta, 0.0, 1.0))
	_head_b.rotation.z = -sw * 0.08 * run
	_jaw_b.rotation.x = 0.55 * g + 0.2 * gr
	# Crinière dressée à la charge, queue qui frétille.
	_mane_b.scale = Vector3(1.0, 1.0 + 0.5 * charge_k + 0.3 * g, 1.0)
	_tail_b.rotation.z = sin(_t * (8.0 + 6.0 * run)) * 0.5
	_tail_b.rotation.x = -0.3 * run
