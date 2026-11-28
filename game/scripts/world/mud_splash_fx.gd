class_name MudSplashFx
extends CPUParticles3D
## Boue projetée par une roue arrière (tracteurs de la course, mission 11) : mottes brunes lancées vers l'arrière et vers le haut, d'autant plus fort que
## le tracteur va vite ; dans une flaque, elles deviennent une eau boueuse, avec une gerbe à l'entrée. Purement visuel et local (aucune réplication).
## Usage : MudSplashFx.attach_wheels(caisse, Vector3(|x| des roues arrière, hauteur, z des roues arrière)) -> [gauche, droite]

const MUD := Color(0.24, 0.16, 0.09)
const WATER := Color(0.47, 0.38, 0.27)

var side := 1.0
var _burst: CPUParticles3D
var _wet := false


static func attach_wheels(parent: Node3D, pos: Vector3) -> Array:
	var out := []
	for sd in [-1.0, 1.0]:
		var p := MudSplashFx.new()
		p.name = "Boue_%s" % ("G" if sd < 0.0 else "D")
		p.side = sd
		p.position = Vector3(sd * pos.x, pos.y, pos.z)
		parent.add_child(p)
		out.append(p)
	return out


static func _clod_mesh() -> Mesh:
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 0.8
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.roughness = 1.0
	m.material = mat
	return m


func _ready() -> void:
	emitting = false
	local_coords = false                    # les mottes restent dans le monde : elles retombent derrière le tracteur
	amount = 40
	lifetime = 0.85
	direction = Vector3(side * 0.3, 1.0, 1.1)       # vers l'arrière (+Z de la caisse), le haut et un peu vers l'extérieur
	spread = 24.0
	initial_velocity_min = 1.5
	initial_velocity_max = 3.5
	gravity = Vector3(0, -15.0, 0)
	scale_amount_min = 0.12
	scale_amount_max = 0.28
	color = MUD
	mesh = _clod_mesh()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_burst = CPUParticles3D.new()
	_burst.name = "Gerbe"
	_burst.one_shot = true
	_burst.emitting = false
	_burst.local_coords = false
	_burst.amount = 60
	_burst.lifetime = 0.9
	_burst.explosiveness = 0.92
	_burst.direction = Vector3(side * 0.8, 1.2, 0.2)
	_burst.spread = 50.0
	_burst.initial_velocity_min = 2.0
	_burst.initial_velocity_max = 5.5
	_burst.gravity = Vector3(0, -13.0, 0)
	_burst.scale_amount_min = 0.12
	_burst.scale_amount_max = 0.34
	_burst.color = WATER
	_burst.mesh = _clod_mesh()
	_burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_burst)


## `level` 0..1 (part de la vitesse maximale ; 0 = rien ne gicle), `wet` : dans une flaque.
func set_level(level: float, wet: bool) -> void:
	var on := level > 0.08
	if on != emitting:
		emitting = on
	if on:
		initial_velocity_min = 1.5 + 3.0 * level
		initial_velocity_max = 3.0 + 5.0 * level
	if wet != _wet:
		_wet = wet
		color = WATER if wet else MUD
		scale_amount_max = 0.34 if wet else 0.28
		if wet and level > 0.25:
			splash(level)


## Gerbe d'eau boueuse (entrée dans une flaque).
func splash(level := 1.0) -> void:
	if _burst == null:
		return
	_burst.initial_velocity_max = 3.0 + 3.5 * level
	_burst.restart()
	_burst.emitting = true
