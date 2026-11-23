class_name RainFx
extends Node3D
## Pluie locale (décor de la mission 9) : un rideau de traînées qui suit la caméra. Rien n'est répliqué, rien n'est solide.
## Absent en headless (serveur dédié, tests).

const AMOUNT := 500
const AREA := 30.0
const HEIGHT := 22.0

var _rain: CPUParticles3D
var _splash: CPUParticles3D
var _day_night: DayNight


static func is_available() -> bool:
	return DisplayServer.get_name() != "headless"


func _ready() -> void:
	name = "Pluie"
	if not is_available():
		return
	_rain = CPUParticles3D.new()
	_rain.amount = AMOUNT
	_rain.lifetime = 0.9
	_rain.local_coords = false
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(AREA, 0.5, AREA)
	_rain.direction = Vector3(0.12, -1, 0.04)
	_rain.spread = 3.0
	_rain.initial_velocity_min = 26.0
	_rain.initial_velocity_max = 32.0
	_rain.gravity = Vector3.ZERO
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.025, 0.7, 0.025)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.78, 0.86, 0.95, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = mat
	_rain.mesh = mesh
	add_child(_rain)
	# Éclaboussures : de petits anneaux clairs qui s'ouvrent au sol autour du joueur.
	_splash = CPUParticles3D.new()
	_splash.amount = 70
	_splash.lifetime = 0.35
	_splash.local_coords = false
	_splash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_splash.emission_box_extents = Vector3(12.0, 0.02, 12.0)
	_splash.direction = Vector3.UP
	_splash.spread = 0.0
	_splash.initial_velocity_min = 0.0
	_splash.initial_velocity_max = 0.0
	_splash.gravity = Vector3.ZERO
	_splash.scale_amount_min = 0.5
	_splash.scale_amount_max = 1.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.25))
	grow.add_point(Vector2(1.0, 1.4))
	_splash.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.8))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	_splash.color_ramp = fade
	_splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := TorusMesh.new()
	ring.inner_radius = 0.1
	ring.outer_radius = 0.14
	ring.rings = 6
	ring.ring_segments = 3
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(0.85, 0.92, 1.0)
	rmat.vertex_color_use_as_albedo = true
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material = rmat
	_splash.mesh = ring
	add_child(_splash)
	_day_night = get_parent().get_node_or_null("CycleJourNuit") as DayNight if get_parent() else null
	if _day_night:
		_day_night.brume_pluie = 1.0          # brume grise : le village se fond dans la pluie


func _process(_delta: float) -> void:
	if _rain == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam:
		_rain.global_position = cam.global_position + Vector3(0, HEIGHT, 0)
		var sol := cam.global_position.y - 2.0
		var pr = get_parent().get("players_root") if get_parent() else null
		if pr != null:
			var me := (pr as Node).get_node_or_null(str(multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1)) as Node3D
			if me:
				sol = me.global_position.y + 0.05
		_splash.global_position = Vector3(cam.global_position.x, sol, cam.global_position.z)


func _exit_tree() -> void:
	if is_instance_valid(_day_night):
		_day_night.brume_pluie = 0.0
