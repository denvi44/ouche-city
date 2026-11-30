class_name ParkedRide
extends Vehicle
## Véhicule garé en ville qu'on peut emprunter (agent 05) : voiture de particulier, vélo ou mobylette.
## Même modèle de conduite que la camionnette (`Vehicle`), réglé selon le genre ; posé par `ParkedVehicles`.

var kind := "voiture"
var color := Color(0.6, 0.2, 0.2)


static func make(p_kind: String, p_color: Color) -> ParkedRide:
	var v := ParkedRide.new()
	v.kind = p_kind
	v.color = p_color
	match p_kind:
		"velo":
			v.max_speed = 7.5
			v.accel = 4.0
			v.max_reverse = 1.5
			v.wheelbase = 1.1
			v.max_steer = 0.7
			v.hull_size = Vector3(0.6, 1.1, 1.7)
			v.vehicle_name = "le vélo"
			v.exhaust_pos = Vector3(0, -10, 0)
			v.max_tilt = 0.3
		"moto":
			v.max_speed = 15.0
			v.accel = 7.0
			v.max_reverse = 1.5
			v.wheelbase = 1.3
			v.max_steer = 0.6
			v.hull_size = Vector3(0.7, 1.1, 1.9)
			v.vehicle_name = "la mobylette"
			v.exhaust_pos = Vector3(0.15, 0.35, 0.85)
			v.engine_pitch_mult = 1.6
			v.max_tilt = 0.3
		_:
			v.max_speed = 20.0
			v.accel = 8.0
			v.wheelbase = 2.6
			v.hull_size = Vector3(1.8, 1.4, 4.0)
			v.vehicle_name = "la voiture"
			v.exhaust_pos = Vector3(0.5, 0.3, 2.0)
	return v


func _ready() -> void:
	super._ready()
	if kind == "velo" and _exhaust:          # pas de moteur, pas de fumée ni de bruit
		_exhaust.queue_free()
		_exhaust = null
	if kind == "velo" and _engine:
		_engine.queue_free()
		_engine = null


func _build_visual() -> void:
	visual = Node3D.new()
	visual.name = "Visuel"
	add_child(visual)
	_body_visual = Node3D.new()
	_body_visual.name = "Caisse"
	visual.add_child(_body_visual)
	var k: PropKit
	if kind == "voiture":
		k = PropKit.traffic_car(color, 0)
	else:
		k = PropKit.new()
		PropKit._bike(k, 0.0, color, kind == "velo")
		if kind == "moto":          # mobylette : réservoir, moteur et pot sous la selle
			k.add_rbox(Vector3(0.22, 0.2, 0.4), Vector3(0, 0.72, 0.1), color.darkened(0.2), 0.05)
			k.add_box(Vector3(0.24, 0.22, 0.3), Vector3(0, 0.42, -0.05), Color(0.3, 0.3, 0.32))
			k.add_cyl(0.04, 0.05, 0.6, Vector3(0.15, 0.36, -0.35), Color(0.75, 0.75, 0.78), Vector3(PI / 2.0, 0, 0), 6)
	var n := k.build()
	n.rotation.y = PI          # les modèles de PropKit ont l'avant en +Z ; un véhicule roule vers -Z
	_body_visual.add_child(n)
	if kind != "velo":
		_build_headlights(0.6 if kind == "voiture" else 0.0, 0.7, -2.0 if kind == "voiture" else -0.9)


func _update_engine_sound() -> void:
	if _engine == null:
		return
	super._update_engine_sound()
