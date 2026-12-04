class_name AnnexeModels
extends RefCounted
## Modèles des missions annexes (procéduraux, primitives fusionnées par `PropKit`, même toon et mêmes contours que le reste du jeu).


## Bouteille de calva cachée : verre ambré, épaule, goulot, bouchon de cire rouge et étiquette crème (base au sol, debout).
static func bottle() -> PropKit:
	var k := PropKit.new()
	var amber := Color(0.66, 0.38, 0.12)
	k.add_cyl(0.075, 0.08, 0.26, Vector3(0, 0.13, 0), amber, Vector3.ZERO, 10)
	k.add_cyl(0.03, 0.075, 0.08, Vector3(0, 0.3, 0), amber.darkened(0.08), Vector3.ZERO, 8)
	k.add_cyl(0.026, 0.03, 0.1, Vector3(0, 0.39, 0), amber.darkened(0.15), Vector3.ZERO, 8)
	k.add_cyl(0.032, 0.032, 0.05, Vector3(0, 0.46, 0), Color(0.7, 0.1, 0.1), Vector3.ZERO, 8)        # cire rouge
	k.add_box(Vector3(0.11, 0.1, 0.012), Vector3(0, 0.14, 0.078), Color(0.95, 0.9, 0.74))           # étiquette
	k.add_box(Vector3(0.1, 0.022, 0.014), Vector3(0, 0.15, 0.084), Color(0.72, 0.18, 0.16))         # bandeau pomme
	return k


## Le Vieux Fétide de Frouch : une meule entamée, croûte orange suintante, pâte coulante, taches de moisissure bleu-vert.
static func rotten_cheese() -> PropKit:
	var k := PropKit.new()
	var crust := Color(0.86, 0.52, 0.18)
	var paste := Color(0.96, 0.88, 0.55)
	k.add_cyl(0.2, 0.21, 0.13, Vector3(0, 0.065, 0), crust, Vector3.ZERO, 14)
	k.add_box(Vector3(0.16, 0.11, 0.12), Vector3(0.12, 0.06, 0.08), paste, Vector3(0, 0.6, 0))           # part entamée, pâte à nu
	k.add_sphere(0.07, Vector3(0.2, 0.02, 0.16), paste, Vector3(1.6, 0.35, 1.2), 7)                      # coulure
	for p in [Vector3(-0.1, 0.13, -0.05), Vector3(0.04, 0.13, -0.12), Vector3(-0.06, 0.12, 0.1), Vector3(0.09, 0.13, -0.02)]:
		k.add_sphere(0.035, p, Color(0.35, 0.58, 0.5), Vector3(1.4, 0.35, 1.2), 6)                     # moisissure bleu-vert
	k.add_sphere(0.03, Vector3(-0.17, 0.09, 0.0), Color(0.5, 0.62, 0.28), Vector3(0.6, 1.0, 1.0), 6)
	return k


## Cloche de verre sur un plateau en bois (le trophée devant la porte), posée sur un tabouret.
static func trophy_stand() -> PropKit:
	var k := PropKit.new()
	var wood := Color(0.5, 0.33, 0.18)
	k.add_cyl(0.24, 0.24, 0.05, Vector3(0, 0.62, 0), wood, Vector3.ZERO, 12)
	for i in 3:
		var a := TAU * float(i) / 3.0
		k.add_cyl(0.025, 0.03, 0.6, Vector3(cos(a) * 0.16, 0.3, sin(a) * 0.16), wood.darkened(0.2), Vector3.ZERO, 6)
	k.add_cyl(0.3, 0.3, 0.04, Vector3(0, 0.66, 0), Color(0.62, 0.42, 0.24), Vector3.ZERO, 14)
	return k


## La fromagère : tablier blanc sur blouse bleue, chignon gris, lunettes.
static func fromagere() -> CharacterModel:
	return CharacterModel.make(Color(0.26, 0.42, 0.7), Color(0.25, 0.22, 0.3), Color(0.3, 0.3, 0.32),
		{"headgear": "none", "hair": Color(0.55, 0.42, 0.3), "hair_style": "bun", "apron": Color(0.97, 0.97, 0.95), "glasses": true,
		 "scarf": Color(0.95, 0.75, 0.3)})


## Volutes d'odeur (vertes, ondulantes) qui montent d'un point, et quelques mouches qui tournent : `intensity` 0 à 1.
static func stink(intensity := 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Odeur"
	var p := CPUParticles3D.new()
	p.name = "Volutes"
	p.amount = 26
	p.lifetime = 2.6
	p.preprocess = 2.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.18
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3(0, 0.35, 0)
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.55
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.3))
	curve.add_point(Vector2(0.4, 1.0))
	curve.add_point(Vector2(1.0, 1.4))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(0.55, 0.78, 0.25, 0.0))
	grad.add_point(0.15, Color(0.5, 0.85, 0.18, 0.9))
	grad.set_color(grad.get_point_count() - 1, Color(0.4, 0.6, 0.2, 0.0))
	p.color_ramp = grad
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = _wisp_texture()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(p)
	var flies := Node3D.new()
	flies.name = "Mouches"
	flies.set_script(_FLIES)
	root.add_child(flies)
	set_intensity(root, intensity)
	return root


static func set_intensity(stink_root: Node3D, intensity: float) -> void:
	var p := stink_root.get_node_or_null("Volutes") as CPUParticles3D
	if p:
		p.scale_amount_min = 0.35 + intensity * 0.5
		p.scale_amount_max = 0.6 + intensity * 0.9
		p.speed_scale = 0.8 + intensity * 0.6
	var f := stink_root.get_node_or_null("Mouches")
	if f:
		f.set("count", 2 + int(round(intensity * 4.0)))


## Flaque verte au sol (après le malheur).
static func puddle() -> Node3D:
	var k := PropKit.new()
	var green := Color(0.62, 0.8, 0.2)
	k.add_cyl(0.8, 0.85, 0.03, Vector3(0, 0.015, 0), green, Vector3.ZERO, 16)
	k.add_cyl(0.35, 0.38, 0.035, Vector3(0.8, 0.018, 0.3), green.lightened(0.12), Vector3.ZERO, 10)
	k.add_cyl(0.25, 0.28, 0.035, Vector3(-0.6, 0.018, 0.65), green.darkened(0.1), Vector3.ZERO, 10)
	for p in [Vector3(0.15, 0.03, -0.1), Vector3(-0.2, 0.03, 0.12), Vector3(0.3, 0.03, 0.25)]:
		k.add_sphere(0.05, p, Color(0.85, 0.75, 0.35), Vector3(1.2, 0.5, 1.0), 5)          # morceaux (le fromage, sans doute)
	var n := k.build(false)
	n.name = "Flaque"
	return n


static var _wisp: Texture2D


## Petite texture de volute (disque flou en « S »), calculée une fois.
static func _wisp_texture() -> Texture2D:
	if _wisp:
		return _wisp
	var s := 32
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var u := (float(x) / s - 0.5) * 2.0
			var v := (float(y) / s - 0.5) * 2.0
			var wave := u - 0.35 * sin(v * 3.2)
			var a := clampf(1.0 - absf(wave) * 2.6, 0.0, 1.0) * clampf(1.0 - absf(v), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_wisp = ImageTexture.create_from_image(img)
	return _wisp


const _FLIES := preload("res://scripts/world/annexes/annexe_flies.gd")
