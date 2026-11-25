class_name LampLights
extends Node
## Lumière des lampadaires la nuit (agent 03) : un petit lot de lumières omnidirectionnelles se pose sur les lampadaires les plus proches de la caméra.
## Pas une lumière par lampadaire (trop coûteux) : 8 suffisent, la distance atténue celles qui changent de mât, donc rien ne saute.

const COUNT := 8
const REACH := 46.0                      # m : au-delà, un lampadaire n'éclaire pas encore

var _lights: Array[OmniLight3D] = []
var _heads: Array[Vector3] = []
var _t := 0.0


func _ready() -> void:
	for i in COUNT:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.78, 0.45)
		l.omni_range = 9.5
		l.omni_attenuation = 0.0          # pas de décroissance 1/d : le shader toon seuille l'atténuation (0,45–0,55), on obtient une flaque de lumière nette, dans le style du jeu
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_lights.append(l)
		_heads.append(Vector3.ZERO)


func _process(delta: float) -> void:
	var n := DayNight.night_now
	if n < 0.02:
		for l in _lights:
			l.visible = false
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.3
		_assign(cam.global_position)
	for i in COUNT:
		var l := _lights[i]
		var d := cam.global_position.distance_to(_heads[i])
		var f := clampf(1.0 - d / REACH, 0.0, 1.0)
		l.light_energy = 1.15 * n * f
		l.visible = f > 0.0


## Les COUNT têtes les plus proches de `p` (balayage simple : quelques milliers de lampadaires, trois fois par seconde).
func _assign(p: Vector3) -> void:
	var best: Array = []
	for h in StreetFurniture.lamp_heads:
		var d := p.distance_squared_to(h)
		if d > REACH * REACH:
			continue
		best.append([d, h])
	best.sort_custom(func(a, b): return a[0] < b[0])
	for i in COUNT:
		if i < best.size():
			_heads[i] = best[i][1]
			_lights[i].global_position = best[i][1] + Vector3(0, -0.2, 0)
		else:
			_heads[i] = Vector3(1e6, 0, 1e6)
