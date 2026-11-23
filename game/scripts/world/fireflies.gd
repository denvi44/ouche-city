class_name Fireflies
extends Node3D
## Lucioles : de petits points jaune-vert qui flottent près du sol quand la nuit tombe (hors pluie). Purement visuel, local.
## Absentes en headless (serveur dédié, tests).

const AMOUNT := 70
const AREA := 26.0

var _fx: CPUParticles3D
var _day_night: DayNight


static func is_available() -> bool:
	return DisplayServer.get_name() != "headless"


## Intensité (0..1) selon l'énergie du soleil : rien le jour, plein régime à la nuit tombée (fonction pure, testée).
static func level(sun_energy: float, rain := 0.0) -> float:
	return clampf((0.45 - sun_energy) / 0.3, 0.0, 1.0) * (1.0 - clampf(rain, 0.0, 1.0))


func _ready() -> void:
	name = "Lucioles"
	if not is_available():
		return
	_day_night = get_parent().get_node_or_null("CycleJourNuit") as DayNight
	_fx = CPUParticles3D.new()
	_fx.amount = AMOUNT
	_fx.lifetime = 7.0
	_fx.local_coords = false
	_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fx.emission_box_extents = Vector3(AREA, 1.2, AREA)
	_fx.direction = Vector3.UP
	_fx.spread = 180.0
	_fx.initial_velocity_min = 0.15
	_fx.initial_velocity_max = 0.5
	_fx.gravity = Vector3.ZERO
	_fx.damping_min = 0.1
	_fx.damping_max = 0.3
	_fx.scale_amount_min = 0.7
	_fx.scale_amount_max = 1.3
	var pulse := Curve.new()
	pulse.add_point(Vector2(0.0, 0.0))
	pulse.add_point(Vector2(0.2, 1.0))
	pulse.add_point(Vector2(0.5, 0.35))
	pulse.add_point(Vector2(0.75, 1.0))
	pulse.add_point(Vector2(1.0, 0.0))
	_fx.scale_amount_curve = pulse
	_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dot := SphereMesh.new()
	dot.radius = 0.05
	dot.height = 0.1
	dot.radial_segments = 6
	dot.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.85, 1.0, 0.45)
	dot.material = mat
	_fx.mesh = dot
	_fx.emitting = false
	add_child(_fx)


func _process(_delta: float) -> void:
	if _fx == null or _day_night == null:
		return
	var s := DayNight.sample(_day_night.hour)
	var on := level(float(s.sun_energy), _day_night.brume_pluie) > 0.05
	if _fx.emitting != on:
		_fx.emitting = on
	var cam := get_viewport().get_camera_3d()
	if cam:
		_fx.global_position = cam.global_position + Vector3(0, -1.2, 0)
