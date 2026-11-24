class_name TractorCar
extends Vehicle
## Le tracteur de la course de la foire (mission 11) : lent, large, patient. Même conduite arcade que la camionnette,
## mais plafonné à 29 km/h, avec un gros pneu arrière et un petit pneu avant. À ne pas confondre avec `Tractor`
## (le tracteur de Monsieur Lepommier de la mission 1, sans conducteur).

const BODY := Color(0.78, 0.22, 0.14)
const CREAM := Color(0.96, 0.9, 0.76)
const DARK := Color(0.13, 0.13, 0.15)


func _init() -> void:
	max_speed = 8.0
	max_reverse = 3.0
	accel = 3.4
	brake_force = 10.0
	coast_decel = 2.2
	wheelbase = 2.2
	max_steer = 0.68
	hull_size = Vector3(2.3, 1.7, 3.6)
	vehicle_name = "Tracteur de la foire"
	exhaust_pos = Vector3(0.38, 2.3, -0.9)


func _build_visual() -> void:
	visual = Node3D.new()
	visual.name = "Visuel"
	add_child(visual)
	_body_visual = Node3D.new()
	_body_visual.name = "Caisse"
	visual.add_child(_body_visual)
	var kit := PropKit.new()
	kit.add_rbox(Vector3(0.95, 0.85, 1.9), Vector3(0, 1.05, -0.95), BODY, 0.1)                       # capot
	kit.add_box(Vector3(0.7, 0.5, 0.06), Vector3(0, 1.0, -1.92), DARK)                                # calandre
	for k in 3:
		kit.add_box(Vector3(0.6, 0.03, 0.04), Vector3(0, 0.86 + 0.14 * k, -1.96), Color(0.8, 0.8, 0.78))
	kit.add_rbox(Vector3(1.5, 0.55, 2.3), Vector3(0, 0.62, 0.35), BODY.darkened(0.25), 0.1)           # châssis
	kit.add_cyl(0.07, 0.07, 0.95, Vector3(0.38, 1.85, -1.1), DARK, Vector3.ZERO, 8)                   # pot d'échappement vertical
	kit.add_cyl(0.1, 0.07, 0.08, Vector3(0.38, 2.34, -1.1), DARK, Vector3.ZERO, 8)
	for side in [-1.0, 1.0]:
		kit.add_cyl(0.17, 0.17, 0.08, Vector3(side * 0.4, 1.2, -1.95), Color(1.0, 0.93, 0.55), Vector3(PI / 2.0, 0, 0), 12)   # phares
		kit.add_rbox(Vector3(0.28, 0.09, 1.0), Vector3(side * 1.0, 1.55, 0.95), BODY.darkened(0.15), 0.04)                       # garde-boue arrière
		kit.add_box(Vector3(0.05, 1.0, 0.05), Vector3(side * 0.6, 2.05, 0.1), DARK)                      # montants de la cabine
		kit.add_box(Vector3(0.05, 1.0, 0.05), Vector3(side * 0.6, 2.05, 1.1), DARK)
	kit.add_box(Vector3(1.4, 0.07, 1.5), Vector3(0, 2.6, 0.6), CREAM)                                 # toit
	kit.add_box(Vector3(1.1, 0.12, 0.9), Vector3(0, 1.28, 0.62), DARK)                                # siège (assise)
	kit.add_box(Vector3(1.1, 0.5, 0.1), Vector3(0, 1.6, 1.08), DARK)                                  # siège (dossier)
	kit.add_cyl(0.2, 0.2, 0.05, Vector3(0, 1.55, 0.0), DARK, Vector3(0.9, 0, 0), 10)                  # volant
	kit.add_box(Vector3(1.4, 0.5, 0.05), Vector3(0, 2.0, 1.36), Color(0.16, 0.22, 0.28))              # lunette arrière
	kit.add_box(Vector3(0.9, 0.2, 0.9), Vector3(0, 0.45, 2.0), DARK)                                  # attelage
	_body_visual.add_child(kit.build())
	for side in [-1.0, 1.0]:
		_wheel(side * 1.05, 0.72, 0.95, 0.72, 0.5, false)         # gros pneus arrière
		_wheel(side * 0.82, 0.42, -1.25, 0.42, 0.3, true)         # petits pneus avant
	_build_headlights(0.4, 1.2, -1.95)


## Une roue : pivot (braquage) → rotation (tour de roue) → pneu, jante et moyeu clair pour voir tourner.
func _wheel(x: float, y: float, z: float, r: float, w: float, front: bool) -> void:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, y, z)
	pivot.set_meta("r", r)
	_body_visual.add_child(pivot)
	var spin := Node3D.new()
	pivot.add_child(spin)
	var tyre := CylinderMesh.new()
	tyre.top_radius = r
	tyre.bottom_radius = r
	tyre.height = w
	tyre.radial_segments = 16
	var tm := _toon(Color(0.14, 0.13, 0.12), 0.0)
	tm.next_pass = preload("res://assets/materials/contour_personnage.tres")
	tyre.material = tm
	var ti := MeshInstance3D.new()
	ti.mesh = tyre
	ti.rotation.z = PI / 2.0
	spin.add_child(ti)
	var rim := CylinderMesh.new()
	rim.top_radius = r * 0.55
	rim.bottom_radius = r * 0.55
	rim.height = w + 0.03
	rim.radial_segments = 12
	rim.material = _toon(Color(0.85, 0.72, 0.2), 0.3)
	var ri := MeshInstance3D.new()
	ri.mesh = rim
	ri.rotation.z = PI / 2.0
	spin.add_child(ri)
	var hub := BoxMesh.new()
	hub.size = Vector3(w + 0.05, r * 0.3, r * 0.3)
	hub.material = _toon(Color(0.9, 0.88, 0.8), 0.0)
	var hi := MeshInstance3D.new()
	hi.mesh = hub
	spin.add_child(hi)
	_wheels.append(pivot)
	if front:
		_front_wheels.append(pivot)
