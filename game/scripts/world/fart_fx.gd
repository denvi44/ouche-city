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


const JET_COLOR := Color(0.42, 0.3, 0.1)


## Jet de diarrhée (m16) : un jet brun tiré vers l'arrière de la vache selon `dir`, qui retombe en arc, puis une flaque qui sèche. Sans rendu en headless.
## Jet qui part de `at` et retombe sur `target` (point du monde) : on cherche l'angle de tir (vitesse 8 m/s) dont la portée colle à la distance.
static func jet_to(parent: Node3D, at: Vector3, target: Vector3) -> void:
	var flat := Vector3(target.x - at.x, 0.0, target.z - at.z)
	var dist := maxf(flat.length(), 1.0)
	var h := at.y - target.y
	var best := 0.0
	var best_err := INF
	for i in 60:
		var th := deg_to_rad(-20.0 + float(i) * 1.2)
		var vy := 8.0 * sin(th)
		var t := (vy + sqrt(vy * vy + 2.0 * 9.8 * h)) / 9.8
		var err := absf(8.0 * cos(th) * t - dist)
		if err < best_err:
			best_err = err
			best = th
	var d := flat.normalized() * cos(best) + Vector3.UP * sin(best)
	jet(parent, at, d, dist, 8.0)


static func jet(parent: Node3D, at: Vector3, dir: Vector3, dist: float = 5.2, speed: float = 0.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var d := dir.normalized()
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 70
	p.lifetime = 1.1
	p.explosiveness = 0.35          # un jet qui dure, pas une bouffée
	p.direction = d
	p.spread = 9.0 if speed <= 0.0 else 3.0
	p.initial_velocity_min = 6.0 if speed <= 0.0 else speed * 0.95
	p.initial_velocity_max = 10.0 if speed <= 0.0 else speed * 1.05
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, Color(JET_COLOR.r, JET_COLOR.g, JET_COLOR.b, 1.0))
	fade.set_color(1, Color(JET_COLOR.r * 0.8, JET_COLOR.g * 0.8, JET_COLOR.b * 0.8, 0.9))
	p.color_ramp = fade
	var drop := SphereMesh.new()
	drop.radius = 0.12
	drop.height = 0.24
	drop.radial_segments = 6
	drop.rings = 3
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.3
	drop.material = mat
	p.mesh = drop
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	parent.get_tree().create_timer(p.lifetime + 0.5).timeout.connect(p.queue_free)
	# La flaque, là où le jet retombe (portée d'un tir quasi horizontal à 8 m/s, de 2,2 m de haut : ~5,5 m).
	var puddle := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.03
	disc.radial_segments = 10
	var pm := StandardMaterial3D.new()
	pm.albedo_color = JET_COLOR
	pm.roughness = 0.25
	disc.material = pm
	puddle.mesh = disc
	puddle.scale = Vector3(0.9, 1.0, 1.5)
	puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(puddle)
	var flat := Vector3(d.x, 0.0, d.z).normalized()
	puddle.global_position = Vector3(at.x, parent.global_position.y + 0.14, at.z) + flat * dist
	puddle.rotation.y = atan2(flat.x, flat.z)
	var tw := parent.create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(puddle, "scale", Vector3(0.01, 1.0, 0.01), 3.0)
	tw.tween_callback(puddle.queue_free)
