extends Node3D
## Mouches qui tournent autour du fromage (petits points noirs, trajectoires en huit, sans collision).

var count := 4:
	set(v):
		count = clampi(v, 0, 8)
		for i in get_child_count():
			(get_child(i) as Node3D).visible = i < count
var _t := 0.0


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.08, 0.08, 0.08)
	var mesh := SphereMesh.new()
	mesh.radius = 0.025
	mesh.height = 0.04
	mesh.radial_segments = 6
	mesh.rings = 3
	for i in 8:
		var f := MeshInstance3D.new()
		f.mesh = mesh
		f.material_override = mat
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.visible = i < count
		add_child(f)


func _process(delta: float) -> void:
	_t += delta
	for i in get_child_count():
		var f := get_child(i) as Node3D
		if not f.visible:
			continue
		var ph := float(i) * 1.7
		var sp := 5.0 + float(i % 3)
		f.position = Vector3(sin(_t * sp + ph) * 0.35, 0.25 + 0.15 * sin(_t * 7.0 + ph * 2.0), sin(2.0 * (_t * sp + ph)) * 0.22)
