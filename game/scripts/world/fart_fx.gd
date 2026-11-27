class_name FartFx
extends Node3D
## Nuage de ferme (slapstick de la mission 17 « Le Picogny FC » et de la mission 16) : une bouffée verdâtre qui monte et s'étire, avec son bruit.
## `puff` crée un nuage à usage unique (CPUParticles3D) ; sans rendu en headless. `strength` (0 à 1) : taille, durée et bruit (court, moyen, long).

const COLOR := Color(0.62, 0.78, 0.25, 0.55)


## Bruit selon la force : 0 → petit « pff », 1 → gros « PRRRT ».
static func sound_for(strength: float) -> String:
	return "toot_big" if strength >= 0.6 else "toot"


## Durée (s) du nuage selon la force.
static func life_for(strength: float) -> float:
	return lerpf(0.9, 2.4, clampf(strength, 0.0, 1.0))


static func puff(parent: Node, at: Vector3, strength := 0.5, with_sound := true) -> void:
	var s := clampf(strength, 0.0, 1.0)
	if with_sound:
		var sfx = parent.get_node_or_null("/root/Sfx")
		if sfx:
			sfx.play_at(sound_for(s), at)
	if DisplayServer.get_name() == "headless":
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = int(lerpf(10.0, 34.0, s))
	p.lifetime = life_for(s)
	p.explosiveness = 0.85
	p.direction = Vector3(0, 1, 0.3)
	p.spread = 70.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = lerpf(0.8, 2.0, s)
	p.gravity = Vector3(0, 0.25, 0)
	p.scale_amount_min = lerpf(0.35, 0.9, s)
	p.scale_amount_max = lerpf(0.6, 1.5, s)
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.3))
	grow.add_point(Vector2(0.4, 1.0))
	grow.add_point(Vector2(1.0, 1.2))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(COLOR.r, COLOR.g, COLOR.b, 0.7))
	fade.set_color(1, Color(COLOR.r, COLOR.g, COLOR.b, 0.0))
	p.color_ramp = fade
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	sphere.radial_segments = 8
	sphere.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sphere.material = mat
	p.mesh = sphere
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	parent.get_tree().create_timer(life_for(s) + 0.5).timeout.connect(p.queue_free)
