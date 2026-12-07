class_name CharacterModel
extends Node3D
## Personnage articulé en cel-shading (agent 03 / 05) : tronc, tête, béret, deux bras, deux jambes.
## Partagé par les joueurs et les compagnons IA. L'animation est procédurale :
##  - marche / course : les jambes et les bras oscillent en opposition, la fréquence et
##    l'amplitude suivent la vitesse réellement mesurée (fonctionne aussi sur un client qui ne
##    simule pas ce corps, puisqu'on mesure le déplacement de l'objet) ;
##  - portage : les deux bras se lèvent pour tenir la caisse au-dessus de la tête ;
##  - saut : jambes repliées, bras écartés ;
##  - repos : légère respiration.
## Hauteur totale ≈ 1,85 m (capsule de collision du joueur : 1,8 m).

signal step_taken(side: int)
signal fart_puffed(strength: float)          ## un nuage vient de partir (la mission compte les pets)
signal wedgie_peak                  ## le slip est au plus haut : la mission y accroche le « OUILLE ! » et l'onomatopée

const SHOULDER_Y := 1.4
const HIP_Y := 0.84
const THIGH := 0.43
const SHIN := 0.41
const UPPER_ARM := 0.35
const FOREARM := 0.35
const ARM_LENGTH := UPPER_ARM + FOREARM
const LEG_LENGTH := THIGH + SHIN
const SKIN := Color(0.96, 0.8, 0.66)
## Rayon du crâne : toutes les pièces du visage sont posées sur cette sphère (`on_head`).
const HEAD_R := 0.2

## Pose imposée (captures, tests) : {"speed": m/s, "carrying": bool, "airborne": bool}. Vide = automatique.
var pose_override := {}
## Assis (jury, spectateurs) : cuisses à l'horizontale, bassin posé sur une assise à 0,47 m. Le modèle doit être posé sur le sol, la chaise est à part.
var seated := false
## Pose de mannequin, figée (mission 18, calendrier des Miss) : "", "hanche", "epaule", "profil", "allongee", "phoque", "assise", "transat", "saut", "penchee".
## Appliquée après l'animation, comme `seated` ; le modèle reste posé sur le sol (serviette, transat : accessoires à part).
var pose := ""

var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _held: Node3D
var _briefs: MeshInstance3D          # le slip qu'on remonte (caché hors animation)
var _loupe: Node3D                   # la loupe de l'enquêtrice (visible en pose « inspect »)
var _stamp: Node3D                   # le tampon de l'inspectrice du Label (main droite, visible en pose « stamp »)
var _carnet: Node3D                  # son carnet d'épreuves (main gauche, visible en pose « stamp »)
var _shades: Node3D                  # ses lunettes de soleil (relevées pendant l'examen)
var _wedgie_t := -1.0
var _pull_t := -1.0
var _wedgie_peaked := false
var _fart_t := -1.0
var _fart_strength := 0.0
const FART_DUR := 0.9
const WEDGIE_DUR := 1.7
const PULL_DUR := 1.3
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _knee_l: Node3D
var _knee_r: Node3D
var _ankle_l: Node3D
var _ankle_r: Node3D
var _elbow_l: Node3D
var _elbow_r: Node3D
var _eyes: Array[Node3D] = []
## Expression du visage (cinématiques, bande-annonce) : "", "joie", "panique", "haine", "surprise", "degout".
var expression := ""                    # expression effective (calculée à chaque image)
var expression_manual := ""            # expression demandée par le jeu (missions, cinématiques) ; vide = automatique d'après l'humeur
var _brows: Array[Node3D] = []         # sourcils (méta « sx » : côté, « q » : orientation de base, « p » : position de base)
var _mouth_parts: Array[Node3D] = []   # bouche de base (cachée quand la bouche d'expression est ouverte)
var _mouth_open: Node3D                # bouche ouverte (sombre)
var _teeth: Node3D                     # rangée de dents (joie, haine)
var _blink_t := 3.0
var _was_air := false
var _land_t := 0.0
var _last_yaw_body := 0.0
var _turn_rate := 0.0
var _idle_t := 0.0
## Humeur : "normal", "clench" (jambes serrées, penché : mission 07), "hunched" ; tremblement 0..1 (pression, froid, peur).
var mood := "normal"
var tremble := 0.0
## Regard : point du monde que la tête suit (Vector3.INF = aucun) ; la tête pivote de ±63° au plus, le reste du corps ne bouge pas.
var look_target := Vector3.INF
var _gaze_yaw := 0.0
var _gaze_pitch := 0.0
## Inertie : le buste se penche en avant quand on accélère et se redresse (avec un léger dépassement) quand on freine.
var _lean := 0.0
var _lean_v := 0.0
var _prev_speed := 0.0
## Prise de parole (cinématiques) : 0 = silencieux, 1 = à pleine voix ; le style donne le tempérament du geste.
var talk := 0.0
var talk_style := "precise"
var _talk_blend := 0.0
const TALK_STYLES := {
	"exuberant": {"tempo": 4.2, "arm": 0.85, "nod": 0.14, "lean": 0.12, "both": true, "jitter": 0.0},      # grands gestes des deux bras (Gégé)
	"precise": {"tempo": 2.8, "arm": 0.5, "nod": 0.08, "lean": 0.04, "both": false, "jitter": 0.0},         # un seul bras, mesuré, tête haute (Ginette)
	"nervous": {"tempo": 7.0, "arm": 0.3, "nod": 0.1, "lean": 0.03, "both": true, "jitter": 0.02},          # petits gestes rapides, agité (Kévin)
}
## Angles courants (lisibles par les tests) : cuisse, genou, bras, coude.
var knee_angle_l := 0.0
var elbow_angle_l := 0.0
var hips_height := HIP_Y
var _phase := 0.0
var _last_half := 0
var _last_pos := Vector3.ZERO
var _speed := 0.0
var _carry_blend := 0.0
var _air_blend := 0.0
var _t := 0.0
var leg_angle_l := 0.0
var arm_angle_l := 0.0
var carrying := false
var airborne := false
## Ce qui est porté à bout de bras (voir PropKit.carried) : « camembert », « pasteque », « calva »… Changer la valeur remplace le modèle tenu.
var held_kind := "camembert":
	set(v):
		if v == held_kind:
			return
		held_kind = v
		if _held != null and is_instance_valid(_held):
			var parent := _held.get_parent()
			var was := _held.visible
			_held.queue_free()
			_held = _make_held(v)
			_held.visible = was
			parent.add_child(_held)


## `style` (tous les champs sont facultatifs) : hair (Color), hair_style ("short", "bun", "long", "bald"), moustache / beard (Color),
## glasses (bool), stamp (bool : tampon et carnet, pose « stamp »), eyes (Color, iris), headgear ("beret", "cap", "cap_back", "headphones", "scarf", "straw", "kepi", "souwester", "toque", "none"), apron / vest / scarf (Color),
## belt (Color), skin (Color).
## Finesse des maillages : style `detail` = 1 en jeu, 2 pour les marionnettes de cinématique (gros plans) ; multiplie les segments des sphères, cylindres et capsules.
func _seg(n: int) -> int:
	return n * int(_style.get("detail", 1))


## Finesse des pièces de la tête : même découpe pour tous les personnages, en jeu comme en cinématique (le visage de Gégé
## au loin est celui du gros plan), doublée seulement en `detail` 2.
func _head_seg(n: int) -> int:
	return n * (2 if int(_style.get("detail", 1)) >= 2 else 1)


## Point du visage : (x, y) dans le plan de face de la tête, projeté sur le crâne (face -Z), puis sorti de `out` le long de la normale
## (négatif : enfoncé). Les yeux, sourcils, joues, bouche et moustaches s'y posent tous : plus de pièce qui flotte devant la joue
## ou qui disparaît dans une facette.
static func on_head(x: float, y: float, out: float) -> Vector3:
	var p := Vector3(x, y, -sqrt(maxf(HEAD_R * HEAD_R - x * x - y * y, 0.0)))
	return p.normalized() * (HEAD_R + out)


## Pièce du visage posée sur le crâne en (x, y), orientée selon la normale (à moitié seulement pour les yeux : `follow` < 1,
## sinon le regard divergerait), puis tournée de `tilt` dans son plan (sourcils, moustaches).
func _fd(kind: String, size: Vector3, color: Color, x: float, y: float, out: float, tilt := 0.0, follow := 1.0, parent: Node3D = null) -> MeshInstance3D:
	var p := on_head(x, y, out)
	var mi := _d(_head if parent == null else parent, kind, size, color, p)
	var n := p.normalized().lerp(Vector3.FORWARD, 1.0 - follow).normalized()
	mi.quaternion = Basis.looking_at(n, Vector3.UP).get_rotation_quaternion() * Quaternion(Vector3.BACK, tilt)
	return mi


static func make(shirt: Color, trousers: Color = Color(0.2, 0.22, 0.3), hat: Color = Color(0.15, 0.17, 0.25), style: Dictionary = {}) -> CharacterModel:
	var m := CharacterModel.new()
	m.name = "Modele"
	m.scale = Vector3.ONE * 0.93     # tête un peu grosse, mais pas plus haut qu'une porte
	m._style = style
	m._build(shirt, trousers, hat)
	return m


static var _mats := {}
var _style := {}
var detail_parts := 0               ## nombre de parties de détail (visage, vêtements, accessoires) : lisible par les tests


## Couleurs peintes « peau » et « tissu » de ce personnage (renseignées au début de `_build`).
var _skin_col := Color(-1, -1, -1)
var _body_sx := 1.14                # échelles du tronc (capsule de rayon 0,25, centrée à 0,31) : les vêtements du buste en suivent la surface
var _body_sz := 0.78
var _cloth_cols: Array[Color] = []


## Matériau toon partagé par couleur ; les petits détails (yeux, boutons) n'ont pas de contour.
## La peau reçoit la bande chaude au bord de l'ombre, la chemise et le pantalon la trame de tissu (toon.gdshader).
func _mat(color: Color, outline := true, force_kind := "") -> ShaderMaterial:
	var kind := force_kind
	if kind == "" and color.is_equal_approx(_skin_col):
		kind = "peau"
	elif kind == "" and outline and _cloth_cols.any(func(c: Color) -> bool: return c.is_equal_approx(color)):
		kind = "tissu"
	var key := "%s|%s|%s" % [color.to_html(false), outline, kind]
	if _mats.has(key):
		return _mats[key]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/toon.gdshader")
	mat.set_shader_parameter("couleur", color)
	mat.set_shader_parameter("rim_force", 0.15)
	if kind != "":
		mat.set_shader_parameter(kind, 1.0)
	if outline:
		mat.next_pass = preload("res://assets/materials/contour_personnage.tres")
	_mats[key] = mat
	return mat


## Nez : matériau « peau » avec un contour fin (5 mm au plus) qui dessine l'arête et les ailes sans barrer les joues.
func _nose_mat(color: Color) -> ShaderMaterial:
	var key := "nez|%s" % color.to_html(false)
	if _mats.has(key):
		return _mats[key]
	var mat: ShaderMaterial = _mat(color, false, "peau").duplicate()
	var line := ShaderMaterial.new()
	line.shader = preload("res://shaders/contour_coque.gdshader")
	line.set_shader_parameter("epaisseur", 0.005)
	line.set_shader_parameter("par_metre", 0.0016)
	mat.next_pass = line
	_mats[key] = mat
	return mat


## Matériau à carreaux (toon + carreaux) : fond `color`, bandes `color2`.
func _plaid_mat(color: Color, color2: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/toon.gdshader")
	mat.set_shader_parameter("couleur", color)
	mat.set_shader_parameter("couleur2", color2)
	mat.set_shader_parameter("carreaux", 0.075)
	mat.set_shader_parameter("rim_force", 0.15)
	mat.set_shader_parameter("tissu", 1.0)
	mat.next_pass = preload("res://assets/materials/contour_personnage.tres")
	return mat


## Imprimé léopard (jupe de la Cindy) : fond fauve `color`, taches en rosettes brun-noir à cœur caramel, peint par le toon shader.
func _leopard_mat(color: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/toon.gdshader")
	mat.set_shader_parameter("couleur", color)
	mat.set_shader_parameter("couleur2", Color(0.13, 0.09, 0.06))
	mat.set_shader_parameter("couleur3", color.darkened(0.32))
	mat.set_shader_parameter("leopard", 0.07)
	mat.set_shader_parameter("rim_force", 0.15)
	mat.set_shader_parameter("tissu", 1.0)
	mat.next_pass = preload("res://assets/materials/contour_personnage.tres")
	return mat


## Style « plaid » : la veste (tronc et manches de la couleur `shirt`) passe en carreaux.
func _plaidify(shirt: Color, color2: Color) -> void:
	var pm := _plaid_mat(shirt, color2)
	for mi in find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m is PrimitiveMesh and (m as PrimitiveMesh).material is ShaderMaterial:
			var c = ((m as PrimitiveMesh).material as ShaderMaterial).get_shader_parameter("couleur")
			if c is Color and (c as Color).is_equal_approx(shirt):
				(m as PrimitiveMesh).material = pm


func _mesh(parent: Node3D, mesh: PrimitiveMesh, color: Color, pos: Vector3, scale := Vector3.ONE, outline := true) -> MeshInstance3D:
	mesh.material = _mat(color, outline)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scale
	parent.add_child(mi)
	return mi


## Fond de pantalon : le bas arrondi du tronc (capsule) passe sous la ceinture dans la couleur du pantalon.
## Sans lui, vu d'en bas, la chemise descendait entre les jambes comme un body. Coque de révolution qui épouse
## la demi-sphère basse du tronc à 8 mm près, de la ceinture (y = SEAT_TOP) jusqu'à l'entrejambe.
const SEAT_TOP := 0.04
const SEAT_R := 0.258
const SEAT_CY := 0.14            # centre de la demi-sphère basse du tronc (capsule centrée à 0,31, demi-hauteur 0,42, rayon 0,25)


## z du devant du fond de pantalon en (x, y) ; 0 au-dessus de la ceinture ou hors de la coque.
func seat_z(x: float, y: float) -> float:
	if y > SEAT_TOP:
		return 0.0
	var r2 := SEAT_R * SEAT_R - (SEAT_CY - y) * (SEAT_CY - y) - (x / _body_sx) * (x / _body_sx)
	return -_body_sz * sqrt(maxf(r2, 0.0))


func _seat(trousers: Color) -> void:
	var na := _seg(12)
	var ny := _seg(5)
	var y_bot := SEAT_CY - SEAT_R
	var rings := []
	var nrings := []
	for j in ny + 1:
		var t := float(j) / float(ny)
		var y := lerpf(SEAT_TOP, y_bot, t)
		var r := sqrt(maxf(SEAT_R * SEAT_R - (SEAT_CY - y) * (SEAT_CY - y), 0.0))
		var row := []
		var nrow := []
		for i in na:
			var a := TAU * float(i) / float(na)
			var v := Vector3(cos(a) * r * _body_sx, y, sin(a) * r * _body_sz)
			row.append(v)
			nrow.append(Vector3(v.x / (_body_sx * _body_sx), y - SEAT_CY, v.z / (_body_sz * _body_sz)).normalized())
		rings.append(row)
		nrings.append(nrow)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ny:
		for i in na:
			var i2 := (i + 1) % na
			var q := [rings[j][i], rings[j][i2], rings[j + 1][i], rings[j + 1][i2]]
			var n := [nrings[j][i], nrings[j][i2], nrings[j + 1][i], nrings[j + 1][i2]]
			for tri in [[0, 1, 2], [1, 3, 2]]:
				var a3: Vector3 = q[tri[0]]
				var b3: Vector3 = q[tri[1]]
				var c3: Vector3 = q[tri[2]]
				var outward: Vector3 = (n[tri[0]] + n[tri[1]] + n[tri[2]])
				var order: Array = tri
				if (c3 - a3).cross(b3 - a3).dot(outward) < 0.0:
					order = [tri[0], tri[2], tri[1]]
				for k in order:
					st.set_normal(n[k])
					st.add_vertex(q[k])
	var mesh := st.commit()
	mesh.surface_set_material(0, _mat(trousers, true))
	var mi := MeshInstance3D.new()
	mi.name = "FondDePantalon"
	mi.mesh = mesh
	_torso.add_child(mi)


## Petite pièce de détail : boîte, sphère ou cylindre sans contour (sauf `outline`), comptée dans `detail_parts`.
func _d(parent: Node3D, kind: String, size: Vector3, color: Color, pos: Vector3, rot := Vector3.ZERO, outline := false) -> MeshInstance3D:
	var mesh: PrimitiveMesh
	match kind:
		"sphere":
			var sm := SphereMesh.new()
			sm.radius = size.x
			sm.height = size.x * 2.0
			var on_h := _head != null and (parent == _head or parent.get_parent() == _head)
			sm.radial_segments = _head_seg(16 if maxf(size.x, size.y) >= 0.09 else 12) if on_h else _seg(8)
			sm.rings = _head_seg(8 if maxf(size.x, size.y) >= 0.09 else 6) if on_h else _seg(4)
			mesh = sm
			var mi0 := _mesh(parent, mesh, color, pos, Vector3(1, size.y / maxf(size.x, 0.0001), size.z / maxf(size.x, 0.0001)), outline)
			mi0.rotation = rot
			detail_parts += 1
			return mi0
		"cyl":
			var cm := CylinderMesh.new()
			cm.top_radius = size.x
			cm.bottom_radius = size.z if size.z > 0.0 else size.x
			cm.height = size.y
			cm.radial_segments = _head_seg(18) if _head != null and parent == _head else _seg(10)
			cm.rings = _seg(1)
			mesh = cm
		"torus":
			var tm := TorusMesh.new()
			tm.inner_radius = size.x
			tm.outer_radius = size.y
			tm.rings = _seg(12)
			tm.ring_segments = 6
			mesh = tm
		_:
			var bm := BoxMesh.new()
			bm.size = size
			mesh = bm
	var mi := _mesh(parent, mesh, color, pos, Vector3.ONE, outline)
	mi.rotation = rot
	detail_parts += 1
	return mi


## Jambe à deux segments : pivot de hanche (cuisse), genou, cheville (pied) ; renvoie [hanche, genou, cheville].
func _leg(parent: Node3D, pivot: Vector3, color: Color, shoe: Color, cuff: Color) -> Array:
	var hip := Node3D.new()
	hip.position = pivot
	parent.add_child(hip)
	var thigh := CapsuleMesh.new()
	thigh.radius = 0.135
	thigh.height = THIGH
	thigh.radial_segments = _seg(8)
	thigh.rings = _seg(2)
	_mesh(hip, thigh, color, Vector3(0, -THIGH * 0.5, 0))
	if _style.get("shorts") is Color:
		var sh_col: Color = _style.get("shorts")
		_d(hip, "cyl", Vector3(0.158, THIGH * 0.66, 0.158), sh_col, Vector3(0, -THIGH * 0.3, 0), Vector3.ZERO, true)      # short de foot, mi-cuisse
		_d(hip, "cyl", Vector3(0.16, 0.03, 0.16), sh_col.lightened(0.35), Vector3(0, -THIGH * 0.62, 0))                   # liseré au bas du short
	var knee := Node3D.new()
	knee.position = Vector3(0, -THIGH, 0)
	hip.add_child(knee)
	_mesh(knee, _ball(0.13), color, Vector3.ZERO)
	var shin := CapsuleMesh.new()
	shin.radius = 0.125
	shin.height = SHIN
	shin.radial_segments = _seg(8)
	shin.rings = _seg(2)
	_mesh(knee, shin, color, Vector3(0, -SHIN * 0.5, 0))
	var ankle := Node3D.new()
	ankle.position = Vector3(0, -SHIN, 0)
	knee.add_child(ankle)
	if str(_style.get("footwear", "")) == "claquettes":
		_claquettes(ankle, shoe)
		return [hip, knee, ankle]
	if str(_style.get("footwear", "")) == "tongs":
		_tongs(ankle, shoe)
		return [hip, knee, ankle]
	if _style.get("shorts") is Color:
		_d(ankle, "cyl", Vector3(0.132, 0.2, 0.132), cuff, Vector3(0, 0.2, 0), Vector3.ZERO, true)                      # chaussette montante aux couleurs de l'équipe
	_d(ankle, "cyl", Vector3(0.14, 0.09, 0.17), cuff, Vector3(0, 0.08, 0), Vector3.ZERO, true)
	var foot := SphereMesh.new()
	foot.radius = 0.14
	foot.height = 0.28
	foot.radial_segments = _seg(8)
	foot.rings = _seg(4)
	_mesh(ankle, foot, shoe, Vector3(0, -0.01, -0.07), Vector3(1.18, 0.82, 1.95))                 # basket épaisse (style « street »)
	_d(ankle, "sphere", Vector3(0.1, 0.07, 0.1), shoe.lightened(0.35), Vector3(0, 0.02, -0.19))  # bout renforcé
	_d(ankle, "box", Vector3(0.235, 0.02, 0.07), shoe.lightened(0.45), Vector3(0, 0.01, -0.01))   # lacets
	return [hip, knee, ankle]


## Claquettes-chaussettes (style `footwear: "claquettes"`) : chaussette de sport blanche bien remontée à deux rayures (`socks`, `sock_stripes`),
## semelle épaisse et large bride de la couleur `shoe`, frappée d'une petite pomme (marque inventée, aucun logo réel).
func _claquettes(ankle: Node3D, strap: Color) -> void:
	var sock: Color = _style.get("socks", Color(0.97, 0.97, 0.95))
	var stripes: Array = _style.get("sock_stripes", [Color(0.85, 0.15, 0.2), Color(0.15, 0.25, 0.6)])
	_d(ankle, "cyl", Vector3(0.13, 0.28, 0.135), sock, Vector3(0, 0.13, 0), Vector3.ZERO, true)                    # tige remontée haut
	for i in stripes.size():
		_d(ankle, "cyl", Vector3(0.134, 0.028, 0.134), stripes[i], Vector3(0, 0.22 + 0.045 * float(i), 0))
	_d(ankle, "sphere", Vector3(0.13, 0.095, 0.23), sock, Vector3(0, 0.0, -0.08), Vector3.ZERO, true)            # pied en chaussette
	var sole := strap.darkened(0.35)
	_d(ankle, "box", Vector3(0.3, 0.06, 0.58), sole, Vector3(0, -0.115, -0.08), Vector3.ZERO, true)               # semelle épaisse
	_d(ankle, "box", Vector3(0.28, 0.015, 0.54), sole.lightened(0.25), Vector3(0, -0.08, -0.08))                  # semelle intérieure
	_d(ankle, "box", Vector3(0.32, 0.045, 0.19), strap, Vector3(0, 0.08, -0.16), Vector3.ZERO, true)             # large bride, posée sur le cou-de-pied
	for sx in [-1.0, 1.0]:
		_d(ankle, "box", Vector3(0.02, 0.17, 0.19), strap, Vector3(sx * 0.15, -0.01, -0.16))
	_d(ankle, "sphere", Vector3(0.032, 0.03, 0.012), Color(0.85, 0.15, 0.15), Vector3(0, 0.08, -0.257))           # petite pomme rouge sur la bride
	_d(ankle, "box", Vector3(0.02, 0.01, 0.006), Color(0.3, 0.6, 0.25), Vector3(0.012, 0.115, -0.257), Vector3(0, 0, 0.5))


## Bras à deux segments : épaule (bras), coude, poignet (main) ; renvoie [épaule, coude].
func _arm(parent: Node3D, pivot: Vector3, color: Color, skin: Color, cuff: Color) -> Array:
	var sh := Node3D.new()
	sh.position = pivot
	parent.add_child(sh)
	_mesh(sh, _ball(0.095), color, Vector3.ZERO)
	var up := CapsuleMesh.new()
	up.radius = 0.085
	up.height = UPPER_ARM
	up.radial_segments = _seg(8)
	up.rings = _seg(2)
	_mesh(sh, up, color, Vector3(0, -UPPER_ARM * 0.5, 0))
	var elbow := Node3D.new()
	elbow.position = Vector3(0, -UPPER_ARM, 0)
	sh.add_child(elbow)
	_mesh(elbow, _ball(0.08), color, Vector3.ZERO)
	var fore := CapsuleMesh.new()
	fore.radius = 0.075
	fore.height = FOREARM
	fore.radial_segments = _seg(8)
	fore.rings = _seg(2)
	_mesh(elbow, fore, color, Vector3(0, -FOREARM * 0.5, 0))
	_d(elbow, "cyl", Vector3(0.085, 0.07, 0.085), cuff, Vector3(0, -FOREARM + 0.06, 0), Vector3.ZERO, true)
	_mesh(elbow, _ball(0.115), skin, Vector3(0, -FOREARM - 0.04, 0))
	var side := 1.0 if pivot.x > 0.0 else -1.0
	_d(elbow, "sphere", Vector3(0.04, 0.04, 0.04), skin, Vector3(side * 0.07, -FOREARM - 0.04, -0.06))
	return [sh, elbow]


func _ball(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = _seg(8)
	m.rings = _seg(4)
	return m


func _build(shirt: Color, trousers: Color, hat: Color) -> void:
	_hips = Node3D.new()
	_hips.name = "Bassin"
	_hips.position = Vector3(0, HIP_Y, 0)
	add_child(_hips)
	# Jambes (pivot à la hanche, relatif au monde du modèle : on les range sous le bassin).
	var skin: Color = _style.get("skin", SKIN)
	_skin_col = skin
	_cloth_cols = [shirt, trousers]
	var shoes: Color = _style.get("shoes", Color(0.18, 0.12, 0.1))
	var swim = _style.get("swimsuit")
	var swimming := swim is Color          # maillot une pièce : bras et jambes nus, la peau remplace chemise et pantalon
	var footy := _style.get("shorts") is Color     # short de foot (style `shorts` : couleur) : jambes nues, short sur le haut de la cuisse, chaussettes montantes
	var limb := skin if (swimming or footy) else trousers
	var ll := _leg(_hips, Vector3(-0.15, 0.0, 0), limb, shoes, skin if swimming else (trousers.darkened(0.2) if not footy else (_style.get("socks", hat) as Color)))
	var lr := _leg(_hips, Vector3(0.15, 0.0, 0), limb, shoes, skin if swimming else (trousers.darkened(0.2) if not footy else (_style.get("socks", hat) as Color)))
	_leg_l = ll[0]
	_knee_l = ll[1]
	_ankle_l = ll[2]
	_leg_r = lr[0]
	_knee_r = lr[1]
	_ankle_r = lr[2]
	# Tronc, tête et bras pivotent ensemble (penché en course).
	_torso = Node3D.new()
	_torso.name = "Tronc"
	_hips.add_child(_torso)
	var body := CapsuleMesh.new()
	body.radius = 0.25
	body.height = 0.84
	body.radial_segments = _seg(10)
	body.rings = _seg(3)
	_body_sx = 0.96 if bool(_style.get("feminine", false)) else 1.14
	_body_sz = 0.74 if bool(_style.get("feminine", false)) else 0.78
	_mesh(_torso, body, skin if swimming else shirt, Vector3(0, 0.31, 0), Vector3(_body_sx, 1.0, _body_sz))
	if not swimming:
		_seat(trousers)
	var sleeve := skin if swimming else shirt
	var al := _arm(_torso, Vector3(-0.36, SHOULDER_Y - HIP_Y, 0), sleeve, skin, skin if swimming else shirt.lightened(0.25))
	var ar := _arm(_torso, Vector3(0.36, SHOULDER_Y - HIP_Y, 0), sleeve, skin, skin if swimming else shirt.lightened(0.25))
	_arm_l = al[0]
	_elbow_l = al[1]
	_arm_r = ar[0]
	_elbow_r = ar[1]
	_briefs = _d(_hips, "cyl", Vector3(0.26, 0.12, 0.21), Color(0.97, 0.97, 1.0), Vector3(0, 0.02, 0.0), Vector3.ZERO, true)
	_briefs.name = "Slip"
	_briefs.scale = Vector3(1.0, 1.0, 0.8)
	_briefs.visible = false
	_held = _make_held(held_kind)            # l'objet tenu à bout de bras (visible seulement en portage)
	_held.visible = false
	_torso.add_child(_held)
	_head = Node3D.new()
	_head.name = "Tete"
	_head.position = Vector3(0, 0.9, 0)
	_torso.add_child(_head)
	var skull := SphereMesh.new()
	skull.radius = HEAD_R
	skull.height = HEAD_R * 2.0
	skull.radial_segments = _head_seg(20)       # crâne plus rond : les pièces du visage posées dessus ne flottent plus et ne s'enfoncent plus entre deux facettes
	skull.rings = _head_seg(10)
	_mesh(_head, skull, skin, Vector3.ZERO)
	# Nez : lisse, sans contour (l'ancien contour à 6 facettes dessinait des traits noirs en travers des joues et se lisait comme un trou),
	# posé sur la surface du crâne et légèrement tombant ; matériau « peau » (bande chaude au bord de l'ombre) pour que sa moitié à l'ombre ne fasse pas un creux.
	var nose := SphereMesh.new()
	nose.radius = 0.05
	nose.height = 0.1
	nose.radial_segments = _head_seg(14)
	nose.rings = _head_seg(7)
	nose.material = _nose_mat(skin.darkened(0.03).lerp(Color(0.9, 0.5, 0.45), 0.18))
	var nmi := MeshInstance3D.new()
	nmi.name = "Nez"
	nmi.mesh = nose
	nmi.position = on_head(0.0, -0.012, -0.012)
	nmi.rotation.x = -0.18
	nmi.scale = Vector3(0.8, 0.92, 1.2)
	_head.add_child(nmi)
	_face(skin)
	_headgear(str(_style.get("headgear", "beret")), hat)
	if swimming:
		_swimsuit(swim, skin)
	else:
		_dress(shirt, trousers)
	if _style.get("plaid") is Color:
		_plaidify(shirt, _style.plaid)
	if bool(_style.get("feminine", false)):
		_feminine(shirt, skin)
	_face_shadows_off()
	_last_pos = global_position if is_inside_tree() else Vector3.ZERO


## Les pièces de la tête (visage, cheveux, couvre-chef) ne projettent pas d'ombre : en gros plan, l'ombre du béret ou de la calotte
## tombait en dents de scie sur le front. Seul le crâne garde la sienne (l'ombre portée du personnage au sol ne change pas).
func _face_shadows_off() -> void:
	for c in _head.find_children("*", "MeshInstance3D", true, false):
		if (c as MeshInstance3D).mesh is SphereMesh and ((c as MeshInstance3D).mesh as SphereMesh).radius == HEAD_R and c.get_parent() == _head:
			continue
		(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Visage : yeux (blanc + pupille), sourcils, bouche, oreilles, cheveux, moustache, barbe, lunettes.
func _face(skin: Color) -> void:
	var hair: Color = _style.get("hair", Color(0.32, 0.22, 0.14))
	var hs: String = str(_style.get("hair_style", "short"))
	var iris: Color = _style.get("eyes", Color(0.36, 0.25, 0.15))
	_mouth_open = _fd("box", Vector3(0.06, 0.03, 0.012), Color(0.3, 0.05, 0.09), 0.0, -0.09, 0.009)
	_mouth_open.visible = false
	_teeth = _fd("box", Vector3(0.056, 0.011, 0.012), Color(0.98, 0.98, 0.94), 0.0, -0.078, 0.011)
	_teeth.visible = false
	for sx in [-1.0, 1.0]:
		# Œil : blanc, iris coloré, pupille, et un reflet blanc décalé vers le haut et l'extérieur (le regard paraît vivant).
		# Tous suivent le clignement (`_eyes`). Posés sur le crâne : le blanc ne dépasse que de 7 mm, l'iris et la pupille s'empilent devant.
		_eyes.append(_fd("sphere", Vector3(0.036, 0.04, 0.02), Color(0.97, 0.97, 0.95), sx * 0.075, 0.035, -0.013, 0.0, 0.5))
		_eyes.append(_fd("sphere", Vector3(0.022, 0.024, 0.01), iris, sx * 0.075, 0.034, -0.001, 0.0, 0.5))
		_eyes.append(_fd("sphere", Vector3(0.011, 0.012, 0.008), Color(0.08, 0.07, 0.08), sx * 0.075, 0.034, 0.004, 0.0, 0.5))
		_eyes.append(_fd("sphere", Vector3(0.0055, 0.0055, 0.004), Color(1.0, 1.0, 0.98), sx * 0.082, 0.043, 0.008, 0.0, 0.5))
		# Joues : touche rosée, aplatie contre la joue (elle épouse la courbe au lieu de dépasser vers l'oreille).
		_fd("sphere", Vector3(0.042, 0.026, 0.012), skin.lerp(Color(0.92, 0.45, 0.42), 0.32), sx * 0.112, -0.035, -0.009)
		var brow := _fd("box", Vector3(0.08, 0.016, 0.012), hair.darkened(0.15), sx * 0.075, 0.095, 0.004, sx * -0.12)        # sourcil
		brow.set_meta("sx", sx)
		brow.set_meta("q", brow.quaternion)
		brow.set_meta("p", brow.position)
		_brows.append(brow)
		_d(_head, "sphere", Vector3(0.035, 0.05, 0.02), skin.darkened(0.06), Vector3(sx * 0.195, 0.0, 0.0))          # oreille
	if not _style.has("lips"):
		_mouth_parts.append(_fd("box", Vector3(0.07, 0.014, 0.012), Color(0.62, 0.3, 0.3), 0.0, -0.085, 0.003))                            # bouche
		_mouth_parts.append(_fd("sphere", Vector3(0.028, 0.011, 0.01), skin.lerp(Color(0.75, 0.38, 0.36), 0.45), 0.0, -0.1, 0.0))        # lèvre inférieure
	if hs != "bald":
		# Calotte de cheveux : une demi-sphère concentrique au crâne, de même découpe, basculée vers l'arrière (front dégagé,
		# nuque couverte). L'ancienne sphère décalée coupait le front en dents de scie.
		var cal := SphereMesh.new()
		cal.radius = HEAD_R + 0.014
		cal.height = HEAD_R + 0.014
		cal.is_hemisphere = true
		cal.radial_segments = _head_seg(24)
		cal.rings = _head_seg(8)
		var cmi := _mesh(_head, cal, hair, Vector3.ZERO, Vector3.ONE, true)      # 14 mm au-dessus du crâne : aucune facette de peau ne perce, et le contour dessine la ligne des cheveux
		cmi.name = "Cheveux"
		cmi.rotation.x = 0.62
		detail_parts += 1
		if hs == "bun":
			_d(_head, "sphere", Vector3(0.09, 0.09, 0.09), hair, Vector3(0, 0.2, 0.1))
		elif hs == "long":
			_d(_head, "box", Vector3(0.36, 0.34, 0.07), hair, Vector3(0, -0.1, 0.17))
	var mo = _style.get("moustache")
	if mo is Color:
		for sx in [-1.0, 1.0]:
			_fd("sphere", Vector3(0.05, 0.022, 0.02), mo, sx * 0.04, -0.06, -0.006, sx * -0.35)
	var beard = _style.get("beard")
	if beard is Color:
		_d(_head, "sphere", Vector3(0.125, 0.085, 0.11), beard, Vector3(0, -0.16, -0.08))      # barbe sous la lèvre inférieure, du menton aux mâchoires : la bouche reste visible (l'ancienne boule couvrait la bouche et se lisait comme une bouche grande ouverte)
	if bool(_style.get("glasses", false)):
		for sx in [-1.0, 1.0]:
			_d(_head, "torus", Vector3(0.034, 0.05, 0.0), Color(0.15, 0.13, 0.12), Vector3(sx * 0.075, 0.035, -0.2), Vector3(PI / 2, 0, 0))
		_d(_head, "box", Vector3(0.04, 0.01, 0.01), Color(0.15, 0.13, 0.12), Vector3(0, 0.04, -0.2))
		for sx in [-1.0, 1.0]:      # branches jusqu'aux oreilles : les lunettes tiennent sur la tête au lieu de flotter devant
			_d(_head, "box", Vector3(0.01, 0.01, 0.186), Color(0.15, 0.13, 0.12), Vector3(sx * 0.166, 0.04, -0.115), Vector3(0, sx * 0.415, 0))   # du bord du verre à l'oreille, le long de la tempe (elles passaient dans la tête)


## Couvre-chef : béret (par défaut, signe distinctif des Normands), casquette (visière devant ou derrière), casque audio,
## foulard noué, chapeau de paille, képi de gendarme.
func _headgear(kind: String, color: Color) -> void:
	match kind:
		"none":
			pass
		"cap", "cap_back":
			_d(_head, "sphere", Vector3(0.215, 0.14, 0.215), color, Vector3(0, 0.1, 0.0), Vector3.ZERO, true)
			var vz := -0.2 if kind == "cap" else 0.2
			_d(_head, "box", Vector3(0.2, 0.025, 0.14), color.darkened(0.1), Vector3(0, 0.095, vz), Vector3(0.1 if kind == "cap" else -0.1, 0, 0), true)
		"headphones":
			# Arceau : un demi-cercle de segments au-dessus du crâne, d'une oreille à l'autre (l'ancien tore complet passait devant le visage).
			for k in 9:
				var a := PI * (float(k) + 0.5) / 9.0
				_d(_head, "box", Vector3(0.082, 0.025, 0.05), Color(0.15, 0.15, 0.18), Vector3(cos(a) * 0.222, sin(a) * 0.222 + 0.0, 0.0), Vector3(0, 0, a - PI / 2), true)
			for sx in [-1.0, 1.0]:
				_d(_head, "cyl", Vector3(0.08, 0.05, 0.08), color, Vector3(sx * 0.21, 0.0, 0.0), Vector3(0, 0, PI / 2), true)
		"scarf":
			_d(_head, "sphere", Vector3(0.215, 0.15, 0.215), color, Vector3(0, 0.1, 0.02), Vector3.ZERO, true)
			_d(_head, "sphere", Vector3(0.07, 0.06, 0.07), color, Vector3(0, 0.04, 0.2), Vector3.ZERO, true)
		"straw":
			_d(_head, "cyl", Vector3(0.36, 0.025, 0.36), Color(0.88, 0.76, 0.4), Vector3(0, 0.15, 0.0), Vector3.ZERO, true)
			_d(_head, "cyl", Vector3(0.18, 0.13, 0.2), Color(0.9, 0.78, 0.42), Vector3(0, 0.22, 0.0), Vector3.ZERO, true)
			_d(_head, "cyl", Vector3(0.205, 0.03, 0.205), color, Vector3(0, 0.18, 0.0))
		"souwester":
			# Suroît de marin : calotte ronde, large rebord qui retombe derrière la nuque, jugulaire.
			_d(_head, "sphere", Vector3(0.23, 0.17, 0.235), color, Vector3(0, 0.1, 0.0), Vector3.ZERO, true)
			_d(_head, "box", Vector3(0.34, 0.025, 0.12), color.darkened(0.06), Vector3(0, 0.07, -0.2), Vector3(0.18, 0, 0), true)
			_d(_head, "box", Vector3(0.38, 0.12, 0.03), color.darkened(0.08), Vector3(0, 0.0, 0.2), Vector3(-0.25, 0, 0), true)
			_d(_head, "box", Vector3(0.02, 0.2, 0.02), color.darkened(0.3), Vector3(0.17, -0.1, -0.04))
		"toque":
			# Toque blanche de boulanger : bandeau droit et dessus bouffant.
			_d(_head, "cyl", Vector3(0.21, 0.1, 0.21), color, Vector3(0, 0.17, 0.0), Vector3.ZERO, true)
			_d(_head, "sphere", Vector3(0.25, 0.13, 0.25), color.lightened(0.05), Vector3(0, 0.27, 0.0), Vector3.ZERO, true)
		"kepi":
			_d(_head, "cyl", Vector3(0.2, 0.12, 0.21), color, Vector3(0, 0.2, 0.0), Vector3.ZERO, true)
			_d(_head, "cyl", Vector3(0.25, 0.03, 0.25), color.darkened(0.1), Vector3(0, 0.27, 0.0), Vector3.ZERO, true)
			_d(_head, "box", Vector3(0.2, 0.02, 0.1), Color(0.1, 0.1, 0.12), Vector3(0, 0.165, -0.2), Vector3(0.12, 0, 0))
			_d(_head, "sphere", Vector3(0.03, 0.03, 0.01), Color(0.95, 0.8, 0.25), Vector3(0, 0.21, -0.21))
		_:
			# Béret : un dôme aplati qui coiffe le crâne (l'ancien disque plat flottait au-dessus de la tête), légèrement de travers.
			var bd := _d(_head, "sphere", Vector3(0.238, 0.115, 0.238), color, Vector3(0.025, 0.145, 0.0), Vector3.ZERO, true)
			bd.rotation.z = -0.12
			_d(_head, "sphere", Vector3(0.02, 0.02, 0.02), color.darkened(0.25), Vector3(0.03, 0.262, 0.0))   # la queue du béret


## Surface du tronc : z du devant (négatif) au point (x, y) du repère du tronc, 0 hors du corps. Capsule de rayon 0,25 et de hauteur 0,84 centrée à 0,31.
func body_z(x: float, y: float) -> float:
	var d := maxf(absf(y - 0.31) - 0.17, 0.0)
	var r2 := 0.0625 - d * d - (x / _body_sx) * (x / _body_sx)
	return -_body_sz * sqrt(maxf(r2, 0.0))


## Demi-largeur du tronc à la hauteur y.
func body_half_width(y: float) -> float:
	var d := maxf(absf(y - 0.31) - 0.17, 0.0)
	return _body_sx * sqrt(maxf(0.0625 - d * d, 0.0))


## Ventre de Gégé (style `tshirt`) : ellipsoïde de rayons (0,29 ; 0,27 ; 0,27) centré en (0 ; 0,09 ; -0,11), couleur peau.
const BELLY_C := Vector3(0.0, 0.09, -0.11)
const BELLY_R := Vector3(0.29, 0.27, 0.27)


## z du devant du ventre en (x, y) ; +INF hors de l'ellipsoïde.
static func belly_z(x: float, y: float) -> float:
	var t := 1.0 - pow((x - BELLY_C.x) / BELLY_R.x, 2.0) - pow((y - BELLY_C.y) / BELLY_R.y, 2.0)
	if t <= 0.0:
		return INF
	return BELLY_C.z - BELLY_R.z * sqrt(t)


## Coque qui fait le tour du corps (devant : tronc + ventre via `z_fn`, côtés et dos : tronc), de y0 à y1, à `out` mètres de la peau.
## `gap` > 0 : coque ouverte devant, sur une largeur de ±gap (la veste ouverte, qui laisse voir le T-shirt dessous).
## Ordre des couches (de l'intérieur) : corps, T-shirt (0,018), veste ouverte (0,034).
func _wrap_shell(z_fn: Callable, y0: float, y1: float, mat: Material, out: float, gap: float, shell_name: String) -> void:
	var na := _seg(32)
	var ny := _seg(8)
	var pts := []
	for j in ny + 1:
		var y := lerpf(y0, y1, float(j) / float(ny))
		var xb: float = BELLY_R.x * sqrt(maxf(1.0 - pow((y - BELLY_C.y) / BELLY_R.y, 2.0), 0.0))
		var hwy: float = maxf(maxf(0.15, xb), body_half_width(y)) + out
		var ga := asin(clampf(gap / hwy, 0.0, 0.99)) if gap > 0.0 else 0.0
		var row := []
		for i in na + 1:
			var a := PI + ga + (TAU - 2.0 * ga) * float(i) / float(na)       # de l'arête gauche de l'ouverture à l'arête droite, par le dos
			var x := hwy * sin(a)
			var z: float
			if cos(a) < 0.0:
				z = float(z_fn.call(clampf(x, -hwy, hwy), y)) - out
			else:
				z = -body_z(clampf(x, -hwy, hwy), y) + out
			row.append(Vector3(x, y, z))
		pts.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ny:
		for i in na:
			var v00: Vector3 = pts[j][i]
			var v10: Vector3 = pts[j][i + 1]
			var v01: Vector3 = pts[j + 1][i]
			var v11: Vector3 = pts[j + 1][i + 1]
			for v in [v00, v01, v10, v10, v01, v11]:
				st.set_normal(Vector3(v.x, 0.0, v.z).normalized())
				st.add_vertex(v)
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = shell_name
	mi.mesh = mesh
	_torso.add_child(mi)
	detail_parts += 1


## Pièce de tissu qui épouse le devant du corps : une peau mince tendue sur la surface `z_fn(x, y)` (le tronc, ou le tronc et le ventre),
## à `out` mètres au-dessus, bordée d'un liseré sombre (le contour inversé ne marche pas sur une surface ouverte).
## `hw_fn(y)` donne la demi-largeur à la hauteur y ; la pièce va de y0 (bas) à y1 (haut). Renvoie le nœud de la pièce.
func _front_patch(z_fn: Callable, y0: float, y1: float, hw_fn: Callable, out: float, color: Color) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Pan"
	_torso.add_child(holder)
	for pass_i in 2:
		var border := pass_i == 0
		var grow := 0.007 if border else 0.0
		var o := out - 0.005 if border else out
		var col := Color(0.12, 0.09, 0.08) if border else color
		var nx := _seg(8)
		var ny := _seg(14)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts := []
		var nrm := []
		for j in ny + 1:
			var y := lerpf(y1 + grow, y0 - grow, float(j) / float(ny))
			var hw: float = float(hw_fn.call(clampf(y, y0, y1))) + grow
			var row := []
			var nrow := []
			for i in nx + 1:
				var x := lerpf(-hw, hw, float(i) / float(nx))
				var f: float = float(z_fn.call(x, y))
				var fx: float = (float(z_fn.call(x + 0.004, y)) - float(z_fn.call(x - 0.004, y))) / 0.008
				var fy: float = (float(z_fn.call(x, y + 0.004)) - float(z_fn.call(x, y - 0.004))) / 0.008
				row.append(Vector3(x, y, f - o))
				nrow.append(Vector3(fx, fy, -1.0).normalized())
			pts.append(row)
			nrm.append(nrow)
		for j in ny:
			for i in nx:
				var q := [pts[j][i], pts[j][i + 1], pts[j + 1][i], pts[j + 1][i + 1]]
				var n := [nrm[j][i], nrm[j][i + 1], nrm[j + 1][i], nrm[j + 1][i + 1]]
				for tri in [[1, 0, 2], [1, 2, 3]]:
					var a: Vector3 = q[tri[0]]
					var b: Vector3 = q[tri[1]]
					var c: Vector3 = q[tri[2]]
					var order: Array = tri
					if (c - a).cross(b - a).dot(Vector3(0, 0, -1)) < 0.0:       # face avant = sens horaire vu du devant (-Z)
						order = [tri[0], tri[2], tri[1]]
					for k in order:
						st.set_normal(n[k])
						st.add_vertex(q[k])
		var mesh := st.commit()
		mesh.surface_set_material(0, _mat(col, false))
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		holder.add_child(mi)
	detail_parts += 1
	return holder


## Pièce posée sur le devant du corps en (x, y), à `out` au-dessus de la surface `z_fn`, orientée selon la normale (poche, bout de foulard, bouton).
func _on_front(kind: String, size: Vector3, color: Color, x: float, y: float, out: float, z_fn: Callable, tilt := 0.0) -> MeshInstance3D:
	var f: float = float(z_fn.call(x, y))
	var fx: float = (float(z_fn.call(x + 0.004, y)) - float(z_fn.call(x - 0.004, y))) / 0.008
	var fy: float = (float(z_fn.call(x, y + 0.004)) - float(z_fn.call(x, y - 0.004))) / 0.008
	var n := Vector3(fx, fy, -1.0).normalized()
	var mi := _d(_torso, kind, size, color, Vector3(x, y, f) + n * out)
	mi.quaternion = Basis.looking_at(n, Vector3.UP).get_rotation_quaternion() * Quaternion(Vector3.BACK, tilt)
	return mi


## Vêtements : col, boutons, poches, ceinture à boucle, gilet, tablier, foulard.
func _dress(shirt: Color, trousers: Color) -> void:
	var belt: Color = _style.get("belt", Color(0.22, 0.15, 0.1))
	# Haut court (silhouette féminine) : le ventre est nu jusqu'à 0,2 m ; ni ceinture de veste, ni poches, ni bouton du bas
	# (ils flottaient sur la peau). La jupe porte sa propre ceinture.
	var crop := bool(_style.get("feminine", false)) and bool(_style.get("crop", true))
	var covered := _style.get("tshirt") is Color or _style.get("apron") is Color      # tablier ou T-shirt par-dessus : boutons et poches de la chemise resteraient dessous et percent le tissu
	if not crop:
		_d(_torso, "cyl", Vector3(0.26, 0.07, 0.205), belt, Vector3(0, 0.03, 0.0), Vector3.ZERO, true).scale = Vector3(1.0, 1.0, 0.8)
		if not covered:
			_d(_torso, "box", Vector3(0.07, 0.06, 0.02), Color(0.88, 0.78, 0.35), Vector3(0, 0.03, -0.2))
	_d(_torso, "box", Vector3(0.24, 0.04, 0.1), shirt.lightened(0.3), Vector3(0, 0.69, -0.1), Vector3(0.35, 0, 0))   # col : posé sur le haut du torse, sous le menton (il traversait le menton)
	for k in 3:
		if not (crop and k == 0) and not covered:
			_d(_torso, "sphere", Vector3(0.018, 0.018, 0.012), shirt.darkened(0.45), Vector3(0, 0.15 + k * 0.17, -0.195))
	for sx in [-1.0, 1.0]:
		if not crop and not covered:
			_d(_torso, "box", Vector3(0.11, 0.1, 0.02), shirt.darkened(0.12), Vector3(sx * 0.12, 0.2, -0.19))
	var tsh = _style.get("tshirt")
	if tsh is Color:
		# Veste ouverte sur un T-shirt trop court, et un gros ventre : le ventre est une bosse unique (ellipsoïde peau) qui se fond dans le torse ;
		# le T-shirt est une peau tendue sur le torse ET sur le ventre (z = le plus avancé des deux), qui s'arrête net à mi-ventre.
		var skin_c: Color = _style.get("skin", SKIN)
		var belly := SphereMesh.new()
		belly.radius = 1.0
		belly.height = 2.0
		belly.radial_segments = _seg(14)
		belly.rings = _seg(8)
		var bmi := _mesh(_torso, belly, skin_c, BELLY_C, BELLY_R, true)
		bmi.name = "Ventre"
		detail_parts += 1
		var zf := func(x: float, y: float) -> float: return minf(body_z(x, y), belly_z(x, y))
		var hw := func(y: float) -> float:
			var xb: float = BELLY_R.x * sqrt(maxf(1.0 - pow((y - BELLY_C.y) / BELLY_R.y, 2.0), 0.0))
			return minf(maxf(0.15, 0.9999 * xb), 1.02 * body_half_width(y)) if y >= 0.3 else maxf(0.15, 0.9999 * xb)
		_front_patch(zf, 0.15, 0.68, hw, 0.018, tsh)
		_wrap_shell(zf, 0.15, 0.6, _mat(tsh, true), 0.018, 0.0, "TshirtTour")
		var plaid_c = _style.get("plaid")
		var jmat: Material = _plaid_mat(shirt, plaid_c) if plaid_c is Color else _mat(shirt, true)
		_wrap_shell(zf, 0.13, 0.64, jmat, 0.034, 0.11, "VesteOuverte")      # dernière couche : la veste, ouverte devant sur le T-shirt
		var nav_z: float = belly_z(0.0, 0.0)
		_d(_torso, "sphere", Vector3(0.014, 0.018, 0.01), skin_c.darkened(0.35), Vector3(0, 0.0, nav_z - 0.003))          # nombril
		for sx in [-1.0, 1.0]:      # quelques poils, en touches sombres
			_d(_torso, "box", Vector3(0.012, 0.03, 0.006), _style.get("hair", Color(0.4, 0.3, 0.2)).darkened(0.2), Vector3(sx * 0.035, -0.06, belly_z(sx * 0.035, -0.06) - 0.003), Vector3(0, 0, sx * 0.4))
	var vest = _style.get("vest")
	if vest is Color:
		# Gilet sans manches : une coque autour du tronc, ouverte devant en V sur la chemise.
		var shell := CapsuleMesh.new()
		shell.radius = 0.262
		shell.height = 0.864
		shell.radial_segments = _seg(10)
		shell.rings = _seg(3)
		_mesh(_torso, shell, vest, Vector3(0, 0.31, 0), Vector3(_body_sx * 0.25 / 0.262 * 1.04, 1.0, _body_sz * 0.25 / 0.262 * 1.05))      # le tronc entier, 1 cm au-dessus (l'ancienne coque, presque une boule, ne dépassait du tronc qu'à la taille)
		detail_parts += 1
		# Ouverture en V sur la chemise, posée sur la coque (l'ancienne bande plate et claire se lisait comme une cravate).
		var kx := _body_sx * 0.25 / 0.262 * 1.04
		var kz := _body_sz * 0.25 / 0.262 * 1.05
		var zv := func(x: float, y: float) -> float:
			var dv := maxf(absf(y - 0.31) - 0.17, 0.0)
			return -kz * sqrt(maxf(0.262 * 0.262 - dv * dv - (x / kx) * (x / kx), 0.0))
		_front_patch(zv, 0.06, 0.62, func(y: float) -> float: return lerpf(0.022, 0.1, clampf((y - 0.06) / 0.56, 0.0, 1.0)), 0.004, shirt)
		for sx in [-1.0, 1.0]:
			_d(_torso, "box", Vector3(0.09, 0.14, 0.03), vest.darkened(0.2), Vector3(sx * 0.13, 0.1, -0.2))
	var apron = _style.get("apron")
	if apron is Color:
		# Tablier : une peau tendue sur le devant du tronc (bavette étroite, jupon qui s'évase à la taille), bretelles et poche posées sur la même surface.
		var zb := func(x: float, y: float) -> float: return minf(body_z(x, y), seat_z(x, y))      # le jupon passe par-dessus le fond de pantalon
		var hwa := func(y: float) -> float:
			var target := lerpf(0.23, 0.115, clampf((y - 0.34) / 0.14, 0.0, 1.0))
			return minf(target, 0.9 * body_half_width(y))
		_front_patch(zb, -0.04, 0.6, hwa, 0.018, apron)
		_on_front("box", Vector3(0.12, 0.07, 0.012), apron.darkened(0.1), 0.0, 0.08, 0.024, zb)      # poche
		for sx in [-1.0, 1.0]:      # bretelles : de la bavette aux épaules, le long du corps
			_on_front("box", Vector3(0.035, 0.14, 0.01), apron.darkened(0.15), sx * 0.095, 0.66, 0.016, zb, sx * -0.2)
	var sc = _style.get("scarf")
	if sc is Color:
		_d(_torso, "torus", Vector3(0.1, 0.17, 0.0), sc, Vector3(0, 0.69, 0.0), Vector3.ZERO, true)      # autour du cou, sous le menton (le tore coupait la tête)
		_on_front("box", Vector3(0.07, 0.2, 0.018), sc, 0.09, 0.52, 0.03, func(x: float, y: float) -> float: return body_z(x, y))     # bout qui pend, plaqué contre la poitrine (par-dessus le tablier)


## Silhouette féminine, dessin de dessin animé : taille fine, buste et hanches marqués, haut court (ventre nu), mini-jupe, cheveux longs, lèvres rouges, cils,
## boucles d'oreilles, lunettes de soleil rondes (`sunglasses`) et loupe d'enquêtrice (`loupe`). Style : `skirt` (couleur), `lips`, `sunglasses`, `loupe`, `crop`.
func _feminine(shirt: Color, skin: Color) -> void:
	for lg in [_leg_l, _leg_r]:
		lg.scale = Vector3(0.78, 1.0, 0.78)                                                       # jambes plus fines
	for am in [_arm_l, _arm_r]:
		am.scale = Vector3(0.82, 1.0, 0.82)
	for sx in [-1.0, 1.0]:
		_d(_torso, "sphere", Vector3(0.105, 0.1, 0.1), shirt, Vector3(sx * 0.1, 0.52, -0.165))          # buste
	if bool(_style.get("crop", true)):
		# Ventre nu sous le haut court : à peine plus large que le tronc (0,24 m × 0,185 m), resserré à la taille, pour ne pas déborder du haut.
		_d(_torso, "cyl", Vector3(0.25, 0.17, 0.236), skin, Vector3(0, 0.12, 0.0)).scale = Vector3(1.0, 1.0, 0.82)
		_d(_torso, "cyl", Vector3(0.258, 0.03, 0.258), shirt.darkened(0.08), Vector3(0, 0.215, 0.0)).scale = Vector3(1.0, 1.0, 0.8)   # ourlet du haut
		_d(_torso, "sphere", Vector3(0.016, 0.016, 0.012), skin.darkened(0.25), Vector3(0, 0.12, -0.2))                   # nombril
	var sk = _style.get("skirt")
	if sk is Color:
		var jupe := _d(_hips, "cyl", Vector3(0.21, 0.26, 0.37), sk, Vector3(0, -0.07, 0.0), Vector3.ZERO, true)
		jupe.scale = Vector3(1.0, 1.0, 0.85)
		if str(_style.get("skirt_pattern", "")) == "leopard":
			(jupe.mesh as PrimitiveMesh).material = _leopard_mat(sk)
		_d(_hips, "cyl", Vector3(0.215, 0.035, 0.215), sk.darkened(0.25), Vector3(0, 0.06, 0.0)).scale = Vector3(1.0, 1.0, 0.85)       # ceinture de la jupe
	if _style.has("lips"):
		_fd("box", Vector3(0.085, 0.022, 0.014), _style.lips, 0.0, -0.085, 0.004)
	for sx in [-1.0, 1.0]:
		_fd("box", Vector3(0.07, 0.012, 0.012), Color(0.08, 0.06, 0.07), sx * 0.078, 0.072, 0.004, sx * -0.3)      # cils
		_d(_head, "sphere", Vector3(0.022, 0.022, 0.02), Color(0.95, 0.78, 0.25), Vector3(sx * 0.2, -0.07, 0.0))                              # boucles d'oreilles
	if bool(_style.get("sunglasses", false)):
		_shades = Node3D.new()
		_head.add_child(_shades)
		for sx in [-1.0, 1.0]:
			_d(_shades, "sphere", Vector3(0.058, 0.05, 0.02), Color(0.06, 0.06, 0.1), Vector3(sx * 0.078, 0.035, -0.196), Vector3.ZERO, true)
		_d(_shades, "box", Vector3(0.05, 0.012, 0.012), Color(0.06, 0.06, 0.1), Vector3(0, 0.045, -0.2))
		for sx in [-1.0, 1.0]:
			_d(_shades, "box", Vector3(0.012, 0.012, 0.186), Color(0.06, 0.06, 0.1), Vector3(sx * 0.168, 0.045, -0.115), Vector3(0, sx * 0.415, 0))
	if bool(_style.get("stamp", false)):
		_stamp = Node3D.new()
		_stamp.visible = false
		_elbow_r.add_child(_stamp)
		_stamp.position = Vector3(0, -FOREARM - 0.06, 0)
		_d(_stamp, "cyl", Vector3(0.035, 0.16, 0.035), Color(0.42, 0.24, 0.12), Vector3(0, 0, 0.02), Vector3(PI / 2, 0, 0))   # manche en bois, dans le poing
		_d(_stamp, "box", Vector3(0.16, 0.1, 0.05), Color(0.7, 0.15, 0.16), Vector3(0, 0, 0.12))            # semelle à encre rouge, vers le bas quand l'avant-bras est à l'horizontale
		_carnet = Node3D.new()
		_carnet.visible = false
		_elbow_l.add_child(_carnet)
		_carnet.position = Vector3(0, -FOREARM - 0.1, 0.07)
		_d(_carnet, "box", Vector3(0.26, 0.34, 0.025), Color(0.96, 0.93, 0.82), Vector3(0, -0.1, 0))          # carnet ouvert, à plat sur la main
		_d(_carnet, "box", Vector3(0.012, 0.345, 0.035), Color(0.36, 0.17, 0.13), Vector3(0, -0.1, 0))        # reliure au milieu
	if bool(_style.get("loupe", false)):
		_loupe = Node3D.new()
		_loupe.visible = false
		_elbow_r.add_child(_loupe)
		_loupe.position = Vector3(0, -FOREARM - 0.14, -0.04)
		_d(_loupe, "torus", Vector3(0.1, 0.135, 0.0), Color(0.75, 0.62, 0.2), Vector3(0, 0.12, 0), Vector3(PI / 2, 0, 0), true)
		_d(_loupe, "cyl", Vector3(0.1, 0.012, 0.1), Color(0.75, 0.9, 1.0), Vector3(0, 0.12, 0), Vector3.ZERO)
		_d(_loupe, "cyl", Vector3(0.018, 0.16, 0.018), Color(0.3, 0.2, 0.12), Vector3(0, -0.04, 0))


## Pied nu dans une tong : semelle fine de la couleur `shoe`, bride en V, ongles vernis (rouge).
func _tongs(ankle: Node3D, strap: Color) -> void:
	var skin: Color = _style.get("skin", SKIN)
	_d(ankle, "sphere", Vector3(0.11, 0.075, 0.2), skin, Vector3(0, 0.0, -0.07), Vector3.ZERO, true)
	_d(ankle, "box", Vector3(0.22, 0.035, 0.46), strap, Vector3(0, -0.08, -0.08), Vector3.ZERO, true)
	for sx in [-1.0, 1.0]:
		_d(ankle, "box", Vector3(0.02, 0.02, 0.16), strap.darkened(0.2), Vector3(sx * 0.06, -0.02, -0.15), Vector3(0.35, sx * 0.5, 0))
	_d(ankle, "box", Vector3(0.12, 0.02, 0.02), Color(0.85, 0.15, 0.2), Vector3(0, -0.035, -0.255))


## Maillot de bain une pièce rétro (mamies du calendrier, mission 18) : coque qui couvre le tronc jusqu'à la poitrine, bretelles larges,
## petite jupette froncée, motif (`swim_pattern` : "pois", "rayures", "fleurs"), bonnet de bain (`swim_cap` : couleur, ou "noel"),
## capeline (`capeline` : couleur), collier de perles (`pearls`), lunettes de soleil papillon (`sunglasses`), bouée canard (`ring`).
## Tout reste stylisé et bon enfant : coupe couvrante, silhouette ronde de mamie, couleurs de carte postale.
func _swimsuit(col: Color, skin: Color) -> void:
	var cow := str(_style.get("swim_pattern", "")) == "vache"
	if cow:
		col = Color(0.97, 0.96, 0.93)          # maillot « vache normande » : fond blanc, taches noires
	var shell := CapsuleMesh.new()
	shell.radius = 0.262
	shell.height = 0.7
	shell.radial_segments = _seg(12)
	shell.rings = _seg(3)
	_mesh(_torso, shell, col, Vector3(0, 0.22, 0), Vector3(1.12, 1.0, 0.8))
	detail_parts += 1
	_d(_torso, "sphere", Vector3(0.24, 0.05, 0.17), col.darkened(0.12), Vector3(0, 0.555, -0.01), Vector3.ZERO, true)        # bord du décolleté (ourlet)
	for sx in [-1.0, 1.0]:
		_d(_torso, "box", Vector3(0.075, 0.24, 0.05), col.darkened(0.08), Vector3(sx * 0.19, 0.64, -0.02), Vector3(0, 0, sx * 0.16), true)   # bretelles larges
	# Bas du maillot sur le bassin et jupette froncée, plus claire.
	_d(_hips, "cyl", Vector3(0.275, 0.17, 0.25), col, Vector3(0, 0.02, 0.0), Vector3.ZERO, true).scale = Vector3(1.0, 1.0, 0.8)
	var frill := col.lightened(0.18)
	_d(_hips, "cyl", Vector3(0.28, 0.13, 0.34), frill, Vector3(0, -0.02, 0.0), Vector3.ZERO, true).scale = Vector3(1.0, 1.0, 0.82)
	for i in 10:
		var a := TAU * float(i) / 10.0
		_d(_hips, "box", Vector3(0.012, 0.11, 0.05), frill.darkened(0.15), Vector3(sin(a) * 0.3, -0.03, cos(a) * 0.25), Vector3(0, a, 0))   # plis
	match str(_style.get("swim_pattern", "")):
		"pois":
			for p in [Vector2(-0.12, 0.42), Vector2(0.1, 0.36), Vector2(-0.02, 0.24), Vector2(0.17, 0.12), Vector2(-0.16, 0.1), Vector2(0.03, 0.0), Vector2(0.12, 0.5), Vector2(-0.05, 0.5)]:
				_d(_torso, "sphere", Vector3(0.032, 0.032, 0.01), Color(0.98, 0.97, 0.93), Vector3(p.x, p.y, -0.205 - 0.03 * absf(p.x)))
			for i in 8:
				var a := TAU * float(i) / 8.0 + 0.3
				_d(_hips, "sphere", Vector3(0.03, 0.03, 0.01), Color(0.98, 0.97, 0.93), Vector3(sin(a) * 0.335, -0.05, cos(a) * 0.278), Vector3(0, a, 0))
		"rayures":
			for k in 4:
				_d(_torso, "cyl", Vector3(0.296, 0.035, 0.296), Color(0.98, 0.97, 0.93), Vector3(0, 0.02 + 0.13 * float(k), 0.0)).scale = Vector3(1.0, 1.0, 0.71)
		"vache":
			var spot := Color(0.1, 0.09, 0.1)
			for p in [Vector3(-0.12, 0.42, 0.06), Vector3(0.14, 0.2, 0.05), Vector3(-0.08, 0.05, 0.04), Vector3(0.2, 0.48, 0.035)]:
				_d(_torso, "sphere", Vector3(p.z * 1.6, p.z * 1.2, 0.012), spot, Vector3(p.x, p.y, -0.205 - 0.03 * absf(p.x)), Vector3(0, 0, p.x * 3.0))
			for p in [Vector3(-0.25, 0.3, 0.07), Vector3(0.27, 0.05, 0.06)]:      # sur les flancs
				_d(_torso, "sphere", Vector3(0.012, p.z * 1.2, p.z * 1.4), spot, Vector3(p.x * 1.18, p.y, 0.0))
			_d(_torso, "sphere", Vector3(0.1, 0.08, 0.012), spot, Vector3(0.05, 0.3, 0.208))           # dans le dos
			for a in [0.4, 2.2, 4.1]:
				_d(_hips, "sphere", Vector3(0.06, 0.04, 0.012), spot, Vector3(sin(a) * 0.335, -0.04, cos(a) * 0.278), Vector3(0, a, 0))
		"fleurs":
			for p in [Vector2(-0.12, 0.4), Vector2(0.11, 0.28), Vector2(-0.06, 0.1), Vector2(0.15, 0.48)]:
				_flower(_torso, Vector3(p.x, p.y, -0.21), Color(1.0, 0.95, 0.4), 0.045)
	var cap = _style.get("swim_cap")
	if cap is Color:
		# Bonnet de bain en caoutchouc couvert de fleurs (il cache le chignon).
		_d(_head, "sphere", Vector3(0.226, 0.2, 0.228), cap, Vector3(0, 0.055, 0.02), Vector3.ZERO, true)
		_d(_head, "box", Vector3(0.03, 0.06, 0.02), cap.darkened(0.2), Vector3(0.2, -0.06, -0.02))
		for p in [Vector3(-0.12, 0.17, -0.12), Vector3(0.1, 0.2, -0.1), Vector3(0.0, 0.24, 0.05), Vector3(-0.17, 0.08, 0.06), Vector3(0.17, 0.1, 0.05), Vector3(0.05, 0.13, 0.19)]:
			_flower(_head, p * 1.04, cap.lightened(0.55) if p.y > 0.15 else Color(1.0, 0.6, 0.75), 0.05)
	elif str(cap) == "noel":
		# Bonnet de Noël : bord blanc, cône rouge qui retombe, pompon.
		_d(_head, "torus", Vector3(0.18, 0.235, 0.0), Color(0.97, 0.97, 0.95), Vector3(0, 0.1, 0.01), Vector3.ZERO, true)
		_d(_head, "cyl", Vector3(0.03, 0.34, 0.2), Color(0.82, 0.12, 0.15), Vector3(0.06, 0.28, 0.03), Vector3(0, 0, -0.45), true)
		_d(_head, "sphere", Vector3(0.055, 0.055, 0.055), Color(0.97, 0.97, 0.95), Vector3(0.15, 0.42, 0.03), Vector3.ZERO, true)
	var hatc = _style.get("capeline")
	if hatc is Color:
		# Capeline de plage : très large bord souple, ruban et fleur.
		_d(_head, "cyl", Vector3(0.48, 0.022, 0.48), hatc, Vector3(0, 0.14, 0.0), Vector3(0.12, 0, 0.05), true)
		_d(_head, "sphere", Vector3(0.2, 0.13, 0.2), hatc, Vector3(0, 0.17, 0.02), Vector3.ZERO, true)
		_d(_head, "cyl", Vector3(0.205, 0.04, 0.205), Color(0.9, 0.25, 0.4), Vector3(0, 0.18, 0.02))
		_flower(_head, Vector3(0.16, 0.2, -0.12), Color(1.0, 0.4, 0.55), 0.06)
	if bool(_style.get("pearls", false)):
		_d(_torso, "torus", Vector3(0.13, 0.15, 0.0), Color(0.96, 0.94, 0.88), Vector3(0, 0.7, -0.02), Vector3(0.35, 0, 0), true)
	if bool(_style.get("sunglasses", false)):
		# Lunettes papillon (œil de chat), monture colorée, branches jusqu'aux oreilles.
		var fr := Color(0.92, 0.3, 0.55)
		for sx in [-1.0, 1.0]:
			_d(_head, "sphere", Vector3(0.06, 0.042, 0.02), Color(0.08, 0.08, 0.14), Vector3(sx * 0.078, 0.038, -0.205), Vector3(0, 0, sx * 0.25), true)
			_d(_head, "box", Vector3(0.04, 0.02, 0.012), fr, Vector3(sx * 0.13, 0.07, -0.2), Vector3(0, 0, sx * -0.5))
			_d(_head, "box", Vector3(0.01, 0.01, 0.186), fr, Vector3(sx * 0.168, 0.045, -0.115), Vector3(0, sx * 0.415, 0))
		_d(_head, "box", Vector3(0.05, 0.012, 0.012), fr, Vector3(0, 0.045, -0.212))
	var ring = _style.get("ring")
	if ring is Color:
		# Bouée canard à la taille : un gros boudin jaune, tête et bec devant.
		_d(_hips, "torus", Vector3(0.27, 0.46, 0.0), ring, Vector3(0, 0.12, 0.0), Vector3.ZERO, true)
		_d(_hips, "sphere", Vector3(0.12, 0.12, 0.12), ring, Vector3(0, 0.32, -0.42), Vector3.ZERO, true)
		_d(_hips, "sphere", Vector3(0.07, 0.03, 0.08), Color(0.98, 0.55, 0.1), Vector3(0, 0.3, -0.54), Vector3.ZERO, true)
		for sx in [-1.0, 1.0]:
			_d(_hips, "sphere", Vector3(0.018, 0.018, 0.01), Color(0.08, 0.07, 0.08), Vector3(sx * 0.05, 0.36, -0.53))
	_fd("box", Vector3(0.08, 0.02, 0.014), Color(0.85, 0.2, 0.3), 0.0, -0.085, 0.005)           # rouge à lèvres des grands jours


## Petite fleur stylisée : cinq pétales autour d'un cœur jaune, plaquée sur la surface (repère du parent).
func _flower(parent: Node3D, pos: Vector3, petal: Color, r: float) -> void:
	var nrm := pos.normalized() if pos.length() > 0.01 else Vector3(0, 0, -1)
	var basis := Basis.looking_at(nrm, Vector3.UP if absf(nrm.y) < 0.95 else Vector3.FORWARD)
	for i in 5:
		var a := TAU * float(i) / 5.0
		var off := basis * Vector3(cos(a) * r * 0.6, sin(a) * r * 0.6, 0.0)
		_d(parent, "sphere", Vector3(r * 0.5, r * 0.5, r * 0.25), petal, pos + off, basis.get_euler())
	_d(parent, "sphere", Vector3(r * 0.35, r * 0.35, r * 0.2), Color(1.0, 0.85, 0.2), pos + nrm * 0.006, basis.get_euler())


## Pose « stamp » (inspectrice du Label) : le carnet ouvert à plat dans la main gauche, la droite lève le tampon et l'abat sur la page
## toutes les 1,6 s (montée lente, frappe sèche, petit rebond). Appliquée après les gestes de parole, qu'elle remplace pour les bras.
func _apply_stamp() -> void:
	var on := mood == "stamp"
	if _stamp != null:
		_stamp.visible = on
		_carnet.visible = on
	if not on:
		return
	var ph := fmod(_t, 1.6) / 1.6
	var lift := smoothstep(0.0, 0.7, ph) if ph < 0.7 else 1.0 - smoothstep(0.7, 0.78, ph)       # 0 = sur la page, 1 = levé
	_arm_l.rotation = Vector3(0.3, 0.0, 0.42)
	_elbow_l.rotation.x = 1.25
	_arm_r.rotation = Vector3(0.45 + 0.6 * lift, 0.0, -0.6)
	_elbow_r.rotation.x = 1.15 + 0.6 * lift
	_torso.rotation.x += 0.08 * (1.0 - lift)


func _process(delta: float) -> void:
	var pos := global_position
	var measured := Vector2(pos.x - _last_pos.x, pos.z - _last_pos.z).length() / maxf(delta, 0.0001)
	_last_pos = pos
	var target_speed: float = pose_override.get("speed", minf(measured, 12.0))
	carrying = pose_override.get("carrying", carrying)
	airborne = pose_override.get("airborne", airborne)
	mood = pose_override.get("mood", mood)
	tremble = pose_override.get("tremble", tremble)
	expression = str(pose_override.get("expression", ""))
	if expression == "":
		expression = expression_manual
	if expression == "":
		expression = _auto_expression()
	var yaw := global_transform.basis.get_euler().y
	_turn_rate = lerpf(_turn_rate, wrapf(yaw - _last_yaw_body, -PI, PI) / maxf(delta, 0.0001), clampf(10.0 * delta, 0.0, 1.0))
	_last_yaw_body = yaw
	animate(delta, target_speed)
	if seated:
		_apply_seated()
	if pose != "":
		_apply_pose()


## Visage automatique d'après l'humeur : on fuit en hurlant, on se pince les fesses… sans que la mission ait à s'en occuper.
func _auto_expression() -> String:
	if mood == "panic" or (tremble > 0.5 and mood != "clench"):
		return "panique"
	if mood == "clench":
		return "degout"
	return ""


## Expression du visage : sourcils (haut/bas, inclinés), bouche ouverte ou serrée, dents. Appelée à chaque image après `animate`.
func _apply_expression() -> void:
	var up := 0.0
	var tilt := 0.0
	var open := Vector2.ZERO        # échelle de la bouche ouverte (0 : cachée)
	var teeth := false
	var shake := 0.0
	match expression:
		"joie": up = 0.016; tilt = -0.18; open = Vector2(1.55, 1.1); teeth = true
		"panique": up = 0.03; tilt = -0.3; open = Vector2(0.95, 3.4); shake = 1.0
		"haine": up = -0.016; tilt = 0.8; open = Vector2(1.3, 0.8); teeth = true; shake = 0.7
		"surprise": up = 0.035; tilt = -0.2; open = Vector2(0.7, 2.6)
		"degout": up = -0.004; tilt = 0.3; open = Vector2(1.0, 0.8)
		"grincheux": up = -0.014; tilt = 0.5; open = Vector2(0.9, 0.3)
		"dragueur": up = 0.0; tilt = -0.1; open = Vector2(1.2, 0.5); teeth = true
	for b in _brows:
		var sx: float = float(b.get_meta("sx"))
		b.position = (b.get_meta("p") as Vector3) + Vector3(0, up, 0)
		b.quaternion = (b.get_meta("q") as Quaternion) * Quaternion(Vector3.BACK, sx * tilt)
		b.scale = Vector3(1.25, 2.1, 1.0) if expression != "" else Vector3.ONE
		if expression == "dragueur":          # un sourcil levé, l'autre baissé : le clin d'œil de séducteur
			b.position += Vector3(0, 0.03 if sx < 0.0 else -0.012, 0)
	for p in _mouth_parts:
		p.visible = open == Vector2.ZERO
	if _mouth_open:
		_mouth_open.visible = open != Vector2.ZERO
		_mouth_open.scale = Vector3(open.x, maxf(open.y, 0.01), 1.0)
		if _teeth:
			_teeth.visible = teeth and open != Vector2.ZERO
			_teeth.scale = Vector3(open.x, 1.0, 1.0)
	if shake > 0.0:
		_head.rotation.z += shake * 0.07 * sin(_t * 38.0)
		_head.rotation.x += shake * 0.04 * sin(_t * 29.0 + 1.0)


## Pose assise : écrase les jambes et le bassin calculés par `animate`, avant-bras posés devant soi.
func _apply_seated() -> void:
	_hips.position.y = SHIN + 0.08
	for leg in [_leg_l, _leg_r]:
		leg.rotation.x = PI / 2.0 - 0.1
		leg.rotation.z = 0.0
	for knee in [_knee_l, _knee_r]:
		knee.rotation.x = -(PI / 2.0 - 0.1)
	for ankle in [_ankle_l, _ankle_r]:
		ankle.rotation.x = 0.0
	for arm in [_arm_l, _arm_r]:
		arm.rotation.x = 0.7
	for elbow in [_elbow_l, _elbow_r]:
		elbow.rotation.x = 0.9


## Poses de mannequin (calendrier de la mission 18). Repère du modèle : visage vers -Z, droite du personnage vers +X.
## Bras : rotation.z négative écarte le bras gauche (positive le droit) ; coude : rotation.x plie l'avant-bras vers l'avant, rotation.z le ramène vers le corps.
## Jambes : rotation.x positive avance la cuisse, genou négatif replie le tibia vers l'arrière. Le corps entier pivote par le bassin.
func _apply_pose() -> void:
	for n in [_hips, _torso, _head, _arm_l, _arm_r, _elbow_l, _elbow_r, _leg_l, _leg_r, _knee_l, _knee_r, _ankle_l, _ankle_r]:
		n.rotation = Vector3.ZERO
	_hips.position = Vector3(0, HIP_Y, 0)
	_torso.scale = Vector3.ONE
	var wob := sin(_t * 1.6) * 0.03         # petit balancement vivant : elles tiennent la pose, mais respirent
	match pose:
		"hanche":
			# Debout déhanchée : une main sur la hanche, l'autre derrière la tête, genou droit croisé devant.
			_hips.position.x = 0.05
			_hips.rotation.z = 0.1
			_torso.rotation.z = -0.16
			_arm_l.rotation.z = -0.85
			_elbow_l.rotation.z = 1.95
			_elbow_l.rotation.x = 0.35
			_arm_r.rotation.z = 2.75
			_arm_r.rotation.x = -0.2
			_elbow_r.rotation.z = 1.9
			_leg_r.rotation.x = 0.28
			_leg_r.rotation.z = -0.16
			_knee_r.rotation.x = -0.55
			_ankle_r.rotation.x = 0.4
			_head.rotation.z = 0.22 + wob
		"epaule":
			# De dos, regard par-dessus l'épaule : le bassin tourne le dos, le buste et la tête reviennent vers l'objectif, main sur la hanche.
			_hips.rotation.y = 2.8
			_torso.rotation.y = -0.45
			_head.rotation.y = -1.3 + wob
			_head.rotation.z = -0.15
			_arm_r.rotation.z = 0.85
			_elbow_r.rotation.z = -1.95
			_elbow_r.rotation.x = 0.35
			_arm_l.rotation.z = -0.25
			_arm_l.rotation.x = 0.25
			_elbow_l.rotation.x = 0.4
			_leg_l.rotation.x = 0.18
			_knee_l.rotation.x = -0.45
			_ankle_l.rotation.x = 0.35
		"profil":
			# De profil, main sous le menton, l'air inspiré : « quel est mon bon profil ? »
			_hips.rotation.y = -PI / 2.0 + 0.25
			_head.rotation.y = 0.15
			_head.rotation.x = 0.2 + wob
			_arm_r.rotation.x = 0.35
			_arm_r.rotation.z = 0.15
			_elbow_r.rotation.x = 2.35
			_elbow_r.rotation.z = -0.3
			_arm_l.rotation.z = -0.15
			_arm_l.rotation.x = 0.55
			_elbow_l.rotation.x = 1.3
			_elbow_l.rotation.z = 0.8
			_leg_r.rotation.x = 0.2
			_knee_r.rotation.x = -0.35
			_ankle_r.rotation.x = 0.5
		"penchee":
			# Penchée en avant de trois quarts, mains sur les genoux, tête relevée vers l'objectif : la pin-up de l'affiche.
			_hips.position.y = HIP_Y - 0.1
			_hips.rotation.y = 0.75
			_torso.rotation.x = -0.62
			_head.rotation.x = 0.75
			_head.rotation.y = -0.45
			_head.rotation.z = 0.15 + wob
			for s in [-1.0, 1.0]:
				var arm: Node3D = _arm_l if s < 0.0 else _arm_r
				var elb: Node3D = _elbow_l if s < 0.0 else _elbow_r
				arm.rotation.x = 0.95
				arm.rotation.z = s * 0.1
				elb.rotation.x = 0.1
			_leg_l.rotation.x = 0.45
			_leg_r.rotation.x = 0.15
			_knee_l.rotation.x = -0.75
			_knee_r.rotation.x = -0.45
			_ankle_l.rotation.x = 0.3
			_ankle_r.rotation.x = 0.3
		"saut":
			# Saut de joie sur la serviette : bras en V, une jambe repliée derrière.
			var hop := absf(sin(_t * 3.4))
			_hips.position.y = HIP_Y + hop * 0.32
			_arm_l.rotation.z = -2.35
			_arm_r.rotation.z = 2.35
			_arm_l.rotation.x = -0.35          # bras en V un peu en arrière : le visage reste dégagé, même de profil
			_arm_r.rotation.x = -0.35
			_elbow_l.rotation.z = 0.25
			_elbow_r.rotation.z = -0.25
			_leg_l.rotation.x = 0.35 * hop
			_knee_l.rotation.x = -1.6 * hop - 0.2
			_leg_r.rotation.x = -0.15
			_knee_r.rotation.x = -0.4 * hop
			_head.rotation.x = 0.2
		"allongee":
			# Allongée sur le côté gauche, accoudée, jambe du dessus repliée : la pose de la baigneuse.
			_hips.position = Vector3(0.1, 0.27, 0)
			_hips.rotation.z = PI / 2.0
			_torso.rotation.z = -0.5
			_arm_l.rotation.z = -1.05
			_elbow_l.rotation.x = 1.5
			_arm_r.rotation.z = 0.2
			_arm_r.rotation.x = 0.1
			_elbow_r.rotation.z = -0.6
			_leg_r.rotation.x = 0.7
			_knee_r.rotation.x = -1.2
			_leg_l.rotation.x = 0.08
			_ankle_l.rotation.x = 0.5
			_ankle_r.rotation.x = 0.5
			_head.rotation.z = 0.35 + wob
		"phoque":
			# La « pose du phoque » : à plat ventre, buste relevé sur les coudes, menton dans les mains, les pieds qui battent en l'air.
			_hips.position = Vector3(0, 0.22, 0.45)
			_hips.rotation.x = -PI / 2.0
			_torso.rotation.x = 0.62
			for s in [-1.0, 1.0]:
				var arm: Node3D = _arm_l if s < 0.0 else _arm_r
				var elb: Node3D = _elbow_l if s < 0.0 else _elbow_r
				arm.rotation.x = 1.0
				arm.rotation.z = s * -0.05
				elb.rotation.x = 1.75
				elb.rotation.z = s * -0.25
			_knee_l.rotation.x = -1.3 - 0.45 * sin(_t * 3.0)
			_knee_r.rotation.x = -1.3 - 0.45 * sin(_t * 3.0 + PI)
			_ankle_l.rotation.x = 0.6
			_ankle_r.rotation.x = 0.6
			_head.rotation.x = 0.85
			_head.rotation.z = 0.12 + wob
		"assise":
			# Assise sur la serviette, genoux serrés et jambes repliées sur le côté, appuyée sur une main, l'autre dans les cheveux.
			_hips.position.y = 0.17
			_hips.rotation.y = 0.35
			_torso.rotation.x = 0.22
			_torso.rotation.y = -0.3
			for leg in [_leg_l, _leg_r]:
				leg.rotation.x = 1.9
				leg.rotation.z = -0.55
			_leg_r.rotation.x = 1.75
			_knee_l.rotation.x = -2.2
			_knee_r.rotation.x = -2.1
			_ankle_l.rotation.x = 0.6
			_ankle_r.rotation.x = 0.6
			_arm_l.rotation.x = -0.55
			_arm_l.rotation.z = -0.35
			_arm_r.rotation.z = 2.75
			_elbow_r.rotation.z = 1.9
			_head.rotation.z = 0.2 + wob
			_head.rotation.y = 0.15
		"transat":
			# Renversée dans son transat : buste en arrière, jambes allongées et croisées, mains derrière la tête.
			_hips.position.y = 0.38
			_torso.rotation.x = 0.95
			_leg_l.rotation.x = 1.25
			_leg_r.rotation.x = 1.3
			_leg_r.rotation.z = 0.12
			_knee_l.rotation.x = -0.35
			_knee_r.rotation.x = -0.25
			_ankle_l.rotation.x = 0.7
			_ankle_r.rotation.x = 0.7
			_arm_l.rotation.z = -2.7
			_arm_r.rotation.z = 2.7
			_elbow_l.rotation.z = -1.9
			_elbow_r.rotation.z = 1.9
			_head.rotation.x = -0.65 + wob


## Le « tir de slip » (slapstick, mission 14). La victime : `play_wedgie()` ; l'auteur : `play_pull()` (le bras part vers le haut).
func play_wedgie() -> void:
	_wedgie_t = 0.0
	_wedgie_peaked = false


func play_pull() -> void:
	_pull_t = 0.0


func is_pull_playing() -> bool:
	return _pull_t >= 0.0


## Courbe 0 → 1 → 0 du farceur : il attrape l'élastique et tire le bras vers le haut (0–0,45 s), tient (jusqu'à 1 s), lâche (1–1,3 s).
## Même tempo que `wedgie_curve` : la victime est au plus haut pendant que le bras l'est.
static func pull_curve(t: float) -> float:
	var u := 0.0
	if t < 0.0 or t >= PULL_DUR:
		return 0.0
	if t < 0.45:
		u = t / 0.45
	elif t < 1.0:
		u = 1.0
	else:
		u = 1.0 - (t - 1.0) / (PULL_DUR - 1.0)
	return u * u * (3.0 - 2.0 * u)


## Avancement du tirage (0 au repos, 1 bras tendu en haut) : la mission s'en sert pour tendre l'élastique.
func pull_amount() -> float:
	return pull_curve(_pull_t)


## Main droite, en coordonnées du monde (bout de l'avant-bras) : c'est elle qui tient l'élastique.
func hand_global() -> Vector3:
	return _elbow_r.to_global(Vector3(0, -FOREARM - 0.04, 0))


## Haut du slip, dans le dos (le visage regarde -Z, le dos est donc côté +Z) : l'élastique part de là.
func waistband_back_global() -> Vector3:
	var top := _briefs.position.y + 0.06 * _briefs.scale.y
	return _hips.to_global(Vector3(0, top, 0.21 * _briefs.scale.z))


## Un pet sur le terrain (mission 17) : sursaut, bassin en arrière, genoux pliés ; le nuage part derrière le joueur à 0,15 s. `strength` de 0 (petit) à 1 (énorme).
func play_fart(strength := 0.5) -> void:
	_fart_t = 0.0
	_fart_strength = clampf(strength, 0.0, 1.0)


func is_fart_playing() -> bool:
	return _fart_t >= 0.0


func is_wedgie_playing() -> bool:
	return _wedgie_t >= 0.0


## Courbe 0 → 1 → 0 de la victime : sursaut (0–0,12 s), le slip monte (jusqu'à 0,55 s), maintien sur la pointe des pieds, retombée (1,1–1,7 s).
static func wedgie_curve(t: float) -> float:
	var u := 0.0
	if t < 0.12:
		u = t / 0.12 * 0.25
	elif t < 0.55:
		u = 0.25 + (t - 0.12) / 0.43 * 0.75
	elif t < 1.1:
		u = 1.0
	else:
		u = 1.0 - clampf((t - 1.1) / 0.6, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


func _apply_fart(delta: float) -> void:
	if _fart_t < 0.0:
		return
	var before := _fart_t
	_fart_t += delta
	if before < 0.15 and _fart_t >= 0.15:
		FartFx.puff(self, global_position + global_transform.basis * Vector3(0, 0.75, 0.28), _fart_strength)       # derrière le personnage (+Z local = dos)
		fart_puffed.emit(_fart_strength)
	var u := sin(clampf(_fart_t / FART_DUR, 0.0, 1.0) * PI) * (0.5 + 0.5 * _fart_strength)
	_hips.position.y -= 0.06 * u
	_knee_l.rotation.x += 0.4 * u
	_knee_r.rotation.x += 0.4 * u
	_torso.rotation.x -= 0.22 * u                 # le buste se redresse, le bassin part en arrière
	_head.rotation.x -= 0.25 * u
	_arm_l.rotation.z -= 0.15 * u
	_arm_r.rotation.z += 0.15 * u
	if _fart_t >= FART_DUR:
		_fart_t = -1.0


func _apply_wedgie(delta: float) -> void:
	if _pull_t >= 0.0:
		_pull_t += delta
		if _pull_t >= PULL_DUR:
			_pull_t = -1.0
		else:
			var k := pull_curve(_pull_t)          # l'auteur tire l'élastique vers le haut, le buste penché en arrière pour mettre du poids
			_arm_r.rotation.x = lerpf(_arm_r.rotation.x, 3.0, k)          # (+ = vers l'avant) : bras tendu à la verticale, l'élastique tiré bien haut
			_arm_r.rotation.z = lerpf(_arm_r.rotation.z, 0.1, k)
			_elbow_r.rotation.x = lerpf(_elbow_r.rotation.x, 0.05, k)
			_arm_l.rotation.x = lerpf(_arm_l.rotation.x, 1.3, k)          # l'autre main pousse le dos de la victime
			_elbow_l.rotation.x = lerpf(_elbow_l.rotation.x, 0.3, k)
			_torso.rotation.x -= 0.18 * k
			_hips.position.y -= 0.05 * k
	if _wedgie_t < 0.0:
		return
	_wedgie_t += delta
	var up := wedgie_curve(_wedgie_t)
	if _wedgie_t > 0.12 and not _wedgie_peaked:
		_wedgie_peaked = true
		wedgie_peak.emit()
	_briefs.visible = up > 0.02
	_briefs.position.y = lerpf(0.02, 0.66, up)                  # le slip monte le long du torse, étiré
	_briefs.scale = Vector3(1.0 + 0.12 * up, 1.0 + 1.9 * up, 0.8 + 0.1 * up)
	_hips.position.y += 0.11 * up                                # sur la pointe des pieds
	_leg_l.rotation.z -= 0.18 * up
	_leg_r.rotation.z += 0.18 * up
	_knee_l.rotation.x += 0.35 * up
	_knee_r.rotation.x += 0.35 * up
	_torso.rotation.x -= 0.32 * up                               # cambré
	_head.rotation.x -= 0.4 * up
	var flail := sin(_wedgie_t * 24.0) * 0.45
	_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -2.5 + flail, up)
	_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -2.5 - flail, up)
	_arm_l.rotation.z = lerpf(_arm_l.rotation.z, -0.5, up)
	_arm_r.rotation.z = lerpf(_arm_r.rotation.z, 0.5, up)
	_elbow_l.rotation.x = lerpf(_elbow_l.rotation.x, 0.5, up)
	_elbow_r.rotation.x = lerpf(_elbow_r.rotation.x, 0.5, up)
	if _wedgie_t >= WEDGIE_DUR:
		_wedgie_t = -1.0
		_briefs.visible = false


## Longueur d'un cycle de marche complet (deux pas) en mètres, selon la vitesse : pas minuscules à 2 km/h, foulée ample en course.
static func stride_for(speed: float) -> float:
	return clampf(0.5 + 0.5 * speed, 0.45, 3.2)


## Amplitude de la cuisse (rad) qui fait avancer le pied exactement de la vitesse du sol pendant l'appui : pas de patinage.
## Excursion du pied sur un appui = stride / 2 = 2 · L · sin(A)  =>  A = asin(stride / 4L).
static func thigh_amplitude(stride: float, leg_len := LEG_LENGTH) -> float:
	return minf(asin(clampf(stride / (4.0 * leg_len), 0.0, 0.97)), 0.95)


## Angle de la cuisse (rad, + = vers l'avant) selon la phase : appui à vitesse angulaire **constante** (le pied recule à la vitesse du sol,
## sans patiner), balancement avant en cosinus. Phase 0 = cuisse à la verticale au milieu de l'appui précédent ; π/2 = pied avant au maximum.
static func thigh_curve(phase: float, amp: float) -> float:
	var psi := fposmod(phase + PI / 2.0, TAU)          # 0 : cuisse au plus en arrière
	if psi < PI:
		return -amp * cos(psi)                         # balancement avant (de -amp à +amp)
	return amp * (1.0 - 2.0 * (psi - PI) / PI)         # appui : de +amp à -amp, linéaire


## Flexion du genou (rad) selon la phase de la jambe : maximale au milieu du balancement avant (le pied se lève), faible à l'appui.
static func knee_flex(phase: float, run: float) -> float:
	var swing := maxf(cos(phase), 0.0)
	var stance := maxf(-cos(phase), 0.0)
	return lerpf(0.95, 1.7, run) * pow(swing, 1.3) + 0.14 * stance * stance


## Regard : la tête suit `look_target` (limitée à ±63° de lacet et ±29° de tangage) ; hors champ ou sans cible, elle revient au centre.
func _apply_gaze(delta: float) -> void:
	var want_yaw := 0.0
	var want_pitch := 0.0
	if look_target != Vector3.INF and is_inside_tree():
		var v := global_transform.affine_inverse() * look_target - Vector3(0, 1.55, 0)
		var flat := Vector2(v.x, v.z).length()
		if flat > 0.3:
			var yaw := atan2(-v.x, -v.z)                       # l'avant du personnage est −Z
			if absf(yaw) < 1.9:                                # cible derrière l'épaule : on ne tord pas le cou
				want_yaw = clampf(yaw, -1.1, 1.1)
				want_pitch = clampf(atan2(v.y, flat), -0.5, 0.5)
	var k := clampf(7.0 * delta, 0.0, 1.0)
	_gaze_yaw = lerpf(_gaze_yaw, want_yaw, k)
	_gaze_pitch = lerpf(_gaze_pitch, want_pitch, k)
	_head.rotation.y += _gaze_yaw * 0.85
	_head.rotation.x += _gaze_pitch * 0.6


## Gestes de la parole : le bras (ou les deux) ponctue le rythme, la tête acquiesce, le buste se penche sur les accents.
func _apply_talk(delta: float) -> void:
	_talk_blend = move_toward(_talk_blend, talk, delta * 4.0)
	if _talk_blend <= 0.001:
		return
	var st: Dictionary = TALK_STYLES.get(talk_style, TALK_STYLES.precise)
	var tempo: float = st.tempo
	var beat := sin(_t * tempo)
	var accent := pow(maxf(sin(_t * tempo * 0.5), 0.0), 2.0)
	var amp: float = st.arm
	_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -0.45 - amp * 0.9 * (0.5 + 0.5 * beat), _talk_blend)
	_elbow_r.rotation.x = lerpf(_elbow_r.rotation.x, 0.9 + 0.35 * beat, _talk_blend)
	_arm_r.rotation.z += _talk_blend * 0.3 * accent
	if st.both:
		var beat2 := sin(_t * tempo + 1.7)
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -0.45 - amp * 0.9 * (0.5 + 0.5 * beat2), _talk_blend)
		_elbow_l.rotation.x = lerpf(_elbow_l.rotation.x, 0.9 + 0.35 * beat2, _talk_blend)
		_arm_l.rotation.z -= _talk_blend * 0.3 * accent
	_head.rotation.x += _talk_blend * float(st.nod) * sin(_t * tempo * 0.5)
	_head.rotation.z += _talk_blend * 0.05 * sin(_t * tempo * 0.25)
	_torso.rotation.x -= _talk_blend * float(st.lean) * accent
	if float(st.jitter) > 0.0:
		_torso.rotation.z += _talk_blend * float(st.jitter) * sin(_t * 23.0)
	arm_angle_l = _arm_l.rotation.x
	elbow_angle_l = _elbow_l.rotation.x


## Modèle de l'objet porté, posé au-dessus des mains tendues.
static func _make_held(kind: String) -> Node3D:
	var n: Node3D
	if kind == "pasteque":
		n = Node3D.new()
		var w := PropKit.watermelon(0.42)
		w.position.y = 0.3
		w.rotation.y = PI / 2.0          # tenue en travers, le grand axe de gauche à droite
		n.add_child(w)
	else:
		n = PropKit.carried(kind).build()
	n.name = "Porte"
	n.scale = Vector3.ONE * PropKit.carried_scale(kind)
	n.position = Vector3(0, 1.42, -0.02)
	return n


## Fait avancer l'animation (public pour les tests : pas de dépendance au temps réel).
func animate(delta: float, speed: float) -> void:
	_t += delta
	_speed = lerpf(_speed, speed, clampf(14.0 * delta, 0.0, 1.0))
	_carry_blend = move_toward(_carry_blend, 1.0 if carrying else 0.0, delta * 6.0)
	_held.visible = _carry_blend > 0.6
	_air_blend = move_toward(_air_blend, 1.0 if airborne else 0.0, delta * 8.0)
	if _was_air and not airborne:
		_land_t = 0.2
	_was_air = airborne
	_land_t = maxf(_land_t - delta, 0.0)
	var clench := mood == "clench"
	var moving := clampf(_speed / 0.35, 0.0, 1.0)
	var stride := stride_for(_speed)
	if clench:
		stride = minf(stride, 0.9)
	var amp := thigh_amplitude(stride) * moving
	var run := clampf((_speed - 4.5) / 3.0, 0.0, 1.0)
	_phase += _speed * delta / stride * TAU
	# Un pas à chaque appui du pied : cuisse gauche au maximum vers l'avant (π/2), puis la droite (3π/2).
	var half := int(floorf((_phase - PI / 2.0) / PI))
	if half != _last_half:
		_last_half = half
		if moving > 0.6 and _air_blend < 0.5:
			step_taken.emit(half % 2)
	var sl := sin(_phase)
	var sr := -sl
	var thigh_l := thigh_curve(_phase, amp)
	var thigh_r := thigh_curve(_phase + PI, amp)
	var knee_l := knee_flex(_phase, run) * moving
	var knee_r := knee_flex(_phase + PI, run) * moving
	# Repos : poids sur une jambe, l'autre fléchie ; tout s'estompe quand on marche.
	_idle_t += delta * (1.0 - moving)
	var idle := 1.0 - moving
	var shift := sin(_idle_t * 0.55)
	thigh_l += idle * 0.03 * shift
	thigh_r -= idle * 0.03 * shift
	knee_l += idle * 0.08 * maxf(shift, 0.0)
	knee_r += idle * 0.08 * maxf(-shift, 0.0)
	# Saut : cuisses vers l'avant, genoux repliés.
	thigh_l = lerpf(thigh_l, 0.55, _air_blend)
	thigh_r = lerpf(thigh_r, 0.15, _air_blend)
	knee_l = lerpf(knee_l, 1.1, _air_blend)
	knee_r = lerpf(knee_r, 0.7, _air_blend)
	# Jambes serrées : genoux rentrés, un peu fléchis.
	var squeeze := 0.0
	if clench:
		squeeze = 0.13
		knee_l += 0.3
		knee_r += 0.3
	_leg_l.rotation.x = thigh_l
	_leg_r.rotation.x = thigh_r
	_leg_l.rotation.z = squeeze
	_leg_r.rotation.z = -squeeze
	_knee_l.rotation.x = -knee_l
	_knee_r.rotation.x = -knee_r
	# Cheville : le pied reste à plat à l'appui, se relève au balancement, pointe au décollage.
	_ankle_l.rotation.x = clampf(-(thigh_l - knee_l) * 0.75 + 0.15 * maxf(-sl, 0.0) * moving, -0.9, 0.9)
	_ankle_r.rotation.x = clampf(-(thigh_r - knee_r) * 0.75 + 0.15 * maxf(-sr, 0.0) * moving, -0.9, 0.9)
	leg_angle_l = thigh_l
	knee_angle_l = knee_l
	# Bras : en opposition aux jambes, coudes pliés d'autant plus qu'on court.
	var arm_amp := lerpf(0.32, 0.8, run) * moving * clampf(_speed / 1.5, 0.3, 1.0)
	var arms_l := -arm_amp * sl
	var arms_r := -arm_amp * sr
	var elbow_base := lerpf(0.18, 1.5, run)
	# Coudes : l'avant-bras suit le bras avec du retard (il se replie surtout quand le bras a passé la verticale vers l'avant), se déplie à l'élan
	# arrière ; plus on court, plus il se replie ; le corps qui accélère plie un peu plus les coudes.
	var lag := 0.7
	var el_l := elbow_base * (0.4 + 0.6 * clampf(0.5 - 0.5 * sin(_phase - lag), 0.0, 1.0)) + maxf(_lean, 0.0) * 1.2
	var el_r := elbow_base * (0.4 + 0.6 * clampf(0.5 - 0.5 * sin(_phase + PI - lag), 0.0, 1.0)) + maxf(_lean, 0.0) * 1.2
	var breath := sin(_t * 1.8) * 0.03 * idle
	var raised := -PI + 0.18
	_arm_l.rotation.x = lerpf(arms_l + breath, raised, _carry_blend)
	_arm_r.rotation.x = lerpf(arms_r + breath, raised, _carry_blend)
	_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -0.2, _air_blend * (1.0 - _carry_blend))
	_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -0.2, _air_blend * (1.0 - _carry_blend))
	_arm_l.rotation.z = lerpf(0.06, 0.55, _air_blend * (1.0 - _carry_blend)) * -1.0 + 0.12 * _carry_blend
	_arm_r.rotation.z = lerpf(0.06, 0.55, _air_blend * (1.0 - _carry_blend)) - 0.12 * _carry_blend
	_elbow_l.rotation.x = lerpf(el_l, 0.25, _carry_blend)
	_elbow_r.rotation.x = lerpf(el_r, 0.25, _carry_blend)
	if mood == "panic":                       # bras en l'air qui battent, coudes pliés : on fuit en hurlant
		_arm_l.rotation.x = -2.5 + sin(_t * 15.0) * 0.5
		_arm_r.rotation.x = -2.5 + sin(_t * 15.0 + PI) * 0.5
		_arm_l.rotation.z = -0.35
		_arm_r.rotation.z = 0.35
		_elbow_l.rotation.x = 0.6
		_elbow_r.rotation.x = 0.6
	if pose == "":                             # coudes remis droits après « akimbo » / « wave » (la marche ne règle pas l'axe Z)
		_elbow_l.rotation.z = 0.0
		_elbow_r.rotation.z = 0.0
	if mood == "akimbo" and moving < 0.3:      # commerçant sur le pas de sa porte : les deux poings sur les hanches
		_arm_l.rotation.z = -0.85
		_elbow_l.rotation.z = 1.95
		_elbow_l.rotation.x = 0.35
		_arm_r.rotation.z = 0.85
		_elbow_r.rotation.z = -1.95
		_elbow_r.rotation.x = 0.35
	if mood == "wave" and moving < 0.3:        # salue de la main (bras droit levé, l'avant-bras qui balance)
		_arm_r.rotation.z = 2.5
		_arm_r.rotation.x = -0.3
		_elbow_r.rotation.z = 0.35 * sin(_t * 7.0)
	if clench:
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -0.25, 0.8 * (1.0 - _carry_blend))
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -0.25, 0.8 * (1.0 - _carry_blend))
		_elbow_l.rotation.x = lerpf(_elbow_l.rotation.x, 1.0, 0.8)
		_elbow_r.rotation.x = lerpf(_elbow_r.rotation.x, 1.0, 0.8)
		_arm_l.rotation.z = -0.3
		_arm_r.rotation.z = 0.3
	if mood == "pull":                         # tire à deux mains sur une corde / un élastique devant soi (fronde de m22)
		_arm_l.rotation.x = 1.1
		_arm_r.rotation.x = 1.1
		_arm_l.rotation.z = -0.12
		_arm_r.rotation.z = 0.12
		_elbow_l.rotation.x = 0.25
		_elbow_r.rotation.x = 0.25
	if mood == "inspect":                      # l'enquêtrice se penche, la loupe devant l'œil, l'autre bras le long du corps, lunettes relevées
		_arm_r.rotation.x = 1.0                 # (+ = vers l'avant) : le bras droit monte devant le buste, l'avant-bras plié amène la loupe devant l'œil
		_arm_r.rotation.z = 0.0
		_elbow_r.rotation.x = 1.45
		_arm_l.rotation.x = 0.12                # le bras gauche reste collé au corps, le coude à peine plié
		_arm_l.rotation.z = -0.05
		_elbow_l.rotation.x = 0.5
	if _loupe != null:
		_loupe.visible = mood == "inspect"
	if _shades != null:
		_shades.visible = mood != "inspect"
	arm_angle_l = _arm_l.rotation.x
	elbow_angle_l = _elbow_l.rotation.x
	# Bassin : s'abaisse à chaque appui (double soutien), roule et pivote avec les jambes ; atterrissage amorti.
	var bob := (0.028 + 0.03 * run) * moving
	var land := 0.12 * sin(PI * (1.0 - _land_t / 0.2)) if _land_t > 0.0 else 0.0
	hips_height = HIP_Y - bob * sl * sl - _air_blend * 0.06 - land - (0.06 if clench else 0.0)
	_hips.position.y = hips_height
	_hips.position.x = 0.022 * sl * moving + idle * 0.02 * shift
	_hips.rotation.z = 0.045 * sl * moving + idle * 0.015 * shift
	_hips.rotation.y = 0.13 * sl * moving * minf(1.0, amp * 1.5)
	# Torse : contre-rotation, inclinaison en course, penché quand on serre, tremblement, virage.
	_torso.rotation.y = -0.7 * _hips.rotation.y
	if mood == "inspect":
		_torso.rotation.x += 0.42 + 0.05 * sin(_t * 3.0)
	_torso.rotation.x = -0.2 * run - 0.05 * _carry_blend + breath * 0.5 + (-0.3 if clench else 0.0) - 0.05 * moving
	var lean := clampf(-_turn_rate * clampf(_speed, 0.0, 6.0) * 0.012, -0.18, 0.18)
	_torso.rotation.z = -0.5 * _hips.rotation.z + lean
	_torso.scale.y = 1.0 + 0.012 * sin(_t * 1.8) * idle
	# Inertie du buste : ressort amorti qui suit l'accélération (penché en avant au démarrage, en arrière au freinage, dépassement à l'arrêt).
	var accel := (_speed - _prev_speed) / maxf(delta, 0.0001)
	_prev_speed = _speed
	var lean_target := clampf(accel * 0.02, -0.18, 0.22)
	_lean_v += ((lean_target - _lean) * 120.0 - _lean_v * 14.0) * delta
	_lean = clampf(_lean + _lean_v * delta, -0.3, 0.35)
	_torso.rotation.x -= _lean * (1.0 - _air_blend)
	_hips.position.y -= absf(_lean) * 0.12 * (1.0 - _air_blend)      # le bassin s'abaisse un peu quand le corps encaisse l'élan
	if tremble > 0.0:
		_torso.rotation.z += tremble * 0.035 * sin(_t * 41.0)
		_torso.rotation.x += tremble * 0.02 * sin(_t * 33.0 + 1.0)
		_hips.position.y += tremble * 0.012 * sin(_t * 57.0)
	# Tête : stabilisée (compense le torse), regarde autour au repos, cligne des yeux.
	_head.rotation.x = 0.2 * run + 0.4 * (0.3 if clench else 0.0) - 0.4 * _torso.rotation.x
	_head.rotation.y = sin(_t * 0.6) * 0.18 * idle + sin(_t * 0.23) * 0.2 * idle - _torso.rotation.y
	_head.rotation.z = -_torso.rotation.z * 0.6
	_apply_gaze(delta)
	_apply_talk(delta)
	_apply_stamp()
	_apply_wedgie(delta)
	_apply_fart(delta)
	_blink_t -= delta
	var closed := _blink_t < 0.0 and expression == ""
	var eye_k := 1.0
	var eye_w := 1.0
	match expression:
		"panique", "surprise": eye_k = 1.45; eye_w = 1.3
		"haine": eye_k = 0.55
		"joie": eye_k = 0.4
		"degout": eye_k = 0.6
		"grincheux": eye_k = 0.6
		"dragueur": eye_k = 0.5
	for e in _eyes:
		if not e.has_meta("sy"):
			e.set_meta("sy", e.scale.y)
			e.set_meta("sx", e.scale.x)
		e.scale.y = float(e.get_meta("sy")) * (0.12 if closed else eye_k)
		e.scale.x = float(e.get_meta("sx")) * eye_w
	_apply_expression()
	if _blink_t < -0.13:
		_blink_t = randf_range(2.5, 5.5)
