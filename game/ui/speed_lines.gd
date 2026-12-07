class_name SpeedLines
extends CanvasLayer
## Lignes de vitesse façon BD (comme dans la bande-annonce) dès qu'on roule un peu vite en véhicule.
## Calque sous le HUD, ignore la souris ; l'intensité suit la vitesse (km/h) et se lisse.

const START_KMH := 28.0          # premières lignes, discrètes
const FULL_KMH := 60.0           # pleine intensité

var _rect: ColorRect
var _mat: ShaderMaterial
var level := 0.0                 # intensité lissée, 0..1


func _init() -> void:
	layer = 5


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/lignes_vitesse.gdshader")
	_rect = ColorRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	_rect.visible = false
	add_child(_rect)


## Intensité visée pour une vitesse (fonction pure, testée).
static func target_level(kmh: float) -> float:
	return smoothstep(START_KMH, FULL_KMH, absf(kmh))


## Appelé à chaque image par le HUD avec la vitesse du véhicule conduit (0 sinon).
func drive(kmh: float, delta: float) -> void:
	var target := target_level(kmh) if Settings.speed_lines else 0.0
	level = move_toward(level, target, (2.5 if target > level else 4.0) * delta)
	if _rect == null:
		return
	_rect.visible = level > 0.01
	if _rect.visible:
		var sz := _rect.size
		_mat.set_shader_parameter("intensity", level)
		_mat.set_shader_parameter("aspect", sz.x / maxf(sz.y, 1.0))
		_mat.set_shader_parameter("t", Time.get_ticks_msec() / 1000.0)
