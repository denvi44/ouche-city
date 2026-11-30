class_name RadioStudio
extends Node3D
## Studio de Radio Pommiers (agent 08) : décor des scènes « radio » où Paulo, l'animateur, présente l'action entre deux missions.
## Une ancienne laiterie reconvertie : lambris crème et vert pomme, tomettes, mousse acoustique brune aux murs, fenêtre sur le verger,
## cabine DJ (deux platines vinyle, table de mixage avec potards, faders et crossfader, deux enceintes sur pied), micro sur bras,
## casiers à cidre, lampe « À L'ANTENNE ». Bâti en primitives et en textures procédurales (aucun asset externe), posé hors de la carte,
## au-dessus du village : rien du monde ne se voit derrière. Purement visuel et local, créé et détruit par le lecteur de cinématiques.

const POS := Vector3(0.0, 900.0, 0.0)      # au-dessus du village, hors de portée de la caméra de jeu
const DESK_Y := 0.62                         # dessus du bureau (Paulo se tient derrière)

## Ancres du studio, dans le même format que les POI (pos + cap), pour les plans des JSON de cinématique (« at »: "studio_paulo"…).
## Repère : +Z vers la caméra (le public), Paulo debout derrière son bureau à l'origine.
static func anchors() -> Dictionary:
	return {
		"studio_paulo": {"pos": POS, "facing": 0.0},
		"studio_platine": {"pos": POS + Vector3(-0.62, 0.0, 0.62), "facing": 0.0},
		"studio_platine_d": {"pos": POS + Vector3(0.62, 0.0, 0.62), "facing": 0.0},
		"studio_table": {"pos": POS + Vector3(0.0, 0.0, 0.64), "facing": 0.0},
		"studio_lampe": {"pos": POS + Vector3(0.0, 0.0, -1.55), "facing": 0.0},
		"studio_fenetre": {"pos": POS + Vector3(-1.7, 0.0, -1.55), "facing": 0.0},
	}

const CREME := Color(0.93, 0.88, 0.74)
const POMME := Color(0.45, 0.66, 0.32)

static var _tex := {}                 # textures procédurales, générées une fois par partie

var _platters: Array = []
var _lamp_mat: StandardMaterial3D
var _vu: Array = []                   # diodes des vumètres (matériaux), animées
var _cones: Array = []                # membranes des enceintes, qui battent la mesure
var _t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS          # le monde est en pause pendant la scène : les disques tournent quand même
	global_position = POS
	_room()
	_window()
	_wall_decor()
	_desk()
	_turntable(Vector3(-0.62, DESK_Y, 0.62), 1.0)
	_turntable(Vector3(0.62, DESK_Y, 0.62), -1.0)
	_mixer(Vector3(0.0, DESK_Y, 0.64))
	for side in [-1.0, 1.0]:
		_speaker(Vector3(1.55 * side, 0.0, 0.25), side)
	_mic()
	_crates()
	_lights()


func _process(delta: float) -> void:
	_t += delta
	for p in _platters:
		(p as Node3D).rotation.y -= delta * TAU * 33.0 / 60.0       # 33 tours
	if _lamp_mat:
		_lamp_mat.emission_energy_multiplier = 1.3 + 0.5 * sin(_t * 5.0)
	var beat := pow(maxf(sin(_t * TAU * 1.9), 0.0), 6.0)          # ~114 BPM
	for c in _cones:
		(c as Node3D).position.z = float((c as Node3D).get_meta("z0")) + 0.012 * beat
	for i in _vu.size():
		var lvl := 0.35 + 0.55 * beat + 0.12 * sin(_t * 13.0 + i)
		var m: StandardMaterial3D = _vu[i]
		m.emission_energy_multiplier = 2.2 if float(m.get_meta("step")) <= lvl else 0.05


# --- Décor ---------------------------------------------------------------------------------------------------------------------------

func _room() -> void:
	_box(Vector3(8, 0.1, 7), Vector3(0, -0.05, 0), _tmat("tomettes", 1.2))
	_box(Vector3(8, 1.1, 0.12), Vector3(0, 0.55, -1.8), _tmat("lambris_vert", 1.0))
	_box(Vector3(8, 2.2, 0.12), Vector3(0, 2.2, -1.8), _tmat("lambris_creme", 1.0))
	for x in [-1.0, 1.0]:
		_box(Vector3(0.12, 3.4, 7), Vector3(3.2 * x, 1.7, 0), _tmat("lambris_creme", 1.0))
		_box(Vector3(0.14, 1.1, 7), Vector3(3.19 * x, 0.55, 0), _tmat("lambris_vert", 1.0))
		_box(Vector3(0.06, 1.4, 2.4), Vector3(3.12 * x, 2.05, -0.2), _tmat("mousse", 1.6))        # panneaux de mousse acoustique
	_box(Vector3(8, 0.12, 7), Vector3(0, 3.36, 0), _mat(Color(0.82, 0.78, 0.68)))
	_box(Vector3(8, 0.08, 0.06), Vector3(0, 1.12, -1.72), _tmat("bois", 2.0))        # cimaise
	_box(Vector3(2.0, 0.9, 0.06), Vector3(0, 2.62, -1.71), _tmat("mousse", 1.6))      # mousse acoustique autour de la lampe


func _window() -> void:
	var w := Vector3(-1.7, 1.85, -1.72)
	_box(Vector3(1.5, 1.1, 0.04), w, _mat(Color(0.62, 0.8, 0.95), true))
	_box(Vector3(1.5, 0.35, 0.05), w + Vector3(0, -0.38, 0), _mat(Color(0.4, 0.64, 0.3), true))
	for i in 4:
		var tx := -0.55 + i * 0.37
		_box(Vector3(0.04, 0.22, 0.02), w + Vector3(tx, -0.3, 0.03), _mat(Color(0.35, 0.22, 0.12), true))
		_sphere(0.17, w + Vector3(tx, -0.12, 0.03), _mat(Color(0.3, 0.55, 0.25), true))
		for k in 3:
			_sphere(0.03, w + Vector3(tx - 0.08 + k * 0.08, -0.12 + (k % 2) * 0.07, 0.07), _mat(Color(0.85, 0.15, 0.12), true))
	var frame := _tmat("bois_peint", 1.0)
	_box(Vector3(1.62, 0.07, 0.08), w + Vector3(0, 0.58, 0.02), frame)
	_box(Vector3(1.7, 0.07, 0.16), w + Vector3(0, -0.58, 0.05), frame)
	_box(Vector3(0.06, 1.2, 0.08), w + Vector3(0, 0, 0.02), frame)
	for x in [-0.78, 0.78]:
		_box(Vector3(0.06, 1.2, 0.08), w + Vector3(x, 0, 0.02), frame)


func _wall_decor() -> void:
	# Lampe « À L'ANTENNE » au-dessus de Paulo.
	_lamp_mat = _glow(Color(1.0, 0.15, 0.12), 1.6)
	_lamp_mat.albedo_color = Color(0.85, 0.08, 0.1)
	_box(Vector3(1.4, 0.42, 0.06), Vector3(0, 2.6, -1.66), _tmat("metal_noir", 1.0))
	_box(Vector3(1.3, 0.34, 0.1), Vector3(0, 2.6, -1.63), _lamp_mat)
	_label("À L'ANTENNE", Vector3(0, 2.6, -1.575), 34, Color(1, 0.95, 0.85))
	# Affiche de la fête de la pomme et plaque de la fréquence, au-dessus de la cimaise (plus rien ne la traverse).
	_box(Vector3(0.75, 1.0, 0.03), Vector3(1.6, 2.0, -1.72), _mat(Color(0.98, 0.85, 0.35)))
	_label("FÊTE DE LA\nPOMME\n\nSam. 17 h", Vector3(1.6, 2.05, -1.70), 18, Color(0.45, 0.12, 0.1))
	_box(Vector3(1.0, 0.22, 0.03), Vector3(1.6, 1.36, -1.72), _tmat("metal_noir", 1.0))
	_label("98.3 FM", Vector3(1.6, 1.36, -1.70), 22, Color(0.98, 0.8, 0.3))


func _desk() -> void:
	_box(Vector3(2.4, 0.05, 0.85), Vector3(0, DESK_Y - 0.025, 0.62), _tmat("bois", 1.5))
	_box(Vector3(2.3, DESK_Y - 0.05, 0.05), Vector3(0, (DESK_Y - 0.05) * 0.5, 1.02), _tmat("bois_peint", 1.0))
	for x in [-1.12, 1.12]:
		_box(Vector3(0.05, DESK_Y - 0.05, 0.8), Vector3(x, (DESK_Y - 0.05) * 0.5, 0.62), _tmat("bois_peint", 1.0))


## Platine vinyle : socle en alu brossé, plateau et disque (sillons, rondelle rouge pomme), bras avec contrepoids et cellule,
## bouton start/stop, curseur de pitch, diode de cible.
func _turntable(at: Vector3, side: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = PI          # face avant (start/stop, pitch) tournée vers Paulo, derrière le bureau
	add_child(n)
	_box(Vector3(0.46, 0.07, 0.36), Vector3(0, 0.035, 0), _tmat("alu", 3.0), n)
	_box(Vector3(0.44, 0.012, 0.34), Vector3(0, 0.076, 0), _tmat("metal_noir", 3.0), n)
	var plat := Node3D.new()
	plat.position = Vector3(-0.04, 0.085, 0)
	n.add_child(plat)
	_cyl(0.155, 0.012, Vector3.ZERO, _tmat("alu", 4.0), plat)
	var disc := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.3, 0.3)
	disc.mesh = pm
	disc.position = Vector3(0, 0.008, 0)
	disc.material_override = _round_mat("vinyle")
	plat.add_child(disc)
	_cyl(0.005, 0.03, Vector3(0, 0.012, 0), _mat(Color(0.8, 0.8, 0.82)), plat)
	_platters.append(plat)
	# Bras : pivot et contrepoids, tube incliné, cellule posée sur le disque.
	var px := 0.17
	_cyl(0.022, 0.03, Vector3(px, 0.09, -0.1), _tmat("alu", 4.0), n)
	_cyl(0.016, 0.03, Vector3(px, 0.11, -0.15), _mat(Color(0.12, 0.12, 0.13)), n)
	var arm := _box(Vector3(0.008, 0.008, 0.22), Vector3(px - 0.04, 0.11, 0.0), _tmat("alu", 4.0), n)
	arm.rotation.y = 0.35
	_box(Vector3(0.025, 0.012, 0.04), Vector3(px - 0.085, 0.105, 0.1), _mat(Color(0.1, 0.1, 0.1)), n)
	# Start/stop, pitch, diode.
	_box(Vector3(0.05, 0.012, 0.035), Vector3(-0.18, 0.076, 0.14), _mat(Color(0.75, 0.75, 0.78)), n)
	_box(Vector3(0.018, 0.004, 0.14), Vector3(0.19, 0.083, 0.07), _mat(Color(0.05, 0.05, 0.05)), n)
	_box(Vector3(0.03, 0.014, 0.018), Vector3(0.19, 0.088, 0.06 + 0.02 * side), _mat(Color(0.85, 0.85, 0.88)), n)
	_cyl(0.008, 0.02, Vector3(-0.2, 0.09, -0.15), _glow(Color(1.0, 0.95, 0.8), 1.5), n)


## Table de mixage deux voies : potards (gain, aigus, médiums, graves), deux faders de voie, crossfader, vumètres à diodes.
func _mixer(at: Vector3) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = PI          # faders et crossfader côté Paulo
	add_child(n)
	_box(Vector3(0.3, 0.08, 0.36), Vector3(0, 0.04, 0), _tmat("metal_noir", 3.0), n)
	_box(Vector3(0.29, 0.006, 0.35), Vector3(0, 0.082, 0), _tmat("alu_sombre", 3.0), n)
	var caps := [Color(0.9, 0.9, 0.9), Color(0.85, 0.3, 0.25), Color(0.9, 0.8, 0.3), Color(0.35, 0.6, 0.85)]
	for ch in [-1.0, 1.0]:
		var x := 0.085 * float(ch)
		for k in 4:
			_cyl(0.013, 0.022, Vector3(x, 0.095, -0.13 + k * 0.045), _mat(Color(0.12, 0.12, 0.13)), n)
			_box(Vector3(0.004, 0.004, 0.012), Vector3(x, 0.107, -0.136 + k * 0.045), _mat(caps[k]), n)
		_box(Vector3(0.008, 0.004, 0.09), Vector3(x, 0.086, 0.08), _mat(Color(0.02, 0.02, 0.02)), n)       # rainure du fader
		_box(Vector3(0.03, 0.018, 0.016), Vector3(x, 0.095, 0.06 + 0.02 * ch), _mat(Color(0.85, 0.85, 0.88)), n)
	# Vumètres au centre : 8 diodes par voie, vert puis orange puis rouge.
	for ch in [-1.0, 1.0]:
		for i in 8:
			var c := Color(0.2, 1.0, 0.3) if i < 5 else (Color(1.0, 0.65, 0.1) if i < 7 else Color(1.0, 0.15, 0.1))
			var m := _glow(c, 2.0)
			m.set_meta("step", float(i) / 8.0)
			_vu.append(m)
			_box(Vector3(0.012, 0.004, 0.01), Vector3(0.016 * ch, 0.087, 0.02 - i * 0.017), m, n)
	_box(Vector3(0.14, 0.004, 0.012), Vector3(0, 0.086, 0.155), _mat(Color(0.02, 0.02, 0.02)), n)          # crossfader
	_box(Vector3(0.018, 0.02, 0.03), Vector3(0.02, 0.095, 0.155), _mat(Color(0.95, 0.95, 0.95)), n)


## Enceinte sur pied : caisson en bois sombre, grand haut-parleur (membrane qui bat la mesure), tweeter.
func _speaker(at: Vector3, side: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = -0.35 * side            # tournées vers Paulo et la caméra
	add_child(n)
	_cyl(0.025, 0.95, Vector3(0, 0.475, 0), _tmat("metal_noir", 2.0), n)
	_cyl(0.18, 0.02, Vector3(0, 0.01, 0), _tmat("metal_noir", 2.0), n)
	_box(Vector3(0.48, 0.72, 0.4), Vector3(0, 1.31, 0), _tmat("caisson", 1.5), n)
	for spec in [[0.4, 1.22, true], [0.12, 1.55, false]]:
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(spec[0], spec[0])
		mi.mesh = qm
		mi.material_override = _round_mat("membrane")
		mi.position = Vector3(0, spec[1], 0.202)
		n.add_child(mi)
		if spec[2]:
			mi.set_meta("z0", 0.202)
			_cones.append(mi)


func _mic() -> void:
	var dark := _tmat("metal_noir", 2.0)
	_cyl(0.03, 0.03, Vector3(0.98, DESK_Y + 0.015, 0.36), dark)
	_box(Vector3(0.02, 0.46, 0.02), Vector3(0.98, DESK_Y + 0.23, 0.36), dark)
	var arm := _box(Vector3(0.72, 0.02, 0.02), Vector3(0.63, DESK_Y + 0.46, 0.33), dark)
	arm.rotation.y = 0.08
	_cyl(0.03, 0.13, Vector3(0.28, DESK_Y + 0.42, 0.3), _tmat("grille", 2.0))
	_cyl(0.05, 0.006, Vector3(0.28, DESK_Y + 0.42, 0.24), _mat(Color(0.1, 0.1, 0.1)), null, Vector3(PI * 0.5, 0, 0))     # bonnette anti-pop


func _crates() -> void:
	for side in [-1.0, 1.0]:
		for row in 2:
			var c := Vector3(2.45 * side, 0.22 + row * 0.44, -1.2)
			_box(Vector3(0.7, 0.42, 0.5), c, _tmat("caisse", 1.5))
			for k in 4:
				_cyl(0.035, 0.22, c + Vector3(-0.24 + k * 0.16, 0.25, 0.08), _mat(Color(0.15, 0.38, 0.18)))
				_cyl(0.012, 0.06, c + Vector3(-0.24 + k * 0.16, 0.39, 0.08), _mat(Color(0.82, 0.68, 0.25)))


func _lights() -> void:
	var omni := OmniLight3D.new()           # lumière chaude de studio (le soleil du monde éclaire aussi, par le haut)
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
	var desk := OmniLight3D.new()            # lampe de bureau sur les platines
	desk.position = Vector3(0, DESK_Y + 0.9, 0.9)
	desk.light_color = Color(1.0, 0.95, 0.85)
	desk.light_energy = 0.7
	desk.omni_range = 2.0
	add_child(desk)


# --- Matériaux -----------------------------------------------------------------------------------------------------------------------

func _mat(c: Color, unshaded := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := _mat(c)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


## Matériau texturé, plaqué en triplanaire (la texture garde la même échelle quelle que soit la taille de la boîte).
func _tmat(tex_name: String, scale: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture(tex_name)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	var metal := tex_name.begins_with("alu") or tex_name == "metal_noir"
	m.roughness = 0.35 if metal else 0.85
	m.metallic = 0.6 if tex_name.begins_with("alu") else 0.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m


func _round_mat(tex_name: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture(tex_name)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.3
	return m


## Textures procédurales (bruit + motifs), mises en cache : bois, lambris, tomettes, mousse, métal, disque, membrane…
static func texture(tex_name: String) -> Texture2D:
	if _tex.has(tex_name):
		return _tex[tex_name]
	var img: Image
	match tex_name:
		"bois":
			img = _planks(Color(0.55, 0.36, 0.21), 4, 0.18, false)
		"bois_peint":
			img = _planks(Color(0.62, 0.36, 0.22), 1, 0.07, true)
		"caisse":
			img = _planks(Color(0.68, 0.5, 0.3), 3, 0.2, false)
		"caisson":
			img = _grain(Color(0.16, 0.12, 0.1), 0.08)
		"lambris_creme":
			img = _planks(CREME, 8, 0.05, true)
		"lambris_vert":
			img = _planks(POMME, 8, 0.07, true)
		"tomettes":
			img = _tiles()
		"mousse":
			img = _foam()
		"alu":
			img = _brushed(Color(0.72, 0.72, 0.74))
		"alu_sombre":
			img = _brushed(Color(0.3, 0.3, 0.32))
		"metal_noir":
			img = _brushed(Color(0.1, 0.1, 0.11))
		"grille":
			img = _grid()
		"vinyle":
			img = _vinyl()
		"membrane":
			img = _membrane()
		_:
			img = Image.create(4, 4, false, Image.FORMAT_RGBA8)
			img.fill(Color.MAGENTA)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_tex[tex_name] = t
	return t


static func _noise(freq: float, seed_: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = freq
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	return n


## Planches verticales : veinage étiré, joints sombres entre les lames, légère variation de teinte d'une lame à l'autre.
static func _planks(base: Color, count: int, grain: float, painted: bool) -> Image:
	var s := 256
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var nz := _noise(0.02, 7)
	var fine := _noise(0.25, 11)
	var w := float(s) / count
	for y in s:
		for x in s:
			var lame := int(x / w)
			var u := fmod(float(x), w) / w
			var v := nz.get_noise_2d(x * 6.0 + lame * 97.0, y * 0.35) * 0.5 + 0.5
			var g := sin((v * 18.0 + fine.get_noise_2d(x, y) * 0.6) * PI) * 0.5 + 0.5
			var c := base.darkened(grain * g * (0.6 if painted else 1.0) + (0.02 * (lame % 2) if painted else 0.04 * (lame % 3)))
			if u < 0.04 or u > 0.97:
				c = base.darkened(0.45)
			img.set_pixel(x, y, c)
	return img


static func _grain(base: Color, amount: float) -> Image:
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var nz := _noise(0.05, 3)
	for y in s:
		for x in s:
			img.set_pixel(x, y, base.lightened(amount * (nz.get_noise_2d(x * 2.0, y * 0.3) * 0.5 + 0.5)))
	return img


## Tomettes : carreaux terre cuite de teintes inégales, joints clairs.
static func _tiles() -> Image:
	var s := 256
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var nz := _noise(0.08, 5)
	var cell := float(s) / 4.0
	for y in s:
		for x in s:
			var cx := int(x / cell)
			var cy := int(y / cell)
			var u := fmod(float(x), cell) / cell
			var v := fmod(float(y), cell) / cell
			var h := float((cx * 7 + cy * 13) % 5) / 5.0
			var c := Color(0.66, 0.33, 0.2).lerp(Color(0.55, 0.26, 0.16), h).darkened(0.12 * (nz.get_noise_2d(x, y) * 0.5 + 0.5))
			if u < 0.035 or v < 0.035:
				c = Color(0.78, 0.72, 0.62)
			img.set_pixel(x, y, c)
	return img


## Mousse acoustique en « boîte à œufs » brun chocolat : bosses et creux alternés.
static func _foam() -> Image:
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var base := Color(0.32, 0.22, 0.17)
	var nz := _noise(0.3, 9)
	for y in s:
		for x in s:
			var a := sin(x / float(s) * TAU * 4.0) * cos(y / float(s) * TAU * 4.0)
			img.set_pixel(x, y, base.lightened(0.18 * maxf(a, 0.0)).darkened(0.18 * maxf(-a, 0.0) + 0.08 * (nz.get_noise_2d(x, y) * 0.5 + 0.5)))
	return img


static func _brushed(base: Color) -> Image:
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for y in s:
		var r := rng.randf_range(-0.07, 0.07)
		for x in s:
			img.set_pixel(x, y, base.lightened(maxf(r, 0.0)).darkened(maxf(-r, 0.0)))
	return img


static func _grid() -> Image:
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			img.set_pixel(x, y, Color(0.55, 0.55, 0.58) if (x % 6 < 2) or (y % 6 < 2) else Color(0.12, 0.12, 0.13))
	return img


## Disque vu de dessus : sillons, plages plus sombres entre les morceaux, reflet de la lampe, rondelle rouge pomme avec une feuille ;
## transparent hors du disque.
static func _vinyl() -> Image:
	var s := 256
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c0 := Vector2(s, s) * 0.5
	for y in s:
		for x in s:
			var p := Vector2(x + 0.5, y + 0.5) - c0
			var d := p.length() / (s * 0.5)
			var c := Color(0, 0, 0, 0)
			if d <= 1.0:
				c = Color(0.05, 0.05, 0.06).lightened(0.06 * (0.5 + 0.5 * sin(d * 260.0)))
				if absf(d - 0.62) < 0.012 or absf(d - 0.8) < 0.012:
					c = Color(0.02, 0.02, 0.02)
				c = c.lightened(0.1 * pow(maxf(cos(atan2(p.y, p.x) * 2.0), 0.0), 8.0))
				if d < 0.34:
					c = Color(0.82, 0.14, 0.1)
					if p.x > 4 and p.x < 26 and absf(p.y + (p.x - 15) * 0.4) < 5:
						c = Color(0.3, 0.6, 0.25)
				if d < 0.05:
					c = Color(0.85, 0.85, 0.85)
			img.set_pixel(x, y, c)
	return img


## Haut-parleur vu de face : saladier, suspension, membrane, cache-noyau ; transparent hors du cercle.
static func _membrane() -> Image:
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c0 := Vector2(s, s) * 0.5
	for y in s:
		for x in s:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c0) / (s * 0.5)
			var c := Color(0, 0, 0, 0)
			if d <= 1.0:
				if d > 0.9:
					c = Color(0.3, 0.3, 0.32)
				elif d > 0.8:
					c = Color(0.08, 0.08, 0.09).lightened(0.12 * sin((d - 0.8) * 31.4))
				elif d > 0.25:
					c = Color(0.1, 0.1, 0.11).lightened(0.14 * (1.0 - d) + 0.03 * sin(d * 60.0))
				else:
					c = Color(0.2, 0.2, 0.22).lightened(0.3 * (0.25 - d))
			img.set_pixel(x, y, c)
	return img


# --- Primitives ----------------------------------------------------------------------------------------------------------------------

func _box(size: Vector3, pos: Vector3, m: Material, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.material_override = m
	(parent if parent else self).add_child(mi)
	return mi


func _cyl(r: float, h: float, pos: Vector3, m: Material, parent: Node = null, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 20
	mi.mesh = c
	mi.position = pos
	mi.rotation = rot
	mi.material_override = m
	(parent if parent else self).add_child(mi)
	return mi


func _sphere(r: float, pos: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	mi.mesh = s
	mi.position = pos
	mi.material_override = m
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
