class_name MudTrack
extends Node3D
## Circuit de motocross boueux de la course de tracteurs (mission 11) : une boucle fermée (`route`, points du monde x/z) décrite par `circuit` dans le JSON de la mission.
## Le relief de la piste est une fonction pure de (s, lat) — s = abscisse le long de la boucle (m), lat = décalage latéral (m, positif vers l'intérieur de la boucle,
## même convention que le moteur : normale = (-dir.y, dir.x)) — posée sur le terrain de la ville : bosses en série (« whoops »), une grosse bosse, ornières,
## flaques en cuvette, virages relevés (talus côté extérieur, calculé d'après la courbure). Le même maillage sert à l'affichage et à la collision : construit à
## l'identique sur chaque pair (serveur, clients, solo), il garde la prédiction des clients cohérente avec le serveur.
## Bordures : une rangée continue de bottes de paille sur une banquette de chaque côté (corps solides, calque 1), interrompue seulement par l'entrée du paddock.
## Adhérence : `grip_at` (1 hors piste, boue, flaque) et `speed_factor_at` sont lus par le tracteur (glisse) et par les rivaux (ralentissement dans les flaques).

## Circuit de la scène en cours (lu par les véhicules) : un seul à la fois.
static var current: MudTrack = null

const STEP := 1.0                 # pas des rangées du maillage le long de la boucle (m)
const LAT_STEP := 0.5             # pas des colonnes en travers (m) : les ornières font 0,6 m de large
const SHELF := 1.6                # banquette des bottes de paille, de chaque côté (m)
const SKIRT := 2.6                # talus qui redescend au terrain (m)
const BASE := 0.3                 # la piste est rechargée de 30 cm de terre au-dessus du champ
const RUTS := [-4.9, -3.0, -1.1, 1.1, 3.0, 4.9]     # ornières (lat) : traces des roues des quatre couloirs de course
const RUT_W := 0.3
const GRIP_MUD := 0.38
const GRIP_PUDDLE := 0.2
const SPEED_MUD := 0.94
const SPEED_PUDDLE := 0.66
const BALE_STEP := 1.3            # une botte (1,2 m) tous les 1,3 m : une rangée continue
const LAYER_TRACK := 1 << 19      # calque propre à la piste (en plus du calque 1) : rayons de hauteur
const MUD := Color(0.43, 0.3, 0.19)
const MUD_WET := Color(0.27, 0.19, 0.12)
const MUD_DRY := Color(0.55, 0.42, 0.28)
const FIELD := Color(0.42, 0.47, 0.24)
const WATER := Color(0.33, 0.25, 0.17)

var hw := 6.0                     # demi-largeur roulable (m)
var bank_h := 2.0                 # hauteur du talus extérieur d'un virage serré (m)
var length := 0.0
var bales_count := 0
var _ds := 1.0
var _p := PackedVector2Array()    # points de l'axe, un tous les _ds m (boucle : le point N est le point 0)
var _d := PackedVector2Array()    # direction unitaire en chaque point
var _bank := PackedFloat32Array() # relevé signé en chaque point (-1..1) : > 0 = virage vers +lat (talus côté -lat)
var _bumps: Array = []            # [s0, s1, amplitude, longueur d'onde]
var _jumps: Array = []            # [s centre, longueur, hauteur]
var _puddles: Array = []          # [s, lat, demi-longueur, demi-largeur]
var _gaps: Array = []             # [s0, s1, côté] : pas de bottes (côté -1 = extérieur, +1 = intérieur)
var _features := {}
var _ground: Callable
var _cells := {}
var _lo := Vector2.ZERO
var _hi := Vector2.ZERO
var body: StaticBody3D


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


## Prépare la géométrie (sans rien construire) : utilisable seul par les tests.
func setup(route: Array, spec: Dictionary, ground: Callable) -> void:
	_ground = ground
	hw = float(spec.get("width", 12.0)) * 0.5
	bank_h = float(spec.get("bank_h", 2.0))
	_bumps = spec.get("bumps", [])
	_jumps = spec.get("jumps", [])
	_puddles = spec.get("puddles", [])
	_gaps = spec.get("gaps", [])
	var raw := PackedVector2Array()
	for q in route:
		raw.append(Vector2(float(q[0]), float(q[1])))
	if raw.size() > 2 and raw[0].distance_to(raw[raw.size() - 1]) < 0.01:
		raw.remove_at(raw.size() - 1)
	_resample(raw)
	_compute_bank()
	_index_cells()
	_features = {}
	for f in spec.get("features", []):
		_features[str(f.kind)] = f


func _resample(raw: PackedVector2Array) -> void:
	var total := 0.0
	var n := raw.size()
	for i in n:
		total += raw[i].distance_to(raw[(i + 1) % n])
	var count := maxi(int(round(total / STEP)), 8)
	_ds = total / float(count)
	length = total
	_p = PackedVector2Array()
	var seg := 0
	var seg_s := 0.0
	for k in count:
		var s := k * _ds
		while seg < n - 1 and seg_s + raw[seg].distance_to(raw[(seg + 1) % n]) < s:
			seg_s += raw[seg].distance_to(raw[(seg + 1) % n])
			seg += 1
		var a := raw[seg]
		var b := raw[(seg + 1) % n]
		var l := maxf(a.distance_to(b), 0.0001)
		_p.append(a.lerp(b, clampf((s - seg_s) / l, 0.0, 1.0)))
	_d = PackedVector2Array()
	for k in count:
		_d.append((_p[(k + 1) % count] - _p[(k - 1 + count) % count]).normalized())


## Relevé des virages : courbure lissée sur ± 7 m ; plein relevé sous 18 m de rayon, aucun au-dessus de 60 m.
func _compute_bank() -> void:
	var n := _p.size()
	var kappa := PackedFloat32Array()
	kappa.resize(n)
	for i in n:
		var a := _d[(i - 1 + n) % n]
		var b := _d[(i + 1) % n]
		kappa[i] = (a.x * b.y - a.y * b.x) / (2.0 * _ds)
	_bank = PackedFloat32Array()
	_bank.resize(n)
	var w := int(round(7.0 / _ds))
	for i in n:
		var acc := 0.0
		for k in range(-w, w + 1):
			acc += kappa[(i + k + n) % n]
		var kk := acc / float(2 * w + 1)
		_bank[i] = signf(kk) * smoothstep(1.0 / 60.0, 1.0 / 18.0, absf(kk))


func _index_cells() -> void:
	_cells = {}
	var reach := hw + SHELF + SKIRT + 1.0
	var n := _p.size()
	_lo = _p[0]
	_hi = _p[0]
	for i in n:
		var a := _p[i]
		var b := _p[(i + 1) % n]
		var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(reach, reach)
		var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(reach, reach)
		_lo = Vector2(minf(_lo.x, lo.x), minf(_lo.y, lo.y))
		_hi = Vector2(maxf(_hi.x, hi.x), maxf(_hi.y, hi.y))
		for cx in range(int(floor(lo.x / 8.0)), int(floor(hi.x / 8.0)) + 1):
			for cz in range(int(floor(lo.y / 8.0)), int(floor(hi.y / 8.0)) + 1):
				var key := Vector2i(cx, cz)
				if not _cells.has(key):
					_cells[key] = []
				(_cells[key] as Array).append(i)          # un Array (référence) : un PackedInt32Array serait copié par `as`


# --- Géométrie (fonctions pures) --------------------------------------------------------------------------------------------------------------

func wrap_s(s: float) -> float:
	return fposmod(s, length)


## Écart signé b - a le long de la boucle, ramené dans ]-L/2, L/2].
func delta_s(a: float, b: float) -> float:
	var d := fposmod(b - a, length)
	return d - length if d > length * 0.5 else d


func _sample_i(s: float) -> Array:
	var u := wrap_s(s) / _ds
	var i := int(floor(u)) % _p.size()
	return [i, u - floor(u)]


func axis_at(s: float) -> Vector2:
	var it := _sample_i(s)
	var n := _p.size()
	return _p[it[0]].lerp(_p[(int(it[0]) + 1) % n], float(it[1]))


func dir_at(s: float) -> Vector2:
	var it := _sample_i(s)
	var n := _p.size()
	return _d[it[0]].lerp(_d[(int(it[0]) + 1) % n], float(it[1])).normalized()


func normal_at(s: float) -> Vector2:
	var d := dir_at(s)
	return Vector2(-d.y, d.x)


func bank_at(s: float) -> float:
	var it := _sample_i(s)
	var n := _p.size()
	return lerpf(_bank[it[0]], _bank[(int(it[0]) + 1) % n], float(it[1]))


## Point (x, z) de la piste à l'abscisse s et au décalage lat.
func xz_at(s: float, lat: float) -> Vector2:
	return axis_at(s) + normal_at(s) * lat


## Hauteur de la piste au-dessus du champ, sur la partie roulable (|lat| ≤ hw).
func profile(s: float, lat: float) -> float:
	s = wrap_s(s)
	var h := BASE
	var b := bank_at(s)
	if absf(b) > 0.001:
		var u := clampf((-signf(b) * lat + hw) / (2.0 * hw), 0.0, 1.0)      # 0 à la corde, 1 au bord extérieur du virage
		h += bank_h * absf(b) * pow(u, 1.6)
	for bp in _bumps:
		var s0 := float(bp[0])
		var s1 := float(bp[1])
		var x := delta_s(s0, s)
		if x >= 0.0 and x <= s1 - s0:
			var win := smoothstep(0.0, 3.0, x) * smoothstep(0.0, 3.0, (s1 - s0) - x)
			h += float(bp[2]) * win * 0.5 * (1.0 - cos(TAU * x / float(bp[3])))
	for jp in _jumps:
		var x2 := absf(delta_s(float(jp[0]), s)) / (float(jp[1]) * 0.5)
		if x2 < 1.0:
			var t := clampf((1.0 - x2) / 0.6, 0.0, 1.0)
			h += float(jp[2]) * t * t * (3.0 - 2.0 * t)
	var rd := 0.08 + 0.07 * absf(b)
	for r in RUTS:
		var q := (lat - float(r)) / RUT_W
		h -= rd * exp(-q * q)
	h -= puddle_depth(s, lat)
	h += 0.035 * sin(s * 0.93 + lat * 1.7) * sin(s * 0.41 - lat * 0.63)
	h += 0.14 * smoothstep(hw - 0.7, hw, absf(lat))                          # petit bourrelet de terre le long des bottes
	return maxf(h, 0.04)


## Creux d'une flaque en (s, lat) : cuvette douce, 26 cm au centre.
func puddle_depth(s: float, lat: float) -> float:
	var d := 0.0
	for pd in _puddles:
		var e := pow(delta_s(float(pd[0]), s) / float(pd[2]), 2.0) + pow((lat - float(pd[1])) / float(pd[3]), 2.0)
		if e < 1.0:
			d = maxf(d, 0.26 * (1.0 - e) * (1.0 - e))
	return d


## Index de la flaque où se trouve (s, lat), -1 sinon (bord mouillé compris : 85 % du rayon).
func puddle_index(s: float, lat: float) -> int:
	for i in _puddles.size():
		var pd: Array = _puddles[i]
		if pow(delta_s(float(pd[0]), s) / float(pd[2]), 2.0) + pow((lat - float(pd[1])) / float(pd[3]), 2.0) < 0.85:
			return i
	return -1


func ground(xz: Vector2) -> float:
	return float(_ground.call(xz.x, xz.y)) if _ground.is_valid() else 0.0


## Hauteur absolue de la piste en (s, lat) : roulable, banquette des bottes, puis talus jusqu'au champ.
func height_at_sl(s: float, lat: float) -> float:
	var xz := xz_at(s, lat)
	var a := absf(lat)
	if a <= hw:
		return ground(xz) + profile(s, lat)
	var edge := signf(lat) * hw
	var top := ground(xz_at(s, edge)) + profile(s, edge) + 0.04
	if a <= hw + SHELF:
		return top
	var t := clampf((a - hw - SHELF) / SKIRT, 0.0, 1.0)
	return lerpf(top, ground(xz) - 0.15, t)


## Point 3D de la piste (surface) en (s, lat).
func point(s: float, lat: float) -> Vector3:
	var xz := xz_at(s, lat)
	return Vector3(xz.x, height_at_sl(s, lat), xz.y)


## (s, lat) du point de l'axe le plus proche ; lat = INF loin du circuit.
func locate(x: float, z: float) -> Vector2:
	var q := Vector2(x, z)
	if q.x < _lo.x or q.y < _lo.y or q.x > _hi.x or q.y > _hi.y:
		return Vector2(0.0, INF)
	var cand = _cells.get(Vector2i(int(floor(x / 8.0)), int(floor(z / 8.0))))
	if cand == null:
		return Vector2(0.0, INF)
	var n := _p.size()
	var best_d := INF
	var best := Vector2(0.0, INF)
	for i: int in (cand as Array):
		var a := _p[i]
		var b := _p[(i + 1) % n]
		var c := Geometry2D.get_closest_point_to_segment(q, a, b)
		var dd := c.distance_squared_to(q)
		if dd < best_d:
			best_d = dd
			var seg := b - a
			var t := clampf((c - a).dot(seg) / maxf(seg.length_squared(), 0.0001), 0.0, 1.0)
			var s := (float(i) + t) * _ds
			var nrm := Vector2(-seg.y, seg.x).normalized()
			best = Vector2(wrap_s(s), (q - c).dot(nrm))
	if absf(best.y) > hw + SHELF + SKIRT:
		return Vector2(best.x, INF)
	return best


## Hauteur de la surface de la piste en (x, z), NAN hors de son emprise.
func surface_y(x: float, z: float) -> float:
	var sl := locate(x, z)
	if sl.y == INF:
		return NAN
	return height_at_sl(sl.x, sl.y)


## Sur la partie roulable (boue) ?
func on_mud(p: Vector3) -> bool:
	var sl := locate(p.x, p.z)
	return sl.y != INF and absf(sl.y) <= hw + 0.3


func in_puddle(p: Vector3) -> int:
	var sl := locate(p.x, p.z)
	if sl.y == INF:
		return -1
	return puddle_index(sl.x, sl.y)


## Adhérence (1 = route sèche) : boue, ou flaque.
func grip_at(p: Vector3) -> float:
	var sl := locate(p.x, p.z)
	if sl.y == INF or absf(sl.y) > hw + 0.3:
		return 1.0
	return GRIP_PUDDLE if puddle_index(sl.x, sl.y) >= 0 else GRIP_MUD


func speed_factor_sl(s: float, lat: float) -> float:
	if absf(lat) > hw + 0.3:
		return 1.0
	return SPEED_PUDDLE if puddle_index(s, lat) >= 0 else SPEED_MUD


func speed_factor_at(p: Vector3) -> float:
	var sl := locate(p.x, p.z)
	return 1.0 if sl.y == INF else speed_factor_sl(sl.x, sl.y)


## Repère nommé du circuit (captures, tests) : {"kind", "s", …}.
func feature(kind: String) -> Dictionary:
	return _features.get(kind, {})


func puddles() -> Array:
	return _puddles


# --- Construction ----------------------------------------------------------------------------------------------------------------------------

func build() -> void:
	name = "CircuitBoue"
	body = StaticBody3D.new()
	body.name = "Piste"
	body.collision_layer = 1 | LAYER_TRACK
	add_child(body)
	var mesh := _build_ground_mesh()
	var mi := MeshInstance3D.new()
	mi.name = "Boue"
	mi.mesh = mesh
	add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	_build_puddles()
	_build_bales()
	_build_start_line()


func _lats() -> PackedFloat32Array:
	var out := PackedFloat32Array([-(hw + SHELF + SKIRT), -(hw + SHELF)])
	var k := int(round(2.0 * hw / LAT_STEP))
	for j in k + 1:
		out.append(-hw + j * (2.0 * hw / k))
	out.append_array([hw + SHELF, hw + SHELF + SKIRT])
	return out


func _color_at(s: float, lat: float) -> Color:
	var a := absf(lat)
	if a > hw + SHELF:
		var t := clampf((a - hw - SHELF) / SKIRT, 0.0, 1.0)
		var c := MUD_DRY.lerp(FIELD, t)
		c.a = 0.0
		return c
	if a > hw:
		var c2 := MUD_DRY
		c2.a = 0.0
		return c2
	var rut := 0.0
	for r in RUTS:
		var q := (lat - float(r)) / (RUT_W * 1.3)
		rut = maxf(rut, exp(-q * q))
	var wet := clampf(puddle_depth(s, lat) / 0.1, 0.0, 1.0)
	var c3 := MUD.lerp(MUD_WET, maxf(rut * 0.75, wet))
	c3 = c3.lerp(MUD_DRY, 0.45 * smoothstep(hw - 1.2, hw, a))                 # le bord, moins roulé, sèche
	c3 = c3.lerp(MUD_DRY, 0.35 * clampf(absf(bank_at(s)) * smoothstep(0.3, 1.0, (-signf(bank_at(s)) * lat + hw) / (2.0 * hw)), 0.0, 1.0))   # haut des talus
	c3.a = clampf(maxf(rut * 0.6, wet), 0.0, 1.0)
	return c3


func _build_ground_mesh() -> ArrayMesh:
	var lats := _lats()
	var n := _p.size()
	var cols := lats.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var s := i * _ds
		for j in cols:
			var lat := lats[j]
			var xz := _p[i] + Vector2(-_d[i].y, _d[i].x) * lat
			st.set_color(_color_at(s, lat))
			st.set_uv(Vector2(lat, s))
			st.add_vertex(Vector3(xz.x, height_at_sl(s, lat), xz.y))
	for i in n:
		var i2 := (i + 1) % n
		for j in cols - 1:
			var a := i * cols + j
			var b := i2 * cols + j
			var c := i * cols + j + 1
			var d := i2 * cols + j + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/boue.gdshader")
	st.set_material(m)
	return st.commit()


## Flaques : nappe d'eau boueuse, plate, posée dans la cuvette (pas de collision : on roule dans le creux de la piste).
func _build_puddles() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/toon.gdshader")
	mat.set_shader_parameter("couleur", WATER)
	mat.set_shader_parameter("reflet_force", 0.9)
	mat.set_shader_parameter("reflet_taille", 0.09)
	mat.set_shader_parameter("rim_force", 0.35)
	for pd in _puddles:
		var s0 := float(pd[0])
		var l0 := float(pd[1])
		var lvl := ground(xz_at(s0, l0)) + profile(s0, l0) + puddle_depth(s0, l0) - 0.1
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var c := xz_at(s0, l0)
		var ring: Array = []
		for k in 24:
			var a := TAU * k / 24.0
			var wob := 0.82 + 0.1 * sin(a * 3.0 + s0)
			ring.append(xz_at(s0 + cos(a) * float(pd[2]) * wob, l0 + sin(a) * float(pd[3]) * wob))
		for k in 24:
			var p1: Vector2 = ring[k]
			var p2: Vector2 = ring[(k + 1) % 24]
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(c.x, lvl, c.y))
			st.add_vertex(Vector3(p1.x, lvl, p1.y))
			st.add_vertex(Vector3(p2.x, lvl, p2.y))
		st.set_material(mat)
		var mesh := st.commit()
		var mi := MeshInstance3D.new()
		mi.name = "Flaque"
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		# Le sens d'enroulement (horaire vu d'en haut) dépend du sens de la boucle : on force la face vers le ciel.
		if mesh.get_faces().size() >= 3:
			var f := mesh.get_faces()
			if (f[1] - f[0]).cross(f[2] - f[0]).y > 0.0:
				mi.scale = Vector3(1, 1, 1)
				var flip := SurfaceTool.new()
				flip.begin(Mesh.PRIMITIVE_TRIANGLES)
				for k in range(0, f.size(), 3):
					flip.set_normal(Vector3.UP)
					flip.add_vertex(f[k])
					flip.add_vertex(f[k + 2])
					flip.add_vertex(f[k + 1])
				flip.set_material(mat)
				mi.mesh = flip.commit()


func _in_gap(s: float, side: float) -> bool:
	for g in _gaps:
		if signf(float(g[2])) == side:
			var x := delta_s(float(g[0]), s)
			if x >= 0.0 and x <= delta_s(float(g[0]), float(g[1])):
				return true
	return false


## Bottes de paille rondes, couchées le long de la piste, de chaque côté, sur la banquette : visuel en MultiMesh (corps + contour), une boîte de collision par botte.
func _build_bales() -> void:
	var kit := PropKit.hay_bale()
	var xfs: Array[Transform3D] = []
	var lat_b := hw + 0.8
	for side in [-1.0, 1.0]:
		var last := Vector2(INF, INF)
		var k := 0.0
		while k < length:
			var xz := xz_at(k, side * lat_b)
			if last.x == INF or xz.distance_to(last) >= BALE_STEP:
				if not _in_gap(k, side):
					var d := (xz_at(k + 0.5, side * lat_b) - xz_at(k - 0.5, side * lat_b)).normalized()
					var x_axis := Vector3(d.x, 0, d.y)
					var basis := Basis(x_axis, Vector3.UP, x_axis.cross(Vector3.UP))
					var y := ground(xz_at(k, side * hw)) + profile(k, side * hw) + 0.04
					xfs.append(Transform3D(basis, Vector3(xz.x, y - 0.06, xz.y)))
				last = xz
			k += 0.1
	bales_count = xfs.size()
	var mm_body := MultiMesh.new()
	mm_body.transform_format = MultiMesh.TRANSFORM_3D
	mm_body.mesh = kit.mesh()
	mm_body.instance_count = xfs.size()
	var mm_line := MultiMesh.new()
	mm_line.transform_format = MultiMesh.TRANSFORM_3D
	mm_line.mesh = kit.outline_mesh()
	mm_line.instance_count = xfs.size()
	for i in xfs.size():
		mm_body.set_instance_transform(i, xfs[i])
		mm_line.set_instance_transform(i, xfs[i])
	var a := MultiMeshInstance3D.new()
	a.name = "BottesDePaille"
	a.multimesh = mm_body
	add_child(a)
	var b := MultiMeshInstance3D.new()
	b.name = "BottesContour"
	b.multimesh = mm_line
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b)
	var walls := StaticBody3D.new()
	walls.name = "Bottes"
	walls.set_meta("no_mantle", true)          # les bottes de paille bordent le circuit : on ne les escalade pas
	walls.collision_layer = 1
	add_child(walls)
	var box := BoxShape3D.new()
	box.size = Vector3(1.25, 1.4, 1.36)
	for xf in xfs:
		var cs := CollisionShape3D.new()
		cs.shape = box
		cs.transform = Transform3D(xf.basis, xf.origin + Vector3(0, 0.7, 0))
		walls.add_child(cs)


## Ligne de départ / d'arrivée (s = 0) : damier peint sur la boue et portique à banderole, poteaux solides hors de la piste.
func _build_start_line() -> void:
	_paint_checker()
	var pole_lat := hw + SHELF + 0.4
	var root := Node3D.new()
	root.name = "PortiqueDepart"
	add_child(root)
	var arch := PropKit.new()
	var d0 := dir_at(0.0)
	var yaw := atan2(-d0.x, -d0.y)
	var c := point(0.0, 0.0)
	root.position = Vector3(c.x, 0.0, c.z)
	root.rotation.y = yaw
	var top := 0.0
	for side in [-1.0, 1.0]:
		var p := point(0.0, side * pole_lat)
		top = maxf(top, p.y)
	for side in [-1.0, 1.0]:
		var p2 := point(0.0, side * pole_lat)
		var hpole := top + 5.4 - p2.y
		arch.add_box(Vector3(0.32, hpole, 0.32), Vector3(side * pole_lat, p2.y + hpole * 0.5, 0), Color(0.82, 0.2, 0.16))
		arch.add_box(Vector3(0.5, 0.3, 0.5), Vector3(side * pole_lat, p2.y + 0.15, 0), Color(0.2, 0.2, 0.22))
	arch.add_box(Vector3(2.0 * pole_lat + 0.3, 1.0, 0.12), Vector3(0, top + 4.9, 0), Color(0.96, 0.92, 0.8))
	for k in 16:
		arch.add_box(Vector3((2.0 * pole_lat) / 16.0, 0.22, 0.14), Vector3(-pole_lat + (k + 0.5) * (2.0 * pole_lat / 16.0), top + 4.3, 0), Color(0.12, 0.12, 0.13) if k % 2 == 0 else Color(0.95, 0.93, 0.86))
	root.add_child(arch.build())         # hauteurs absolues : le portique est posé à y = 0
	for face in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = "MOTOCROSS DES TRACTEURS · DÉPART · ARRIVÉE"
		l.font_size = 48
		l.pixel_size = 0.0075
		l.modulate = Color(0.45, 0.17, 0.12)
		l.outline_size = 0
		l.double_sided = false
		l.position = Vector3(0, top + 4.95, face * 0.07)
		l.rotation.y = 0.0 if face > 0.0 else PI
		root.add_child(l)
	var posts := StaticBody3D.new()
	posts.name = "Poteaux"
	root.add_child(posts)
	for side in [-1.0, 1.0]:
		var p3 := point(0.0, side * pole_lat)
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.4, 5.6, 0.4)
		cs.shape = bx
		cs.position = Vector3(side * pole_lat, p3.y + 2.8, 0)
		posts.add_child(cs)


## Damier de la ligne (deux rangées de 12 cases) drapé sur la boue, 3 cm au-dessus.
func _paint_checker() -> void:
	var cells := 12
	for colour in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in cells:
			for r in 2:
				if (j + r) % 2 != colour:
					continue
				var l0 := -hw + j * (2.0 * hw / cells)
				var l1 := l0 + 2.0 * hw / cells
				var s0 := (r - 1) * 0.6
				var s1 := s0 + 0.6
				var q := [point(s0, l0), point(s1, l0), point(s1, l1), point(s0, l1)]
				for v in [0, 1, 2, 0, 2, 3]:
					st.set_normal(Vector3.UP)
					st.add_vertex((q[v] as Vector3) + Vector3(0, 0.03, 0))
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/toon.gdshader")
		mat.set_shader_parameter("couleur", Color(0.95, 0.93, 0.86) if colour == 0 else Color(0.12, 0.12, 0.13))
		st.set_material(mat)
		var mi := MeshInstance3D.new()
		mi.name = "Damier"
		mi.mesh = st.commit()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
