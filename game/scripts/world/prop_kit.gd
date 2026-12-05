class_name PropKit
extends RefCounted
## Atelier d'accessoires détaillés (agent 04) : mobilier de rue, ferme, fête, animaux.
##
## Chaque accessoire est assemblé à partir de primitives (boîtes, cylindres, sphères, cônes) fusionnées en un seul
## maillage à une surface par couleur, avec le contour « inverted hull » du reste du décor (HullOutline). Aucun
## fichier binaire : tout vient du code, donc identique sous Windows et macOS et sans Git LFS.
## Repère : +Y en haut, +Z = devant, origine au sol. Dimensions en mètres.

const SHADER := preload("res://shaders/toon.gdshader")
const SHADER_PIERRE := preload("res://shaders/toon_pierre.gdshader")

static var _materials := {}

## Feuillage qui se balance au vent (arbres) : le corps et le contour oscillent ensemble.
var sway := false
## Couleurs rendues en pierre de taille peinte (`toon_pierre.gdshader`) : html de la couleur -> [Vector2(longueur, assise) en m, joint, variation].
var masonry := {}
var _parts := {}                    # clé "couleur|lueur" -> Array de [Mesh, Transform3D]


# --- Matériaux ----------------------------------------------------------------------------------------------------------

static func material_for(color: Color, glow := false) -> Material:
	var key := "%s|%s" % [color.to_html(false), glow]
	if _materials.has(key):
		return _materials[key]
	var m: Material
	if glow:
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.albedo_color = color
		m = sm
	else:
		var tm := ShaderMaterial.new()
		tm.shader = SHADER
		tm.set_shader_parameter("couleur", color)
		m = tm
	_materials[key] = m
	return m


## Verre des lampadaires et des lanternes : pâle et éteint le jour, chaud et vif la nuit (appelé par DayNight, 0 = jour, 1 = nuit).
static var _lamp_level := -1.0

static func set_lamp_night(n: float) -> void:
	if absf(n - _lamp_level) < 0.01:
		return
	_lamp_level = n
	for base in [GLASS, Color(1.0, 0.78, 0.36)]:
		var m := material_for(base, true) as StandardMaterial3D
		m.albedo_color = Color(0.62, 0.6, 0.55).lerp(base.lightened(0.1), n)
	# Croix de pharmacie (ShopFronts) : verte de jour, vive la nuit.
	var cross := material_for(ShopFronts.CROSS_GREEN, true) as StandardMaterial3D
	cross.albedo_color = ShopFronts.CROSS_GREEN.darkened(0.25).lerp(ShopFronts.CROSS_GREEN.lightened(0.25), n)


## Pierre de taille peinte (édifices) : appareil `bloc` = Vector2(longueur, assise) en mètres ; `joint` : assombrissement du joint
## (négatif = joint plus clair que le bloc, comme le mortier d'un mur de brique) ; `variation` : écart de valeur d'un bloc à l'autre.
static func masonry_material_for(color: Color, bloc := Vector2(0.95, 0.42), joint := 0.24, variation := 0.07) -> Material:
	var key := "%s|pierre|%s|%s|%s" % [color.to_html(false), bloc, joint, variation]
	if _materials.has(key):
		return _materials[key]
	var tm := ShaderMaterial.new()
	tm.shader = SHADER_PIERRE
	tm.set_shader_parameter("couleur", color)
	tm.set_shader_parameter("longueur", bloc.x)
	tm.set_shader_parameter("assise", bloc.y)
	tm.set_shader_parameter("joint_sombre", joint)
	tm.set_shader_parameter("variation", variation)
	_materials[key] = tm
	return tm


static func sway_material_for(color: Color) -> Material:
	var key := "%s|sway" % color.to_html(false)
	if _materials.has(key):
		return _materials[key]
	var tm := ShaderMaterial.new()
	tm.shader = SHADER
	tm.set_shader_parameter("couleur", color)
	tm.set_shader_parameter("vent", 1.0)
	_materials[key] = tm
	return tm


# --- Primitives -----------------------------------------------------------------------------------------------------------

func _add(mesh: Mesh, pos: Vector3, rot: Vector3, color: Color, glow: bool, scale := Vector3.ONE) -> PropKit:
	var key := "%s|%s" % [color.to_html(false), glow]
	if not _parts.has(key):
		_parts[key] = []
	var basis := Basis.from_euler(rot) * Basis.from_scale(scale)
	_parts[key].append([mesh, Transform3D(basis, pos)])
	return self


## Rend la couleur `color` en pierre de taille peinte (appareil `bloc` en m) au lieu d'un aplat uni.
func set_masonry(color: Color, bloc := Vector2(0.95, 0.42), joint := 0.24, variation := 0.07) -> PropKit:
	masonry[color.to_html(false)] = [bloc, joint, variation]
	return self


func add_box(size: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO, glow := false) -> PropKit:
	var m := BoxMesh.new()
	m.size = size
	return _add(m, pos, rot, color, glow)


## Boîte à arêtes chanfreinées (carrosserie), voir BodyMesh. PIÈGE : ne pas mélanger `add_box` et `add_rbox` dans la même couleur (une surface par couleur, `append_from` : la pièce chanfreinée disparaît) ; donner une teinte à part.
func add_rbox(size: Vector3, pos: Vector3, color: Color, chamfer: float, rot := Vector3.ZERO, glow := false) -> PropKit:
	return _add(BodyMesh.rounded_box(size, chamfer), pos, rot, color, glow)


func add_cyl(r_top: float, r_bottom: float, height: float, pos: Vector3, color: Color, rot := Vector3.ZERO, segments := 8, glow := false) -> PropKit:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	return _add(m, pos, rot, color, glow)


func add_sphere(radius: float, pos: Vector3, color: Color, scale := Vector3.ONE, segments := 8, glow := false) -> PropKit:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segments
	m.rings = maxi(segments / 2, 3)
	return _add(m, pos, Vector3.ZERO, color, glow, scale)


## Assemble un autre accessoire dans celui-ci, placé par `xf`.
func append(other: PropKit, xf: Transform3D) -> PropKit:
	for key in other._parts:
		if not _parts.has(key):
			_parts[key] = []
		for p in other._parts[key]:
			_parts[key].append([p[0], xf * (p[1] as Transform3D)])
	return self


func part_count() -> int:
	var n := 0
	for key in _parts:
		n += _parts[key].size()
	return n


# --- Maillages ------------------------------------------------------------------------------------------------------------

## Maillage fusionné : une surface par couleur (matériau toon, ou lueur sans éclairage).
func mesh() -> ArrayMesh:
	var out := ArrayMesh.new()
	var keys := _parts.keys()
	keys.sort()
	for key in keys:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in _parts[key]:
			st.append_from(p[0], 0, p[1])
		var halves: PackedStringArray = str(key).split("|")
		var glow_part: bool = halves[1] == "true"
		if masonry.has(halves[0]) and not glow_part:
			var mz: Array = masonry[halves[0]]
			st.set_material(masonry_material_for(Color.html(halves[0]), mz[0], mz[1], mz[2]))
		else:
			st.set_material(sway_material_for(Color.html(halves[0])) if sway and not glow_part else material_for(Color.html(halves[0]), glow_part))
		st.commit(out)
	return out


## Contour (coque gonflée à normales lissées) des parties éclairées.
func outline_mesh() -> ArrayMesh:
	var out := _outline_mesh()
	if sway and out.get_surface_count() > 0:
		out.surface_set_material(0, HullOutline.vent_material())
	return out


func _outline_mesh() -> ArrayMesh:
	var tris := []
	for key in _parts:
		if str(key).ends_with("|true"):
			continue
		for p in _parts[key]:
			tris.append_array(HullOutline.tris_of(p[0], p[1]))
	return HullOutline.build(tris)


func triangle_count() -> int:
	var n := 0
	for key in _parts:
		for p in _parts[key]:
			n += (p[0] as Mesh).get_faces().size() / 3
	return n


func bounds() -> AABB:
	var box := AABB()
	var first := true
	for key in _parts:
		for p in _parts[key]:
			var b: AABB = (p[1] as Transform3D) * (p[0] as Mesh).get_aabb()
			box = b if first else box.merge(b)
			first = false
	return box


## Corps de collision du kit (repère local) : les pièces qui se touchent sont regroupées et chaque groupe devient une boîte,
## coupée à `max_h` (ce qui est plus haut ne gêne pas un passant). Ignore les groupes plus bas que `min_h` (paillassons, pavés).
func solid_body(layer: int, max_h := 2.2, min_h := 0.35) -> StaticBody3D:
	var boxes: Array = []
	for key in _parts:
		for p in _parts[key]:
			var b: AABB = (p[1] as Transform3D) * (p[0] as Mesh).get_aabb()
			if b.position.y < max_h:
				boxes.append(b)
	var group := range(boxes.size())
	var changed := true
	while changed:
		changed = false
		for i in boxes.size():
			for j in range(i + 1, boxes.size()):
				if group[i] != group[j] and (boxes[i] as AABB).grow(0.04).intersects(boxes[j]):
					var g: int = group[j]
					for t in boxes.size():
						if group[t] == g:
							group[t] = group[i]
					changed = true
	var merged := {}
	for i in boxes.size():
		merged[group[i]] = (boxes[i] as AABB) if not merged.has(group[i]) else (merged[group[i]] as AABB).merge(boxes[i])
	var body := StaticBody3D.new()
	body.name = "Solide"
	body.collision_layer = layer
	body.collision_mask = 0
	for g in merged:
		var b: AABB = merged[g]
		var top := minf(b.end.y, max_h)
		if top - b.position.y < min_h:
			continue
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(maxf(b.size.x, 0.1), top - b.position.y, maxf(b.size.z, 0.1))
		cs.shape = sh
		cs.position = Vector3(b.get_center().x, (b.position.y + top) * 0.5, b.get_center().z)
		body.add_child(cs)
	return body


## Nœud prêt à poser : corps et contour.
func build(outline := true) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.name = "Corps"
	body.mesh = mesh()
	root.add_child(body)
	if outline:
		var hull := MeshInstance3D.new()
		hull.name = "Contour"
		hull.mesh = outline_mesh()
		hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(hull)
	return root


# --- Palette (style guide : aplats chauds, bois, pierre, tissus vichy) -----------------------------------------------------------

const WOOD := Color(0.55, 0.38, 0.24)
const WOOD_DARK := Color(0.36, 0.25, 0.17)
const IRON := Color(0.17, 0.18, 0.2)
const STONE := Color(0.62, 0.6, 0.55)
const CREAM := Color(0.96, 0.93, 0.84)
const RED := Color(0.82, 0.2, 0.2)
const GLASS := Color(1.0, 0.86, 0.5)
const STRAW := Color(0.86, 0.72, 0.32)
const GREEN := Color(0.32, 0.55, 0.3)


# --- Mobilier de rue -----------------------------------------------------------------------------------------------------------------

## Lampadaire de village : socle, fût, collier, crosse recourbée, lanterne à toit et verre lumineux.
## Lanterne de fête sur un piquet (mission 13) : cage de fer, verre éteint (sombre) ou allumé (lueur chaude sans éclairage). Origine au pied du piquet, hauteur 1,7 m.
static func lantern(lit: bool) -> PropKit:
	var k := PropKit.new()
	k.add_cyl(0.04, 0.05, 1.3, Vector3(0, 0.65, 0), WOOD, Vector3.ZERO, 6)
	k.add_box(Vector3(0.36, 0.05, 0.36), Vector3(0, 1.3, 0), IRON)
	var glass := Color(1.0, 0.78, 0.36) if lit else Color(0.32, 0.27, 0.22)
	k.add_box(Vector3(0.26, 0.34, 0.26), Vector3(0, 1.49, 0), glass, Vector3.ZERO, lit)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.add_box(Vector3(0.035, 0.38, 0.035), Vector3(sx * 0.15, 1.49, sz * 0.15), IRON)
	k.add_box(Vector3(0.38, 0.05, 0.38), Vector3(0, 1.7, 0), IRON)
	k.add_cyl(0.0, 0.2, 0.14, Vector3(0, 1.8, 0), IRON, Vector3.ZERO, 6)
	return k


static func lamp() -> PropKit:
	var k := PropKit.new()
	k.add_cyl(0.2, 0.26, 0.5, Vector3(0, 0.25, 0), IRON, Vector3.ZERO, 8)
	k.add_cyl(0.1, 0.14, 3.6, Vector3(0, 2.3, 0), IRON, Vector3.ZERO, 8)
	k.add_cyl(0.17, 0.17, 0.12, Vector3(0, 0.85, 0), IRON, Vector3.ZERO, 8)
	k.add_cyl(0.15, 0.15, 0.1, Vector3(0, 3.7, 0), IRON, Vector3.ZERO, 8)
	k.add_box(Vector3(0.1, 0.1, 0.85), Vector3(0, 4.05, 0.38), IRON, Vector3(0.35, 0, 0))
	k.add_box(Vector3(0.08, 0.08, 0.35), Vector3(0, 4.3, 0.1), IRON, Vector3(-0.7, 0, 0))
	k.add_box(Vector3(0.36, 0.06, 0.36), Vector3(0, 4.18, 0.82), IRON)
	k.add_box(Vector3(0.3, 0.38, 0.3), Vector3(0, 3.96, 0.82), GLASS, Vector3.ZERO, true)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.add_box(Vector3(0.04, 0.4, 0.04), Vector3(sx * 0.16, 3.96, 0.82 + sz * 0.16), IRON)
	k.add_cyl(0.0, 0.3, 0.26, Vector3(0, 4.34, 0.82), IRON, Vector3.ZERO, 4)
	k.add_sphere(0.05, Vector3(0, 4.5, 0.82), IRON)
	return k


## Banc public : assise à trois lattes, dossier à deux lattes, accoudoirs et pieds de fonte.
static func bench() -> PropKit:
	var k := PropKit.new()
	for i in 3:
		k.add_box(Vector3(1.7, 0.05, 0.14), Vector3(0, 0.46, -0.16 + i * 0.16), WOOD)
	for i in 2:
		k.add_box(Vector3(1.7, 0.16, 0.04), Vector3(0, 0.78 + i * 0.2, -0.3), WOOD, Vector3(-0.15, 0, 0))
	for sx in [-0.75, 0.75]:
		k.add_box(Vector3(0.06, 0.46, 0.5), Vector3(sx, 0.23, 0), IRON)
		k.add_box(Vector3(0.06, 0.06, 0.5), Vector3(sx, 0.62, 0), IRON)
		k.add_box(Vector3(0.06, 0.5, 0.06), Vector3(sx, 0.7, -0.3), IRON, Vector3(-0.15, 0, 0))
	return k


## Jardinière en bois cerclée de fer, terre et fleurs de trois couleurs.
static func planter() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(0.9, 0.5, 0.42), Vector3(0, 0.25, 0), WOOD_DARK)
	k.add_box(Vector3(0.96, 0.06, 0.48), Vector3(0, 0.52, 0), WOOD)
	k.add_box(Vector3(0.8, 0.06, 0.32), Vector3(0, 0.55, 0), Color(0.25, 0.17, 0.11))
	for sx in [-0.3, 0.3]:
		k.add_box(Vector3(0.05, 0.52, 0.45), Vector3(sx, 0.26, 0), IRON)
	var cols := [Color(0.9, 0.3, 0.35), Color(0.97, 0.8, 0.25), Color(0.7, 0.45, 0.85)]
	for i in 7:
		var x := -0.34 + i * 0.113
		k.add_cyl(0.015, 0.015, 0.22, Vector3(x, 0.68, (i % 3 - 1) * 0.08), GREEN, Vector3.ZERO, 4)
		k.add_sphere(0.075, Vector3(x, 0.82 + (i % 2) * 0.04, (i % 3 - 1) * 0.08), cols[i % 3], Vector3(1, 0.8, 1), 6)
	return k


## Poulailler de campagne (+Z = vers la rue) : abri sur pilotis à toit de zinc, rampe à tasseaux, pondoir latéral,
## enclos grillagé avec abreuvoir, mangeoire, paille et quatre poules. Largeur 3 m, profondeur 3,4 m.
static func coop() -> PropKit:
	var k := PropKit.new()
	var zinc := Color(0.55, 0.58, 0.6)
	# Abri : caisse en planches sur quatre pieds.
	for sx in [-0.7, 0.7]:
		for sz in [-0.45, 0.45]:
			k.add_box(Vector3(0.1, 0.5, 0.1), Vector3(sx, 0.25, 0.9 + sz), WOOD_DARK)
	k.add_box(Vector3(1.7, 1.0, 1.3), Vector3(0, 1.0, 0.9), WOOD)
	for i in 6:
		k.add_box(Vector3(0.03, 1.02, 1.32), Vector3(-0.7 + i * 0.28, 1.0, 0.9), WOOD_DARK)
	# Toit à deux pans (zinc) avec débord.
	k.add_box(Vector3(1.0, 0.07, 1.55), Vector3(-0.42, 1.72, 0.9), zinc, Vector3(0, 0, 0.42))
	k.add_box(Vector3(1.0, 0.07, 1.55), Vector3(0.42, 1.72, 0.9), zinc, Vector3(0, 0, -0.42))
	k.add_box(Vector3(0.12, 0.08, 1.58), Vector3(0, 1.95, 0.9), IRON)
	# Trappe d'accès côté enclos et rampe à tasseaux.
	k.add_box(Vector3(0.36, 0.46, 0.04), Vector3(0.0, 0.88, 1.56), Color(0.1, 0.08, 0.06))
	k.add_box(Vector3(0.42, 0.04, 1.0), Vector3(0.0, 0.3, 2.0), WOOD, Vector3(0.55, 0, 0))
	for i in 5:
		k.add_box(Vector3(0.42, 0.03, 0.04), Vector3(0.0, 0.18 + i * 0.1, 1.72 + i * 0.12), WOOD_DARK, Vector3(0.55, 0, 0))
	# Pondoir sur le flanc : petite boîte à couvercle incliné.
	k.add_box(Vector3(0.5, 0.5, 0.6), Vector3(1.1, 1.0, 0.9), WOOD)
	k.add_box(Vector3(0.58, 0.05, 0.68), Vector3(1.1, 1.3, 0.9), zinc, Vector3(0, 0, -0.25))
	k.add_box(Vector3(0.02, 0.24, 0.3), Vector3(1.36, 0.95, 0.9), Color(0.1, 0.08, 0.06))
	# Enclos grillagé : poteaux, deux lisses et grillage à fines tiges.
	var x0 := -1.4
	var x1 := 1.4
	var z0 := 1.6
	var z1 := 3.3
	for px in [x0, 0.0, x1]:
		k.add_box(Vector3(0.08, 1.1, 0.08), Vector3(px, 0.55, z1), WOOD_DARK)
	for pz in [z0, 2.45]:
		k.add_box(Vector3(0.08, 1.1, 0.08), Vector3(x0, 0.55, pz), WOOD_DARK)
		k.add_box(Vector3(0.08, 1.1, 0.08), Vector3(x1, 0.55, pz), WOOD_DARK)
	var mesh_col := Color(0.7, 0.72, 0.7)
	for y in [0.35, 1.05]:
		k.add_box(Vector3(x1 - x0, 0.04, 0.04), Vector3(0, y, z1), WOOD)
		k.add_box(Vector3(0.04, 0.04, z1 - z0), Vector3(x0, y, (z0 + z1) / 2.0), WOOD)
		k.add_box(Vector3(0.04, 0.04, z1 - z0), Vector3(x1, y, (z0 + z1) / 2.0), WOOD)
	for i in 12:
		var gx := x0 + 0.2 + i * 0.2
		k.add_box(Vector3(0.012, 0.95, 0.012), Vector3(gx, 0.58, z1), mesh_col)
	for i in 8:
		var gz := z0 + 0.1 + i * 0.2
		k.add_box(Vector3(0.012, 0.95, 0.012), Vector3(x0, 0.58, gz), mesh_col)
		k.add_box(Vector3(0.012, 0.95, 0.012), Vector3(x1, 0.58, gz), mesh_col)
	# Sol : paille, mangeoire (auge + pieds) et abreuvoir (seau).
	k.add_box(Vector3(2.7, 0.03, 1.6), Vector3(0, 0.02, 2.45), STRAW)
	k.add_box(Vector3(0.7, 0.12, 0.2), Vector3(-0.7, 0.1, 2.9), WOOD)
	k.add_cyl(0.16, 0.12, 0.22, Vector3(0.8, 0.11, 2.9), zinc, Vector3.ZERO, 8)
	# Poules : corps, queue relevée, tête, crête rouge, bec orange, pattes.
	var hens := [[Vector3(-0.5, 0, 2.2), 0.4, Color(0.96, 0.94, 0.88)], [Vector3(0.45, 0, 2.5), -0.8, Color(0.7, 0.4, 0.2)],
		[Vector3(-0.1, 0, 3.0), 2.4, Color(0.55, 0.33, 0.18)], [Vector3(0.9, 0, 2.1), 1.6, Color(0.96, 0.94, 0.88)]]
	for h in hens:
		var base: Vector3 = h[0]
		var yaw: float = h[1]
		var c: Color = h[2]
		var b := Basis(Vector3.UP, yaw)
		k.add_sphere(0.2, base + b * Vector3(0, 0.32, 0), c, Vector3(1.0, 0.85, 1.25), 8)
		k.add_box(Vector3(0.05, 0.2, 0.18), base + b * Vector3(0, 0.46, 0.24), c, Vector3(0.5, yaw, 0))
		k.add_sphere(0.085, base + b * Vector3(0, 0.5, -0.2), c, Vector3.ONE, 6)
		k.add_box(Vector3(0.03, 0.06, 0.1), base + b * Vector3(0, 0.6, -0.2), RED)
		k.add_box(Vector3(0.04, 0.03, 0.07), base + b * Vector3(0, 0.49, -0.29), Color(0.95, 0.65, 0.15))
		for sx in [-0.05, 0.05]:
			k.add_box(Vector3(0.02, 0.16, 0.02), base + b * Vector3(sx, 0.08, 0.0), Color(0.9, 0.65, 0.2))
	return k


## Borne en pierre à tête arrondie et bague.
static func bollard() -> PropKit:
	var k := PropKit.new()
	k.add_cyl(0.14, 0.17, 0.75, Vector3(0, 0.375, 0), STONE, Vector3.ZERO, 8)
	k.add_sphere(0.14, Vector3(0, 0.78, 0), STONE, Vector3(1, 0.7, 1))
	k.add_cyl(0.18, 0.18, 0.06, Vector3(0, 0.55, 0), Color(0.5, 0.48, 0.44), Vector3.ZERO, 8)
	return k


## Barrière de pré : `n` travées de 2 m (poteaux fendus et deux lisses).
static func fence(n := 3) -> PropKit:
	var k := PropKit.new()
	for i in n + 1:
		k.add_box(Vector3(0.12, 1.15, 0.12), Vector3(i * 2.0, 0.575, 0), WOOD_DARK)
		k.add_box(Vector3(0.16, 0.05, 0.16), Vector3(i * 2.0, 1.17, 0), WOOD)
	for i in n:
		for h in [0.45, 0.9]:
			k.add_box(Vector3(1.9, 0.1, 0.05), Vector3(i * 2.0 + 1.0, h, 0), WOOD)
	return k


## Puits de village : margelle de pierre, deux montants, toit à deux pans, manivelle et seau.
static func well() -> PropKit:
	var k := PropKit.new()
	k.add_cyl(0.8, 0.85, 0.9, Vector3(0, 0.45, 0), STONE, Vector3.ZERO, 12)
	k.add_cyl(0.62, 0.62, 0.05, Vector3(0, 0.9, 0), Color(0.08, 0.12, 0.2), Vector3.ZERO, 12)
	for sx in [-0.7, 0.7]:
		k.add_box(Vector3(0.12, 1.8, 0.12), Vector3(sx, 1.8, 0), WOOD_DARK)
	k.add_cyl(0.07, 0.07, 1.5, Vector3(0, 2.2, 0), WOOD, Vector3(0, 0, PI / 2), 6)
	k.add_box(Vector3(1.9, 0.07, 1.2), Vector3(0, 2.95, 0.5), Color(0.62, 0.28, 0.2), Vector3(-0.5, 0, 0))
	k.add_box(Vector3(1.9, 0.07, 1.2), Vector3(0, 2.95, -0.5), Color(0.62, 0.28, 0.2), Vector3(0.5, 0, 0))
	k.add_box(Vector3(0.05, 0.4, 0.05), Vector3(0.75, 2.2, 0.2), IRON, Vector3(0, 0, 0.4))
	k.add_cyl(0.13, 0.1, 0.22, Vector3(0.35, 1.4, 0), WOOD, Vector3.ZERO, 8)
	return k


# --- Ferme et fête -----------------------------------------------------------------------------------------------------------------------

## Botte de paille ronde couchée, deux liens.
static func hay_bale() -> PropKit:
	var k := PropKit.new()
	k.add_cyl(0.7, 0.7, 1.2, Vector3(0, 0.7, 0), STRAW, Vector3(0, 0, PI / 2), 12)
	for x in [-0.28, 0.28]:
		k.add_cyl(0.72, 0.72, 0.05, Vector3(x, 0.7, 0), Color(0.55, 0.4, 0.2), Vector3(0, 0, PI / 2), 12)
	k.add_cyl(0.3, 0.3, 0.02, Vector3(0.6, 0.7, 0), Color(0.72, 0.58, 0.25), Vector3(0, 0, PI / 2), 8)
	return k


## Tonneau de chêne, trois cerclages et un bouchon.
static func barrel() -> PropKit:
	var k := PropKit.new()
	k.add_cyl(0.42, 0.42, 0.9, Vector3(0, 0.45, 0), WOOD, Vector3.ZERO, 10)
	k.add_cyl(0.46, 0.46, 0.7, Vector3(0, 0.45, 0), WOOD, Vector3.ZERO, 10)
	for y in [0.15, 0.45, 0.75]:
		k.add_cyl(0.475 if y == 0.45 else 0.44, 0.475 if y == 0.45 else 0.44, 0.05, Vector3(0, y, 0), IRON, Vector3.ZERO, 10)
	k.add_cyl(0.06, 0.06, 0.08, Vector3(0.4, 0.45, 0.1), WOOD_DARK, Vector3(0, 0, PI / 2), 6)
	return k


## Chaise de fête : assise, dossier à barreaux, quatre pieds.
static func chair() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(0.44, 0.05, 0.44), Vector3(0, 0.46, 0), WOOD)
	for sx in [-0.19, 0.19]:
		for sz in [-0.19, 0.19]:
			k.add_box(Vector3(0.05, 0.46, 0.05), Vector3(sx, 0.23, sz), WOOD_DARK)
		k.add_box(Vector3(0.05, 0.5, 0.05), Vector3(sx, 0.72, -0.19), WOOD_DARK)
	for y in [0.82, 0.95]:
		k.add_box(Vector3(0.44, 0.06, 0.04), Vector3(0, y, -0.19), WOOD)
	return k


## Table à tréteaux, nappe vichy rouge et crème, assiettes, verres, pichet et une miche de pain. `plates` = assiettes garnies.
static func table(plates := 0) -> PropKit:
	var k := PropKit.new()
	for sx in [-0.9, 0.9]:
		k.add_box(Vector3(0.08, 0.76, 0.7), Vector3(sx, 0.38, 0), WOOD_DARK, Vector3(0, 0, sx * 0.12))
		k.add_box(Vector3(0.06, 0.06, 0.62), Vector3(sx * 0.95, 0.12, 0), WOOD_DARK)
	k.add_box(Vector3(2.3, 0.06, 0.82), Vector3(0, 0.77, 0), WOOD)
	for i in 8:
		var c := RED if i % 2 == 0 else CREAM
		k.add_box(Vector3(2.34, 0.02, 0.1), Vector3(0, 0.815, -0.36 + i * 0.1), c)
	for i in 4:
		k.add_box(Vector3(0.14, 0.2, 0.84), Vector3(-1.0 + i * 0.66, 0.74, 0), RED if i % 2 == 0 else CREAM, Vector3.ZERO)
	for sx in [-0.6, 0.6]:
		for sz in [-0.22, 0.22]:
			k.add_cyl(0.13, 0.11, 0.025, Vector3(sx, 0.835, sz), Color(0.97, 0.97, 0.95), Vector3.ZERO, 10)
			k.add_cyl(0.04, 0.035, 0.1, Vector3(sx + 0.17, 0.88, sz), Color(0.8, 0.9, 0.95), Vector3.ZERO, 6)
	for i in mini(plates, 4):
		var sx := -0.6 if i % 2 == 0 else 0.6
		var sz := -0.22 if i < 2 else 0.22
		k.add_sphere(0.085, Vector3(sx, 0.88, sz), Color(0.66, 0.38, 0.18), Vector3(1.2, 0.6, 0.9))
		k.add_sphere(0.03, Vector3(sx + 0.06, 0.9, sz), GREEN, Vector3.ONE, 5)
	k.add_cyl(0.07, 0.09, 0.22, Vector3(0.0, 0.93, 0.0), Color(0.78, 0.52, 0.3), Vector3.ZERO, 8)
	k.add_sphere(0.14, Vector3(-0.2, 0.9, 0.05), Color(0.86, 0.66, 0.38), Vector3(1.4, 0.7, 0.8))
	return k


## Table complète : table + quatre chaises (deux de chaque côté).
static func table_set(plates := 0) -> PropKit:
	var k := table(plates)
	for sx in [-0.55, 0.55]:
		# Le dossier de la chaise est à son -Z : il doit être du côté opposé à la table, l'assise tournée vers elle.
		k.append(chair(), Transform3D(Basis.IDENTITY, Vector3(sx, 0, -0.78)))
		k.append(chair(), Transform3D(Basis.from_euler(Vector3(0, PI, 0)), Vector3(sx, 0, 0.78)))
	return k


## Broche à méchoui : deux chevalets, tige, agneau doré (corps, tête, oreilles, pattes ficelées) et manivelle.
static func spit(doneness := 1.0, burn := 0.0) -> PropKit:
	var k := PropKit.new()
	# La viande passe du rose cru au doré, puis au brun noirci si elle brûle.
	var gold := Color(0.93, 0.62, 0.55).lerp(Color(0.78, 0.46, 0.18), clampf(doneness, 0.0, 1.0)).lerp(Color(0.2, 0.12, 0.08), clampf(burn, 0.0, 1.0))
	var dark := gold.darkened(0.35)
	for sx in [-1.25, 1.25]:
		k.add_box(Vector3(0.07, 1.2, 0.07), Vector3(sx, 0.6, 0.4), IRON, Vector3(0.3, 0, 0))
		k.add_box(Vector3(0.07, 1.2, 0.07), Vector3(sx, 0.6, -0.4), IRON, Vector3(-0.3, 0, 0))
		k.add_box(Vector3(0.09, 0.09, 0.3), Vector3(sx, 1.15, 0), IRON)
	k.add_cyl(0.03, 0.03, 2.9, Vector3(0, 1.15, 0), IRON, Vector3(0, 0, PI / 2), 6)
	k.add_sphere(0.34, Vector3(0, 1.15, 0), gold, Vector3(2.0, 0.95, 1.0), 10)
	k.add_sphere(0.2, Vector3(0.78, 1.2, 0), dark, Vector3(1.1, 0.9, 0.9), 8)
	k.add_sphere(0.14, Vector3(1.0, 1.15, 0), gold, Vector3(1.3, 0.9, 0.8), 8)
	for sz in [-0.12, 0.12]:
		k.add_box(Vector3(0.03, 0.14, 0.05), Vector3(0.85, 1.38, sz), dark, Vector3(0, 0, 0.5))
	for sx in [-0.5, 0.5]:
		for sz in [-0.26, 0.26]:
			k.add_cyl(0.05, 0.035, 0.34, Vector3(sx, 1.0, sz), dark, Vector3(0, 0, 0.35 * sign(sz) * 0.0 + 0.2), 6)
	k.add_cyl(0.015, 0.015, 0.7, Vector3(0, 1.15, 0), Color(0.9, 0.85, 0.7), Vector3(PI / 2, 0, 0), 4)
	# Manivelle.
	k.add_box(Vector3(0.05, 0.4, 0.05), Vector3(-1.5, 1.15, 0), IRON, Vector3(0, 0, 0))
	k.add_box(Vector3(0.05, 0.05, 0.3), Vector3(-1.5, 1.35, 0.15), IRON)
	k.add_cyl(0.03, 0.03, 0.16, Vector3(-1.5, 1.35, 0.32), WOOD, Vector3(PI / 2, 0, 0), 6)
	return k


## Brasero : bac de tôle sur quatre pieds, braises incandescentes, grille.
static func brazier() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(2.8, 0.3, 0.9), Vector3(0, 0.45, 0), IRON)
	k.add_box(Vector3(2.9, 0.06, 1.0), Vector3(0, 0.62, 0), Color(0.28, 0.28, 0.3))
	for sx in [-1.3, 1.3]:
		for sz in [-0.38, 0.38]:
			k.add_box(Vector3(0.08, 0.3, 0.08), Vector3(sx, 0.15, sz), IRON)
	for i in 9:
		k.add_box(Vector3(0.28, 0.07, 0.6), Vector3(-1.2 + i * 0.3, 0.56, 0), Color(1.0, 0.42, 0.12), Vector3.ZERO, true)
	return k


## Tas de bois de la Saint-Jean : bûches empilées en cône, fagots et paille. Les flammes sont à part (`flames`).
static func pyre() -> PropKit:
	var k := PropKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	for layer in 5:
		var r := 1.9 - layer * 0.34
		var n := 8 - layer
		for i in n:
			var a := TAU * i / n + layer * 0.5
			k.add_cyl(0.11, 0.11, 2.6 - layer * 0.35, Vector3(cos(a) * r * 0.55, 0.15 + layer * 0.3, sin(a) * r * 0.55), WOOD if i % 2 == 0 else WOOD_DARK,
				Vector3(PI / 2 + sin(a) * 0.1, a + PI / 2, 0.0), 6)
	k.add_cyl(0.0, 0.9, 1.5, Vector3(0, 1.8, 0), STRAW, Vector3.ZERO, 8)
	for i in 6:
		var a := TAU * i / 6.0
		k.add_cyl(0.18, 0.18, 0.7, Vector3(cos(a) * 2.2, 0.2, sin(a) * 2.2), STRAW, Vector3(0, 0, PI / 2), 6)
	return k


## Flammes (lueur sans éclairage) : trois langues emboîtées, à animer par échelle.
static func flames() -> PropKit:
	var k := PropKit.new()
	k.add_cyl(0.0, 0.8, 2.3, Vector3(0, 2.3, 0), Color(1.0, 0.45, 0.1), Vector3.ZERO, 8, true)
	k.add_cyl(0.0, 0.5, 1.8, Vector3(0.1, 2.25, 0.05), Color(1.0, 0.7, 0.15), Vector3.ZERO, 8, true)
	k.add_cyl(0.0, 0.25, 1.2, Vector3(-0.05, 2.1, 0.0), Color(1.0, 0.92, 0.5), Vector3.ZERO, 8, true)
	return k


## Guirlande de fanions entre deux points (repère local : de (0,0,0) à `span` sur X, flèche de 0,5 m).
static func bunting(span := 6.0) -> PropKit:
	var k := PropKit.new()
	var cols := [RED, Color(0.96, 0.8, 0.25), Color(0.3, 0.6, 0.85), CREAM]
	var n := int(span / 0.5)
	k.add_cyl(0.012, 0.012, span, Vector3(span / 2.0, 0, 0), Color(0.2, 0.15, 0.1), Vector3(0, 0, PI / 2), 4)
	for i in n:
		var x := (i + 0.5) * span / n
		var sag := -0.5 * (1.0 - pow(2.0 * x / span - 1.0, 2.0))
		k.add_box(Vector3(0.26, 0.26, 0.015), Vector3(x, sag - 0.14, 0), cols[i % 4], Vector3(0, 0, PI / 4))
	return k


# --- Animaux --------------------------------------------------------------------------------------------------------------------------

## Chien errant : corps, poitrail, tête, museau, truffe, oreilles tombantes, quatre pattes, queue en panache.
static func dog() -> PropKit:
	var k := PropKit.new()
	var fur := Color(0.72, 0.5, 0.28)
	var dark := Color(0.4, 0.26, 0.14)
	k.add_sphere(0.24, Vector3(0, 0.5, 0), fur, Vector3(1.0, 0.85, 1.9))
	k.add_sphere(0.2, Vector3(0, 0.55, 0.3), CREAM, Vector3(0.9, 0.9, 0.8))
	k.add_sphere(0.17, Vector3(0, 0.72, 0.52), fur, Vector3(1.0, 1.0, 1.0))
	k.add_box(Vector3(0.11, 0.1, 0.2), Vector3(0, 0.66, 0.68), CREAM)
	k.add_sphere(0.035, Vector3(0, 0.7, 0.79), Color(0.08, 0.07, 0.07), Vector3.ONE, 5)
	for sx in [-1.0, 1.0]:
		k.add_box(Vector3(0.05, 0.16, 0.1), Vector3(sx * 0.14, 0.74, 0.46), dark, Vector3(0, 0, sx * 0.4))
		for sz in [-0.3, 0.32]:
			k.add_cyl(0.045, 0.035, 0.36, Vector3(sx * 0.12, 0.2, sz), dark if sz > 0 else fur, Vector3.ZERO, 6)
	k.add_cyl(0.03, 0.07, 0.4, Vector3(0, 0.66, -0.52), fur, Vector3(-0.9, 0, 0), 6)
	return k


## Agneau à la laine bouclée (grappe de sphères), tête sombre et pattes fines.
static func lamb() -> PropKit:
	var k := PropKit.new()
	var wool := Color(0.95, 0.93, 0.86)
	var face := Color(0.25, 0.2, 0.18)
	for i in 9:
		var a := TAU * i / 9.0
		k.add_sphere(0.17, Vector3(cos(a) * 0.17, 0.52 + (i % 2) * 0.08, sin(a) * 0.28), wool, Vector3(1, 0.95, 1), 6)
	k.add_sphere(0.28, Vector3(0, 0.56, 0), wool, Vector3(1.0, 0.9, 1.5), 8)
	k.add_sphere(0.14, Vector3(0, 0.68, 0.42), face, Vector3(0.9, 1.0, 1.1), 8)
	for sx in [-1.0, 1.0]:
		k.add_box(Vector3(0.12, 0.05, 0.08), Vector3(sx * 0.15, 0.74, 0.38), face, Vector3(0, 0, sx * 0.3))
		for sz in [-0.22, 0.22]:
			k.add_cyl(0.03, 0.025, 0.3, Vector3(sx * 0.12, 0.15, sz), face, Vector3.ZERO, 5)
	return k


## Caisse de charbon de bois : planches, charbon noir et un sac.
static func charcoal() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(0.8, 0.5, 0.55), Vector3(0, 0.25, 0), WOOD)
	k.add_box(Vector3(0.7, 0.06, 0.45), Vector3(0, 0.52, 0), Color(0.1, 0.1, 0.11))
	for i in 5:
		k.add_box(Vector3(0.14, 0.1, 0.12), Vector3(-0.28 + i * 0.14, 0.58 + (i % 2) * 0.05, (i % 3 - 1) * 0.1), Color(0.14, 0.14, 0.15), Vector3(0.2 * i, 0.3 * i, 0.1))
	k.add_sphere(0.3, Vector3(0.7, 0.28, 0.1), Color(0.72, 0.6, 0.4), Vector3(1.0, 0.9, 0.7), 8)
	return k


# --- Ferme (mission 05) ------------------------------------------------------------------------------------------------------------

## Vache normande : corps en barrique arrondi (poitrail, ventre, croupe), cou et tête à mufle rose, yeux cerclés de brun, oreilles
## horizontales, petites cornes, pis à quatre trayons, queue à houppe, pattes à jarret et sabots, taches brunes irrégulières.
## L'avant est +Z, l'origine au sol ; hauteur au garrot 1,6 m. `variant` 1 : Marguerite, plus sombre, avec sa cloche dorée au cou.
## `legs` à faux : sans les pattes (Cow les ajoute en nœuds articulés, voir `cow_leg`).
const COW_HIP := 0.72                  # hauteur de la hanche : pivot des pattes articulées

static func cow(variant := 0, legs := true) -> PropKit:
	var k := PropKit.new()
	var white := Color(0.95, 0.93, 0.88) if variant == 0 else Color(0.82, 0.78, 0.72)
	var brown := Color(0.52, 0.31, 0.17) if variant == 0 else Color(0.32, 0.2, 0.12)
	var pink := Color(0.93, 0.66, 0.66)
	var dark := Color(0.16, 0.12, 0.11)
	# Tronc : poitrail, flanc, croupe plus étroite, ventre qui pend.
	k.add_sphere(0.5, Vector3(0, 1.14, 0.42), white, Vector3(0.92, 1.0, 1.12), 12)
	k.add_sphere(0.49, Vector3(0, 1.12, -0.4), white, Vector3(0.9, 0.98, 1.12), 12)
	k.add_sphere(0.5, Vector3(0, 1.08, 0.0), white, Vector3(0.94, 0.95, 1.55), 12)
	k.add_sphere(0.28, Vector3(0, 1.58, 0.5), white, Vector3(1.0, 0.3, 1.5), 8)            # garrot
	# Taches brunes irrégulières (mordent sur la peau blanche).
	k.add_sphere(0.3, Vector3(0.3, 1.22, 0.12), brown, Vector3(0.62, 0.95, 1.3), 8)
	k.add_sphere(0.34, Vector3(-0.3, 1.08, -0.32), brown, Vector3(0.62, 0.9, 1.15), 8)
	k.add_sphere(0.24, Vector3(0.06, 1.58, -0.18), brown, Vector3(1.1, 0.5, 1.3), 7)
	k.add_sphere(0.2, Vector3(-0.3, 1.38, 0.55), brown, Vector3(0.6, 0.9, 1.0), 7)
	k.add_sphere(0.17, Vector3(0.3, 1.0, 0.7), brown, Vector3(0.6, 0.9, 0.9), 6)
	k.add_sphere(0.17, Vector3(0.32, 1.28, -0.66), brown, Vector3(0.6, 0.9, 1.0), 6)
	# Pis et trayons.
	k.add_sphere(0.17, Vector3(0, 0.72, -0.52), pink, Vector3(1.05, 0.75, 1.15), 8)
	for sx in [-0.06, 0.06]:
		for sz in [-0.45, -0.6]:
			k.add_cyl(0.018, 0.024, 0.09, Vector3(sx, 0.6, sz), pink, Vector3.ZERO, 5)
	# Cou, tête, mufle.
	k.add_cyl(0.19, 0.27, 0.68, Vector3(0, 1.33, 1.06), white, Vector3(1.2, 0, 0), 8)
	k.add_sphere(0.23, Vector3(0, 1.24, 1.42), white, Vector3(0.86, 1.0, 1.15), 10)
	k.add_sphere(0.16, Vector3(0, 1.12, 1.65), pink, Vector3(1.15, 0.9, 0.9), 9)
	k.add_box(Vector3(0.18, 0.025, 0.04), Vector3(0, 1.05, 1.76), Color(0.75, 0.45, 0.45))
	for sx in [-1.0, 1.0]:
		k.add_sphere(0.03, Vector3(sx * 0.065, 1.15, 1.78), dark, Vector3.ONE, 5)          # narines
		k.add_sphere(0.115, Vector3(sx * 0.165, 1.3, 1.41), brown, Vector3(0.6, 1.0, 1.15), 7)  # lunettes brunes
		k.add_sphere(0.034, Vector3(sx * 0.2, 1.3, 1.46), dark, Vector3.ONE, 5)           # œil
		k.add_sphere(0.1, Vector3(sx * 0.3, 1.3, 1.29), brown, Vector3(1.7, 0.35, 0.85), 6)  # oreille à plat
		k.add_cyl(0.015, 0.032, 0.17, Vector3(sx * 0.15, 1.47, 1.32), CREAM, Vector3(0, 0, sx * -0.55), 5)  # corne
	k.add_sphere(0.1, Vector3(0, 1.45, 1.31), white, Vector3(1.2, 0.7, 1.0), 6)             # toupet
	k.add_box(Vector3(0.05, 0.06, 0.02), Vector3(0.36, 1.29, 1.24), Color(0.95, 0.8, 0.2))  # étiquette d'oreille
	# Queue : fine, plaquée à la croupe, houppe brune.
	k.add_cyl(0.022, 0.032, 0.9, Vector3(0, 1.0, -0.99), white, Vector3(0.08, 0, 0), 5)
	k.add_sphere(0.07, Vector3(0, 0.5, -1.04), brown, Vector3(1, 1.6, 1), 5)
	if variant == 1:
		k.add_box(Vector3(0.4, 0.05, 0.07), Vector3(0, 1.08, 0.9), Color(0.4, 0.25, 0.15), Vector3(0.35, 0, 0))
		k.add_cyl(0.1, 0.12, 0.14, Vector3(0, 0.94, 0.98), Color(0.95, 0.75, 0.2), Vector3.ZERO, 8)
	if legs:
		for sx in [-1.0, 1.0]:
			k.append(cow_leg(variant, false), Transform3D(Basis.IDENTITY, Vector3(sx * 0.27, 0, 0.58)))
			k.append(cow_leg(variant, true), Transform3D(Basis.IDENTITY, Vector3(sx * 0.27, 0, -0.55)))
	return k


## Une patte de vache, en repère du sol (hanche à `COW_HIP`) : cuisse, canon, sabot ; `rear` : jarret coudé en arrière.
static func cow_leg(variant := 0, rear := false) -> PropKit:
	var k := PropKit.new()
	var white := Color(0.95, 0.93, 0.88) if variant == 0 else Color(0.82, 0.78, 0.72)
	var dark := Color(0.2, 0.17, 0.15)
	var tilt := -0.18 if rear else 0.0
	k.add_cyl(0.11, 0.07, 0.44, Vector3(0, COW_HIP - 0.22, 0), white, Vector3(-tilt, 0, 0), 7)
	k.add_cyl(0.055, 0.045, 0.26, Vector3(0, 0.17, -0.04 if rear else 0.0), white, Vector3(tilt * -0.4, 0, 0), 6)
	k.add_cyl(0.06, 0.068, 0.09, Vector3(0, 0.045, -0.035 if rear else 0.0), dark, Vector3.ZERO, 6)
	return k


## Enclos de ferme : clôture sur trois côtés (côté +Z ouvert, porte de 4,4 m), auge et botte de foin au fond.
## `ground` : Callable (x, z locaux) -> hauteur du terrain relative à l'origine du prop ; vide = sol plat. Poteaux et lisses suivent le relief :
## chaque poteau est posé à la hauteur du sol (il descend de 0,5 m dessous pour ne jamais flotter) et chaque lisse est inclinée entre deux poteaux.
static func pen(half := 6.0, ground := Callable()) -> PropKit:
	var k := PropKit.new()
	var n := int(half * 2.0 / 2.0)
	for i in n + 1:
		var t := -half + i * 2.0
		for pt in [Vector2(t, -half), Vector2(-half, t), Vector2(half, t)]:
			var g := pen_ground(ground, pt.x, pt.y)
			k.add_box(Vector3(0.14, 1.7, 0.14), Vector3(pt.x, g + 0.35, pt.y), WOOD_DARK)     # 0,5 m enterré + 1,2 m visible
	var rails := pen_rails(half)
	for r in rails:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		for h in [0.45, 0.95]:
			for seg in pen_rail(a, b, ground, h):
				k.add_box(seg[0], seg[1], WOOD, seg[2])
	for sx in [-2.2, 2.2]:
		var gg := pen_ground(ground, sx, half)
		k.add_box(Vector3(0.2, 2.1, 0.2), Vector3(sx, gg + 0.55, half), WOOD_DARK)         # montant de porte : 0,5 m enterré + 1,6 m
		k.add_box(Vector3(0.26, 0.06, 0.26), Vector3(sx, gg + 1.62, half), WOOD)
	var gt := pen_ground(ground, 0.0, -half + 1.0)
	k.add_box(Vector3(2.2, 0.4, 0.55), Vector3(0, gt + 0.2, -half + 1.0), WOOD)
	k.add_box(Vector3(2.0, 0.06, 0.4), Vector3(0, gt + 0.38, -half + 1.0), Color(0.3, 0.5, 0.75))
	k.append(hay_bale(), Transform3D(Basis(Vector3.UP, 0.5), Vector3(-half + 1.4, pen_ground(ground, -half + 1.4, -half + 1.6), -half + 1.6)))
	return k


## Tronçons de clôture entre poteaux [a, b] (x, z locaux) : fond et côtés par pas de 2 m, devant deux tronçons de 3,8 m de part et d'autre de l'entrée (en 2 pas).
static func pen_rails(half: float) -> Array:
	var rails: Array = []
	var n := int(half * 2.0 / 2.0)
	for i in n:
		var t0 := -half + i * 2.0
		rails.append([Vector2(t0, -half), Vector2(t0 + 2.0, -half)])
		rails.append([Vector2(-half, t0), Vector2(-half, t0 + 2.0)])
		rails.append([Vector2(half, t0), Vector2(half, t0 + 2.0)])
	for sx in [-1.0, 1.0]:
		var xa: float = sx * 2.2
		var xb: float = sx * half
		for j in 2:
			rails.append([Vector2(lerpf(xa, xb, float(j) / 2.0), half), Vector2(lerpf(xa, xb, float(j + 1) / 2.0), half)])
	return rails


static func pen_ground(ground: Callable, x: float, z: float) -> float:
	return float(ground.call(x, z)) if ground.is_valid() else 0.0


## Une lisse entre deux poteaux a et b (x, z locaux) à `h` m au-dessus du sol : [[taille, position, rotation euler]]. Fonction pure.
static func pen_rail(a: Vector2, b: Vector2, ground: Callable, h: float) -> Array:
	var ya := pen_ground(ground, a.x, a.y) + h
	var yb := pen_ground(ground, b.x, b.y) + h
	var run := a.distance_to(b)
	var length := sqrt(run * run + (yb - ya) * (yb - ya))
	var mid := Vector3((a.x + b.x) / 2.0, (ya + yb) / 2.0, (a.y + b.y) / 2.0)
	var yaw := atan2(-(b.y - a.y), b.x - a.x)                              # lisse le long de +X tournée vers b
	var pitch := atan2(yb - ya, run)
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), pitch)
	return [[Vector3(length, 0.1, 0.06), mid, basis.get_euler()]]


## Vantail de porte d'enclos (2,2 m, charnière à l'origine, s'étend vers +X).
static func gate_leaf() -> PropKit:
	var k := PropKit.new()
	for h in [0.3, 0.7, 1.1]:
		k.add_box(Vector3(2.1, 0.1, 0.06), Vector3(1.1, h, 0), WOOD)
	k.add_box(Vector3(0.1, 1.2, 0.08), Vector3(0.05, 0.6, 0), WOOD_DARK)
	k.add_box(Vector3(0.1, 1.2, 0.08), Vector3(2.15, 0.6, 0), WOOD_DARK)
	k.add_box(Vector3(2.2, 0.08, 0.05), Vector3(1.1, 0.7, 0.0), WOOD_DARK, Vector3(0, 0, 0.5))
	return k


# --- Supermarché (mission 06) -------------------------------------------------------------------------------------------------------------

const PRODUCT_COLORS := [Color(0.9, 0.3, 0.25), Color(0.95, 0.8, 0.25), Color(0.3, 0.6, 0.85), Color(0.35, 0.7, 0.4), Color(0.95, 0.95, 0.9), Color(0.8, 0.5, 0.2), Color(0.7, 0.4, 0.75)]


## Gondole double face : montants, quatre niveaux, produits de couleurs variées (déterministe selon `seed`), tête de gondole.
## `length` le long de X, profondeur 1 m (Z), hauteur 1,8 m.
static func shelf(length := 6.0, seed := 1) -> PropKit:
	var k := PropKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	k.add_box(Vector3(length, 0.12, 1.0), Vector3(0, 0.06, 0), Color(0.78, 0.78, 0.8))
	var posts := int(length / 2.0) + 1
	for i in posts:
		var x := -length / 2.0 + i * (length / float(posts - 1))
		k.add_box(Vector3(0.06, 1.8, 0.06), Vector3(x, 0.9, -0.45), Color(0.45, 0.47, 0.52))
		k.add_box(Vector3(0.06, 1.8, 0.06), Vector3(x, 0.9, 0.45), Color(0.45, 0.47, 0.52))
	k.add_box(Vector3(0.05, 1.7, 0.9), Vector3(0, 0.9, 0), Color(0.85, 0.85, 0.88))
	for lv in 4:
		var y := 0.3 + lv * 0.42
		k.add_box(Vector3(length, 0.04, 0.95), Vector3(0, y, 0), Color(0.82, 0.82, 0.85))
		var x := -length / 2.0 + 0.3
		while x < length / 2.0 - 0.3:
			var w := rng.randf_range(0.18, 0.4)
			var h := rng.randf_range(0.18, 0.34)
			var col: Color = PRODUCT_COLORS[rng.randi() % PRODUCT_COLORS.size()]
			for side in [-1.0, 1.0]:
				k.add_box(Vector3(w, h, 0.28), Vector3(x + w / 2.0, y + 0.02 + h / 2.0, side * 0.27), col)
				k.add_box(Vector3(w * 0.8, h * 0.25, 0.01), Vector3(x + w / 2.0, y + 0.02 + h * 0.55, side * 0.415), CREAM)
			x += w + 0.04
	k.add_box(Vector3(length + 0.1, 0.18, 1.05), Vector3(0, 1.88, 0), Color(0.25, 0.5, 0.35))
	return k


## Meuble réfrigéré de fond de magasin : caisson blanc, portes vitrées, laitages et fromages, bandeau bleu.
static func fridge(length := 8.0) -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(length, 2.1, 0.9), Vector3(0, 1.05, 0), Color(0.93, 0.94, 0.95))
	var n := int(length / 1.0)
	for i in n:
		var x := -length / 2.0 + 0.5 + i
		k.add_box(Vector3(0.9, 1.7, 0.03), Vector3(x, 1.0, 0.46), Color(0.7, 0.85, 0.95))
		for lv in 3:
			for j in 3:
				k.add_box(Vector3(0.22, 0.2, 0.2), Vector3(x - 0.27 + j * 0.27, 0.35 + lv * 0.5, 0.3), PRODUCT_COLORS[(i + lv * 2 + j) % PRODUCT_COLORS.size()])
	k.add_box(Vector3(length, 0.3, 0.95), Vector3(0, 2.25, 0), Color(0.25, 0.45, 0.8))
	return k


## Comptoir de boulangerie : vitrine, corbeille de baguettes, pains ronds, balance.
static func bakery(length := 4.0) -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(length, 1.0, 0.9), Vector3(0, 0.5, 0), WOOD)
	k.add_box(Vector3(length, 0.06, 1.0), Vector3(0, 1.03, 0), Color(0.9, 0.88, 0.82))
	k.add_box(Vector3(length - 0.2, 0.55, 0.04), Vector3(0, 1.35, 0.4), Color(0.75, 0.88, 0.95))
	for i in 7:
		k.add_cyl(0.045, 0.045, 0.8, Vector3(-length / 2.0 + 0.4 + i * 0.12, 1.2, -0.12), Color(0.82, 0.55, 0.22), Vector3(0.3, 0, 0.9 + i * 0.05), 6)
	for i in 4:
		k.add_sphere(0.14, Vector3(0.3 + i * 0.32, 1.17, 0.05), Color(0.78, 0.5, 0.2), Vector3(1, 0.7, 1), 7)
	k.add_box(Vector3(0.5, 0.05, 0.4), Vector3(-length / 2.0 + 0.4, 1.09, 0.2), Color(0.5, 0.52, 0.56))
	k.add_box(Vector3(length, 0.28, 0.95), Vector3(0, 1.95, -0.05), Color(0.82, 0.55, 0.25))
	return k


## Caisse : meuble, tapis roulant sombre, caisse enregistreuse à écran, scanner, séparateur, sac.
static func checkout() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(2.6, 0.9, 0.7), Vector3(0, 0.45, 0), Color(0.88, 0.88, 0.9))
	k.add_box(Vector3(1.6, 0.05, 0.55), Vector3(-0.4, 0.92, 0), Color(0.15, 0.15, 0.17))
	k.add_box(Vector3(0.5, 0.42, 0.4), Vector3(0.85, 1.1, 0.05), Color(0.35, 0.37, 0.42))
	k.add_box(Vector3(0.36, 0.26, 0.03), Vector3(0.85, 1.42, 0.0), Color(0.3, 0.8, 0.5), Vector3(-0.25, 0, 0), true)
	k.add_box(Vector3(0.3, 0.04, 0.22), Vector3(0.1, 0.96, 0.18), Color(0.7, 0.9, 1.0), Vector3.ZERO, true)
	k.add_box(Vector3(0.03, 0.16, 0.5), Vector3(0.35, 1.02, 0), Color(0.9, 0.5, 0.2))
	k.add_box(Vector3(2.8, 0.1, 0.8), Vector3(0, 0.9, 0), Color(0.6, 0.62, 0.66))
	k.add_cyl(0.02, 0.02, 1.6, Vector3(1.25, 1.7, 0.3), Color(0.35, 0.37, 0.42), Vector3.ZERO, 5)
	k.add_box(Vector3(0.8, 0.22, 0.06), Vector3(1.25, 2.55, 0.3), Color(0.25, 0.5, 0.35))
	return k


## Chariot de courses : panier en fil, poignée, quatre roulettes, siège enfant.
static func caddie() -> PropKit:
	var k := PropKit.new()
	var metal := Color(0.62, 0.64, 0.68)
	k.add_box(Vector3(0.55, 0.04, 0.95), Vector3(0, 0.38, 0.05), metal)
	for sx in [-1.0, 1.0]:
		k.add_box(Vector3(0.03, 0.45, 0.95), Vector3(sx * 0.27, 0.62, 0.05), metal)
		k.add_box(Vector3(0.03, 0.45, 0.03), Vector3(sx * 0.27, 0.62, 0.52), metal, Vector3(0, 0, 0))
	k.add_box(Vector3(0.55, 0.45, 0.03), Vector3(0, 0.62, 0.52), metal)
	k.add_box(Vector3(0.55, 0.03, 0.03), Vector3(0, 0.95, -0.42), Color(0.9, 0.3, 0.25))
	k.add_box(Vector3(0.03, 0.55, 0.03), Vector3(-0.27, 0.68, -0.42), metal)
	k.add_box(Vector3(0.03, 0.55, 0.03), Vector3(0.27, 0.68, -0.42), metal)
	for sx in [-1.0, 1.0]:
		for sz in [-0.4, 0.45]:
			k.add_cyl(0.05, 0.05, 0.04, Vector3(sx * 0.22, 0.05, sz), IRON, Vector3(0, 0, PI / 2), 6)
	return k


## Panneau d'entrée à deux montants (le texte est un Label3D posé par le constructeur).
static func super_sign() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(9.0, 1.4, 0.3), Vector3(0, 0, 0), Color(0.88, 0.2, 0.2))
	k.add_box(Vector3(9.2, 0.12, 0.35), Vector3(0, 0.74, 0), CREAM)
	k.add_box(Vector3(9.2, 0.12, 0.35), Vector3(0, -0.74, 0), CREAM)
	return k


# --- Fête de la pomme (mission 07) ---------------------------------------------------------------------------------------------------------

const APPLE_RED := Color(0.85, 0.2, 0.18)
const APPLE_GREEN := Color(0.62, 0.78, 0.25)


## Cageot de pommes : caisse à claire-voie et deux couches de pommes rouges et vertes avec leur queue.
static func apple_crate() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(0.6, 0.04, 0.4), Vector3(0, 0.02, 0), WOOD)
	for sx in [-0.3, 0.3]:
		k.add_box(Vector3(0.04, 0.3, 0.4), Vector3(sx, 0.17, 0), WOOD_DARK)
	for sz in [-0.2, 0.2]:
		k.add_box(Vector3(0.6, 0.3, 0.04), Vector3(0, 0.17, sz), WOOD_DARK)
	for i in 6:
		var x := -0.2 + (i % 3) * 0.2
		var z := -0.09 + (i / 3) * 0.18
		var col := APPLE_RED if i % 2 == 0 else APPLE_GREEN
		k.add_sphere(0.09, Vector3(x, 0.32, z), col, Vector3(1, 0.9, 1), 7)
		k.add_cyl(0.008, 0.008, 0.05, Vector3(x, 0.42, z), WOOD_DARK, Vector3.ZERO, 4)
	return k


## Stand de la fête de la pomme : pressoir à vis, tonneaux, cageots, comptoir à gobelets, cruche de jus « maison », toile rayée.
static func cider_press() -> PropKit:
	var k := PropKit.new()
	# Pressoir : cuve de bois cerclée, vis centrale, volant.
	k.add_cyl(0.7, 0.75, 0.9, Vector3(-2.4, 0.45, 0), WOOD, Vector3.ZERO, 12)
	for y in [0.15, 0.45, 0.75]:
		k.add_cyl(0.78, 0.78, 0.05, Vector3(-2.4, y, 0), IRON, Vector3.ZERO, 12)
	k.add_cyl(0.06, 0.06, 1.4, Vector3(-2.4, 1.6, 0), IRON, Vector3.ZERO, 6)
	k.add_box(Vector3(1.4, 0.07, 0.07), Vector3(-2.4, 2.25, 0), WOOD_DARK)
	k.add_sphere(0.09, Vector3(-1.7, 2.25, 0), IRON, Vector3.ONE, 6)
	k.add_sphere(0.09, Vector3(-3.1, 2.25, 0), IRON, Vector3.ONE, 6)
	k.add_box(Vector3(0.9, 0.05, 0.5), Vector3(-2.4, 1.0, 0), WOOD_DARK)
	# Comptoir et gobelets.
	k.add_box(Vector3(3.2, 1.0, 0.9), Vector3(0.6, 0.5, 0.0), WOOD)
	k.add_box(Vector3(3.4, 0.07, 1.05), Vector3(0.6, 1.03, 0.0), Color(0.92, 0.9, 0.82))
	for i in 5:
		k.add_cyl(0.045, 0.035, 0.11, Vector3(-0.6 + i * 0.2, 1.12, 0.3), Color(0.95, 0.95, 0.92), Vector3.ZERO, 8)
	# Cruche de jus de pomme (un peu trop vif : bouchon qui a sauté).
	k.add_cyl(0.13, 0.16, 0.38, Vector3(1.6, 1.25, 0.1), Color(0.8, 0.58, 0.25), Vector3.ZERO, 10)
	k.add_cyl(0.06, 0.1, 0.12, Vector3(1.6, 1.5, 0.1), Color(0.8, 0.58, 0.25), Vector3.ZERO, 8)
	k.add_sphere(0.05, Vector3(1.74, 1.62, 0.1), Color(0.9, 0.85, 0.6), Vector3.ONE, 5)
	# Toile rayée et mâts.
	for sx in [-0.9, 2.1]:
		k.add_box(Vector3(0.1, 2.6, 0.1), Vector3(sx, 1.3, -0.5), WOOD_DARK)
	for i in 8:
		k.add_box(Vector3(0.45, 0.06, 1.7), Vector3(-0.7 + i * 0.45 - 0.0, 2.68 - 0.0, -0.1), RED if i % 2 == 0 else CREAM, Vector3(0.25, 0, 0))
	# Tonneaux et cageots autour.
	for spec in [[Vector3(3.0, 0, 0.6), 0.0], [Vector3(3.2, 0, -0.2), 0.7]]:
		k.append(barrel(), Transform3D(Basis(Vector3.UP, spec[1]), spec[0]))
	for i in 3:
		k.append(apple_crate(), Transform3D(Basis(Vector3.UP, 0.15 * i), Vector3(-0.8 + (i % 2) * 0.7, 0.0 + (i / 2) * 0.32, 1.4)))
	k.append(apple_crate(), Transform3D(Basis(Vector3.UP, 0.4), Vector3(1.6, 0, 1.5)))
	return k


## Cabine de toilettes publiques : caisson vert, toit plat, porte à verrou, voyant « OCCUPÉ » rouge, pictogramme.
static func wc_cabin() -> PropKit:
	var k := PropKit.new()
	var green := Color(0.28, 0.5, 0.36)
	k.add_box(Vector3(1.4, 2.4, 1.4), Vector3(0, 1.2, 0), green)
	k.add_box(Vector3(1.6, 0.12, 1.6), Vector3(0, 2.46, 0), green.darkened(0.2))
	k.add_box(Vector3(0.85, 2.0, 0.06), Vector3(0, 1.05, 0.72), green.lightened(0.25))
	k.add_box(Vector3(0.08, 0.14, 0.04), Vector3(0.3, 1.05, 0.77), Color(0.9, 0.9, 0.85))
	k.add_box(Vector3(0.3, 0.14, 0.04), Vector3(0, 1.95, 0.77), Color(0.9, 0.2, 0.2), Vector3.ZERO, true)
	k.add_box(Vector3(0.5, 0.5, 0.03), Vector3(0, 1.55, 0.75), Color(0.95, 0.95, 0.9))
	k.add_cyl(0.07, 0.07, 0.14, Vector3(0, 1.72, 0.78), Color(0.2, 0.3, 0.6), Vector3(PI / 2, 0, 0), 8)
	k.add_box(Vector3(0.18, 0.28, 0.03), Vector3(0, 1.45, 0.78), Color(0.2, 0.3, 0.6))
	return k


## Pot de fleurs (la clé de secours est dessous) : terre cuite, terre, géraniums rouges.
static func flowerpot() -> PropKit:
	var k := PropKit.new()
	k.add_cyl(0.22, 0.15, 0.3, Vector3(0, 0.15, 0), Color(0.78, 0.4, 0.25), Vector3.ZERO, 10)
	k.add_cyl(0.24, 0.24, 0.05, Vector3(0, 0.31, 0), Color(0.72, 0.36, 0.22), Vector3.ZERO, 10)
	k.add_cyl(0.19, 0.19, 0.03, Vector3(0, 0.33, 0), Color(0.25, 0.17, 0.11), Vector3.ZERO, 10)
	for i in 5:
		var a := TAU * i / 5.0
		k.add_cyl(0.012, 0.012, 0.22, Vector3(cos(a) * 0.07, 0.45, sin(a) * 0.07), GREEN, Vector3.ZERO, 4)
		k.add_sphere(0.07, Vector3(cos(a) * 0.09, 0.6 + (i % 2) * 0.03, sin(a) * 0.09), Color(0.9, 0.2, 0.25), Vector3(1, 0.8, 1), 6)
	return k

# --- Mission 08 : l'oie, la voie ferrée et le train ---------------------------------------------------------------------------------------

## Oie (+Z = devant) : corps ovale, cou, tête, bec orange, queue, ailes repliées et pattes. `variant` 0 : blanche, 1 : grise, 2 : meneuse (collier rouge).
static func goose(variant := 0, sign := false) -> PropKit:
	var k := PropKit.new()
	var body := Color(0.97, 0.96, 0.92) if variant != 1 else Color(0.66, 0.64, 0.6)
	var wing := Color(0.9, 0.89, 0.84) if variant != 1 else Color(0.5, 0.48, 0.45)
	var orange := Color(0.96, 0.58, 0.12)
	k.add_sphere(0.24, Vector3(0, 0.5, 0), body, Vector3(0.85, 0.82, 1.45), 9)
	k.add_sphere(0.17, Vector3(0, 0.55, -0.3), body, Vector3(0.9, 0.9, 1.1), 8)                       # croupion
	k.add_box(Vector3(0.12, 0.05, 0.22), Vector3(0, 0.66, -0.52), body, Vector3(-0.35, 0, 0))          # queue
	k.add_cyl(0.07, 0.1, 0.55, Vector3(0, 0.85, 0.28), body, Vector3(0.3, 0, 0), 7)                    # cou
	k.add_sphere(0.1, Vector3(0, 1.13, 0.4), body, Vector3(0.9, 0.95, 1.1), 8)                          # tête
	k.add_box(Vector3(0.09, 0.05, 0.16), Vector3(0, 1.1, 0.53), orange)                                # bec
	k.add_box(Vector3(0.07, 0.03, 0.08), Vector3(0, 1.14, 0.5), orange)
	for sx in [-1.0, 1.0]:
		k.add_sphere(0.022, Vector3(sx * 0.07, 1.16, 0.45), Color(0.05, 0.04, 0.04), Vector3.ONE, 4)   # yeux
		k.add_sphere(0.2, Vector3(sx * 0.19, 0.52, -0.02), wing, Vector3(0.28, 0.6, 1.35), 7)          # ailes repliées
		k.add_cyl(0.022, 0.03, 0.3, Vector3(sx * 0.09, 0.2, 0.0), orange, Vector3.ZERO, 5)             # pattes
		k.add_box(Vector3(0.1, 0.02, 0.15), Vector3(sx * 0.09, 0.02, 0.05), orange)                    # pieds palmés
	if variant == 2:
		k.add_cyl(0.085, 0.09, 0.07, Vector3(0, 0.78, 0.33), Color(0.85, 0.2, 0.2), Vector3(0.3, 0, 0), 8)   # collier rouge
	# Gilet jaune des grévistes : une bande fluo autour du corps et deux bandes réfléchissantes.
	var fluo := Color(0.98, 0.9, 0.05)
	k.add_sphere(0.285, Vector3(0, 0.5, 0.02), fluo, Vector3(0.97, 0.78, 0.8), 10)
	k.add_sphere(0.292, Vector3(0, 0.47, -0.02), Color(0.88, 0.9, 0.92), Vector3(0.97, 0.14, 0.72), 10)
	k.add_sphere(0.29, Vector3(0, 0.56, 0.06), Color(0.88, 0.9, 0.92), Vector3(0.97, 0.11, 0.7), 10)
	if sign:           # pancarte : un piquet, une planche crème cernée de rouge (le slogan est un Label3D ajouté par la mission)
		k.add_cyl(0.018, 0.02, 1.25, Vector3(0.36, 0.62, 0.18), Color(0.5, 0.36, 0.22), Vector3.ZERO, 5)
		k.add_box(Vector3(0.62, 0.42, 0.03), Vector3(0.36, 1.32, 0.18), Color(0.85, 0.15, 0.12))
		k.add_box(Vector3(0.56, 0.36, 0.034), Vector3(0.36, 1.32, 0.18), Color(0.97, 0.94, 0.82))
	return k


## Poule (+Z = devant) : corps rond, tête, bec, crête et barbillon rouges, queue relevée, pattes. ~0,6 m de haut ; `col` = plumage.
static func hen(col: Color = Color(0.96, 0.94, 0.88)) -> PropKit:
	var k := PropKit.new()
	k.add_sphere(0.26, Vector3(0, 0.36, 0), col, Vector3(0.85, 0.85, 1.15), 9)
	k.add_sphere(0.1, Vector3(0, 0.62, 0.22), col, Vector3(0.9, 1.0, 1.0), 8)
	k.add_box(Vector3(0.05, 0.04, 0.1), Vector3(0, 0.6, 0.34), Color(0.96, 0.58, 0.12))
	k.add_box(Vector3(0.03, 0.09, 0.12), Vector3(0, 0.74, 0.22), Color(0.82, 0.15, 0.12))
	k.add_sphere(0.03, Vector3(0, 0.54, 0.3), Color(0.82, 0.15, 0.12), Vector3(0.7, 1.4, 0.7), 5)
	k.add_sphere(0.012, Vector3(0.05, 0.64, 0.29), Color(0.05, 0.04, 0.04), Vector3.ONE, 4)
	k.add_sphere(0.012, Vector3(-0.05, 0.64, 0.29), Color(0.05, 0.04, 0.04), Vector3.ONE, 4)
	k.add_box(Vector3(0.18, 0.2, 0.05), Vector3(0, 0.5, -0.3), col.darkened(0.08), Vector3(-0.5, 0, 0))
	for sx in [-1.0, 1.0]:
		k.add_cyl(0.012, 0.016, 0.18, Vector3(sx * 0.07, 0.09, 0.0), Color(0.96, 0.58, 0.12), Vector3.ZERO, 4)
	return k


## Un mètre de voie : traverse en bois, deux rails d'acier et un peu de ballast (placé tous les mètres par `RailLine`).
static func rail_tie() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(3.0, 0.16, 0.34), Vector3(0, 0.08, 0), Color(0.42, 0.3, 0.2))
	for sx in [-0.72, 0.72]:
		k.add_box(Vector3(0.1, 0.16, 1.08), Vector3(sx, 0.24, 0), Color(0.55, 0.57, 0.6))
		k.add_box(Vector3(0.2, 0.04, 1.08), Vector3(sx, 0.17, 0), Color(0.35, 0.36, 0.38))
	k.add_box(Vector3(3.6, 0.1, 1.08), Vector3(0, 0.03, 0), Color(0.6, 0.57, 0.52))                    # ballast
	return k


## Autorail diesel régional (+Z = devant) : trois caisses de 17,6 m, cabine de conduite aux deux bouts, nez orange, caisse bleue, bande jaune, toit gris avec échappements et grilles de
## radiateur (pas de caténaire : il roule au gazole), réservoir sous la caisse, bogies sur les rails (écartement 1,435 m). Nez à z = +9,2 m, queue à z ≈ -44,2 m ; largeur 2,9 m, hauteur 3,8 m.
## (Nez : le pare-buffles est à z = +9,2 m, comme l'origine attendue par `MissionM08._place_train`.) Livrée de fiction (« Express du Bocage », pomme rouge) : inspirée des autorails régionaux, sans aucune marque réelle.
const TRAIN_COACH_LEN := 17.6
const TRAIN_COACH_Z := [-0.5, -18.2, -35.9]           # centres des trois caisses


static func train() -> PropKit:
	var k := PropKit.new()
	for i in 3:
		_railcar(k, TRAIN_COACH_Z[i], i == 0, i == 2)
	for i in 2:      # soufflets entre les caisses
		var zj: float = (TRAIN_COACH_Z[i] + TRAIN_COACH_Z[i + 1]) * 0.5
		k.add_box(Vector3(2.5, 2.6, 0.55), Vector3(0, 2.05, zj), Color(0.1, 0.1, 0.12))
		k.add_box(Vector3(0.3, 0.2, 0.6), Vector3(0, 0.75, zj), Color(0.25, 0.26, 0.3))                        # barre d'attelage
	return k


## Une caisse de l'autorail seule, centrée à l'origine (0 = voiture de tête, 2 = voiture de queue) ; les caisses d'une voie courbe se placent séparément. Le soufflet qui la relie
## à la caisse précédente est à son bout avant (+Z).
static func train_coach(i: int) -> PropKit:
	var k := PropKit.new()
	_railcar(k, 0.0, i == 0, i == 2)
	if i > 0:
		var zj: float = (TRAIN_COACH_Z[i - 1] - TRAIN_COACH_Z[i]) * 0.5
		k.add_box(Vector3(2.5, 2.6, 0.55), Vector3(0, 2.05, zj), Color(0.1, 0.1, 0.12))
		k.add_box(Vector3(0.3, 0.2, 0.6), Vector3(0, 0.75, zj), Color(0.25, 0.26, 0.3))
	return k


## Une caisse centrée en z = zc ; `cab_front` / `cab_rear` : cabine de conduite à l'avant (+Z) / à l'arrière (-Z).
static func _railcar(k: PropKit, zc: float, cab_front: bool, cab_rear: bool) -> void:
	var L := TRAIN_COACH_LEN
	var blue := Color(0.17, 0.24, 0.56)
	var orange := Color(0.93, 0.38, 0.14)
	var grey := Color(0.76, 0.78, 0.8)
	var dark := Color(0.2, 0.22, 0.26)
	var glass := Color(0.4, 0.58, 0.72)
	var white := Color(0.94, 0.94, 0.92)
	k.add_rbox(Vector3(2.9, 1.0, L), Vector3(0, 1.2, zc), blue, 0.06)                          # bas de caisse
	k.add_rbox(Vector3(2.9, 1.2, L), Vector3(0, 2.3, zc), blue, 0.06)                          # étage des fenêtres
	k.add_rbox(Vector3(2.92, 0.5, L), Vector3(0, 3.15, zc), grey, 0.08)                        # bandeau gris sous le toit
	k.add_box(Vector3(2.94, 0.07, L - 0.2), Vector3(0, 2.92, zc), Color(0.95, 0.8, 0.15))      # filet jaune
	k.add_rbox(Vector3(2.5, 0.32, L - 0.6), Vector3(0, 3.62, zc), grey.lightened(0.05), 0.14)  # toit arrondi
	# Toit : climatisation, grilles de radiateur, deux échappements (c'est un diesel).
	for dz in [-4.6, 4.6]:
		k.add_rbox(Vector3(1.3, 0.28, 2.1), Vector3(0, 3.92, zc + dz), grey.lightened(0.1), 0.06)
		k.add_box(Vector3(1.1, 0.04, 1.8), Vector3(0, 4.07, zc + dz), dark)
	k.add_box(Vector3(1.5, 0.1, 2.6), Vector3(0, 3.82, zc - 0.4), dark)                        # grille du radiateur
	for sx in [-0.55, 0.55]:
		k.add_cyl(0.1, 0.12, 0.4, Vector3(sx, 3.95, zc + 2.2), dark, Vector3.ZERO, 8)
		k.add_cyl(0.12, 0.1, 0.05, Vector3(sx, 4.17, zc + 2.2), Color(0.08, 0.08, 0.09), Vector3.ZERO, 8)
	# Fenêtres (cadres blancs + vitres) et portes orange à chaque flanc.
	var wins: Array = [-3.4, -1.7, 0.0, 1.7, 3.4]
	wins.append(7.5 if not cab_front else 6.9)
	wins.append(-7.5 if not cab_rear else -6.9)
	for sx in [-1.0, 1.0]:
		for wz in wins:
			var small: bool = absf(wz) > 6.0
			var wl := 0.85 if small else 1.35
			k.add_box(Vector3(0.05, 0.98, wl + 0.1), Vector3(sx * 1.452, 2.35, zc + wz), white)
			k.add_box(Vector3(0.06, 0.85, wl), Vector3(sx * 1.46, 2.35, zc + wz), glass)
		for dz in [-5.4, 5.4]:
			k.add_box(Vector3(0.09, 2.0, 1.2), Vector3(sx * 1.46, 1.75, zc + dz), orange)              # porte
			k.add_box(Vector3(0.1, 0.7, 0.85), Vector3(sx * 1.47, 2.35, zc + dz), glass)              # vitre de porte
			for hz in [-0.62, 0.62]:
				k.add_cyl(0.025, 0.025, 1.4, Vector3(sx * 1.52, 1.55, zc + dz + hz), white, Vector3.ZERO, 5)   # main courante
		k.add_sphere(0.24, Vector3(sx * 1.46, 1.3, zc + 2.9), Color(0.82, 0.14, 0.1), Vector3(0.18, 1.0, 1.0), 8)   # pomme (logo de fiction)
		k.add_box(Vector3(0.02, 0.07, 0.12), Vector3(sx * 1.5, 1.6, zc + 2.95), Color(0.3, 0.6, 0.25))
		k.add_box(Vector3(0.02, 0.35, 3.0), Vector3(sx * 1.46, 1.1, zc - 3.2), Color(0.95, 0.8, 0.15))   # nom en lettres jaunes (bloc)
	# Sous la caisse : jupes, réservoir de gazole, boîtes de batteries.
	k.add_box(Vector3(2.5, 0.4, L - 5.0), Vector3(0, 0.68, zc), dark)
	k.add_cyl(0.42, 0.42, 3.4, Vector3(0.45, 0.62, zc + 0.8), Color(0.3, 0.32, 0.36), Vector3(PI / 2.0, 0, 0), 12)
	k.add_box(Vector3(0.7, 0.3, 1.3), Vector3(-0.8, 0.6, zc - 2.0), Color(0.34, 0.36, 0.4))
	# Bogies : châssis et essieux sur les rails (±0,72 m), moyeux clairs.
	for bz in [-5.9, 5.9]:
		k.add_box(Vector3(2.0, 0.26, 2.6), Vector3(0, 0.55, zc + bz), dark)
		for az in [-0.95, 0.95]:
			k.add_cyl(0.05, 0.05, 1.7, Vector3(0, 0.46, zc + bz + az), Color(0.3, 0.3, 0.33), Vector3(0, 0, PI / 2.0), 6)
			for sx in [-0.72, 0.72]:
				k.add_cyl(0.46, 0.46, 0.14, Vector3(sx, 0.46, zc + bz + az), Color(0.18, 0.18, 0.2), Vector3(0, 0, PI / 2.0), 12)
				k.add_cyl(0.18, 0.18, 0.16, Vector3(sx, 0.46, zc + bz + az), Color(0.7, 0.7, 0.72), Vector3(0, 0, PI / 2.0), 8)
	if cab_front:
		_cab(k, zc + L * 0.5, 1.0, orange, glass, dark, white)
	if cab_rear:
		_cab(k, zc - L * 0.5, -1.0, orange, glass, dark, white)


## Cabine de conduite : nez orange chanfreiné, deux pare-brise séparés par un montant avec essuie-glaces, girouette lumineuse, feux, pare-buffles et attelage.
## `zf` = bout de la caisse, `s` = +1 vers l'avant (feux blancs), -1 vers l'arrière (feux rouges).
static func _cab(k: PropKit, zf: float, s: float, orange: Color, glass: Color, dark: Color, white: Color) -> void:
	var lamp := Color(1.0, 0.96, 0.75) if s > 0.0 else Color(0.9, 0.12, 0.1)
	k.add_rbox(Vector3(2.94, 2.7, 1.5), Vector3(0, 1.9, zf - s * 0.2), orange.lightened(0.02), 0.28)          # nez, teinte à part des portes (voir add_rbox)
	k.add_rbox(Vector3(2.96, 0.5, 1.2), Vector3(0, 3.1, zf - s * 0.4), Color(0.7, 0.72, 0.74), 0.1)   # raccord avec le toit
	var zg := zf + s * 0.57
	for sx in [-0.7, 0.7]:
		k.add_box(Vector3(1.2, 0.95, 0.06), Vector3(sx, 2.6, zg), glass, Vector3(-0.12 * s, 0, 0))   # pare-brise
		k.add_box(Vector3(0.04, 0.55, 0.03), Vector3(sx * 0.9, 2.55, zg + s * 0.05), dark, Vector3(0, 0, 0.55 * sx))       # essuie-glace
	k.add_box(Vector3(1.4, 0.3, 0.05), Vector3(0, 3.25, zg + s * 0.02), Color(1.0, 0.92, 0.55), Vector3.ZERO, true)     # girouette lumineuse
	for sx in [-1.0, 1.0]:
		k.add_cyl(0.13, 0.13, 0.06, Vector3(sx * 1.05, 1.05, zg + s * 0.02), lamp, Vector3(PI / 2.0, 0, 0), 10, true)   # feux principaux
		k.add_cyl(0.1, 0.1, 0.06, Vector3(sx * 0.7, 1.05, zg + s * 0.02), Color(0.9, 0.12, 0.1), Vector3(PI / 2.0, 0, 0), 10, true)   # feux de position
		k.add_cyl(0.13, 0.15, 0.4, Vector3(sx * 0.95, 0.75, zf + s * 0.55), Color(0.55, 0.57, 0.6), Vector3(PI / 2.0, 0, 0), 8)   # tampons
	k.add_box(Vector3(0.7, 0.55, 0.3), Vector3(0, 0.95, zg + s * 0.1), Color(0.62, 0.64, 0.66))                  # capot d'attelage
	k.add_box(Vector3(2.9, 0.32, 0.5), Vector3(0, 0.62, zf + s * 0.45), dark)                                       # traverse de tête
	k.add_box(Vector3(2.5, 0.42, 0.6), Vector3(0, 0.42, zf + s * 0.5), Color(0.42, 0.44, 0.48), Vector3(0.35 * s, 0, 0))   # pare-buffles
	k.add_box(Vector3(0.55, 0.2, 0.04), Vector3(0, 1.4, zg + s * 0.03), white)                                       # plaque de numéro


## Maisonnette du garde-barrière (+Z = vers la voie) : murs crème, toit rouge, porte et petite fenêtre.
static func gate_hut() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(3.2, 2.4, 3.0), Vector3(0, 1.2, 0), Color(0.94, 0.88, 0.74))
	k.add_box(Vector3(3.6, 0.12, 3.4), Vector3(0, 2.46, 0), Color(0.75, 0.25, 0.2), Vector3(0.0, 0.0, 0.0))
	k.add_box(Vector3(3.5, 0.1, 1.9), Vector3(0, 2.78, -0.8), Color(0.75, 0.25, 0.2), Vector3(0.45, 0, 0))
	k.add_box(Vector3(3.5, 0.1, 1.9), Vector3(0, 2.78, 0.8), Color(0.75, 0.25, 0.2), Vector3(-0.45, 0, 0))
	k.add_box(Vector3(0.9, 1.8, 0.06), Vector3(-0.6, 0.9, 1.52), Color(0.4, 0.26, 0.17))
	k.add_box(Vector3(0.8, 0.7, 0.06), Vector3(0.8, 1.4, 1.52), Color(0.55, 0.78, 0.9))
	k.add_box(Vector3(0.26, 0.6, 0.26), Vector3(1.0, 3.2, -0.6), Color(0.6, 0.35, 0.3))                # cheminée
	return k


## Croix de Saint-André et feu de passage à niveau (barrières relevées) : deux mâts, une croix rouge et blanche.
static func crossing_signs() -> PropKit:
	var k := PropKit.new()
	for sx in [-4.2, 4.2]:
		k.add_cyl(0.06, 0.07, 3.2, Vector3(sx, 1.6, 0), Color(0.9, 0.9, 0.9), Vector3.ZERO, 6)
		k.add_box(Vector3(1.3, 0.14, 0.06), Vector3(sx, 3.05, 0.04), Color(0.85, 0.18, 0.15), Vector3(0, 0, 0.7))
		k.add_box(Vector3(1.3, 0.14, 0.06), Vector3(sx, 3.05, 0.04), Color(0.85, 0.18, 0.15), Vector3(0, 0, -0.7))
		k.add_sphere(0.11, Vector3(sx, 2.55, 0.1), Color(1.0, 0.3, 0.25), Vector3.ONE, 6, true)
		k.add_sphere(0.11, Vector3(sx, 2.3, 0.1), Color(1.0, 0.3, 0.25), Vector3.ONE, 6, true)
	return k


## Mare des oies : disque d'eau, roseaux et cabane à oies.
## Roseaux et cabane de la mare (le plan d'eau lui-même est `CityBuilder.water_disc`, au shader d'eau ; rayon 7,5 m).
static func goose_pond() -> PropKit:
	var k := PropKit.new()
	for i in 14:
		var a := float(i) * 0.9
		var r := 7.0 + 0.8 * sin(float(i) * 2.3)
		k.add_cyl(0.025, 0.03, 1.1 + 0.4 * sin(float(i)), Vector3(cos(a) * r, 0.6, sin(a) * r), Color(0.45, 0.6, 0.3), Vector3.ZERO, 4)
		k.add_sphere(0.05, Vector3(cos(a) * r, 1.2 + 0.4 * sin(float(i)), sin(a) * r), Color(0.5, 0.35, 0.2), Vector3(1, 2.2, 1), 5)
	k.add_box(Vector3(1.6, 1.0, 1.2), Vector3(9.5, 0.5, 2.0), Color(0.55, 0.38, 0.24))                   # cabane
	k.add_box(Vector3(1.9, 0.1, 1.5), Vector3(9.5, 1.15, 2.0), Color(0.36, 0.25, 0.17), Vector3(0, 0, 0.12))
	return k

# --- Gare du Pays de Frouch (mission 08) ---------------------------------------------------------------------------------------------------
## Repère : +Z le long de la voie, +X vers le bâtiment (le quai est entre la voie, x ≈ 0, et le bâtiment). Le monde tourne le tout de 180° si
## la gare est de l'autre côté. Quai : x de 2,2 à 6,4 m, 80 m de long, 0,8 m de haut ; bâtiment : x de 10 à 19 m, 24 m de long.

const QUAI_LEN := 80.0
const QUAI_H := 0.8


## Quai : dalle, ligne de sécurité jaune, bordure et deux rampes d'extrémité.
static func station_platform() -> PropKit:
	var k := PropKit.new()
	var concrete := Color(0.72, 0.71, 0.68)
	k.add_box(Vector3(4.2, QUAI_H, QUAI_LEN), Vector3(4.3, QUAI_H / 2.0, 0), concrete)
	k.add_box(Vector3(0.3, 0.03, QUAI_LEN), Vector3(2.45, QUAI_H + 0.02, 0), Color(0.97, 0.8, 0.15))        # ligne de sécurité
	k.add_box(Vector3(0.22, 0.12, QUAI_LEN), Vector3(2.2, QUAI_H - 0.04, 0), Color(0.55, 0.55, 0.52))        # bordure
	for sz in [-1.0, 1.0]:
		k.add_box(Vector3(4.2, 0.12, 4.2), Vector3(4.3, QUAI_H / 2.0, sz * (QUAI_LEN / 2.0 + 2.0)), concrete, Vector3(-sz * 0.2, 0, 0))   # rampes
	return k


## Auvent du quai : huit poteaux et un toit à pente douce en zinc, avec lambrequin crème.
static func station_canopy() -> PropKit:
	var k := PropKit.new()
	var zinc := Color(0.5, 0.56, 0.58)
	var cream := Color(0.95, 0.9, 0.78)
	for i in 8:
		var z := -22.0 + float(i) * 6.3
		k.add_box(Vector3(0.18, 3.0, 0.18), Vector3(5.7, QUAI_H + 1.5, z), Color(0.2, 0.34, 0.3))
	k.add_box(Vector3(5.6, 0.14, 46.0), Vector3(5.2, QUAI_H + 3.15, 0), zinc, Vector3(0, 0, -0.06))
	k.add_box(Vector3(0.1, 0.45, 46.0), Vector3(2.5, QUAI_H + 2.95, 0), cream)
	return k


## Bâtiment des voyageurs : socle de brique, murs crème à colombages, toit d'ardoise à quatre pans, cheminées, fenêtres et portes,
## horloge côté quai.
static func station_building() -> PropKit:
	var k := PropKit.new()
	var brick := Color(0.7, 0.34, 0.26)
	var cream := Color(0.95, 0.91, 0.78)
	var timber := Color(0.36, 0.25, 0.17)
	var slate := Color(0.3, 0.33, 0.4)
	var glass := Color(0.45, 0.62, 0.78)
	var x0 := 14.5
	k.add_box(Vector3(9.0, 1.1, 24.0), Vector3(x0, 0.55, 0), brick)
	k.add_box(Vector3(9.0, 3.2, 24.0), Vector3(x0, 2.7, 0), cream)
	for i in 9:
		var z := -11.0 + float(i) * 2.75
		k.add_box(Vector3(9.05, 3.2, 0.14), Vector3(x0, 2.7, z), timber)                                      # colombages
	k.add_box(Vector3(9.05, 0.16, 24.05), Vector3(x0, 4.35, 0), timber)
	# Toit : quatre pans (deux grands, deux croupes) et faîtage.
	k.add_box(Vector3(5.6, 0.2, 25.5), Vector3(x0 - 2.3, 5.2, 0), slate, Vector3(0, 0, 0.48))
	k.add_box(Vector3(5.6, 0.2, 25.5), Vector3(x0 + 2.3, 5.2, 0), slate, Vector3(0, 0, -0.48))
	k.add_box(Vector3(0.3, 0.2, 22.0), Vector3(x0, 6.3, 0), Color(0.22, 0.24, 0.3))
	for cz in [-8.0, 7.0]:
		k.add_box(Vector3(0.9, 2.0, 0.9), Vector3(x0 + 1.5, 6.4, cz), brick)
	# Fenêtres et portes sur les deux faces.
	for face in [-1.0, 1.0]:
		var fx: float = x0 + face * 4.52
		for z in [-9.0, -6.0, 6.0, 9.0]:
			k.add_box(Vector3(0.1, 1.5, 1.2), Vector3(fx, 2.6, z), glass)
			k.add_box(Vector3(0.13, 1.7, 1.4), Vector3(fx - face * 0.02, 2.6, z), Color(0.96, 0.96, 0.94))
		for z in [-2.4, 0.0, 2.4]:
			k.add_box(Vector3(0.12, 2.2, 1.3), Vector3(fx, 1.65 if face < 0 else 1.5, z), Color(0.42, 0.28, 0.18))
			k.add_box(Vector3(0.14, 1.0, 0.8), Vector3(fx - face * 0.02, 2.0, z), glass)
	# Horloge au-dessus de la porte centrale, côté quai (face x = x0 - 4,5).
	k.add_cyl(0.62, 0.62, 0.1, Vector3(x0 - 4.6, 4.0, 0), Color(0.97, 0.96, 0.92), Vector3(0, 0, PI / 2.0), 20)
	k.add_box(Vector3(0.12, 0.45, 0.06), Vector3(x0 - 4.68, 4.12, 0), Color(0.1, 0.1, 0.1))
	k.add_box(Vector3(0.12, 0.06, 0.34), Vector3(x0 - 4.68, 4.0, 0.12), Color(0.1, 0.1, 0.1))
	# Parvis côté ville : dalle, deux bancs et un portique à vélos.
	k.add_box(Vector3(10.0, 0.05, 30.0), Vector3(x0 + 9.5, 0.025, 0), Color(0.6, 0.58, 0.55))
	return k


## Dalle de chemin : posée tous les 3 m le long de la ligne d'accès (gravier clair).
static func path_tile() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(2.6, 0.08, 3.3), Vector3(0, 0.04, 0), Color(0.78, 0.72, 0.6))
	return k


## Valise à roulettes (voyageur) : coque, poignée, roues.
static func suitcase(color := Color(0.8, 0.25, 0.25)) -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(0.42, 0.62, 0.22), Vector3(0, 0.4, 0), color)
	k.add_box(Vector3(0.05, 0.38, 0.05), Vector3(0.12, 0.9, 0), Color(0.2, 0.2, 0.22))
	k.add_box(Vector3(0.3, 0.05, 0.05), Vector3(0.0, 1.1, 0), Color(0.2, 0.2, 0.22))
	for sx in [-0.16, 0.16]:
		k.add_cyl(0.04, 0.04, 0.04, Vector3(sx, 0.05, 0.08), Color(0.15, 0.15, 0.15), Vector3(0, 0, PI / 2.0), 6)
	return k


# --- Arbres, carrière (Frouch City) ---------------------------------------------------------------------------------------------------------

## Chêne : tronc court, houppier de trois masses vertes.
static func tree_oak() -> PropKit:
	var k := PropKit.new()
	k.sway = true
	k.add_cyl(0.22, 0.34, 3.3, Vector3(0, 1.65, 0), Color(0.4, 0.28, 0.18), Vector3.ZERO, 6)
	k.add_sphere(2.5, Vector3(0, 4.6, 0), Color(0.3, 0.55, 0.26), Vector3(1.0, 0.85, 1.0), 8)
	k.add_sphere(1.9, Vector3(1.3, 4.0, 0.5), Color(0.36, 0.6, 0.3), Vector3(1.0, 0.85, 1.0), 7)
	k.add_sphere(1.7, Vector3(-1.2, 5.2, -0.6), Color(0.26, 0.5, 0.24), Vector3(1.0, 0.85, 1.0), 7)
	return k


## Sous-bois : buisson (trois boules feuillues), touffe d'herbe et trois bouquets de fleurs sauvages (rouge, jaune, blanc).
static func bush() -> PropKit:
	var k := PropKit.new()
	k.add_sphere(0.55, Vector3(0, 0.42, 0), Color(0.24, 0.46, 0.2), Vector3(1.0, 0.8, 1.0), 7)
	k.add_sphere(0.42, Vector3(0.45, 0.32, 0.2), Color(0.3, 0.52, 0.24), Vector3(1.0, 0.8, 1.0), 6)
	k.add_sphere(0.38, Vector3(-0.38, 0.3, -0.25), Color(0.2, 0.42, 0.2), Vector3(1.0, 0.8, 1.0), 6)
	return k


static func grass_tuft() -> PropKit:
	var k := PropKit.new()
	for i in 6:
		var a := float(i) * 1.047
		k.add_cyl(0.0, 0.05, 0.45 + 0.12 * float(i % 3), Vector3(cos(a) * 0.12, 0.24, sin(a) * 0.12), Color(0.38, 0.6, 0.27).lerp(Color(0.52, 0.68, 0.3), float(i % 2) * 0.6), Vector3(cos(a) * 0.25, 0, sin(a) * 0.25), 4)
	return k


static func _flowers(petal: Color) -> PropKit:
	var k := PropKit.new()
	for i in 5:
		var a := float(i) * 1.26 + 0.4
		var r := 0.12 + 0.07 * float(i % 3)
		var x := cos(a) * r
		var z := sin(a) * r
		var h := 0.3 + 0.06 * float(i % 2)
		k.add_cyl(0.012, 0.015, h, Vector3(x, h * 0.5, z), Color(0.3, 0.5, 0.24), Vector3.ZERO, 4)
		k.add_sphere(0.05, Vector3(x, h + 0.02, z), petal, Vector3(1.0, 0.7, 1.0), 5)
	return k


static func flowers_red() -> PropKit:
	return _flowers(Color(0.88, 0.2, 0.2))


static func flowers_yellow() -> PropKit:
	return _flowers(Color(0.96, 0.8, 0.18))


static func flowers_white() -> PropKit:
	return _flowers(Color(0.96, 0.95, 0.9))


## Pin : tronc nu et trois étages de branches coniques.
static func tree_pine() -> PropKit:
	var k := PropKit.new()
	k.sway = true
	k.add_cyl(0.18, 0.3, 4.0, Vector3(0, 2.0, 0), Color(0.38, 0.26, 0.17), Vector3.ZERO, 6)
	for i in 3:
		k.add_cyl(0.0, 2.3 - 0.45 * float(i), 3.0, Vector3(0, 3.6 + 2.2 * float(i), 0), Color(0.16 + 0.03 * float(i), 0.38, 0.22), Vector3.ZERO, 7)
	return k


## Pommier : tronc tordu court, houppier bas et large, pommes rouges.
static func tree_apple() -> PropKit:
	var k := PropKit.new()
	k.sway = true
	k.add_cyl(0.16, 0.26, 1.9, Vector3(0, 0.95, 0), Color(0.36, 0.25, 0.16), Vector3(0.05, 0, 0.04), 6)
	k.add_sphere(1.9, Vector3(0, 2.7, 0), Color(0.38, 0.62, 0.3), Vector3(1.15, 0.8, 1.15), 8)
	for i in 8:
		var a := float(i) * 0.8
		k.add_sphere(0.14, Vector3(cos(a) * 1.5, 2.3 + 0.35 * sin(float(i) * 1.7), sin(a) * 1.5), Color(0.86, 0.2, 0.15), Vector3.ONE, 5)
	return k


## Peuplier : fût fin, houppier en fuseau.
static func tree_poplar() -> PropKit:
	var k := PropKit.new()
	k.sway = true
	k.add_cyl(0.15, 0.24, 2.6, Vector3(0, 1.3, 0), Color(0.45, 0.4, 0.32), Vector3.ZERO, 6)
	k.add_sphere(1.15, Vector3(0, 6.2, 0), Color(0.42, 0.6, 0.25), Vector3(0.85, 3.6, 0.85), 7)
	return k


## Tronçon de clôture de carrière : deux poteaux, deux lisses et grillage orange (3 m le long de +Z).
static func quarry_fence() -> PropKit:
	var k := PropKit.new()
	for z in [-1.5, 1.5]:
		k.add_cyl(0.06, 0.07, 1.6, Vector3(0, 0.8, z), Color(0.35, 0.36, 0.38), Vector3.ZERO, 6)
	for y in [0.55, 1.3]:
		k.add_box(Vector3(0.05, 0.06, 3.1), Vector3(0, y, 0), Color(0.5, 0.5, 0.52))
	k.add_box(Vector3(0.02, 0.6, 3.0), Vector3(0, 0.9, 0), Color(0.95, 0.5, 0.15))
	return k


## Panneau « DANGER » : poteau et losange jaune (le texte est ajouté par le monde).
static func warning_sign() -> PropKit:
	var k := PropKit.new()
	k.add_cyl(0.05, 0.06, 2.2, Vector3(0, 1.1, 0), Color(0.3, 0.3, 0.32), Vector3.ZERO, 6)
	k.add_box(Vector3(1.1, 1.1, 0.05), Vector3(0, 2.3, 0), Color(0.98, 0.82, 0.15), Vector3(0, 0, PI / 4.0))
	k.add_box(Vector3(0.12, 0.55, 0.06), Vector3(0, 2.38, 0.02), Color(0.1, 0.1, 0.1))
	k.add_box(Vector3(0.12, 0.12, 0.06), Vector3(0, 2.0, 0.02), Color(0.1, 0.1, 0.1))
	return k


## Pelleteuse jaune sur chenilles (+Z = devant) : châssis, tourelle, cabine vitrée, flèche, bras et godet.
static func excavator() -> PropKit:
	var k := PropKit.new()
	var yellow := Color(0.95, 0.75, 0.15)
	var dark := Color(0.2, 0.2, 0.22)
	for sx in [-1.0, 1.0]:
		k.add_box(Vector3(0.8, 0.8, 4.2), Vector3(sx * 1.2, 0.4, 0), dark)
	k.add_box(Vector3(3.0, 0.5, 3.2), Vector3(0, 1.0, 0), Color(0.3, 0.3, 0.32))
	k.add_box(Vector3(2.8, 1.3, 3.0), Vector3(0, 1.9, -0.3), yellow)
	k.add_box(Vector3(1.6, 1.5, 1.6), Vector3(-0.5, 3.0, 0.4), yellow)
	k.add_box(Vector3(1.4, 0.9, 0.06), Vector3(-0.5, 3.1, 1.22), Color(0.5, 0.7, 0.85))
	k.add_box(Vector3(0.5, 0.5, 4.0), Vector3(0.7, 2.6, 2.2), yellow, Vector3(-0.35, 0, 0))
	k.add_box(Vector3(0.4, 0.4, 3.0), Vector3(0.7, 3.2, 4.6), yellow, Vector3(0.7, 0, 0))
	k.add_box(Vector3(1.0, 0.7, 0.9), Vector3(0.7, 1.7, 5.8), Color(0.55, 0.55, 0.58), Vector3(0.3, 0, 0))
	return k


## Camion-benne orange.
static func dump_truck() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(2.6, 0.7, 6.8), Vector3(0, 1.0, 0), Color(0.25, 0.25, 0.28))
	k.add_box(Vector3(2.8, 1.6, 4.0), Vector3(0, 2.2, -0.9), Color(0.92, 0.52, 0.12), Vector3(0.12, 0, 0))
	k.add_box(Vector3(2.4, 1.9, 1.9), Vector3(0, 2.2, 2.9), Color(0.92, 0.52, 0.12))
	k.add_box(Vector3(2.0, 0.7, 0.06), Vector3(0, 2.7, 3.87), Color(0.5, 0.7, 0.85))
	for sx in [-1.0, 1.0]:
		for z in [-2.2, 2.6]:
			k.add_cyl(0.62, 0.62, 0.45, Vector3(sx * 1.3, 0.62, z), Color(0.12, 0.12, 0.13), Vector3(0, 0, PI / 2.0), 10)
	return k


## Concasseur et tapis : trémie, corps, tapis incliné et tas de gravier.
static func crusher() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(3.4, 3.0, 4.0), Vector3(0, 1.5, 0), Color(0.45, 0.5, 0.55))
	k.add_box(Vector3(4.2, 0.4, 3.6), Vector3(0, 3.5, -0.6), Color(0.3, 0.33, 0.37), Vector3(0.0, 0.0, 0.0))
	k.add_cyl(2.2, 1.0, 1.6, Vector3(0, 4.5, -0.6), Color(0.3, 0.33, 0.37), Vector3.ZERO, 4)
	k.add_box(Vector3(1.0, 0.35, 11.0), Vector3(0, 3.6, 7.2), Color(0.18, 0.18, 0.2), Vector3(-0.38, 0, 0))
	k.add_cyl(0.0, 3.0, 3.2, Vector3(0, 1.6, 14.0), Color(0.68, 0.64, 0.57), Vector3.ZERO, 9)
	return k


## Bloc de pierre (rocher anguleux).
static func boulder(size := 1.0) -> PropKit:
	var k := PropKit.new()
	var c := Color(0.62, 0.6, 0.55)
	k.add_box(Vector3(1.8, 1.3, 1.5) * size, Vector3(0, 0.6 * size, 0), c, Vector3(0.1, 0.5, 0.05))
	k.add_box(Vector3(1.2, 1.0, 1.1) * size, Vector3(0.5 * size, 1.3 * size, 0.1 * size), Color(0.56, 0.54, 0.5), Vector3(0.3, 0.2, 0.2))
	return k


static var _fence_cache: PropKit


static func quarry_fence_cached() -> PropKit:
	if _fence_cache == null:
		_fence_cache = quarry_fence()
	return _fence_cache


## Voiture de circulation (décor) : trois gabarits fictifs sans marque. Avant = +Z (convention des accessoires). Dimensions ≈ 1,8 × 1,5 × 3,6–4,4 m.
## `kind` : 0 citadine, 1 break, 2 fourgonnette.
static func traffic_car(color: Color, kind := 0) -> PropKit:
	# kind : 0 citadine (hayon), 1 berline (coffre), 2 camionnette (caisse haute, galerie). Avant en +Z.
	var k := PropKit.new()
	var long: float = [3.8, 4.5, 4.4][kind]
	var dark := Color(0.12, 0.15, 0.2)
	var chrome := Color(0.84, 0.85, 0.88)
	var noir := Color(0.1, 0.1, 0.12)
	var haut: Color = color.lightened(0.1)
	k.add_rbox(Vector3(1.78, 0.6, long), Vector3(0, 0.62, 0), color, 0.16)                              # caisse basse
	var cab: Dictionary = [
		{"size": Vector3(1.6, 0.58, 1.95), "z": -0.3, "y": 1.2},
		{"size": Vector3(1.6, 0.52, 1.8), "z": -0.2, "y": 1.18},
		{"size": Vector3(1.72, 1.0, 2.9), "z": -0.65, "y": 1.45}][kind]
	var cs: Vector3 = cab.size
	k.add_rbox(cs, Vector3(0, cab.y, cab.z), haut, 0.16)                                                 # habitacle
	var front := float(cab.z) + cs.z * 0.5
	var back := float(cab.z) - cs.z * 0.5
	var slope: float = [-30.0, -34.0, -12.0][kind]
	k.add_rbox(Vector3(cs.x - 0.14, cs.y * 0.82, 0.06), Vector3(0, cab.y + 0.03, front - 0.05), dark, 0.02, Vector3(deg_to_rad(slope), 0, 0))        # pare-brise
	k.add_rbox(Vector3(cs.x - 0.14, cs.y * 0.78, 0.06), Vector3(0, cab.y + 0.03, back + 0.05), dark, 0.02, Vector3(deg_to_rad(-slope * (0.6 if kind == 1 else 0.5)), 0, 0))   # lunette
	for sx in [-1.0, 1.0]:
		k.add_box(Vector3(0.05, cs.y * 0.6, cs.z * 0.78), Vector3(sx * (cs.x * 0.5 + 0.005), cab.y + 0.06, cab.z), dark)       # vitres latérales
		k.add_box(Vector3(0.04, cs.y * 0.7, 0.07), Vector3(sx * (cs.x * 0.5 + 0.01), cab.y + 0.02, cab.z + 0.05), color.darkened(0.25))   # montant central
		k.add_box(Vector3(0.1, 0.12, 0.2), Vector3(sx * 0.98, cab.y - 0.08, front - 0.1), noir)                                  # rétroviseur
		k.add_box(Vector3(0.04, 0.5, 0.03), Vector3(sx * 0.895, 0.78, front - 0.8), color.darkened(0.3))                         # joint de portière avant
		k.add_box(Vector3(0.05, 0.04, 0.16), Vector3(sx * 0.9, 0.86, front - 0.5), chrome)                                       # poignée
		k.add_box(Vector3(0.04, 0.12, long * 0.78), Vector3(sx * 0.9, 0.82, 0.0), color.lightened(0.4))                          # moulure de flanc
		k.add_rbox(Vector3(0.16, 0.12, 1.0), Vector3(sx * 0.9, 0.55, 0.0), noir, 0.04)                                           # bas de caisse
		k.add_cyl(0.16, 0.16, 0.08, Vector3(sx * 0.62, 0.72, long * 0.5 + 0.02), Color(1.0, 0.93, 0.6), Vector3(PI / 2.0, 0, 0), 12, true)     # phare rond
		k.add_cyl(0.19, 0.19, 0.05, Vector3(sx * 0.62, 0.72, long * 0.5), chrome, Vector3(PI / 2.0, 0, 0), 12)                                # entourage
		k.add_box(Vector3(0.32, 0.14, 0.06), Vector3(sx * 0.6, 0.76, -long * 0.5), Color(0.85, 0.1, 0.08), Vector3.ZERO, true)                # feu arrière
		k.add_box(Vector3(0.14, 0.08, 0.05), Vector3(sx * 0.82, 0.62, long * 0.5 + 0.01), Color(1.0, 0.7, 0.2), Vector3.ZERO, true)           # clignotant
		for sz in [-1.0, 1.0]:
			var wz: float = sz * long * 0.32
			k.add_cyl(0.46, 0.46, 0.1, Vector3(sx * 0.87, 0.4, wz), noir, Vector3(0, 0, PI / 2.0), 14)                           # passage de roue
			k.add_cyl(0.34, 0.34, 0.24, Vector3(sx * 0.88, 0.34, wz), Color(0.1, 0.09, 0.09), Vector3(0, 0, PI / 2.0), 12)       # pneu
			k.add_cyl(0.21, 0.21, 0.06, Vector3(sx * 1.0, 0.34, wz), chrome, Vector3(0, 0, PI / 2.0), 10)                         # jante
			for q in 5:
				k.add_box(Vector3(0.03, 0.4, 0.05), Vector3(sx * 1.035, 0.34, wz), Color(0.62, 0.63, 0.67), Vector3(float(q) * TAU / 10.0, 0, 0))  # branches
			k.add_cyl(0.05, 0.05, 0.05, Vector3(sx * 1.05, 0.34, wz), noir, Vector3(0, 0, PI / 2.0), 6)                           # écrou central
	k.add_box(Vector3(1.0, 0.2, 0.08), Vector3(0, 0.64, long * 0.5 + 0.01), noir)                                                  # calandre
	for q in 3:
		k.add_box(Vector3(0.92, 0.025, 0.05), Vector3(0, 0.58 + 0.07 * q, long * 0.5 + 0.04), chrome)
	k.add_rbox(Vector3(1.86, 0.16, 0.22), Vector3(0, 0.38, long * 0.5), chrome, 0.06)                                               # pare-chocs avant
	k.add_rbox(Vector3(1.86, 0.16, 0.22), Vector3(0, 0.38, -long * 0.5), chrome, 0.06)                                              # pare-chocs arrière
	k.add_box(Vector3(0.5, 0.12, 0.03), Vector3(0, 0.55, -long * 0.5 - 0.01), Color(0.96, 0.96, 0.92))                                  # plaque arrière
	k.add_box(Vector3(0.4, 0.07, 0.035), Vector3(0, 0.55, -long * 0.5 - 0.012), Color(0.15, 0.2, 0.5))
	k.add_box(Vector3(0.5, 0.12, 0.03), Vector3(0, 0.5, long * 0.5 + 0.01), Color(0.96, 0.96, 0.92))                                   # plaque avant
	if kind == 0:
		k.add_box(Vector3(1.3, 0.04, 0.16), Vector3(0, cab.y + cs.y * 0.5 + 0.02, back - 0.04), noir, Vector3(deg_to_rad(10.0), 0, 0))    # becquet de hayon
		k.add_box(Vector3(0.04, 0.2, 0.04), Vector3(0.5, cab.y + cs.y * 0.5 + 0.1, front - 0.5), noir)                                      # antenne
	elif kind == 1:
		k.add_rbox(Vector3(1.5, 0.05, 0.5), Vector3(0, 0.93, -long * 0.5 + 0.55), color.darkened(0.15), 0.02)                                # volet de coffre
		k.add_box(Vector3(0.7, 0.02, 0.9), Vector3(0, 0.935, long * 0.5 - 0.8), color.darkened(0.18))                                          # nervure de capot
	else:
		for z in [-1.4, -0.65, 0.1]:
			k.add_box(Vector3(1.7, 0.05, 0.06), Vector3(0, cab.y + cs.y * 0.5 + 0.08, z), noir)                                           # galerie de toit
		for sx in [-1.0, 1.0]:
			k.add_box(Vector3(0.05, 0.05, 2.6), Vector3(sx * 0.82, cab.y + cs.y * 0.5 + 0.08, -0.65), noir)
			k.add_box(Vector3(0.03, 0.85, 0.03), Vector3(sx * 0.87, 1.4, -0.9), color.darkened(0.3))                                      # porte coulissante
		k.add_box(Vector3(0.03, 0.9, 0.03), Vector3(0, 1.45, back - 0.02), color.darkened(0.3))                                                # portes arrière
	return k


# --- Mission 09 : catapulte de la Saint-Camembert (le bras est un second PropKit : il pivote) ---------------------------------------

const CATAPULT_PIVOT := Vector3(0, 2.2, 0)       # axe du bras, dans le repère du châssis (+Z : vers les Bretons)


static func catapult() -> PropKit:
	var k := PropKit.new()
	var wood := Color(0.52, 0.36, 0.22)
	var dark := Color(0.32, 0.22, 0.14)
	for sx in [-1.0, 1.0]:
		k.add_box(Vector3(0.3, 0.3, 4.4), Vector3(sx * 1.0, 0.55, 0), wood)
		k.add_box(Vector3(0.28, 1.7, 0.28), Vector3(sx * 1.0, 1.4, 0), dark)
		for sz in [-1.0, 1.0]:
			k.add_box(Vector3(0.2, 0.2, 1.7), Vector3(sx * 1.0, 1.1, sz * 0.95), wood, Vector3(-sz * 0.75, 0, 0))
			k.add_cyl(0.62, 0.62, 0.2, Vector3(sx * 1.3, 0.62, sz * 1.5), Color(0.14, 0.12, 0.12), Vector3(0, 0, PI / 2.0), 10)
	for sz in [-1.0, 1.0]:
		k.add_box(Vector3(2.5, 0.26, 0.26), Vector3(0, 0.6, sz * 2.1), dark)
	k.add_cyl(0.11, 0.11, 2.5, CATAPULT_PIVOT, dark, Vector3(0, 0, PI / 2.0), 8)
	# Fanion rouge et blanc : la Saint-Camembert.
	k.add_box(Vector3(0.06, 1.2, 0.06), Vector3(1.0, 2.8, 0), dark)
	k.add_box(Vector3(0.7, 0.28, 0.03), Vector3(1.38, 3.15, 0), Color(0.85, 0.2, 0.18))
	k.add_box(Vector3(0.7, 0.14, 0.032), Vector3(1.38, 3.15, 0), Color(0.97, 0.95, 0.88))
	return k


## Le bras : origine = pivot ; le godet est du côté -Z (repos : bas), le contrepoids du côté +Z.
static func catapult_arm() -> PropKit:
	var k := PropKit.new()
	var wood := Color(0.55, 0.38, 0.24)
	k.add_box(Vector3(0.28, 0.28, 3.4), Vector3(0, 0, -1.5), wood)
	k.add_box(Vector3(0.28, 0.28, 1.0), Vector3(0, 0, 0.6), wood)
	k.add_box(Vector3(0.9, 0.8, 0.9), Vector3(0, -0.1, 1.4), Color(0.3, 0.3, 0.34))
	k.add_cyl(0.52, 0.36, 0.3, Vector3(0, 0.12, -3.2), Color(0.32, 0.22, 0.14), Vector3.ZERO, 10)
	return k


## Un camembert (boîte ronde, croûte claire) : rayon 17 cm.
static func camembert() -> PropKit:
	var k := PropKit.new()
	k.add_cyl(0.17, 0.17, 0.07, Vector3(0, 0.035, 0), Color(0.93, 0.9, 0.78), Vector3.ZERO, 10)
	k.add_cyl(0.18, 0.18, 0.02, Vector3(0, 0.01, 0), Color(0.78, 0.62, 0.35), Vector3.ZERO, 10)
	k.add_cyl(0.11, 0.11, 0.01, Vector3(0, 0.074, 0), Color(0.88, 0.2, 0.18), Vector3.ZERO, 8)
	return k


## Pastèque (m22) : une vraie sphère lisse, légèrement ovale (grand axe Z), peau à rayures (shader), petit pédoncule. Centre à l'origine.
static func watermelon(r := 0.42) -> Node3D:
	var root := Node3D.new()
	root.name = "Pasteque"
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 32
	sm.rings = 16
	mi.mesh = sm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/pasteque.gdshader")
	mat.next_pass = preload("res://assets/materials/contour_personnage.tres")
	mi.material_override = mat
	mi.scale = Vector3(1.0, 0.94, 1.2)
	root.add_child(mi)
	var k := PropKit.new()
	k.add_cyl(0.025, 0.03, 0.08, Vector3(0, 0, r * 1.2 + 0.02), Color(0.45, 0.35, 0.2), Vector3(PI / 2.0, 0, 0), 6)
	root.add_child(k.build())
	return root


## Objet porté à bout de bras par un personnage (missions de portage), à la taille du modèle avant mise à l'échelle (`carried_scale`).
## Un genre inconnu donne une caisse neutre, jamais un camembert.
static func carried(kind: String) -> PropKit:
	var k := PropKit.new()
	match kind:
		"camembert":
			return camembert()
		"fromage_pourri":
			return AnnexeModels.rotten_cheese()          # annexe des 100 bouteilles de calva
		"pasteque":
			pass          # modèle à part (watermelon, sphère lisse à rayures) : voir CharacterModel._make_held
		"calva":
			k.add_cyl(0.09, 0.09, 0.34, Vector3(0, 0.17, 0), Color(0.62, 0.36, 0.12), Vector3.ZERO, 10)        # bouteille ambrée
			k.add_cyl(0.035, 0.08, 0.1, Vector3(0, 0.39, 0), Color(0.62, 0.36, 0.12), Vector3.ZERO, 8)
			k.add_cyl(0.035, 0.035, 0.06, Vector3(0, 0.47, 0), Color(0.55, 0.4, 0.25), Vector3.ZERO, 6)        # bouchon
			k.add_box(Vector3(0.13, 0.12, 0.02), Vector3(0, 0.18, 0.09), Color(0.95, 0.9, 0.75))              # étiquette
		"caisse_calva":
			k.add_box(Vector3(0.5, 0.22, 0.34), Vector3(0, 0.11, 0), Color(0.66, 0.5, 0.3))                   # caisse en bois
			for i in 6:
				var x := -0.16 + float(i % 3) * 0.16
				var z := -0.08 + float(i / 3) * 0.16
				k.add_cyl(0.05, 0.05, 0.26, Vector3(x, 0.3, z), Color(0.62, 0.36, 0.12), Vector3.ZERO, 6)
				k.add_cyl(0.022, 0.022, 0.08, Vector3(x, 0.47, z), Color(0.55, 0.4, 0.25), Vector3.ZERO, 5)
		"assiette":
			k.add_cyl(0.2, 0.17, 0.03, Vector3(0, 0.015, 0), Color(0.97, 0.97, 0.95), Vector3.ZERO, 12)
			k.add_sphere(0.1, Vector3(0.02, 0.06, 0), Color(0.55, 0.3, 0.18), Vector3(1.3, 0.5, 1.0), 7)      # tranche d'agneau
			k.add_sphere(0.05, Vector3(-0.1, 0.05, 0.06), Color(0.95, 0.85, 0.4), Vector3.ONE, 5)              # pomme de terre
		"gobelet":
			k.add_cyl(0.06, 0.045, 0.14, Vector3(0, 0.07, 0), Color(0.95, 0.95, 0.95), Vector3.ZERO, 8)
			k.add_cyl(0.055, 0.055, 0.01, Vector3(0, 0.13, 0), Color(0.8, 0.45, 0.15), Vector3.ZERO, 8)
		"fut":
			k.add_cyl(0.22, 0.22, 0.5, Vector3(0, 0.25, 0), Color(0.55, 0.36, 0.2), Vector3.ZERO, 10)
			k.add_cyl(0.25, 0.25, 0.3, Vector3(0, 0.25, 0), Color(0.6, 0.4, 0.22), Vector3.ZERO, 10)
			for y in [0.06, 0.44]:
				k.add_cyl(0.235, 0.235, 0.04, Vector3(0, y, 0), Color(0.3, 0.3, 0.32), Vector3.ZERO, 10)
		"serviette":
			for i in 3:
				k.add_box(Vector3(0.42, 0.06, 0.3), Vector3(0, 0.03 + float(i) * 0.065, 0), [Color(0.9, 0.3, 0.3), Color(0.95, 0.95, 0.95), Color(0.25, 0.5, 0.85)][i])
		"jantes", "aileron", "pot", "neons", "parechocs":
			return car_part(kind)          # pièces de la Sapristi GT de Dylan (m15) : chacune a sa propre forme
		"pieces":
			k.add_cyl(0.3, 0.3, 0.16, Vector3(0, 0.3, 0), Color(0.82, 0.84, 0.88), Vector3(0, 0, PI / 2.0), 14)     # jante chromée
			k.add_cyl(0.12, 0.12, 0.18, Vector3(0, 0.3, 0), Color(0.35, 0.35, 0.38), Vector3(0, 0, PI / 2.0), 8)
		"lanterne":
			return lantern(true)
		_:
			k.add_box(Vector3(0.5, 0.3, 0.36), Vector3(0, 0.15, 0), Color(0.62, 0.47, 0.3))
			k.add_box(Vector3(0.52, 0.04, 0.38), Vector3(0, 0.3, 0), Color(0.5, 0.38, 0.24))
	return k


## Genre d'objet porté d'après son nom ou sa forme (missions pilotées par les données) : jamais « camembert » par défaut.
static func carried_kind_for(label: String, shape := "") -> String:
	var l := (label + " " + shape).to_lower()
	for pair in [["camembert", "camembert"], ["fromage", "camembert"], ["pastèque", "pasteque"], ["pasteque", "pasteque"], ["melon", "pasteque"],
			["fût", "fut"], ["fut", "fut"], ["tonneau", "fut"], ["calva", "calva"], ["bouteille", "calva"], ["serviette", "serviette"], ["jante", "jantes"],
			["aileron", "aileron"], ["pot d'échappement", "pot"], ["échappement", "pot"], ["néon", "neons"], ["neon", "neons"], ["pare-chocs", "parechocs"], ["pare-choc", "parechocs"], ["pièce", "pieces"], ["lanterne", "lanterne"], ["gobelet", "gobelet"], ["assiette", "assiette"]]:
		if l.contains(pair[0]):
			return pair[1]
	return "caisse"


static func carried_scale(kind: String) -> float:
	return {"camembert": 1.7, "pasteque": 0.8, "calva": 1.3, "caisse_calva": 1.2, "assiette": 1.6, "gobelet": 1.8, "fut": 1.0, "serviette": 1.2, "pieces": 1.0, "jantes": 0.85, "aileron": 0.5, "pot": 0.55, "neons": 0.55, "parechocs": 0.5, "lanterne": 1.0, "fromage_pourri": 1.3}.get(kind, 1.0)


## Pièces de voiture de la cour de Dylan (m15), posées au sol ou portées : chacune se reconnaît à sa forme.
## `kind` : "jantes" (deux roues à rayons chromées), "aileron" (aile sur deux montants), "pot" (pot d'échappement avec silencieux et embout),
## "neons" (deux tubes lumineux sur leur support), "parechocs" (pare-chocs chromé avec calandre basse et antibrouillards). Origine au sol, centré en x/z, grand axe selon X.
const CAR_PARTS := ["jantes", "aileron", "pot", "neons", "parechocs"]


static func car_part(kind: String, color := Color(0.88, 0.2, 0.2)) -> PropKit:
	var k := PropKit.new()
	var chrome := Color(0.82, 0.85, 0.9)
	var dark := Color(0.12, 0.12, 0.14)
	match kind:
		"jantes":
			for w in 2:
				var oz := -0.12 + float(w) * 0.26
				var ox := -0.22 + float(w) * 0.5
				k.add_cyl(0.36, 0.36, 0.2, Vector3(ox, 0.36, oz), dark, Vector3(PI / 2.0, 0, 0), 14)               # pneu
				k.add_cyl(0.27, 0.27, 0.22, Vector3(ox, 0.36, oz), chrome, Vector3(PI / 2.0, 0, 0), 14)            # jante chromée
				k.add_cyl(0.07, 0.07, 0.25, Vector3(ox, 0.36, oz), dark, Vector3(PI / 2.0, 0, 0), 8)               # moyeu
				for a in 5:
					k.add_box(Vector3(0.5, 0.045, 0.24), Vector3(ox, 0.36, oz), chrome.darkened(0.15), Vector3(0, 0, float(a) * PI / 5.0))      # rayons
		"aileron":
			k.add_rbox(Vector3(1.5, 0.05, 0.7), Vector3(0, 0.03, 0), dark, 0.02)                                   # morceau de coffre noir : il se lit comme un accessoire de voiture
			for sx in [-0.5, 0.5]:
				k.add_box(Vector3(0.06, 0.62, 0.14), Vector3(sx, 0.34, -0.1), dark, Vector3(0.2, 0, 0))             # hauts montants penchés
			k.add_box(Vector3(1.6, 0.045, 0.34), Vector3(0, 0.68, -0.16), color, Vector3(-0.22, 0, 0))             # aile haute, fine
			k.add_box(Vector3(1.6, 0.025, 0.1), Vector3(0, 0.74, -0.04), color.lightened(0.3), Vector3(-0.22, 0, 0))   # bord d'attaque clair
			for sx in [-0.82, 0.82]:
				k.add_box(Vector3(0.035, 0.26, 0.5), Vector3(sx, 0.66, -0.16), dark)                              # dérives d'extrémité
		"pot":
			k.add_cyl(0.085, 0.085, 1.3, Vector3(0, 0.24, 0), Color(0.55, 0.57, 0.6), Vector3(0, 0, PI / 2.0), 10)      # tuyau
			k.add_cyl(0.19, 0.19, 0.5, Vector3(-0.1, 0.24, 0), Color(0.45, 0.47, 0.5), Vector3(0, 0, PI / 2.0), 12)     # silencieux
			k.add_cyl(0.12, 0.12, 0.22, Vector3(0.7, 0.24, 0), chrome, Vector3(0, 0, PI / 2.0), 12)                    # embout chromé
			k.add_cyl(0.08, 0.08, 0.23, Vector3(0.7, 0.24, 0), dark, Vector3(0, 0, PI / 2.0), 10)                      # intérieur noir
			for sx in [-0.4, 0.3]:
				k.add_box(Vector3(0.05, 0.2, 0.05), Vector3(sx, 0.1, 0), Color(0.3, 0.3, 0.32))                         # pattes
		"neons":
			k.add_box(Vector3(1.4, 0.05, 0.18), Vector3(0, 0.025, 0), dark)                                           # socle
			for i in 2:
				var oz := -0.05 + float(i) * 0.1
				k.add_cyl(0.035, 0.035, 1.3, Vector3(0, 0.1 + float(i) * 0.14, oz), Color(0.4, 0.95, 1.0), Vector3(0, 0, PI / 2.0), 6, true)    # tubes lumineux
			for sx in [-0.62, 0.62]:
				k.add_box(Vector3(0.05, 0.3, 0.06), Vector3(sx, 0.15, 0), dark)                                       # supports
		"parechocs":
			k.add_rbox(Vector3(1.5, 0.2, 0.3), Vector3(0, 0.38, 0), chrome, 0.06)                                      # lame chromée
			k.add_box(Vector3(1.0, 0.16, 0.12), Vector3(0, 0.2, 0.06), dark)                                           # calandre basse
			k.add_box(Vector3(0.3, 0.07, 0.04), Vector3(0, 0.38, 0.17), Color(0.95, 0.95, 0.9))                        # plaque
			for sx in [-0.55, 0.55]:
				k.add_sphere(0.07, Vector3(sx, 0.22, 0.13), Color(1.0, 0.95, 0.55), Vector3.ONE, 6, true)             # antibrouillards
				k.add_rbox(Vector3(0.22, 0.28, 0.3), Vector3(sx * 1.2, 0.38, -0.08), chrome, 0.05, Vector3(0, sx * 0.6, 0))   # retours d'angle
		_:
			k.add_box(Vector3(0.5, 0.3, 0.36), Vector3(0, 0.15, 0), Color(0.62, 0.47, 0.3))
	return k


# --- Mission 17 « Le Picogny FC » : stade communal, buvette, toilettes sèches ---------------------------------------------------------------

const STADE_L := 96.0           # terrain de foot communal (un peu plus petit que le règlementaire)
const STADE_W := 58.0


## Segment de ligne blanche au sol, de `a` à `b` (plan XZ), épaisseur 0,14 m.
func _line(a: Vector2, b: Vector2, y: float, color: Color, width := 0.14) -> PropKit:
	var d := b - a
	var m := (a + b) * 0.5
	return add_box(Vector3(d.length() + width, 0.03, width), Vector3(m.x, y, m.y), color, Vector3(0, -atan2(d.y, d.x), 0))


## Stade communal. Repère : origine au centre du terrain (au sol), +X le long du terrain (buts en x = ±48), tribune du côté +Z, buvette et toilettes à l'extérieur.
## Un terrain fauché en bandes, ses lignes, deux buts avec filets, drapeaux de coin, deux abris de touche, une tribune en bois à toit, une barrière blanche,
## quatre mâts d'éclairage et un tableau d'affichage derrière le but ouest (le texte est ajouté par la mission).
static func stade() -> PropKit:
	var k := PropKit.new()
	var L := STADE_L * 0.5
	var W := STADE_W * 0.5
	var g1 := Color(0.36, 0.62, 0.26)
	var g2 := Color(0.31, 0.56, 0.22)
	var white := Color(0.97, 0.97, 0.95)
	# Pelouse : une dalle de bordure, puis des bandes fauchées en alternance (jamais deux surfaces au même niveau : bandes à 0,08 et 0,09).
	k.add_box(Vector3(STADE_L + 10.0, 0.06, STADE_W + 10.0), Vector3(0, 0.03, 0), Color(0.3, 0.5, 0.22))
	var n_bands := 12
	for i in n_bands:
		var w := STADE_L / float(n_bands)
		k.add_box(Vector3(w, 0.04, STADE_W), Vector3(-L + w * (float(i) + 0.5), 0.08 + 0.01 * float(i % 2), 0), g1 if i % 2 == 0 else g2)
	# Lignes : pourtour, médiane, rond central, surfaces de réparation et de but, points de pénalty.
	var y := 0.115
	k._line(Vector2(-L, -W), Vector2(L, -W), y, white)
	k._line(Vector2(-L, W), Vector2(L, W), y, white)
	k._line(Vector2(-L, -W), Vector2(-L, W), y, white)
	k._line(Vector2(L, -W), Vector2(L, W), y, white)
	k._line(Vector2(0, -W), Vector2(0, W), y, white)
	var prev := Vector2(9.15, 0)
	for i in range(1, 25):
		var a := TAU * float(i) / 24.0
		var cur := Vector2(cos(a), sin(a)) * 9.15
		k._line(prev, cur, y, white)
		prev = cur
	for sx in [-1.0, 1.0]:
		var gx: float = sx * L
		k._line(Vector2(gx, -20.15), Vector2(gx - sx * 16.5, -20.15), y, white)
		k._line(Vector2(gx, 20.15), Vector2(gx - sx * 16.5, 20.15), y, white)
		k._line(Vector2(gx - sx * 16.5, -20.15), Vector2(gx - sx * 16.5, 20.15), y, white)
		k._line(Vector2(gx, -9.16), Vector2(gx - sx * 5.5, -9.16), y, white)
		k._line(Vector2(gx, 9.16), Vector2(gx - sx * 5.5, 9.16), y, white)
		k._line(Vector2(gx - sx * 5.5, -9.16), Vector2(gx - sx * 5.5, 9.16), y, white)
		k.add_box(Vector3(0.4, 0.03, 0.4), Vector3(gx - sx * 11.0, y, 0), white)
		# But : deux poteaux, une barre, un filet en trois pans.
		var net := Color(0.86, 0.88, 0.9)
		for z in [-3.66, 3.66]:
			k.add_cyl(0.06, 0.06, 2.44, Vector3(gx, 1.22, z), white, Vector3.ZERO, 8)
			k.add_box(Vector3(2.2, 0.03, 0.03), Vector3(gx + sx * 1.1, 2.0, z), net)
		k.add_box(Vector3(0.12, 0.12, 7.44), Vector3(gx, 2.44, 0), white)
		k.add_box(Vector3(0.03, 2.4, 7.3), Vector3(gx + sx * 2.1, 1.2, 0), net)
		k.add_box(Vector3(2.2, 0.03, 7.3), Vector3(gx + sx * 1.1, 2.42, 0), net)
		for z in [-3.66, 3.66]:
			k.add_box(Vector3(2.2, 2.4, 0.03), Vector3(gx + sx * 1.1, 1.2, z), net)
		# Drapeaux de coin.
		for sz in [-1.0, 1.0]:
			k.add_cyl(0.025, 0.025, 1.5, Vector3(gx, 0.75, sz * W), white, Vector3.ZERO, 5)
			k.add_box(Vector3(0.3, 0.22, 0.02), Vector3(gx - sx * 0.15, 1.35, sz * W), Color(0.9, 0.2, 0.15))
	# Barrière blanche (poteaux et deux lisses), ouverte au milieu côté +Z (l'entrée), et mâts d'éclairage aux quatre coins.
	var FX := L + 6.0
	var FZ := W + 6.0
	var rail := Color(0.94, 0.94, 0.92)
	for side in 4:
		var pts: Array = []
		match side:
			0: pts = [Vector2(-FX, -FZ), Vector2(FX, -FZ)]
			1: pts = [Vector2(FX, -FZ), Vector2(FX, FZ)]
			2: pts = [Vector2(FX, FZ), Vector2(-FX, FZ)]
			3: pts = [Vector2(-FX, FZ), Vector2(-FX, -FZ)]
		var a: Vector2 = pts[0]
		var b: Vector2 = pts[1]
		var len := a.distance_to(b)
		var steps := int(len / 4.0)
		for s in steps + 1:
			var p := a.lerp(b, float(s) / float(steps))
			if side == 2 and absf(p.x) < 4.0:
				continue
			k.add_cyl(0.05, 0.05, 1.1, Vector3(p.x, 0.55, p.y), rail, Vector3.ZERO, 5)
		for h in [0.5, 0.95]:
			if side == 2:
				k.add_box(Vector3(FX - 4.0, 0.06, 0.06), Vector3((FX + 4.0) * 0.5, h, FZ), rail)
				k.add_box(Vector3(FX - 4.0, 0.06, 0.06), Vector3(-(FX + 4.0) * 0.5, h, FZ), rail)
			else:
				var m := (a + b) * 0.5
				k.add_box(Vector3(len if side % 2 == 0 else 0.06, 0.06, 0.06 if side % 2 == 0 else len), Vector3(m.x, h, m.y), rail)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.add_cyl(0.14, 0.2, 14.0, Vector3(sx * (FX + 2.0), 7.0, sz * (FZ + 2.0)), Color(0.45, 0.47, 0.5), Vector3.ZERO, 8)
			k.add_box(Vector3(2.4, 0.5, 1.4), Vector3(sx * (FX + 2.0), 14.3, sz * (FZ + 2.0)), Color(0.35, 0.36, 0.4))
			k.add_box(Vector3(2.0, 0.2, 1.1), Vector3(sx * (FX + 1.7), 14.0, sz * (FZ + 1.7)), Color(1.0, 0.95, 0.75), Vector3.ZERO, true)
	# Abris de touche (deux bancs sous un toit) côté +Z, de part et d'autre de la médiane.
	for bx in [-14.0, 14.0]:
		k.add_box(Vector3(7.0, 0.1, 1.5), Vector3(bx, 0.55, W + 2.2), Color(0.5, 0.36, 0.22))
		k.add_box(Vector3(7.0, 0.7, 0.1), Vector3(bx, 1.0, W + 2.9), Color(0.55, 0.4, 0.25))
		k.add_box(Vector3(7.4, 0.12, 2.2), Vector3(bx, 2.5, W + 2.3), Color(0.85, 0.85, 0.88), Vector3(0.12, 0, 0))
		for dx in [-3.4, 3.4]:
			k.add_cyl(0.05, 0.05, 2.5, Vector3(bx + dx, 1.25, W + 3.0), Color(0.4, 0.42, 0.46), Vector3.ZERO, 5)
	# Tribune en bois derrière la barrière (côté +Z) : six gradins, toit à poteaux, banderole.
	var tz := FZ + 3.0
	var wood := Color(0.62, 0.44, 0.26)
	var dark := Color(0.4, 0.28, 0.17)
	for row in 6:
		k.add_box(Vector3(34.0, 0.45 + 0.45 * float(row), 1.0), Vector3(0, (0.45 + 0.45 * float(row)) * 0.5, tz + 1.0 * float(row)), wood if row % 2 == 0 else dark)
	for px in [-16.0, -8.0, 0.0, 8.0, 16.0]:
		k.add_cyl(0.12, 0.12, 6.0, Vector3(px, 3.0, tz + 6.4), dark, Vector3.ZERO, 6)
	k.add_box(Vector3(36.0, 0.18, 8.0), Vector3(0, 6.1, tz + 3.0), Color(0.78, 0.2, 0.18), Vector3(-0.15, 0, 0))
	k.add_box(Vector3(36.0, 0.9, 0.1), Vector3(0, 1.6, tz - 0.3), Color(0.15, 0.3, 0.62))              # banderole bleue
	# Tableau d'affichage derrière le but ouest.
	k.add_cyl(0.1, 0.1, 5.0, Vector3(-FX - 3.0, 2.5, -4.0), dark, Vector3.ZERO, 6)
	k.add_cyl(0.1, 0.1, 5.0, Vector3(-FX - 3.0, 2.5, 4.0), dark, Vector3.ZERO, 6)
	k.add_box(Vector3(0.3, 2.8, 11.0), Vector3(-FX - 3.0, 6.2, 0), Color(0.12, 0.13, 0.17))
	return k


## Buvette : comptoir avec auvent rayé, étagères de gobelets, fûts, tireuse, caisse et marques de file d'attente au sol. +Z = côté clients (la file).
static func buvette() -> PropKit:
	var k := PropKit.new()
	var wood := Color(0.6, 0.42, 0.25)
	var dark := Color(0.36, 0.25, 0.16)
	k.add_box(Vector3(14.0, 0.2, 6.7), Vector3(0, 0.1, -1.4), Color(0.55, 0.5, 0.42))                         # plancher
	# Comptoir raccourci des deux côtés : un passage de 1,6 m à chaque bout, entre le comptoir et la cloison, pour sortir de la buvette.
	k.add_box(Vector3(10.2, 1.1, 0.9), Vector3(0, 0.75, 1.4), wood)                                          # comptoir
	k.add_box(Vector3(10.4, 0.08, 1.1), Vector3(0, 1.32, 1.4), dark)                                         # plateau
	k.add_box(Vector3(13.4, 2.4, 0.15), Vector3(0, 1.4, -4.7), dark)                                         # mur du fond
	for sx in [-6.9, 6.9]:
		k.add_box(Vector3(0.15, 2.4, 6.6), Vector3(sx, 1.4, -1.4), dark)                                     # côtés
	for s in 3:
		k.add_box(Vector3(12.6, 0.06, 0.5), Vector3(0, 1.0 + 0.55 * float(s), -4.4), wood)                   # étagères
		for q in 14:
			k.add_cyl(0.09, 0.07, 0.16, Vector3(-6.0 + float(q) * 0.92, 1.1 + 0.55 * float(s), -4.4), Color(0.95, 0.95, 0.9), Vector3.ZERO, 6)   # gobelets
	for fx in [-6.3, -2.6, 2.6, 6.3]:                                                                         # fûts décoratifs ; les trois fûts de la mission 17 se posent entre eux (x = -5,2 / 0 / 5,2, contre le mur du fond)
		k.add_cyl(0.42, 0.42, 0.9, Vector3(fx, 0.65, -3.4), Color(0.45, 0.3, 0.18), Vector3.ZERO, 10)       # fûts
		k.add_cyl(0.44, 0.44, 0.06, Vector3(fx, 0.95, -3.4), Color(0.7, 0.7, 0.72), Vector3.ZERO, 10)
	k.add_cyl(0.08, 0.08, 0.5, Vector3(0, 1.62, 1.5), Color(0.8, 0.8, 0.82), Vector3.ZERO, 6)                # tireuse
	k.add_box(Vector3(0.3, 0.25, 0.2), Vector3(4.5, 1.5, 1.5), Color(0.25, 0.25, 0.3))                       # caisse
	for q in 22:                                                                                             # auvent rayé rouge et crème
		k.add_box(Vector3(0.66, 0.1, 2.6), Vector3(-6.9 + float(q) * 0.66, 3.0, 1.0), Color(0.82, 0.18, 0.15) if q % 2 == 0 else Color(0.97, 0.93, 0.82), Vector3(0.3, 0, 0))
	for sx in [-6.9, 6.9]:
		k.add_cyl(0.07, 0.07, 3.0, Vector3(sx, 1.5, 2.2), dark, Vector3.ZERO, 6)
	for q in 3:                                                                                              # marques de file d'attente (un joueur à servir par marque)
		k.add_box(Vector3(1.0, 0.03, 0.8), Vector3(-4.5 + float(q) * 4.5, 0.03, 3.1), Color(0.95, 0.8, 0.15))
	return k


## Toilettes sèches : trois cabines en bois côte à côte, portes à loquet et toit incliné. +Z = côté des portes.
static func toilettes_seches() -> PropKit:
	var k := PropKit.new()
	var wood := Color(0.64, 0.5, 0.32)
	var dark := Color(0.38, 0.27, 0.17)
	for i in 3:
		var x := -1.6 + float(i) * 1.6
		k.add_box(Vector3(1.4, 2.3, 1.4), Vector3(x, 1.15, 0), wood)
		k.add_box(Vector3(1.1, 1.9, 0.06), Vector3(x, 1.0, 0.72), dark)                                       # porte
		k.add_box(Vector3(0.08, 0.2, 0.06), Vector3(x + 0.4, 1.0, 0.78), Color(0.8, 0.8, 0.82))               # loquet
		k.add_box(Vector3(0.5, 0.18, 0.03), Vector3(x, 1.85, 0.76), Color(0.2, 0.7, 0.3))                     # voyant « libre » (la mission le passe au rouge)
		k.add_box(Vector3(1.6, 0.1, 1.7), Vector3(x, 2.4, 0), dark, Vector3(0.08, 0, 0))                      # toit
	return k


# --- Habillage de rue (densité « rue vivante ») ----------------------------------------------------------------------------------------------
# Objets du quotidien d'un bourg normand, posés en nombre par StreetFurniture.dress_tile : vélos à l'arceau, garde-corps,
# poubelles, poteaux électriques, plaques d'égout, descentes d'eau. Tous originaux, assemblés en primitives.

const RAILING_GREEN := Color(0.2, 0.4, 0.3)
const ZINC := Color(0.55, 0.58, 0.6)


func add_torus(inner: float, outer: float, pos: Vector3, color: Color, rot := Vector3.ZERO, rings := 14) -> PropKit:
	var tm := TorusMesh.new()
	tm.inner_radius = inner
	tm.outer_radius = outer
	tm.rings = rings
	tm.ring_segments = 5
	return _add(tm, pos, rot, color, false)


## Vélo de ville vu de profil le long de +Z : deux roues, cadre col de cygne, selle, guidon, garde-boue, panier pour certains.
static func _bike(k: PropKit, x: float, frame: Color, basket: bool) -> void:
	var tyre := Color(0.13, 0.13, 0.14)
	for z in [-0.5, 0.5]:
		k.add_torus(0.29, 0.34, Vector3(x, 0.34, z), tyre, Vector3(0, 0, PI / 2.0))
		k.add_cyl(0.035, 0.035, 0.08, Vector3(x, 0.34, z), ZINC, Vector3(0, 0, PI / 2.0), 6)                  # moyeu
	k.add_box(Vector3(0.035, 0.035, 0.78), Vector3(x, 0.58, -0.02), frame, Vector3(-0.42, 0, 0))               # tube oblique
	k.add_box(Vector3(0.035, 0.5, 0.035), Vector3(x, 0.6, -0.2), frame, Vector3(-0.25, 0, 0))                   # tube de selle
	k.add_box(Vector3(0.035, 0.035, 0.52), Vector3(x, 0.34, -0.26), frame)                                      # base
	k.add_box(Vector3(0.035, 0.45, 0.035), Vector3(x, 0.62, 0.43), frame, Vector3(0.3, 0, 0))                   # fourche
	k.add_box(Vector3(0.1, 0.04, 0.22), Vector3(x, 0.88, -0.27), Color(0.32, 0.2, 0.13))                        # selle
	k.add_box(Vector3(0.5, 0.03, 0.03), Vector3(x, 0.95, 0.36), tyre)                                           # guidon
	k.add_box(Vector3(0.06, 0.02, 0.3), Vector3(x, 0.71, -0.55), frame.darkened(0.2), Vector3(0.35, 0, 0))      # garde-boue
	if basket:
		k.add_box(Vector3(0.3, 0.2, 0.24), Vector3(x, 0.86, 0.6), Color(0.62, 0.46, 0.26))                      # panier d'osier


## Arceau à vélos et trois vélos garés, roue avant vers la chaussée (+Z).
static func bike_rack() -> PropKit:
	var k := PropKit.new()
	var cols := [Color(0.3, 0.52, 0.32), Color(0.72, 0.2, 0.18), Color(0.26, 0.38, 0.6)]
	for i in 3:
		var x := (float(i) - 1.0) * 0.72
		_bike(k, x, cols[i], i == 1)
		for s in [-1.0, 1.0]:
			k.add_cyl(0.03, 0.03, 0.75, Vector3(x + 0.18, 0.375, s * 0.3), ZINC, Vector3.ZERO, 6)
		k.add_cyl(0.03, 0.03, 0.62, Vector3(x + 0.18, 0.75, 0), ZINC, Vector3(PI / 2.0, 0, 0), 6)
	return k


## Garde-corps de trottoir peint en vert, 2,4 m le long de X : trois potelets, main courante, lisse basse.
static func railing() -> PropKit:
	var k := PropKit.new()
	for x in [-1.2, 0.0, 1.2]:
		k.add_box(Vector3(0.06, 0.95, 0.06), Vector3(x, 0.475, 0), RAILING_GREEN)
		k.add_sphere(0.05, Vector3(x, 0.98, 0), RAILING_GREEN, Vector3.ONE, 6)
	k.add_box(Vector3(2.46, 0.06, 0.06), Vector3(0, 0.9, 0), RAILING_GREEN)
	k.add_box(Vector3(2.46, 0.04, 0.04), Vector3(0, 0.35, 0), RAILING_GREEN)
	return k


## Corbeille publique sur pied, couvercle bombé.
static func street_bin() -> PropKit:
	var k := PropKit.new()
	k.add_cyl(0.04, 0.04, 0.5, Vector3(0, 0.25, 0), RAILING_GREEN, Vector3.ZERO, 6)
	k.add_cyl(0.22, 0.2, 0.55, Vector3(0, 0.75, 0), Color(0.26, 0.46, 0.36), Vector3.ZERO, 10)
	k.add_cyl(0.23, 0.23, 0.05, Vector3(0, 1.04, 0), Color(0.2, 0.36, 0.28), Vector3.ZERO, 10)
	k.add_sphere(0.17, Vector3(0, 1.06, 0), Color(0.2, 0.36, 0.28), Vector3(1, 0.4, 1), 8)
	return k


## Poteau électrique en bois (8 m) avec traverse et isolateurs ; les câbles sont posés à part (StreetFurniture).
static func power_pole() -> PropKit:
	var k := PropKit.new()
	k.add_cyl(0.11, 0.14, 8.0, Vector3(0, 4.0, 0), Color(0.42, 0.32, 0.22), Vector3.ZERO, 7)
	k.add_box(Vector3(1.3, 0.1, 0.1), Vector3(0, 7.5, 0), Color(0.36, 0.27, 0.19))
	for x in [-0.55, 0.0, 0.55]:
		k.add_cyl(0.04, 0.05, 0.14, Vector3(x, 7.62, 0), Color(0.9, 0.9, 0.86), Vector3.ZERO, 6)
	k.add_box(Vector3(0.22, 0.3, 0.12), Vector3(0, 3.2, 0.12), ZINC)                                           # boîtier
	return k


## Segment de câble électrique : 1 m le long de +Z, mis à l'échelle de la portée (sans contour).
static func cable() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(0.025, 0.025, 1.0), Vector3(0, 0, 0.5), Color(0.1, 0.1, 0.11))
	return k


## Plaque d'égout en fonte, au ras de la chaussée.
static func manhole() -> PropKit:
	var k := PropKit.new()
	k.add_cyl(0.36, 0.36, 0.03, Vector3(0, 0.015, 0), Color(0.24, 0.24, 0.26), Vector3.ZERO, 12)
	k.add_cyl(0.28, 0.28, 0.035, Vector3(0, 0.018, 0), Color(0.3, 0.3, 0.32), Vector3.ZERO, 12)
	k.add_box(Vector3(0.4, 0.04, 0.04), Vector3(0, 0.02, 0), Color(0.2, 0.2, 0.22))
	return k


## Descente d'eau pluviale en zinc : 1 m de haut (mise à l'échelle de la hauteur du mur), dauphin en fonte au pied.
static func downspout() -> PropKit:
	var k := PropKit.new()
	k.add_cyl(0.05, 0.05, 1.0, Vector3(0, 0.5, 0), ZINC, Vector3.ZERO, 6)
	return k


## Deux vélos garés le long du trottoir, parallèles à la rue (axe X), l'un avec un panier.
static func bike_pair() -> PropKit:
	var k := PropKit.new()
	var cols := [Color(0.3, 0.52, 0.32), Color(0.72, 0.2, 0.18), Color(0.26, 0.38, 0.6)]
	for i in 2:
		var sub := PropKit.new()
		_bike(sub, 0.0, cols[i], i == 0)
		k.append(sub, Transform3D(Basis(Vector3.UP, PI / 2.0 + (0.0 if i == 0 else PI)) * Basis(Vector3.FORWARD, 0.06), Vector3(-0.95 + 1.9 * float(i), 0, 0)))
	return k


# --- Décor de bourg : jardins, maisons, stationnement (HomeDressing) ------------------------------------------------------------------------
# Repère habituel : +Z vers la rue, origine au sol. Toutes les variantes sont des fonctions sans argument (cache de StreetFurniture.kit).

const HEDGE_GREEN := Color(0.22, 0.42, 0.2)
const HEDGE_LIGHT := Color(0.3, 0.5, 0.24)


## Boîte aux lettres sur poteau, porte vers la rue (+Z) : caisson à toit bombé, fente, porte-étiquette, poteau de bois ou de métal.
static func _mailbox_post(body: Color, wood_post: bool) -> PropKit:
	var k := PropKit.new()
	if wood_post:
		k.add_box(Vector3(0.09, 1.0, 0.09), Vector3(0, 0.5, 0), WOOD_DARK)
	else:
		k.add_cyl(0.035, 0.035, 1.0, Vector3(0, 0.5, 0), ZINC, Vector3.ZERO, 6)
		k.add_cyl(0.12, 0.12, 0.03, Vector3(0, 0.015, 0), ZINC.darkened(0.2), Vector3.ZERO, 8)
	k.add_box(Vector3(0.32, 0.3, 0.38), Vector3(0, 1.15, 0), body)
	k.add_cyl(0.16, 0.16, 0.38, Vector3(0, 1.3, 0), body.lightened(0.08), Vector3(PI / 2.0, 0, 0), 10)       # toit bombé
	k.add_box(Vector3(0.2, 0.025, 0.02), Vector3(0, 1.22, 0.2), IRON)                                          # fente
	k.add_box(Vector3(0.12, 0.05, 0.015), Vector3(0, 1.09, 0.195), CREAM)                                      # étiquette du nom
	k.add_box(Vector3(0.02, 0.06, 0.03), Vector3(0.13, 1.05, 0.2), IRON)                                       # serrure
	return k


static func mailbox_green() -> PropKit:
	return _mailbox_post(Color(0.24, 0.42, 0.3), false)


static func mailbox_cream() -> PropKit:
	return _mailbox_post(Color(0.86, 0.82, 0.7), true)


static func mailbox_red() -> PropKit:
	return _mailbox_post(Color(0.66, 0.2, 0.17), true)


static func mailbox_grey() -> PropKit:
	return _mailbox_post(Color(0.46, 0.48, 0.5), false)


## Boîte aux lettres murale (maisons de bourg sans jardin) : plate, fixée au mur à 1,1 m ; l'origine est au pied du mur, le dos en Z = 0.
static func mailbox_wall() -> PropKit:
	var k := PropKit.new()
	var c := Color(0.3, 0.36, 0.42)
	k.add_box(Vector3(0.34, 0.36, 0.14), Vector3(0, 1.15, 0.07), c)
	k.add_box(Vector3(0.36, 0.03, 0.16), Vector3(0, 1.345, 0.08), c.darkened(0.2))
	k.add_box(Vector3(0.22, 0.025, 0.02), Vector3(0, 1.26, 0.145), IRON)
	k.add_box(Vector3(0.12, 0.05, 0.012), Vector3(0, 1.12, 0.145), CREAM)
	return k


## Haie taillée de 2 m (axe X), au carré, bas un peu plus large que le haut ; quelques bosses de feuillage cassent la ligne.
static func _hedge(h: float) -> PropKit:
	var k := PropKit.new()
	k.add_rbox(Vector3(2.04, h, 0.78), Vector3(0, h * 0.5, 0), HEDGE_GREEN, 0.14)
	for i in 3:
		var x := -0.68 + 0.68 * float(i)
		k.add_sphere(0.3, Vector3(x, h - 0.02, 0.05 * float(i % 2)), HEDGE_LIGHT, Vector3(1.3, 0.55, 1.2), 6)
	return k


static func hedge() -> PropKit:
	return _hedge(1.25)


static func hedge_low() -> PropKit:
	return _hedge(0.8)


## Pilier de portail en brique coiffé de pierre (aux deux bords du passage dans la haie).
static func gate_pillar() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(0.4, 1.35, 0.4), Vector3(0, 0.675, 0), Color(0.66, 0.36, 0.26))
	k.add_box(Vector3(0.48, 0.08, 0.48), Vector3(0, 1.39, 0), STONE)
	k.add_cyl(0.0, 0.2, 0.16, Vector3(0, 1.51, 0), STONE, Vector3.ZERO, 4)
	return k


## Muret de jardin de 2 m (axe X) : brique sur soubassement de pierre, chaperon de pierre.
static func garden_wall() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(2.02, 0.25, 0.3), Vector3(0, 0.125, 0), STONE.darkened(0.1))
	k.add_box(Vector3(2.0, 0.5, 0.26), Vector3(0, 0.5, 0), Color(0.66, 0.36, 0.26))
	k.add_box(Vector3(2.04, 0.07, 0.34), Vector3(0, 0.785, 0), STONE)
	return k


## Thuya taillé en cône (jardins).
static func thuja() -> PropKit:
	var k := PropKit.new()
	k.sway = true
	k.add_cyl(0.06, 0.08, 0.4, Vector3(0, 0.2, 0), Color(0.36, 0.25, 0.16), Vector3.ZERO, 5)
	k.add_cyl(0.0, 0.62, 2.4, Vector3(0, 1.5, 0), Color(0.18, 0.36, 0.2), Vector3.ZERO, 8)
	k.add_sphere(0.5, Vector3(0, 0.75, 0), Color(0.2, 0.39, 0.21), Vector3(1.15, 0.8, 1.15), 7)
	return k


## Poubelle à roulettes (bac roulant) : cuve, couvercle d'une autre couleur, poignée et deux roues à l'arrière.
static func _wheelie_bin(body: Color, lid: Color) -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(0.58, 0.9, 0.7), Vector3(0, 0.5, 0), body)
	k.add_box(Vector3(0.62, 0.06, 0.76), Vector3(0, 0.98, 0.0), lid)
	k.add_box(Vector3(0.5, 0.05, 0.05), Vector3(0, 0.98, -0.4), IRON)                                         # poignée
	for sx in [-0.26, 0.26]:
		k.add_cyl(0.1, 0.1, 0.06, Vector3(sx, 0.1, -0.3), Color(0.12, 0.12, 0.13), Vector3(0, 0, PI / 2.0), 8)
	return k


static func wheelie_bin_green() -> PropKit:
	return _wheelie_bin(Color(0.2, 0.36, 0.26), Color(0.2, 0.36, 0.26))


static func wheelie_bin_yellow() -> PropKit:
	return _wheelie_bin(Color(0.3, 0.32, 0.34), Color(0.92, 0.76, 0.2))


## Arbre d'alignement (tilleul taillé en boule) dans sa grille de fonte, tuteur de bois.
static func tree_lime() -> PropKit:
	var k := PropKit.new()
	k.sway = true
	k.add_box(Vector3(1.3, 0.04, 1.3), Vector3(0, 0.02, 0), IRON)
	k.add_cyl(0.13, 0.19, 2.8, Vector3(0, 1.4, 0), Color(0.42, 0.33, 0.24), Vector3.ZERO, 6)
	k.add_box(Vector3(0.05, 1.6, 0.05), Vector3(0.28, 0.8, 0), WOOD, Vector3(0, 0, -0.08))
	k.add_sphere(1.55, Vector3(0, 3.9, 0), Color(0.36, 0.56, 0.24), Vector3(1.0, 0.9, 1.0), 8)
	k.add_sphere(1.05, Vector3(0.7, 4.5, 0.3), Color(0.42, 0.62, 0.28), Vector3(1.0, 0.85, 1.0), 7)
	k.add_sphere(0.95, Vector3(-0.6, 3.5, -0.4), Color(0.3, 0.5, 0.22), Vector3(1.0, 0.85, 1.0), 7)
	return k


## Marquage d'une place de stationnement en bataille (2,5 × 5 m, le long de +Z) : deux traits latéraux, sans contour.
static func parking_bay() -> PropKit:
	var k := PropKit.new()
	var white := Color(0.92, 0.92, 0.88)
	for sx in [-1.25, 1.25]:
		k.add_box(Vector3(0.12, 0.02, 5.0), Vector3(sx, 0.01, 0), white)
	return k


## Dalle de bitume sous une voiture garée (stationnement, allée, place) : 2,9 × 5,2 m, épaisse de 40 cm vers le bas pour épouser le relief en pente.
## Le dessus est à +4 cm ; la couleur est celle d'un enrobé usé, sans marque (les lignes blanches sont dans `parking_bay`).
static func parking_pad() -> PropKit:
	var k := PropKit.new()
	k.add_box(Vector3(2.9, 0.4, 5.2), Vector3(0, -0.16, 0), Color(0.27, 0.28, 0.3))
	return k


## Abribus de campagne : toit de tôle, paroi du fond et une joue en verre fumé, banc ; panneau d'horaires sans marque.
static func bus_shelter() -> PropKit:
	var k := PropKit.new()
	var frame := Color(0.24, 0.3, 0.34)
	var glass := Color(0.62, 0.72, 0.74)
	for sx in [-1.5, 1.5]:
		for sz in [-0.6, 0.6]:
			k.add_box(Vector3(0.07, 2.3, 0.07), Vector3(sx, 1.15, sz), frame)
	k.add_box(Vector3(3.3, 0.1, 1.6), Vector3(0, 2.35, 0), frame.lightened(0.1))
	k.add_box(Vector3(3.0, 1.7, 0.04), Vector3(0, 1.25, -0.6), glass)
	k.add_box(Vector3(0.04, 1.7, 1.1), Vector3(-1.5, 1.25, 0), glass)
	k.add_box(Vector3(2.2, 0.06, 0.36), Vector3(0, 0.48, -0.38), WOOD)
	for sx in [-0.9, 0.9]:
		k.add_box(Vector3(0.06, 0.46, 0.3), Vector3(sx, 0.23, -0.38), IRON)
	k.add_box(Vector3(0.5, 0.7, 0.03), Vector3(1.1, 1.45, -0.57), CREAM)                                     # horaires
	k.add_cyl(0.04, 0.04, 2.7, Vector3(1.85, 1.35, 0.5), frame, Vector3.ZERO, 6)                               # poteau d'arrêt
	k.add_box(Vector3(0.5, 0.36, 0.04), Vector3(1.85, 2.5, 0.5), Color(0.2, 0.42, 0.66))
	k.add_box(Vector3(0.3, 0.12, 0.045), Vector3(1.85, 2.5, 0.5), CREAM)
	return k


## Colonne à verre (tri sélectif) : cuve verte arrondie, trous de dépôt.
static func glass_bank() -> PropKit:
	var k := PropKit.new()
	k.add_rbox(Vector3(1.2, 1.5, 1.2), Vector3(0, 0.78, 0), Color(0.28, 0.48, 0.3), 0.2)
	k.add_sphere(0.6, Vector3(0, 1.5, 0), Color(0.24, 0.42, 0.27), Vector3(1.0, 0.35, 1.0), 10)
	for a in [0.0, PI]:
		k.add_cyl(0.1, 0.1, 0.03, Vector3(sin(a) * 0.61, 1.2, cos(a) * 0.61), Color(0.1, 0.12, 0.1), Vector3(PI / 2.0, a, 0), 10)
	return k


## Étendoir à linge de jardin : deux potences, trois fils, quelques pièces de linge.
static func clothesline() -> PropKit:
	var k := PropKit.new()
	for sx in [-1.6, 1.6]:
		k.add_cyl(0.03, 0.03, 1.8, Vector3(sx, 0.9, 0), ZINC, Vector3.ZERO, 6)
		k.add_box(Vector3(0.05, 0.05, 0.8), Vector3(sx, 1.78, 0), ZINC)
	var cols := [Color(0.9, 0.9, 0.86), Color(0.36, 0.55, 0.8), Color(0.9, 0.5, 0.5), Color(0.95, 0.85, 0.4), Color(0.9, 0.9, 0.86)]
	for i in 5:
		var x := -1.1 + 0.55 * float(i)
		var z: float = [-0.3, 0.0, 0.3][i % 3]
		k.add_box(Vector3(0.36, 0.42 + 0.1 * float(i % 2), 0.02), Vector3(x, 1.5, z), cols[i])
	return k


## Nain de jardin (fictif, sans marque) : bonnet rouge, barbe blanche, veste bleue.
static func garden_gnome() -> PropKit:
	var k := PropKit.new()
	k.add_cyl(0.1, 0.12, 0.2, Vector3(0, 0.1, 0), Color(0.26, 0.4, 0.66), Vector3.ZERO, 8)
	k.add_sphere(0.08, Vector3(0, 0.27, 0), Color(0.96, 0.8, 0.66), Vector3.ONE, 7)
	k.add_sphere(0.07, Vector3(0, 0.22, 0.04), Color(0.96, 0.96, 0.94), Vector3(1.0, 1.0, 0.7), 6)
	k.add_cyl(0.0, 0.085, 0.2, Vector3(0, 0.4, 0), Color(0.82, 0.18, 0.16), Vector3.ZERO, 7)
	return k
