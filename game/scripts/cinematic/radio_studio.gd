class_name RadioStudio
extends Node3D
## Studio de Radio Pommiers (agent 08) : décor des scènes « radio » où Paulo, l'animateur, présente l'action entre deux missions.
## Une ancienne laiterie reconvertie : lambris crème et vert pomme, fenêtre sur le verger, bureau en formica, platine, micro sur bras,
## casiers à cidre, lampe « À L'ANTENNE ». Bâti en primitives (aucun asset externe), posé hors de la carte, au-dessus du village : rien du
## monde ne se voit derrière. Purement visuel et local, créé et détruit par le lecteur de cinématiques.

const POS := Vector3(0.0, 900.0, 0.0)      # au-dessus du village, hors de portée de la caméra de jeu

## Ancres du studio, dans le même format que les POI (pos + cap), pour les plans des JSON de cinématique (« at »: "studio_paulo"…).
## Repère : +Z vers la caméra (le public), Paulo debout derrière son bureau à l'origine.
static func anchors() -> Dictionary:
	return {
		"studio_paulo": {"pos": POS, "facing": 0.0},
		"studio_platine": {"pos": POS + Vector3(-0.65, 0.0, 0.7), "facing": 0.0},
		"studio_lampe": {"pos": POS + Vector3(0.0, 0.0, -1.55), "facing": 0.0},
		"studio_fenetre": {"pos": POS + Vector3(-1.7, 0.0, -1.55), "facing": 0.0},
	}

const CREME := Color(0.93, 0.88, 0.74)
const POMME := Color(0.45, 0.66, 0.32)
const BOIS := Color(0.5, 0.33, 0.2)
const FORMICA := Color(0.86, 0.5, 0.3)

var _platter: Node3D
var _lamp_mat: StandardMaterial3D
var _t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS          # le monde est en pause pendant la scène : le disque tourne quand même
	global_position = POS
	# Sol en tomettes, murs en lambris (bas vert pomme, haut crème), plafond bas.
	_box(Vector3(8, 0.1, 7), Vector3(0, -0.05, 0), Color(0.62, 0.32, 0.22))
	_box(Vector3(8, 1.1, 0.12), Vector3(0, 0.55, -1.8), POMME)
	_box(Vector3(8, 2.2, 0.12), Vector3(0, 2.2, -1.8), CREME)
	for x in [-1.0, 1.0]:
		_box(Vector3(0.12, 3.4, 7), Vector3(3.2 * x, 1.7, 0), CREME)
		_box(Vector3(0.14, 1.1, 7), Vector3(3.19 * x, 0.55, 0), POMME)
	_box(Vector3(8, 0.12, 7), Vector3(0, 3.36, 0), Color(0.82, 0.78, 0.68))
	_box(Vector3(8, 0.08, 0.06), Vector3(0, 1.12, -1.72), BOIS)            # cimaise
	# Fenêtre sur le verger (peinte) : ciel, collines, pommiers aux pommes rouges.
	var w := Vector3(-1.7, 1.85, -1.72)
	_box(Vector3(1.5, 1.1, 0.04), w, Color(0.62, 0.8, 0.95), true)
	_box(Vector3(1.5, 0.35, 0.05), w + Vector3(0, -0.38, 0), Color(0.4, 0.64, 0.3), true)
	for i in 4:
		var tx := -0.55 + i * 0.37
		_sphere(0.17, w + Vector3(tx, -0.12, 0.03), Color(0.3, 0.55, 0.25), true)
		for k in 3:
			_sphere(0.03, w + Vector3(tx - 0.08 + k * 0.08, -0.12 + (k % 2) * 0.07, 0.07), Color(0.85, 0.15, 0.12), true)
	_box(Vector3(1.62, 0.07, 0.08), w + Vector3(0, 0.58, 0.02), Color(0.96, 0.96, 0.94))
	_box(Vector3(1.62, 0.07, 0.08), w + Vector3(0, -0.58, 0.02), Color(0.96, 0.96, 0.94))
	_box(Vector3(0.06, 1.2, 0.08), w + Vector3(0, 0, 0.02), Color(0.96, 0.96, 0.94))
	# Lampe « À L'ANTENNE » au-dessus de Paulo.
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.albedo_color = Color(0.85, 0.08, 0.1)
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = Color(1.0, 0.15, 0.12)
	_lamp_mat.emission_energy_multiplier = 1.6
	var lamp := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(1.3, 0.34, 0.1)
	lamp.mesh = lb
	lamp.material_override = _lamp_mat
	lamp.position = Vector3(0, 2.6, -1.68)
	add_child(lamp)
	_label("À L'ANTENNE", Vector3(0, 2.6, -1.62), 34, Color(1, 0.95, 0.85))
	# Affiche du comité et étiquette de la fréquence, au mur de droite du fond.
	_box(Vector3(0.75, 1.0, 0.03), Vector3(1.6, 1.9, -1.72), Color(0.98, 0.85, 0.35))
	_label("FÊTE DE LA\nPOMME\n\nSam. 17 h", Vector3(1.6, 1.95, -1.69), 18, Color(0.45, 0.12, 0.1))
	_box(Vector3(1.0, 0.22, 0.03), Vector3(1.6, 1.15, -1.72), Color(0.2, 0.2, 0.22))
	_label("98.3 FM", Vector3(1.6, 1.15, -1.69), 22, Color(0.98, 0.8, 0.3))
	# Bureau en formica (devant Paulo) et sa console.
	_box(Vector3(2.4, 0.06, 0.85), Vector3(0, 0.62, 0.7), FORMICA)
	_box(Vector3(2.3, 0.6, 0.06), Vector3(0, 0.3, 1.1), Color(0.7, 0.4, 0.24))
	for x in [-1.12, 1.12]:
		_box(Vector3(0.06, 0.62, 0.8), Vector3(x, 0.31, 0.7), Color(0.7, 0.4, 0.24))
	_box(Vector3(0.7, 0.08, 0.4), Vector3(0.45, 0.69, 0.75), Color(0.22, 0.22, 0.25))      # table de mixage
	for i in 6:
		_box(Vector3(0.04, 0.03, 0.1), Vector3(0.22 + i * 0.09, 0.75, 0.75), [Color(0.95, 0.3, 0.2), Color(0.95, 0.85, 0.3), Color(0.4, 0.8, 0.4)][i % 3])
	# Platine : socle bois, disque noir à rondelle rouge pomme, bras.
	_box(Vector3(0.5, 0.08, 0.42), Vector3(-0.62, 0.69, 0.7), BOIS)
	_platter = Node3D.new()
	_platter.position = Vector3(-0.65, 0.74, 0.7)
	add_child(_platter)
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.17
	dm.bottom_radius = 0.17
	dm.height = 0.012
	disc.mesh = dm
	disc.material_override = _mat(Color(0.06, 0.06, 0.07))
	_platter.add_child(disc)
	var lab := MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 0.06
	lm.bottom_radius = 0.06
	lm.height = 0.016
	lab.mesh = lm
	lab.material_override = _mat(Color(0.85, 0.15, 0.12))
	_platter.add_child(lab)
	var leaf := MeshInstance3D.new()          # une feuille sur la rondelle : on voit le disque tourner
	var lfm := BoxMesh.new()
	lfm.size = Vector3(0.05, 0.02, 0.02)
	leaf.mesh = lfm
	leaf.position = Vector3(0.035, 0.004, 0)
	leaf.material_override = _mat(Color(0.3, 0.6, 0.25))
	_platter.add_child(leaf)
	_box(Vector3(0.02, 0.02, 0.28), Vector3(-0.42, 0.77, 0.65), Color(0.75, 0.75, 0.78))
	# Micro sur bras articulé, devant la bouche de Paulo.
	_box(Vector3(0.03, 0.75, 0.03), Vector3(0.35, 1.0, 0.65), Color(0.2, 0.2, 0.22))
	_box(Vector3(0.03, 0.03, 0.35), Vector3(0.35, 1.37, 0.5), Color(0.2, 0.2, 0.22))
	_sphere(0.06, Vector3(0.3, 1.37, 0.35), Color(0.3, 0.3, 0.33))
	# Casiers de bouteilles de cidre, à gauche et à droite.
	for side in [-1.0, 1.0]:
		for row in 2:
			var c := Vector3(2.3 * side, 0.22 + row * 0.44, -1.0)
			_box(Vector3(0.7, 0.42, 0.5), c, Color(0.6, 0.42, 0.25))
			for k in 4:
				_sphere(0.06, c + Vector3(-0.24 + k * 0.16, 0.18, 0.1), Color(0.2, 0.45, 0.2))
	# Lumière chaude de studio (le soleil du monde éclaire aussi, par le haut).
	var omni := OmniLight3D.new()
	omni.position = Vector3(0.4, 2.6, 1.8)
	omni.light_color = Color(1.0, 0.88, 0.7)
	omni.light_energy = 1.4
	omni.omni_range = 8.0
	add_child(omni)
	var red := OmniLight3D.new()
	red.position = Vector3(0, 2.5, -1.3)
	red.light_color = Color(1.0, 0.3, 0.25)
	red.light_energy = 0.6
	red.omni_range = 2.5
	add_child(red)


func _process(delta: float) -> void:
	_t += delta
	if _platter:
		_platter.rotation.y -= delta * TAU * 33.0 / 60.0       # 33 tours
	if _lamp_mat:
		_lamp_mat.emission_energy_multiplier = 1.3 + 0.5 * sin(_t * 5.0)


func _mat(c: Color, unshaded := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _box(size: Vector3, pos: Vector3, c: Color, unshaded := false) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.material_override = _mat(c, unshaded)
	add_child(mi)


func _sphere(r: float, pos: Vector3, c: Color, unshaded := false) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	mi.mesh = s
	mi.position = pos
	mi.material_override = _mat(c, unshaded)
	add_child(mi)


func _label(txt: String, pos: Vector3, size: int, c: Color) -> void:
	var l := Label3D.new()
	l.text = txt
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = c
	l.outline_size = 0
	l.position = pos
	l.shaded = false
	add_child(l)
