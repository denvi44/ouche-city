class_name CityBuilder
extends RefCounted
## Construit la ville dans Godot à partir des tuiles du cartographe (contracts/tile.schema.json v1),
## sans aucune retouche manuelle : murs extrudés, toits à deux pans, routes, trottoirs, végétation.
## Repère : x vers l'est, z vers le sud, y vers le haut, en mètres.

const CITY_DIR := "res://assets/city"
const MAT_DIR := "res://assets/materials/"

const Y_VEGETATION := 0.03
# Littoral : l'île s'arrête à SHORE_GROW mètres des tuiles (mur invisible, plage), le relief y plonge sous la mer.
const SHORE_START := 60.0
const SHORE_END := 260.0
const SHORE_GROW := 200.0
const SEA_DEPTH := 6.0
const SEA_EXTENT := 4000.0
const Y_TROTTOIR := 0.07
const Y_ROUTE := 0.1
## Pas maximal (m) des rubans de route et de trottoir : le ruban suit le relief tous les 2 m (sans cela, une longue arête reste plane et l'herbe affleure au travers).
const RIBBON_STEP := 2.0

## Matériaux de murs : façades peintes (fenêtres, volets, portes) sauf les annexes (remises, garages).
const WALL_MAT := {
	"colombages": "colombages", "brique": "facade_brique", "pavillon": "facade_crepi",
	"commerce": "facade_commerce", "public": "facade_pierre_public", "eglise": "facade_pierre_eglise", "annexe": "crepi_pavillon",
}
const VEG_MAT := {
	"grass": "vert_bocage", "park": "parc", "garden": "parc", "forest": "foret", "farmland": "champ", "water": "eau", "orchard": "vert_bocage",
}
const SURFACE_MAT := {"asphalt": "route", "pavers": "paves", "gravel": "gravier", "grass": "vert_bocage"}

var _materials := {}
var _tools := {}   # nom de matériau -> SurfaceTool
## Couleur de sommet appliquée aux triangles émis (données de façade : voir facade_details.gdshaderinc).
var _cur_color := Color.WHITE
## Polylignes des routes de la tuile en cours : sert à choisir le mur de la porte (côté rue).
var _tile_roads: Array = []
## Détails d'architecture (cheminées, lucarnes, corniches, auvents) : désactivables pour les mesures.
var details := true
var _collect_hull := false
var _hull_tris: Array = []   # triangles du bâti en cours : [a, b, c] (Vector3) pour le contour
## Grilles de relief des tuiles chargées : "x_y" -> { origin, size, res, heights }
var grids := {}
var bounds := Rect2()   # emprise couverte par les tuiles (repère local x, z)
## Routes carrossables (pour la vie ambiante) : [{"pts": PackedVector2Array, "width": float, "kind": String, "len": float}]
var road_lines: Array = []
var clear_lanes: Array = []
var clear_paths: Array = []             # [Rect2, PackedVector2Array (boucle), rayon] : circuit de la course de tracteurs (aucune herbe des packs ne perce la boue)
var clear_circles: Array = []           # Vector3(x, z, rayon) : aucun arbre ni sous-bois (stade communal)                 # couloirs sans arbres (piste de drag) : [début, fin] en Vector2
## Contours des bâtiments (PackedVector2Array) : la vie ambiante n'y place personne.
var building_rings: Array = []
var building_ring_ids: Array = []          # identifiant du bâtiment de chaque contour de `building_rings`
## Index spatial des bâtiments (cellules de 12 m -> contours) : sert aux trottoirs « jusqu'au mur ».
var _ring_grid := {}


static func read_json(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Impossible d'ouvrir %s" % path)
		return null
	return JSON.parse_string(f.get_as_text())


static func load_manifest(dir: String = CITY_DIR) -> Dictionary:
	var m = read_json(dir.path_join("manifest.json"))
	return m if m is Dictionary else {}


## Enregistre la grille de relief d'une tuile (à faire pour toutes les tuiles avant de construire).
var _grid_size := 0.0
var _grid_cells := {}


func register_tile(data: Dictionary) -> void:
	var size := float(data.size)
	var origin := Vector2(float(data.origin[0]), float(data.origin[1]))
	var g: Dictionary = data.get("ground", {})
	var res := int(g.get("resolution", 2))
	var heights: Array = g.get("heights", [0.0, 0.0, 0.0, 0.0])
	var grid := {"origin": origin, "size": size, "res": res, "heights": heights}
	grids["%d_%d" % [int(data.tile.x), int(data.tile.y)]] = grid
	_grid_size = size
	_grid_cells[Vector2i(int(data.tile.x), int(data.tile.y))] = grid          # accès par entiers : `height_at` est appelée des millions de fois au chargement
	var r := Rect2(origin, Vector2(size, size))
	bounds = r if bounds.size == Vector2.ZERO else bounds.merge(r)


## Plans d'eau : le relief est aplani sous chaque étang ou lac (un niveau d'eau unique, un lit creux, des berges qui remontent en pente douce), sinon l'eau,
## dessinée à plat sur un versant, ressemblait à un mur bleu ou flottait au-dessus de la pente.
var water_basins: Array = []              # {"ring": PackedVector2Array, "level": float}
const WATER_DEPTH := 0.35                 # profondeur du lit sous le niveau de l'eau
const WATER_BLEND := 12.0                 # m : largeur de la berge qui raccorde le lit au relief d'origine


func flatten_basins(rings: Array) -> void:
	water_basins.clear()
	for ring: PackedVector2Array in rings:
		if ring.size() < 3:
			continue
		var c := Vector2.ZERO
		for p in ring:
			c += p
		c /= float(ring.size())
		var shore: Array = []
		for p in ring:
			var out := (p - c).normalized() * 8.0
			shore.append(height_at(p.x + out.x, p.y + out.y))
		shore.sort()
		water_basins.append({"ring": ring, "level": float(shore[int(shore.size() * 0.25)]) - 0.3})
	for b in water_basins:
		_apply_basin(b)


## Vraies collines : le relief des tuiles est relevé en dôme lisse (smoothstep : pente nulle au pied et au sommet, ~30° au plus) autour de chaque centre.
## Comme `height_at` lit ce relief, tout (sol, collision, arbres, objets de mission, caméra) suit la colline ; à appeler avant la construction des tuiles.
func raise_hills(hills: Array) -> void:
	for h in hills:
		var c: Vector2 = h.c
		var rad: float = h.r
		for key in grids:
			var g: Dictionary = grids[key]
			var res: int = g.res
			var step: float = float(g.size) / float(res - 1)
			var o: Vector2 = g.origin
			if o.x > c.x + rad or o.y > c.y + rad or o.x + float(g.size) < c.x - rad or o.y + float(g.size) < c.y - rad:
				continue
			var hs: Array = g.heights
			for j in res:
				for i in res:
					var q := Vector2(o.x + float(i) * step, o.y + float(j) * step)
					var d := q.distance_to(c)
					if d >= rad:
						continue
					var s := 1.0 - d / rad
					hs[j * res + i] = float(hs[j * res + i]) + float(h.h) * s * s * (3.0 - 2.0 * s)


func _apply_basin(b: Dictionary) -> void:
	var ring: PackedVector2Array = b.ring
	var level: float = b.level
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in ring:
		lo = lo.min(p)
		hi = hi.max(p)
	lo -= Vector2(WATER_BLEND, WATER_BLEND)
	hi += Vector2(WATER_BLEND, WATER_BLEND)
	for key in grids:
		var g: Dictionary = grids[key]
		var res: int = g.res
		var step: float = float(g.size) / float(res - 1)
		var o: Vector2 = g.origin
		if o.x > hi.x or o.y > hi.y or o.x + float(g.size) < lo.x or o.y + float(g.size) < lo.y:
			continue
		var hs: Array = g.heights
		var i0 := maxi(int(floor((lo.x - o.x) / step)), 0)
		var i1 := mini(int(ceil((hi.x - o.x) / step)), res - 1)
		var j0 := maxi(int(floor((lo.y - o.y) / step)), 0)
		var j1 := mini(int(ceil((hi.y - o.y) / step)), res - 1)
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var q := Vector2(o.x + float(i) * step, o.y + float(j) * step)
				var idx := j * res + i
				if Geometry2D.is_point_in_polygon(q, ring):
					hs[idx] = level - WATER_DEPTH
					continue
				var d := INF
				for k in ring.size():
					d = minf(d, Geometry2D.get_closest_point_to_segment(q, ring[k], ring[(k + 1) % ring.size()]).distance_to(q))
				if d < WATER_BLEND:
					var t := d / WATER_BLEND
					t = t * t * (3.0 - 2.0 * t)
					hs[idx] = lerpf(level - 0.1, float(hs[idx]), t)


## Le point (x, z) est-il dans un plan d'eau (étang, mare), ou à moins de `margin` m de sa rive ? Sert aux audits et au placement des voitures garées.
func in_water(p: Vector2, margin := 0.0) -> bool:
	for b in water_basins:
		var ring: PackedVector2Array = b.ring
		if Geometry2D.is_point_in_polygon(p, ring):
			return true
		if margin > 0.0:
			for k in ring.size():
				if Geometry2D.get_closest_point_to_segment(p, ring[k], ring[(k + 1) % ring.size()]).distance_to(p) < margin:
					return true
	return false


## Niveau d'eau du plan d'eau dont le contour a ce premier sommet (-INF s'il n'y en a pas).
func water_level_of(first: Vector2) -> float:
	for b in water_basins:
		if (b.ring as PackedVector2Array)[0].distance_to(first) < 0.05:
			return float(b.level)
	return -INF


## Hauteur du sol (m, relative à l'altitude de référence) en tout point.
## Hors des tuiles, le relief du bord le plus proche est prolongé.
func height_at(x: float, z: float) -> float:
	if _grid_cells.is_empty():
		return 0.0
	var px := clampf(x, bounds.position.x, bounds.end.x - 0.001)
	var pz := clampf(z, bounds.position.y, bounds.end.y - 0.001)
	var size := _grid_size
	var g: Variant = _grid_cells.get(Vector2i(int(floor(px / size)), int(floor(pz / size))))
	if g == null:
		return 0.0
	var p := Vector2(px, pz)
	var res: int = g.res
	var step: float = size / (res - 1)
	var gx := clampf((p.x - g.origin.x) / step, 0.0, res - 1.001)
	var gz := clampf((p.y - g.origin.y) / step, 0.0, res - 1.001)
	var i := int(gx)
	var j := int(gz)
	var fx := gx - i
	var fz := gz - j
	var hs: Array = g.heights
	var top := lerpf(float(hs[j * res + i]), float(hs[j * res + i + 1]), fx)
	var bot := lerpf(float(hs[(j + 1) * res + i]), float(hs[(j + 1) * res + i + 1]), fx)
	return lerpf(top, bot, fz)


## Maillage de sol en grille régulière (tuile ou « tablier » autour de la ville).
func add_ground_grid(origin: Vector2, size: Vector2, step: float, mat: String, skip: Rect2 = Rect2(), hfun := Callable()) -> void:
	var st := _tool(mat)
	var hf: Callable = hfun if hfun.is_valid() else height_at
	var nx := int(ceil(size.x / step))
	var nz := int(ceil(size.y / step))
	for j in nz:
		for i in nx:
			var a := origin + Vector2(i * step, j * step)
			var c := a + Vector2(step, step)
			if skip.size != Vector2.ZERO and skip.encloses(Rect2(a, Vector2(step, step))):
				continue
			var p00 := Vector3(a.x, hf.call(a.x, a.y), a.y)
			var p10 := Vector3(c.x, hf.call(c.x, a.y), a.y)
			var p11 := Vector3(c.x, hf.call(c.x, c.y), c.y)
			var p01 := Vector3(a.x, hf.call(a.x, c.y), c.y)
			# Normales lissées par sommet (pente du relief au sommet même) : plus de pli net le long des lignes de la grille
			# (rebord d'une terrasse, haut d'un talus) ; deux tuiles voisines tombent d'accord sur leurs bords communs.
			var n00 := _ground_normal(hf, p00, step)
			var n10 := _ground_normal(hf, p10, step)
			var n11 := _ground_normal(hf, p11, step)
			var n01 := _ground_normal(hf, p01, step)
			for tri in [[p00, p10, p11, n00, n10, n11], [p00, p11, p01, n00, n11, n01]]:
				var ta: Vector3 = tri[0]
				var tb: Vector3 = tri[1]
				var tc: Vector3 = tri[2]
				var na: Vector3 = tri[3]
				var nb: Vector3 = tri[4]
				var nc: Vector3 = tri[5]
				if (tb - ta).cross(tc - ta).y > 0.0:          # même sens de face que _tri (sens horaire vu du dessus)
					var t := tb; tb = tc; tc = t
					var tn := nb; nb = nc; nc = tn
				if _collect_hull:
					_hull_tris.append([ta, tb, tc])
				for v in [[ta, na], [tb, nb], [tc, nc]]:
					var pv: Vector3 = v[0]
					st.set_color(_cur_color); st.set_normal(v[1]); st.set_uv(Vector2(pv.x, pv.z)); st.add_vertex(pv)


## Normale du relief en un point (différences centrées sur un pas de grille).
static func _ground_normal(hf: Callable, p: Vector3, step: float) -> Vector3:
	var e := step * 0.5
	var dx := float(hf.call(p.x + e, p.z)) - float(hf.call(p.x - e, p.z))
	var dz := float(hf.call(p.x, p.z + e)) - float(hf.call(p.x, p.z - e))
	return Vector3(-dx, 2.0 * e, -dz).normalized()


## Disque d'eau (mare des oies) au shader d'eau : 6 anneaux × 36 secteurs pour que les vaguelettes aient des sommets à déplacer. Posé à y = 0 (l'appelant le met au niveau voulu).
func water_disc(radius: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(material("eau"))
	var rings := 6
	var segs := 36
	for ri in rings:
		var r0 := radius * float(ri) / float(rings)
		var r1 := radius * float(ri + 1) / float(rings)
		for si in segs:
			var a0 := TAU * float(si) / float(segs)
			var a1 := TAU * float(si + 1) / float(segs)
			var p00 := Vector3(cos(a0) * r0, 0.0, sin(a0) * r0)
			var p01 := Vector3(cos(a1) * r0, 0.0, sin(a1) * r0)
			var p10 := Vector3(cos(a0) * r1, 0.0, sin(a0) * r1)
			var p11 := Vector3(cos(a1) * r1, 0.0, sin(a1) * r1)
			for v in [p00, p10, p11, p00, p11, p01]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.name = "Eau"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func material(name: String) -> Material:
	if not _materials.has(name):
		_materials[name] = load(MAT_DIR + name + ".tres")
	return _materials[name]


func _tool(mat: String) -> SurfaceTool:
	if not _tools.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[mat] = st
	return _tools[mat]


## Surface de détail d'architecture : même matériau que `mat`, mais exclue des collisions (préfixe « ~ »).
func _dtool(mat: String) -> SurfaceTool:
	return _tool("~" + mat)


## Maillage de collision d'un bâti : toutes les surfaces sauf les détails (auvents, corniches, cheminées…).
static func collision_mesh(src: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for i in src.get_surface_count():
		if not src.surface_get_name(i).begins_with("~"):
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(i))
	return out


## Ajoute un triangle en garantissant que sa face avant regarde du côté de `n`
## (Godot : faces avant dans le sens horaire).
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b; b = c; c = t
		var tu := ub; ub = uc; uc = tu
	if _collect_hull:
		_hull_tris.append([a, b, c])
	st.set_color(_cur_color); st.set_normal(n); st.set_uv(ua); st.add_vertex(a)
	st.set_color(_cur_color); st.set_normal(n); st.set_uv(ub); st.add_vertex(b)
	st.set_color(_cur_color); st.set_normal(n); st.set_uv(uc); st.add_vertex(c)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	_tri(st, a, b, c, n, ua, ub, uc)
	_tri(st, a, c, d, n, ua, uc, ud)


static func to_ring(arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in arr:
		out.append(Vector2(float(p[0]), float(p[1])))
	return out


static func signed_area(ring: PackedVector2Array) -> float:
	var s := 0.0
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		s += a.x * b.y - b.x * a.y
	return s * 0.5


## Typologie du bâtiment pour ses murs : une « annexe » d'au moins deux niveaux (ou 5 m) est en fait une maison ; en crépi nu, sans fenêtre ni porte,
## elle faisait un grand bloc blanc (184 cas sur 543 annexes, dont un face à l'étal de camemberts de la mission 09). Elle prend la façade de pavillon.
static func annex_as_house(b: Dictionary) -> String:
	var typo: String = b.get("typology", "brique")
	if typo == "annexe" and (int(b.get("levels", 1)) >= 2 or float(b.get("height", 0.0)) >= 5.0):
		return "pavillon"
	return typo


static func _hash01(s: String) -> float:
	return float(s.hash() & 0xFFFF) / 65536.0


## Indice de l'arête de `ring` qui porte la porte : la plus proche d'une rue, d'au moins 2,6 m.
func _door_edge(ring: PackedVector2Array, typo: String) -> int:
	if typo == "annexe":
		return -1
	var best := -1
	var best_d := INF
	for i in ring.size():
		var a := ring[i]
		var c := ring[(i + 1) % ring.size()]
		if a.distance_to(c) < 2.6:
			continue
		var mid := (a + c) * 0.5
		var d := INF
		for road in _tile_roads:
			for k in range(road.size() - 1):
				d = minf(d, seg_distance(mid, road[k], road[k + 1]))
		if d < best_d:
			best_d = d
			best = i
	return best


static func seg_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Modèle de toit à deux pans : faîtage parallèle au plus long côté.
## Renvoie { c, n, o, half, k } pour h(p) = hauteur + k * (half - |(p - c)·n - o|).
static func ridge_model(ring: PackedVector2Array, wall_h: float, roof: String) -> Dictionary:
	var best := 0.0
	var axis := Vector2.RIGHT
	for i in ring.size():
		var e := ring[(i + 1) % ring.size()] - ring[i]
		if e.length() > best:
			best = e.length()
			axis = e.normalized()
	var c := Vector2.ZERO
	for p in ring:
		c += p
	c /= ring.size()
	var n := Vector2(-axis.y, axis.x)
	var lo := INF
	var hi := -INF
	for p in ring:
		var s := (p - c).dot(n)
		lo = minf(lo, s)
		hi = maxf(hi, s)
	var half := maxf((hi - lo) * 0.5, 0.01)
	var rise := 0.0
	if roof in ["gabled", "hipped", "spire"]:
		# Pente normande raide (~50°), plafonnée pour les grands volumes.
		rise = minf(half * 1.2, 7.0)
	return {"c": c, "n": n, "o": (lo + hi) * 0.5, "half": half, "k": rise / half, "h": wall_h, "axis": axis}


static func roof_height(m: Dictionary, p: Vector2) -> float:
	var s: float = (p - m.c).dot(m.n) - m.o
	return m.h + m.k * maxf(m.half - absf(s), 0.0)


static func _side(m: Dictionary, p: Vector2) -> float:
	return (p - m.c).dot(m.n) - m.o


## Insère dans l'anneau les points où il croise la ligne de faîtage.
static func split_ring_at_ridge(ring: PackedVector2Array, m: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		out.append(a)
		var sa := _side(m, a)
		var sb := _side(m, b)
		if sa * sb < 0.0:
			out.append(a + (b - a) * (sa / (sa - sb)))
	return out


func add_building(b: Dictionary) -> void:
	if landmark_buildings.has(str(b.id)):
		return                      # remplacé par un modèle détaillé (Landmarks), posé par build_landmarks
	var ring := to_ring(b.footprint)
	if ring.size() < 3:
		return
	var h := float(b.height)
	var typo: String = annex_as_house(b)
	var roof: String = b.get("roof", "gabled")
	var ground := float(b.get("groundZ", 0.0))
	var m := ridge_model(ring, h, roof)
	var full := split_ring_at_ridge(ring, m) if m.k > 0.0 else ring
	var ccw_xz := signed_area(full) > 0.0
	var wall := _tool(WALL_MAT.get(typo, "facade_brique"))
	var seed := _hash01(str(b.id))
	var door_edge := _door_edge(full, typo)
	_cur_awning = ShopFronts.AWNING.get(shop_trades.get(str(b.id), ""), "toile_rouge")
	var has_details := typo != "annexe"
	# Seuil à la hauteur de la porte (côté rue) : l'entrée reste de plain-pied avec la chaussée ; si le terrain est plus bas ailleurs, un soubassement
	# comble le vide ; s'il est plus haut (côté amont), le bâtiment est « adossé » à la pente au lieu d'être enterré par son point le plus bas.
	if door_edge >= 0:
		var dm := (full[door_edge] + full[(door_edge + 1) % full.size()]) * 0.5
		ground = maxf(ground, height_at(dm.x, dm.y))
	for i in full.size():
		var a := full[i]
		var c := full[(i + 1) % full.size()]
		var d := c - a
		var seg_l := d.length()
		if seg_l < 0.01:
			continue
		var n2 := Vector2(d.y, -d.x) / seg_l if ccw_xz else Vector2(-d.y, d.x) / seg_l
		var n := Vector3(n2.x, 0.0, n2.y)
		var ha := roof_height(m, a)
		var hc := roof_height(m, c)
		# Données de façade : graine, longueur, porte (0 / 0,5 / 1 avec vitrine), hauteur d'égout.
		var door_flag := 0.0
		if i == door_edge:
			door_flag = 1.0 if typo == "commerce" else 0.5
		_cur_color = Color(seed, minf(seg_l / 100.0, 1.0), door_flag, minf(h / 40.0, 1.0)) if has_details else Color(seed, 0.0, 0.0, 0.0)
		_quad(wall,
			Vector3(a.x, ground, a.y), Vector3(c.x, ground, c.y),
			Vector3(c.x, ground + hc, c.y), Vector3(a.x, ground + ha, a.y), n,
			Vector2(0, 0), Vector2(seg_l, 0), Vector2(seg_l, hc), Vector2(0, ha))
		_cur_color = Color.WHITE
		# Soubassement en pierre jusqu'au terrain (sans détails de façade).
		var yb_a := minf(ground, height_at(a.x, a.y)) - 0.05
		var yb_c := minf(ground, height_at(c.x, c.y)) - 0.05
		if ground - minf(yb_a, yb_c) > 0.12:
			_cur_color = Color(seed, 0.0, 0.0, 0.0)
			_quad(_tool("facade_pierre_public"), Vector3(a.x, yb_a, a.y), Vector3(c.x, yb_c, c.y), Vector3(c.x, ground + 0.02, c.y), Vector3(a.x, ground + 0.02, a.y), n,
				Vector2(0, 0), Vector2(seg_l, 0), Vector2(seg_l, ground - yb_c), Vector2(0, ground - yb_a))
			_cur_color = Color.WHITE
		if has_details and details:
			BuildingDetails.emit_bands(self, a, c, n2, ground, ha, hc, typo, i == door_edge)
			if i == door_edge:
				BuildingDetails.emit_door_feature(self, a, c, n2, ground, seed, typo, typo == "eglise")
	# Toit
	var roof_mat := "ardoise"
	if typo in ["brique", "annexe"] or (typo in ["colombages", "pavillon"] and _hash01(b.id) < 0.45):
		roof_mat = "tuile"
	var st := _tool(roof_mat)
	if m.k <= 0.0:
		_add_polygon(st, full, func(_p): return ground + h, Vector3.UP)
	else:
		for side in [1.0, -1.0]:
			var half_poly := PackedVector2Array()
			for p in full:
				if _side(m, p) * side >= -0.001:
					half_poly.append(p)
			if half_poly.size() >= 3:
				_add_polygon(st, half_poly, func(p): return ground + roof_height(m, p), Vector3.ZERO)
	if typo == "eglise":
		_add_church_tower(ring, m, h, ground)
		if details:
			BuildingDetails.emit_buttresses(self, ring, m, ground, h)
	elif details:
		BuildingDetails.emit_chimneys(self, ring, m, ground, seed, typo)
		BuildingDetails.emit_dormers(self, ring, m, ground, seed, typo, int(b.get("levels", 1)), roof_mat)


## Triangule un polygone horizontal ou incliné ; `up` nul = normale calculée par triangle, orientée vers le haut.
func _add_polygon(st: SurfaceTool, poly: PackedVector2Array, height: Callable, up: Vector3) -> void:
	var idx := Geometry2D.triangulate_polygon(poly)
	if idx.is_empty():
		idx = Geometry2D.triangulate_delaunay(poly)
	for t in range(0, idx.size() - 2, 3):
		var p0 := poly[idx[t]]
		var p1 := poly[idx[t + 1]]
		var p2 := poly[idx[t + 2]]
		var a := Vector3(p0.x, height.call(p0), p0.y)
		var b := Vector3(p1.x, height.call(p1), p1.y)
		var c := Vector3(p2.x, height.call(p2), p2.y)
		var n := up
		if n == Vector3.ZERO:
			n = (b - a).cross(c - a).normalized()
			if n.y < 0.0:
				n = -n
			if n == Vector3.ZERO:
				continue
		_tri(st, a, b, c, n, p0, p1, p2)


## Comme `_add_polygon`, mais chaque triangle est subdivisé jusqu'à des arêtes de `maxlen` m : la surface épouse le relief (un grand triangle ne dépend que de la hauteur
## de ses trois sommets, il traversait donc le terrain, cachait l'eau et faisait des plaques d'herbe sombres qui se chevauchaient).
func _add_polygon_draped(st: SurfaceTool, poly: PackedVector2Array, height: Callable, maxlen := 6.0) -> void:
	var idx := Geometry2D.triangulate_polygon(poly)
	if idx.is_empty():
		idx = Geometry2D.triangulate_delaunay(poly)
	for t in range(0, idx.size() - 2, 3):
		_draped_tri(st, poly[idx[t]], poly[idx[t + 1]], poly[idx[t + 2]], height, maxlen, 0)


func _draped_tri(st: SurfaceTool, p0: Vector2, p1: Vector2, p2: Vector2, height: Callable, maxlen: float, depth: int) -> void:
	var l01 := p0.distance_to(p1)
	var l12 := p1.distance_to(p2)
	var l20 := p2.distance_to(p0)
	var longest := maxf(l01, maxf(l12, l20))
	if longest > maxlen and depth < 8:
		if longest == l01:
			var m := (p0 + p1) * 0.5
			_draped_tri(st, p0, m, p2, height, maxlen, depth + 1)
			_draped_tri(st, m, p1, p2, height, maxlen, depth + 1)
		elif longest == l12:
			var m := (p1 + p2) * 0.5
			_draped_tri(st, p0, p1, m, height, maxlen, depth + 1)
			_draped_tri(st, p0, m, p2, height, maxlen, depth + 1)
		else:
			var m := (p2 + p0) * 0.5
			_draped_tri(st, p0, p1, m, height, maxlen, depth + 1)
			_draped_tri(st, m, p1, p2, height, maxlen, depth + 1)
		return
	var a := Vector3(p0.x, height.call(p0), p0.y)
	var b := Vector3(p1.x, height.call(p1), p1.y)
	var c := Vector3(p2.x, height.call(p2), p2.y)
	var n := (b - a).cross(c - a).normalized()
	if n.y < 0.0:
		n = -n
	if n == Vector3.ZERO:
		return
	_tri(st, a, b, c, n, p0, p1, p2)


## Clocher carré surmonté d'une flèche, à l'extrémité ouest du faîtage.
func _add_church_tower(ring: PackedVector2Array, m: Dictionary, h: float, ground: float) -> void:
	var axis: Vector2 = m.axis
	if axis.x > 0.0:
		axis = -axis
	var far := -INF
	for p in ring:
		far = maxf(far, (p - m.c).dot(axis))
	var center: Vector2 = m.c + axis * (far - 3.5) + m.n * m.o
	var s := 3.0
	var top := h + 12.0
	var corners := [center + Vector2(-s, -s), center + Vector2(s, -s), center + Vector2(s, s), center + Vector2(-s, s)]
	var wall := _tool(WALL_MAT["eglise"])
	_cur_color = Color(0.0, 0.0, 0.0, 0.0)      # le clocher : mur nu, sans fenêtres ni porte
	for i in 4:
		var a: Vector2 = corners[i]
		var c: Vector2 = corners[(i + 1) % 4]
		var mid := (a + c) * 0.5 - center
		var n := Vector3(mid.x, 0, mid.y).normalized()
		_quad(wall, Vector3(a.x, ground, a.y), Vector3(c.x, ground, c.y), Vector3(c.x, ground + top, c.y), Vector3(a.x, ground + top, a.y),
			n, Vector2(0, 0), Vector2(2 * s, 0), Vector2(2 * s, top), Vector2(0, top))
	_cur_color = Color.WHITE
	var spire := _tool("ardoise")
	var apex := Vector3(center.x, ground + top + 13.0, center.y)
	for i in 4:
		var a: Vector2 = corners[i]
		var c: Vector2 = corners[(i + 1) % 4]
		var va := Vector3(a.x, ground + top, a.y)
		var vc := Vector3(c.x, ground + top, c.y)
		var n := (vc - va).cross(apex - va).normalized()
		var mid := (a + c) * 0.5 - center
		if n.dot(Vector3(mid.x, 0, mid.y)) < 0.0:
			n = -n
		_tri(spire, va, vc, apex, n, a, c, center)


## Ruban le long d'une polyligne (routes, trottoirs).
## Rééchantillonne une polyligne : aucun tronçon plus long que `step` (les sommets d'origine sont conservés).
static func densify(points: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points.size():
		out.append(points[i])
		if i < points.size() - 1:
			var seg := points[i].distance_to(points[i + 1])
			var n := int(ceil(seg / step))
			for k in range(1, n):
				out.append(points[i].lerp(points[i + 1], float(k) / float(n)))
	return out


## Altitude de base d'une section de route : le point le plus haut du terrain sur toute la largeur (`half` de part et d'autre de l'axe).
## Le ruban reste ainsi toujours au-dessus du sol (jamais de bande d'herbe qui coupe l'asphalte) et sans dévers ; chaussée et trottoir partagent ce profil.
func rung_height(center: Vector2, perp: Vector2, half: float) -> float:
	var h := maxf(height_at(center.x, center.y), mesh_height_at(center.x, center.y))
	for k in [-1.0, -0.75, -0.5, -0.25, 0.25, 0.5, 0.75, 1.0]:
		var q: Vector2 = center + perp * half * float(k)
		h = maxf(h, maxf(height_at(q.x, q.y), mesh_height_at(q.x, q.y)))
	return h


## Altitude du maillage de sol (deux triangles par case, diagonale p00-p11 comme `add_ground_grid`) et non du relief bilinéaire : sur un dévers, le triangle
## dépasse le bilinéaire de quelques dizaines de cm et crevait la chaussée posée dessus (tache d'herbe sur la route devant la mairie).
func mesh_height_at(x: float, z: float) -> float:
	if _grid_cells.is_empty():
		return 0.0
	var px := clampf(x, bounds.position.x, bounds.end.x - 0.001)
	var pz := clampf(z, bounds.position.y, bounds.end.y - 0.001)
	var g: Variant = _grid_cells.get(Vector2i(int(floor(px / _grid_size)), int(floor(pz / _grid_size))))
	if g == null:
		return 0.0
	var res: int = g.res
	var step: float = _grid_size / (res - 1)
	var gx := clampf((px - g.origin.x) / step, 0.0, res - 1.001)
	var gz := clampf((pz - g.origin.y) / step, 0.0, res - 1.001)
	var i := int(gx)
	var j := int(gz)
	var fx := gx - i
	var fz := gz - j
	var hs: Array = g.heights
	var h00 := float(hs[j * res + i])
	var h10 := float(hs[j * res + i + 1])
	var h01 := float(hs[(j + 1) * res + i])
	var h11 := float(hs[(j + 1) * res + i + 1])
	if fx >= fz:
		return h00 + fx * (h10 - h00) + fz * (h11 - h10)
	return h00 + fx * (h11 - h01) + fz * (h01 - h00)


## Décalage vertical (m) d'une chaussée selon son importance : à un carrefour, la plus grande route passe au-dessus (sinon les deux surfaces, quasi confondues,
## se disputent les pixels et leurs marquages « clignotent »).
static func road_rank_offset(kind: String) -> float:
	return {"primary": 0.05, "secondary": 0.04, "tertiary": 0.03, "residential": 0.02, "unclassified": 0.01, "living_street": 0.01}.get(kind, 0.0)


## Altitude de la surface de la chaussée au point `p` (x, z) : celle du ruban dessiné (et non celle du terrain) ; `fallback` hors route.
func road_surface_y(p: Vector2, fallback: float) -> float:
	var best := 2.5
	var res := fallback
	for r in road_lines:
		if str(r.kind) in ["footway", "track", "pedestrian", "steps"]:
			continue
		var pts: PackedVector2Array = r.pts
		for i in range(pts.size() - 1):
			var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
			var d := q.distance_to(p)
			if d < best and d < float(r.width) * 0.5 + 1.0:
				best = d
				var seg := (pts[i + 1] - pts[i]).normalized()
				res = rung_height(q, Vector2(-seg.y, seg.x), float(r.width) * 0.5 + float(r.get("sw", 0.0))) + Y_ROUTE + road_rank_offset(str(r.kind))
	return res


func add_ribbon(points_in: PackedVector2Array, width: float, y: float, mat: String, cross_width := -1.0) -> void:
	if points_in.size() < 2:
		return
	var points := densify(points_in, RIBBON_STEP)
	var cross_half := (cross_width if cross_width > 0.0 else width) * 0.5
	var base := PackedFloat32Array()
	var st := _tool(mat)
	var half := width * 0.5
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in points.size():
		var dir := Vector2.ZERO
		if i > 0:
			dir += (points[i] - points[i - 1]).normalized()
		if i < points.size() - 1:
			dir += (points[i + 1] - points[i]).normalized()
		dir = dir.normalized()
		var perp := Vector2(-dir.y, dir.x)
		# Onglet limité pour éviter les pointes dans les virages serrés.
		var scale := 1.0
		if i > 0 and i < points.size() - 1:
			var seg := (points[i] - points[i - 1]).normalized()
			scale = clampf(1.0 / maxf(absf(perp.dot(Vector2(-seg.y, seg.x))), 0.01), 1.0, 2.0)
		left.append(points[i] + perp * half * scale)
		right.append(points[i] - perp * half * scale)
		base.append(rung_height(points[i], perp, cross_half))
	_cur_color = Color(clampf(width / 16.0, 0.0, 1.0), 0.0, 0.0, 1.0)     # largeur de la route : le shader en déduit marquages et lignes de rive
	var v := 0.0
	for i in points.size() - 1:
		var seg_len := points[i].distance_to(points[i + 1])
		var l0 := Vector3(left[i].x, base[i] + y, left[i].y)
		var r0 := Vector3(right[i].x, base[i] + y, right[i].y)
		var r1 := Vector3(right[i + 1].x, base[i + 1] + y, right[i + 1].y)
		var l1 := Vector3(left[i + 1].x, base[i + 1] + y, left[i + 1].y)
		if width <= 3.0:          # sentier : il épouse la pente, côté par côté (à hauteur unique, il surplombait le versant de plus d'un mètre)
			l0.y = height_at(l0.x, l0.z) + y
			r0.y = height_at(r0.x, r0.z) + y
			r1.y = height_at(r1.x, r1.z) + y
			l1.y = height_at(l1.x, l1.z) + y
		_quad(st, l0, r0, r1, l1, Vector3.UP,
			Vector2(0, v), Vector2(width, v), Vector2(width, v + seg_len), Vector2(0, v + seg_len))
		v += seg_len
	if width > 3.0:
		_add_banks(points, left, right, base, y)
	_cur_color = Color(0.0, 0.0, 0.0, 1.0)       # pastilles : largeur 0 = aucun marquage (leurs UV sont des coordonnées du monde)
	# Pastilles aux extrémités pour masquer les jonctions.
	for p in [points[0], points[points.size() - 1]]:
		_add_disc(st, p, half, y)
	_cur_color = Color.WHITE


## Talus sous les bords d'un ruban : la chaussée est posée à la hauteur du point le plus haut de sa largeur, donc sur un versant elle surplombait
## le terrain (chemin « flottant » à la mairie). Un talus d'herbe descend du bord jusqu'au sol, pente d'environ 40° au plus.
func _add_banks(points: PackedVector2Array, left: PackedVector2Array, right: PackedVector2Array, base: PackedFloat32Array, y: float) -> void:
	var edges := [left, right]
	var sides: Array = []
	var any := false
	for s in 2:
		var arr := []
		for i in points.size():
			var e: Vector2 = (edges[s] as PackedVector2Array)[i]
			var ey := base[i] + y
			var gap := ey - height_at(e.x, e.y)
			var out := (e - points[i]).normalized()
			var d := clampf(gap * 1.3, 0.0, 5.0) if gap > 0.05 else 0.0
			var q := e + out * d
			if d > 0.0 and (_on_other_road(q) or _on_other_road(e + out * d * 0.5)):
				d = 0.0          # le talus d'un ruban ne recouvre pas la chaussée d'un autre (carrefour en dévers : tache d'herbe sur la route)
				q = e
			var hq := minf(height_at(q.x, q.y) - 0.02, ey) if d > 0.0 else minf(height_at(e.x, e.y) - 0.02, ey)
			arr.append([Vector3(e.x, ey, e.y), Vector3(q.x, hq, q.y)])
			if gap > 0.15:
				any = true
		sides.append(arr)
	if not any:
		return
	_cur_color = Color.WHITE
	var st := _tool("vert_bocage")
	for s in 2:
		for i in points.size() - 1:
			var a: Array = sides[s][i]
			var b: Array = sides[s][i + 1]
			if (a[0] as Vector3).y - (a[1] as Vector3).y < 0.02 and (b[0] as Vector3).y - (b[1] as Vector3).y < 0.02:
				continue
			_quad(st, a[0], a[1], b[1], b[0], Vector3.UP, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
			_quad(st, a[0], b[0], b[1], a[1], Vector3.UP, Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0))


## Index des chaussées (hors sentiers et pistes) pour `_add_banks` : cases de 16 m -> [a, b, demi-largeur, clé de la route].
var _bank_index := {}
var _bank_self := ""


static func _road_key(r: Dictionary) -> String:
	return "%s|%d" % [str(r.points[0]), r.points.size()]


func _index_bank_roads(tiles: Array) -> void:
	_bank_index = {}
	for data in tiles:
		for r in data.roads:
			if str(r.kind) in ["footway", "track", "pedestrian", "steps", "path", "cycleway"]:
				continue
			var key := _road_key(r)
			var half := float(r.get("width", 4.0)) * 0.5
			var lim := half + 0.5
			var pts: Array = r.points
			for i in range(pts.size() - 1):
				var a := Vector2(pts[i][0], pts[i][1])
				var b := Vector2(pts[i + 1][0], pts[i + 1][1])
				var lo := Vector2(minf(a.x, b.x) - lim, minf(a.y, b.y) - lim)
				var hi := Vector2(maxf(a.x, b.x) + lim, maxf(a.y, b.y) + lim)
				for cx in range(int(floor(lo.x / ROADWAY_CELL)), int(floor(hi.x / ROADWAY_CELL)) + 1):
					for cz in range(int(floor(lo.y / ROADWAY_CELL)), int(floor(hi.y / ROADWAY_CELL)) + 1):
						var ck := Vector2i(cx, cz)
						if not _bank_index.has(ck):
							_bank_index[ck] = []
						_bank_index[ck].append([a, b, half, key])


## Le point est-il sur la chaussée d'une AUTRE route que celle en cours de tracé ?
func _on_other_road(p: Vector2) -> bool:
	var ck := Vector2i(int(floor(p.x / ROADWAY_CELL)), int(floor(p.y / ROADWAY_CELL)))
	if not _bank_index.has(ck):
		return false
	for seg in _bank_index[ck]:
		if seg[3] != _bank_self and Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1]).distance_to(p) < float(seg[2]) - 0.2:
			return true
	return false


func _add_disc(st: SurfaceTool, c: Vector2, r: float, y: float, segments: int = 10) -> void:
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var p0 := c + Vector2(cos(a0), sin(a0)) * r
		var p1 := c + Vector2(cos(a1), sin(a1)) * r
		_tri(st, Vector3(c.x, height_at(c.x, c.y) + y, c.y), Vector3(p0.x, height_at(p0.x, p0.y) + y, p0.y),
			Vector3(p1.x, height_at(p1.x, p1.y) + y, p1.y), Vector3.UP, c, p0, p1)


func _index_rings(tiles: Array) -> void:
	_ring_grid.clear()
	for data in tiles:
		for bd in data.buildings:
			var rg := PackedVector2Array()
			var lo := Vector2(INF, INF)
			var hi := Vector2(-INF, -INF)
			for v in bd.footprint:
				var q := Vector2(float(v[0]), float(v[1]))
				rg.append(q)
				lo = lo.min(q)
				hi = hi.max(q)
			for cx in range(int(floor(lo.x / 12.0)), int(floor(hi.x / 12.0)) + 1):
				for cz in range(int(floor(lo.y / 12.0)), int(floor(hi.y / 12.0)) + 1):
					var key := Vector2i(cx, cz)
					if not _ring_grid.has(key):
						_ring_grid[key] = []
					_ring_grid[key].append(rg)


func _in_building(p: Vector2) -> bool:
	var key := Vector2i(int(floor(p.x / 12.0)), int(floor(p.y / 12.0)))
	if not _ring_grid.has(key):
		return false
	for rg: PackedVector2Array in _ring_grid[key]:
		if Geometry2D.is_point_in_polygon(p, rg):
			return true
	return false


## Distance (m, ≤ max_gap) entre le bord du trottoir `edge` et le premier bâtiment dans la direction `dir` ; -1 s'il n'y en a pas.
func _gap_to_building(edge: Vector2, dir: Vector2, max_gap: float) -> float:
	var t := 0.0
	while t <= max_gap:
		if _in_building(edge + dir * t):
			return t
		t += 0.4
	return -1.0


## Dallage entre le trottoir et la façade quand un bâtiment borde la rue à moins de 6,5 m : plus de bande d'herbe entre la chaussée et les murs.
func _add_verge(pts_in: PackedVector2Array, half_total: float) -> void:
	if _ring_grid.is_empty() or pts_in.size() < 2:
		return
	var pts := densify(pts_in, 3.0)
	var st := _tool("trottoir")
	for side in [1.0, -1.0]:
		var inner := PackedVector2Array()
		var outer := PackedVector2Array()
		for i in pts.size() + 1:
			var ok := false
			if i < pts.size():
				var dir := Vector2.ZERO
				if i > 0:
					dir += (pts[i] - pts[i - 1]).normalized()
				if i < pts.size() - 1:
					dir += (pts[i + 1] - pts[i]).normalized()
				dir = dir.normalized()
				var perp := Vector2(-dir.y, dir.x) * float(side)
				var edge: Vector2 = pts[i] + perp * (half_total - 0.1)
				var gap := _gap_to_building(edge, perp, 6.5)
				if gap > 0.25:
					inner.append(edge)
					outer.append(edge + perp * (gap + 0.05))
					ok = true
			if not ok:
				for k in range(inner.size() - 1):
					var a0 := Vector3(inner[k].x, maxf(height_at(inner[k].x, inner[k].y), height_at(outer[k].x, outer[k].y)) + 0.05, inner[k].y)
					var b0 := Vector3(outer[k].x, a0.y, outer[k].y)
					var b1 := Vector3(outer[k + 1].x, maxf(height_at(inner[k + 1].x, inner[k + 1].y), height_at(outer[k + 1].x, outer[k + 1].y)) + 0.05, outer[k + 1].y)
					var a1 := Vector3(inner[k + 1].x, b1.y, inner[k + 1].y)
					_quad(st, a0, b0, b1, a1, Vector3.UP, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
				inner.clear()
				outer.clear()


func add_road(r: Dictionary) -> void:
	_bank_self = _road_key(r)
	var pts := to_ring(r.points)
	var w := float(r.width)
	var sw := float(r.get("sidewalk", 0.0))
	if sw > 0.0:
		add_ribbon(pts, w + 2.0 * sw, Y_TROTTOIR, "trottoir")
		if r.kind in ["residential", "secondary", "tertiary", "primary", "unclassified", "living_street"]:
			_add_verge(pts, w * 0.5 + sw)
	var mat: String = SURFACE_MAT.get(r.get("surface", "asphalt"), "route")
	if r.kind in ["footway", "pedestrian"] and mat == "route":
		mat = "paves"
	add_ribbon(pts, w, Y_ROUTE + road_rank_offset(str(r.kind)), mat, w + 2.0 * sw)


func add_vegetation(v: Dictionary) -> void:
	var poly := to_ring(v.polygon)
	if str(v.kind) == "water":
		var lvl := water_level_of(poly[0])
		if lvl > -INF:        # eau à plat au niveau du bassin (et non plaquée sur la pente)
			_add_polygon(_tool(VEG_MAT.get("water", "eau")), poly, func(_p): return lvl + 0.02, Vector3.ZERO)
			return
	_add_polygon_draped(_tool(VEG_MAT.get(v.kind, "vert_bocage")), poly, func(p): return height_at(p.x, p.y) + Y_VEGETATION)


## Centres des enseignes : les lampadaires s'en écartent (renseigné par `build_city`).
var sign_spots: Array = []
## Bâtiments remplacés par un édifice détaillé (POI portant `facility`) : id de bâtiment -> POI.
var landmark_buildings := {}
## Places de stationnement de toute la ville (Transform3D, +Z vers la chaussée), dans l'ordre de construction des tuiles : identiques sur tous les pairs.
var parking_spots: Array = []
## Métier des commerces (POI v19 `trade`), par bâtiment : couleur de la toile du store au-dessus de la porte.
var shop_trades := {}
var _cur_awning := "toile_rouge"


## Construit une tuile : un MeshInstance3D par tuile (une surface par matériau),
## un StaticBody3D de collision pour les bâtiments, des arbres en MultiMesh.


func build_tile(data: Dictionary) -> Node3D:
	_tools.clear()
	var root := Node3D.new()
	root.name = "Tuile_%d_%d" % [int(data.tile.x), int(data.tile.y)]
	if not grids.has("%d_%d" % [int(data.tile.x), int(data.tile.y)]):
		register_tile(data)
	var body := StaticBody3D.new()
	body.name = "Collisions"
	root.add_child(body)
	_tile_roads.clear()
	for r in data.roads:
		if r.kind not in ["footway", "track"]:
			_tile_roads.append(to_ring(r.points))
	_collect_hull = true
	_hull_tris.clear()
	for b in data.buildings:
		add_building(b)
	_collect_hull = false
	var hull_mesh := _build_hull(_hull_tris)
	_hull_tris.clear()
	var buildings_mesh := _commit()
	if buildings_mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.name = "Batiments"
		mi.mesh = buildings_mesh
		root.add_child(mi)
		_add_collision(body, collision_mesh(buildings_mesh))
		var hi := MeshInstance3D.new()
		hi.name = "Contours"
		hi.mesh = hull_mesh
		hi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(hi)
	_add_footprint_prisms(root, data.buildings)
	var size := float(data.size)
	add_ground_grid(Vector2(float(data.origin[0]), float(data.origin[1])), Vector2(size, size), size / float(maxi(int(data.ground.resolution) - 1, 1)), "sol")
	var terrain := _commit()
	var ti := MeshInstance3D.new()
	ti.name = "Terrain"
	ti.mesh = terrain
	ti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ti)
	_add_collision(body, terrain)
	for v in data.vegetation:
		add_vegetation(v)
	for r in data.roads:
		add_road(r)
	var ground_mesh := _commit()
	if ground_mesh.get_surface_count() > 0:
		var gi := MeshInstance3D.new()
		gi.name = "Sol"
		gi.mesh = ground_mesh
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(gi)
	if data.get("trees", []).size() > 0:
		root.add_child(_build_trees(data.trees, data.get("roads", [])))
		root.add_child(_build_undergrowth(data.trees, data.get("roads", [])))
	root.add_child(StreetFurniture.build_tile(data, height_at, sign_spots))
	var dressing := StreetFurniture.dress_tile(data, height_at, sign_spots, landmark_buildings)
	for t in dressing.get_meta("parking", []):          # jamais de place de stationnement dans l'eau (ni à moins de 3 m de la rive)
		if not in_water(Vector2((t as Transform3D).origin.x, (t as Transform3D).origin.z), 3.0):
			parking_spots.append(t)
	root.add_child(dressing)
	if PackVegetation.available():          # herbes, pierres, haies, clôtures et décor de marais des packs privés (absents du build public : on garde alors la végétation d'origine)
		var veg := Node3D.new()
		veg.name = "VegetationPacks"
		PackVegetation.add_to_tile(veg, "%d_%d" % [int(data.tile.x), int(data.tile.y)], height_at, func(x: float, z: float) -> bool: return _in_clear_circle(Vector2(x, z)))
		root.add_child(veg)
	return root


func _build_hull(tris: Array) -> ArrayMesh:
	return HullOutline.build(tris)


func _add_collision(body: StaticBody3D, mesh: ArrayMesh) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)


## Bâtiment « plein » : en plus des murs (maillage), le contour du bâtiment est extrudé en solide convexe (par morceaux). Les murs seuls laissaient des
## trous (cabanes à toit plat, face est de la mairie…) par où le joueur entrait ; un bâtiment plein ne se traverse plus par aucun côté.
func _add_footprint_prisms(tile_root: Node3D, buildings: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "Prismes"          # corps à part : les audits de caméra l'ignorent (une caméra de cinématique peut survoler un bâtiment)
	tile_root.add_child(body)
	for b in buildings:
		if landmark_buildings.has(str(b.id)):
			continue          # édifice détaillé : sa boîte de collision (build_landmarks) suit le volume visible ; l'emprise OSM, plus large, laissait un mur invisible (mairie → chez Kévin)
		var ring := to_ring(b.footprint)
		if ring.size() < 3:
			continue
		var lo := INF
		var hi := -INF
		for v in ring:
			var y := height_at(v.x, v.y)
			lo = minf(lo, y)
			hi = maxf(hi, y)
		var top := maxf(lo + float(b.height) * 0.9, hi + 2.2)      # sous l'égout côté aval, au moins une tête au-dessus du sol côté amont : pas de volume fantôme au-dessus des toits
		var inset := Geometry2D.offset_polygon(ring, -0.1)
		var poly: PackedVector2Array = inset[0] if inset.size() > 0 else ring
		var pieces: Array = Geometry2D.decompose_polygon_in_convex(poly)
		if pieces.is_empty():
			pieces = [poly]          # contour tordu que la décomposition refuse : l'enveloppe convexe vaut mieux qu'un trou
		for piece in pieces:
			var pts := PackedVector3Array()
			for v in piece:
				pts.append(Vector3(v.x, lo - 0.3, v.y))
				pts.append(Vector3(v.x, top, v.y))
			var shape := ConvexPolygonShape3D.new()
			shape.points = pts
			var cs := CollisionShape3D.new()
			cs.shape = shape
			body.add_child(cs)


## Niveau de la mer : juste sous le point le plus bas du pourtour des tuiles (aucune terre du bord n'est noyée).
var _sea_y := NAN


func sea_level() -> float:
	if not is_nan(_sea_y):
		return _sea_y
	var low := INF
	var step := 50.0
	for t in range(0, int(bounds.size.x / step) + 1):
		var x := bounds.position.x + t * step
		low = minf(low, minf(height_at(x, bounds.position.y), height_at(x, bounds.end.y)))
	for t in range(0, int(bounds.size.y / step) + 1):
		var z := bounds.position.y + t * step
		low = minf(low, minf(height_at(bounds.position.x, z), height_at(bounds.end.x, z)))
	_sea_y = low - 0.5
	return _sea_y


## Distance (m) à l'emprise des tuiles ; 0 à l'intérieur.
func outside_distance(x: float, z: float) -> float:
	var dx := maxf(maxf(bounds.position.x - x, x - bounds.end.x), 0.0)
	var dz := maxf(maxf(bounds.position.y - z, z - bounds.end.y), 0.0)
	return sqrt(dx * dx + dz * dz)


## Relief du tablier : celui du bord prolongé, qui plonge en plage puis sous la mer entre SHORE_START et SHORE_END.
func apron_height(x: float, z: float) -> float:
	var t := smoothstep(SHORE_START, SHORE_END, outside_distance(x, z))
	return lerpf(height_at(x, z), sea_level() - SEA_DEPTH, t)


## Tablier de terrain autour de la ville, avec collisions : le village est une île (plage, mer, murs invisibles, routes barrées).
func build_apron(margin: float = 400.0, step: float = 25.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Tablier"
	_sea_y = NAN
	var origin := bounds.position - Vector2(margin, margin)
	add_ground_grid(origin, bounds.size + Vector2(margin, margin) * 2.0, step, "sol", bounds, apron_height)
	var mesh := _commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var body := StaticBody3D.new()
	_add_collision(body, mesh)
	root.add_child(body)
	root.add_child(_build_sea())
	root.add_child(_build_shore_walls())
	return root


## Mer : quatre grands rectangles autour des tuiles, au niveau de la mer (le relief de l'île les recouvre).
func _build_sea() -> Node3D:
	var sea := Node3D.new()
	sea.name = "Mer"
	var y := sea_level()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.5, 0.72)
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = Color(0.05, 0.15, 0.25)
	var e := SEA_EXTENT
	var rects := [
		Rect2(bounds.position.x - e, bounds.position.y - e, bounds.size.x + 2.0 * e, e),
		Rect2(bounds.position.x - e, bounds.end.y, bounds.size.x + 2.0 * e, e),
		Rect2(bounds.position.x - e, bounds.position.y, e, bounds.size.y),
		Rect2(bounds.end.x, bounds.position.y, e, bounds.size.y),
	]
	for r in rects:
		var q := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = r.size
		q.mesh = pm
		q.material_override = mat
		q.position = Vector3(r.get_center().x, y, r.get_center().y)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sea.add_child(q)
	return sea


## Murs invisibles à SHORE_GROW mètres des tuiles : on ne marche ni ne roule jusqu'à la mer, on ne tombe plus dans le vide.
func _build_shore_walls() -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "MursDuLittoral"
	var g := SHORE_GROW
	var r := bounds.grow(g)
	var y := sea_level()
	var t := 6.0
	var h := 400.0
	var specs := [
		[Vector3(r.get_center().x, y, r.position.y - t * 0.5), Vector3(r.size.x + 2.0 * t, h, t)],
		[Vector3(r.get_center().x, y, r.end.y + t * 0.5), Vector3(r.size.x + 2.0 * t, h, t)],
		[Vector3(r.position.x - t * 0.5, y, r.get_center().y), Vector3(t, h, r.size.y)],
		[Vector3(r.end.x + t * 0.5, y, r.get_center().y), Vector3(t, h, r.size.y)],
	]
	for sp in specs:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sp[1]
		cs.shape = bs
		cs.position = sp[0]
		body.add_child(cs)
	return body


## Une barrière rouge et blanche en travers de chaque route qui sort des tuiles : « fin de route », on ne roule pas vers le vide.
func _build_road_barriers() -> Node3D:
	var root := Node3D.new()
	root.name = "BarrieresDeFinDeRoute"
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.85, 0.15, 0.12)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.95, 0.95, 0.92)
	for rl in road_lines:
		var pts: PackedVector2Array = rl.pts
		if pts.size() < 2:
			continue
		for end_i in [0, pts.size() - 1]:
			var p: Vector2 = pts[end_i]
			if outside_distance(p.x, p.y) > 0.0 or _edge_gap(p) > 14.0:
				continue
			var q: Vector2 = pts[1] if end_i == 0 else pts[pts.size() - 2]
			var dir := (p - q).normalized()
			var wd := maxf(float(rl.get("width", 6.0)), 4.0) + 1.0
			var yaw := atan2(dir.x, dir.y)
			var at := Vector3(p.x, height_at(p.x, p.y), p.y)
			var holder := Node3D.new()
			holder.position = at
			holder.rotation.y = yaw
			var n := 6
			for i in n:
				var m := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(wd / n, 0.3, 0.12)
				m.mesh = bm
				m.material_override = red if i % 2 == 0 else white
				m.position = Vector3(-wd * 0.5 + (i + 0.5) * wd / n, 1.0, 0.0)
				holder.add_child(m)
			for sx in [-wd * 0.5, wd * 0.5]:
				var post := MeshInstance3D.new()
				var pmz := BoxMesh.new()
				pmz.size = Vector3(0.12, 1.2, 0.12)
				post.mesh = pmz
				post.material_override = white
				post.position = Vector3(sx, 0.6, 0.0)
				holder.add_child(post)
			var sb := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(wd, 1.6, 0.4)
			cs.shape = bs
			cs.position = Vector3(0, 0.8, 0)
			sb.add_child(cs)
			holder.add_child(sb)
			root.add_child(holder)
	return root


## Distance d'un point à l'intérieur des tuiles jusqu'au bord de l'emprise.
func _edge_gap(p: Vector2) -> float:
	return minf(minf(p.x - bounds.position.x, bounds.end.x - p.x), minf(p.y - bounds.position.y, bounds.end.y - p.y))


func _commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var keys := _tools.keys()
	keys.sort()
	for k in keys:
		var st: SurfaceTool = _tools[k]
		st.set_material(material(k.trim_prefix("~")))
		st.commit(mesh)
		mesh.surface_set_name(mesh.get_surface_count() - 1, k)
	_tools.clear()
	return mesh


## Sous-bois : buissons, touffes d'herbe et fleurs sauvages au pied des arbres (jamais sur la chaussée), un MultiMesh par sorte, masqué au-delà de 150 m.
func _build_undergrowth(points: Array, roads: Array) -> Node3D:
	var roadway := _roadway_index(roads)
	var root := Node3D.new()
	root.name = "SousBois"
	var kits := ["bush", "grass_tuft", "flowers_red", "flowers_yellow", "flowers_white"]
	var groups := {}
	for k in kits:
		groups[k] = []
	for p in points:
		if _in_clear_circle(Vector2(float(p[0]), float(p[1]))):
			continue
		for j in 2:                           # jusqu'à deux végétaux au pied de chaque arbre
			var h := _hash01("%s~%s~%d" % [p[0], p[1], j])
			if h > 0.85:
				continue                      # tous les arbres n'ont pas leur sous-bois : il reste irrégulier
			var a := _hash01("%s^%s^%d" % [p[1], p[0], j]) * TAU
			var r := 1.8 + _hash01("%s*%s*%d" % [p[0], p[1], j]) * 2.2
			var q := Vector2(float(p[0]) + cos(a) * r, float(p[1]) + sin(a) * r)
			if _on_roadway(q, roadway):
				continue
			var kind: String = kits[int(h * 30.0) % kits.size()] if h < 0.55 else "grass_tuft"
			var sc := (1.5 if kind == "bush" else 2.4) + _hash01("%s#%s#%d" % [p[0], p[1], j]) * 0.9
			groups[kind].append(Transform3D(Basis(Vector3.UP, a * 3.0) * Basis.from_scale(Vector3.ONE * sc), Vector3(q.x, height_at(q.x, q.y) - 0.03, q.y)))
	for kind in kits:
		var xfs: Array = groups[kind]
		if xfs.is_empty():
			continue
		var centre := Vector3.ZERO
		for xf: Transform3D in xfs:
			centre += xf.origin
		centre /= float(xfs.size())
		var rebased := []
		for xf: Transform3D in xfs:
			rebased.append(Transform3D(xf.basis, xf.origin - centre))
		var holder := Node3D.new()
		holder.name = "SousBois_" + kind
		holder.position = centre              # la distance de visibilité se mesure à l'origine du nœud
		root.add_child(holder)
		StreetFurniture._multimesh(holder, kind, StreetFurniture.kit(kind), rebased, false)       # sans contour : à cette taille il noircirait tout
		for c in holder.get_children():
			if c is GeometryInstance3D:
				(c as GeometryInstance3D).visibility_range_end = 150.0
				(c as GeometryInstance3D).visibility_range_end_margin = 20.0
				(c as GeometryInstance3D).visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	return root


const ROADWAY_CELL := 16.0


## Index spatial des chaussées d'une tuile : chaque tronçon est rangé dans toutes les cases de 16 m que sa bande (demi-largeur + trottoir + 0,8 m) touche,
## si bien qu'`_on_roadway` n'examine que les tronçons voisins du point (avant : tous les tronçons de la tuile, pour chacun des milliers d'arbres).
func _roadway_index(roads: Array) -> Dictionary:
	var cells := {}
	for r in roads:
		if str(r.get("kind", "")) in ["footway", "pedestrian", "steps", "path", "cycleway"]:
			continue
		var pts: Array = r.points
		var lim := float(r.get("width", 4.0)) * 0.5 + float(r.get("sidewalk", 0.0)) + 0.8
		for i in range(pts.size() - 1):
			var a := Vector2(pts[i][0], pts[i][1])
			var b := Vector2(pts[i + 1][0], pts[i + 1][1])
			var lo := Vector2(minf(a.x, b.x) - lim, minf(a.y, b.y) - lim)
			var hi := Vector2(maxf(a.x, b.x) + lim, maxf(a.y, b.y) + lim)
			var seg := [a, b, lim]
			for cx in range(int(floor(lo.x / ROADWAY_CELL)), int(floor(hi.x / ROADWAY_CELL)) + 1):
				for cz in range(int(floor(lo.y / ROADWAY_CELL)), int(floor(hi.y / ROADWAY_CELL)) + 1):
					var key := Vector2i(cx, cz)
					if not cells.has(key):
						cells[key] = []
					cells[key].append(seg)
	return cells


func _on_roadway(p: Vector2, index: Dictionary) -> bool:
	var key := Vector2i(int(floor(p.x / ROADWAY_CELL)), int(floor(p.y / ROADWAY_CELL)))
	if not index.has(key):
		return false
	for seg in index[key]:
		if Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1]).distance_to(p) < float(seg[2]):
			return true
	return false


func _build_trees(points: Array, roads := []) -> Node3D:
	var roadway := _roadway_index(roads)
	var root := Node3D.new()
	root.name = "Arbres"
	# Quatre espèces (0 chêne, 1 pin, 2 pommier, 3 peuplier), un MultiMesh par espèce et par tuile, masqué au-delà de 420 m.
	var kits := ["tree_oak", "tree_pine", "tree_apple", "tree_poplar"]
	var groups := [[], [], [], []]
	var trunk := CylinderShape3D.new()        # on ne traverse plus un tronc (on les contourne, véhicules compris)
	trunk.radius = 0.35
	trunk.height = 3.0
	var trunks := StaticBody3D.new()
	trunks.name = "Troncs"
	trunks.collision_layer = StreetFurniture.LAYER_FURNITURE      # comme le mobilier : les piétons les heurtent, pas les véhicules ni les compagnons
	trunks.collision_mask = 0
	root.add_child(trunks)
	for p in points:
		var sp := clampi(int(p[2]) if p.size() > 2 else 0, 0, 3)
		var h1 := _hash01("%s_%s" % [p[0], p[1]])
		var h2 := _hash01("%s|%s" % [p[1], p[0]])
		var sc := 0.82 + h1 * 0.5
		var x := float(p[0])
		var z := float(p[1])
		var in_lane := false
		for ln in clear_lanes:
			if Geometry2D.get_closest_point_to_segment(Vector2(x, z), ln[0], ln[1]).distance_to(Vector2(x, z)) < 5.0:
				in_lane = true
		if in_lane or _in_clear_circle(Vector2(x, z)):
			continue
		if _on_roadway(Vector2(x, z), roadway):
			continue          # arbre planté sur la chaussée ou le trottoir (données ouvertes) : retiré, sinon les voitures le traversaient
		groups[sp].append(Transform3D(Basis(Vector3.UP, h2 * TAU) * Basis.from_scale(Vector3.ONE * sc), Vector3(x, height_at(x, z) - 0.05, z)))
		var tc := CollisionShape3D.new()
		tc.shape = trunk
		tc.position = Vector3(x, height_at(x, z) + 1.5, z)
		trunks.add_child(tc)
	for sp in 4:
		if groups[sp].is_empty():
			continue
		# Cellules de 70 m, chacune avec sa distance de visibilité (260 m) : seuls les arbres proches sont dessinés (ombres comprises).
		var holder := Node3D.new()
		holder.name = "Arbres_%d" % sp
		root.add_child(holder)
		StreetFurniture._multimesh_cells(holder, "Arbre_%d" % sp, StreetFurniture.kit(kits[sp]), groups[sp], 70.0, 260.0)
	return root


func _in_clear_circle(p: Vector2) -> bool:
	for cp in clear_paths:
		if (cp[0] as Rect2).has_point(p) and AmbientLife.nearest_s(cp[1], p).y < float(cp[2]):
			return true
	for c: Vector3 in clear_circles:
		if p.distance_to(Vector2(c.x, c.y)) < c.z:
			return true
	return false


## Position (x, z) d'un POI d'après poi.json, ou null.
func _poi_xz(id: String) -> Variant:
	var poi = read_json("res://assets/city/poi.json")
	if poi is Dictionary:
		for p in poi.get("pois", []):
			if str(p.id) == id:
				return Vector2(float(p.position[0]), float(p.position[1]))
	return null


## Circuits de course (`race.circuit` d'une étape) de la mission en cours : leur emprise est dégagée de la végétation décorative.
func _mission_circuits(mission_id: String) -> Array:
	var out := []
	var path := "res://assets/missions/%s.json" % mission_id
	if mission_id == "" or not FileAccess.file_exists(path):
		return out
	var m = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (m is Dictionary):
		return out
	# Piste de bottes de paille (m25) : aucun arbre sur l'axe ni le long des bottes (les troncs barreraient la piste).
	for d in (m as Dictionary).get("gameplay", {}).get("decor", []):
		if str(d.get("kind", "")) != "paille" or not (d.get("at", {}) is Dictionary):
			continue
		var base = _poi_xz(str(d.at.get("poi", "")))
		if base == null:
			continue
		var o0: Array = d.at.get("off", [0, 0])
		var start := (base as Vector2) + Vector2(float(o0[0]), float(o0[1]))
		var line := PackedVector2Array()
		for q in d.get("path", []):
			line.append(start + Vector2(float(q[0]), float(q[1])))
		if line.size() < 2:
			continue
		var rp := float(d.get("half", 3.0)) + 4.0
		var boxp := Rect2(line[0], Vector2.ZERO)
		for q in line:
			boxp = boxp.expand(q)
		out.append([boxp.grow(rp), line, rp])
	for st in (m as Dictionary).get("gameplay", {}).get("stages", []):
		# Lanternes des champs (m13) : depuis le sommet de la colline, on doit les voir. Couloir de 9 m sans arbre de la colline à chacune.
		for it in st.get("items", []):
			if str(it.get("shape", "")) != "lanterne" or not (it.get("at", {}) is Dictionary):
				continue
			var hill = _poi_xz(str(it.at.get("poi", "")))
			if hill == null:
				continue
			var off: Array = it.at.get("off", [0, 0])
			var lane := PackedVector2Array([hill, (hill as Vector2) + Vector2(float(off[0]), float(off[1]))])
			out.append([Rect2(lane[0], Vector2.ZERO).expand(lane[1]).grow(9.0), lane, 9.0])
		var race: Dictionary = st.get("race", {})
		if not race.has("circuit"):
			continue
		var pts := PackedVector2Array()
		for q in race.get("route", []):
			pts.append(Vector2(float(q[0]), float(q[1])))
		if pts.size() < 3:
			continue
		pts.append(pts[0])
		var r := float(race.circuit.get("width", 12.0)) * 0.5 + MudTrack.SHELF + MudTrack.SKIRT + 0.5
		var box := Rect2(pts[0], Vector2.ZERO)
		for q in pts:
			box = box.expand(q)
		out.append([box.grow(r), pts, r])
	return out


## Stade municipal (POI portant `prop: stade`) : terrain de foot, tribune, buvette et toilettes sèches, nivelés sur un socle (le terrain est en pente douce).
## Toujours présent (c'est un équipement du village) ; la mission 17 y place ses joueurs et son service à la buvette.
const STADE_BUVETTE := Vector3(40.0, 0.0, 47.0)        # repères locaux du stade (centre du terrain, +X le long du terrain, +Z côté tribune)
const STADE_TOILETTES := Vector3(58.0, 0.0, 47.0)


func build_stadium(pois: Array) -> Node3D:
	var root := Node3D.new()
	root.name = "Stades"
	for p in pois:
		if str(p.get("prop", "")) != "stade":
			continue
		var x := float(p.position[0])
		var z := float(p.position[1])
		var n := Node3D.new()
		n.name = "Stade_" + str(p.id)
		n.position = Vector3(x, height_at(x, z), z)
		n.rotation.y = float(p.get("facing", 0.0))
		n.set_meta("poi", p)
		n.add_child(PropKit.stade().build())
		var bu := PropKit.buvette().build()
		bu.name = "Buvette"
		bu.position = STADE_BUVETTE
		n.add_child(bu)
		var wc := PropKit.toilettes_seches().build()
		wc.name = "Toilettes"
		wc.position = STADE_TOILETTES
		n.add_child(wc)
		# Collisions : tribune, comptoir de la buvette (un passage à chaque bout pour en sortir), cabines (le reste se traverse).
		var body := StaticBody3D.new()
		body.name = "Collisions"
		for spec in [[Vector3(34.0, 3.0, 6.0), Vector3(0, 1.5, 38.0 + 3.0 + 2.5)], [Vector3(10.4, 1.4, 1.1), STADE_BUVETTE + Vector3(0, 0.9, 1.4)],
				[Vector3(13.4, 3.0, 0.4), STADE_BUVETTE + Vector3(0, 1.5, -4.7)], [Vector3(0.3, 3.0, 6.6), STADE_BUVETTE + Vector3(-6.9, 1.5, -1.4)], [Vector3(0.3, 3.0, 6.6), STADE_BUVETTE + Vector3(6.9, 1.5, -1.4)], [Vector3(4.8, 2.3, 1.4), STADE_TOILETTES + Vector3(0, 1.15, 0)]]:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = spec[0]
			cs.shape = bs
			cs.position = spec[1]
			body.add_child(cs)
		body.set_meta("no_mantle", true)          # comptoir, tribune, cabines : on ne les escalade pas (Gégé sert derrière le bar, jamais dessus)
		n.add_child(body)
		_seat_on_slope(n, 70.0, Color(0.38, 0.58, 0.28))        # socle de la couleur de l'herbe : le stade se fond dans le pré
		root.add_child(n)
	return root


## Édifices détaillés (église, mairie, écoles, hôpital, distillerie) : un modèle `Landmarks` par POI portant `facility` et `rect`,
## posé sur l'emprise du bâtiment d'origine (omis du maillage des tuiles), avec une collision à la taille du volume principal.
func build_landmarks(pois: Array) -> Node3D:
	var root := Node3D.new()
	root.name = "Edifices"
	for p in pois:
		if str(p.get("prop", "")) == "carriere":
			var q := Node3D.new()
			q.name = "Carriere"
			q.position = Vector3(float(p.position[0]), height_at(float(p.position[0]), float(p.position[1])), float(p.position[1]))
			q.rotation.y = float(p.get("facing", 0.0))
			q.set_meta("poi", p)
			_add_carriere(q)
			root.add_child(q)
			continue
		var kind := str(p.get("facility", p.get("detail", "")))
		if kind == "" or not p.has("rect"):
			continue
		var at: Array = p.get("center", p.position)
		var x := float(at[0])
		var z := float(at[1])
		var w := float(p.rect[0])
		var d := float(p.rect[1])
		var m := Landmarks.build(kind, w, d, str(p.label))
		var n: Node3D = Node3D.new()
		n.name = "Edifice_" + str(p.id)
		# Posé au point le plus bas de l'emprise (le soubassement masque la pente) ; au plus haut pour un local à dalle (garage : le terrain ne perce pas le sol),
		# au niveau du terre-plein aplani pour l'hôpital.
		var gy := height_at(x, z)
		var f := float(p.get("facing", 0.0))
		var bas := Basis(Vector3.UP, f)
		for c: Vector2 in [Vector2(-w / 2, -d / 2), Vector2(w / 2, -d / 2), Vector2(w / 2, d / 2), Vector2(-w / 2, d / 2)]:
			var q: Vector3 = bas * Vector3(c.x, 0, c.y)
			gy = maxf(gy, height_at(x + q.x, z + q.z)) if kind == "garage" else minf(gy, height_at(x + q.x, z + q.z))
		if site_levels.has(str(p.id)):
			gy = float(site_levels[str(p.id)])
		n.position = Vector3(x, gy, z)
		n.rotation.y = f
		n.add_child(m.node)
		var body := StaticBody3D.new()
		body.name = "Collision"
		if m.has("colliders"):
			for col in m.colliders:
				var ccs := CollisionShape3D.new()
				var cbs := BoxShape3D.new()
				cbs.size = col[0]
				ccs.shape = cbs
				ccs.position = col[1]
				body.add_child(ccs)
		else:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			var sz: Vector3 = m.size
			bs.size = sz
			cs.shape = bs
			cs.position = Vector3(0, sz.y / 2.0, 0)
			body.add_child(cs)
		n.add_child(body)
		if kind == "garage":
			n.add_child(_threshold_ramp(n, d / 2.0, float(m.get("door_w", 3.6)) + 0.4))
		root.add_child(n)
	return root


## Carrière de pierres (prop `carriere`) : clôture orange sur le bord (sauf à la rampe), panneaux « DANGER », et au fond une pelleteuse,
## un camion-benne, un concasseur à tapis, des tas de gravier, des blocs et une cabane de chantier. Repère : +Z = vers la rampe.
func _add_carriere(root: Node3D) -> void:
	var poi: Dictionary = root.get_meta("poi", {})
	var R := float(poi.get("radius", 62.0))
	var basis := Basis(Vector3.UP, root.rotation.y)
	var fence := []
	var n := int(floor(TAU * (R + 2.0) / 3.0))
	for i in n:
		var a := TAU * float(i) / float(n)
		# Pas de clôture dans l'axe de la rampe (a = 0 : +Z local).
		if absf(wrapf(a, -PI, PI)) < 0.2:
			continue
		var lp := Vector3(sin(a) * (R + 2.0), 0, cos(a) * (R + 2.0))
		var wp := root.position + basis * lp
		var yaw := a + PI / 2.0
		fence.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(lp.x, height_at(wp.x, wp.z) - root.position.y, lp.z)))
	StreetFurniture._multimesh(root, "Cloture", PropKit.quarry_fence_cached(), fence)
	for a in [0.9, 2.2, 3.6, 5.1]:
		var lp := Vector3(sin(a) * (R + 3.0), 0, cos(a) * (R + 3.0))
		var wp := root.position + basis * lp
		var sign := PropKit.warning_sign().build()
		sign.position = Vector3(lp.x, height_at(wp.x, wp.z) - root.position.y, lp.z)
		sign.rotation.y = a + PI
		root.add_child(sign)
	var fond := {"exc": Vector3(-14, 0, -10), "cam": Vector3(12, 0, -6), "conc": Vector3(-3, 0, 14), "cab": Vector3(16, 0, 10)}
	var kits := {"exc": [PropKit.excavator(), 0.6], "cam": [PropKit.dump_truck(), -1.2], "conc": [PropKit.crusher(), 2.6], "cab": [PropKit.gate_hut(), 2.0]}
	for key in fond:
		var lp: Vector3 = fond[key]
		var wp := root.position + basis * lp
		var node: Node3D = (kits[key][0] as PropKit).build()
		node.position = Vector3(lp.x, height_at(wp.x, wp.z) - root.position.y, lp.z)
		node.rotation.y = float(kits[key][1])
		root.add_child(node)
	for i in 9:
		var a2 := float(i) * 2.4
		var lp2 := Vector3(cos(a2) * (6.0 + float(i) * 1.7), 0, sin(a2) * (6.0 + float(i) * 1.7))
		var wp2 := root.position + basis * lp2
		var b := PropKit.boulder(0.8 + 0.5 * float(i % 3)).build()
		b.position = Vector3(lp2.x, height_at(wp2.x, wp2.z) - root.position.y, lp2.z)
		b.rotation.y = a2
		root.add_child(b)
		var bsz := 0.8 + 0.5 * float(i % 3)
		_solid_box(b, Vector3(1.8, 1.8, 1.6) * bsz * 0.9, Vector3(0.2, 0.9, 0.0) * bsz)      # un rocher se contourne
	# Sol de roche : maillage de 5 m posé sur le relief creusé (gradins et fond), en gravier clair.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(material("gravier"))
	var step := 5.0
	var m := int(ceil((R + 6.0) / step))
	for gi in range(-m, m):
		for gj in range(-m, m):
			var c00 := Vector2(gi, gj) * step
			var c11 := Vector2(gi + 1, gj + 1) * step
			if (c00 + c11).length() / 2.0 > R + 3.0:
				continue
			var pts := []
			for q in [Vector2(gi, gj), Vector2(gi + 1, gj), Vector2(gi + 1, gj + 1), Vector2(gi, gj + 1)]:
				var lp := Vector3(q.x * step, 0, q.y * step)
				var wp := root.position + basis * lp
				pts.append(Vector3(lp.x, height_at(wp.x, wp.z) - root.position.y + 0.55, lp.z))
			for tri in [[0, 1, 2], [0, 2, 3]]:
				for idx in tri:
					st.set_normal(Vector3.UP)
					st.add_vertex(pts[idx])
	var rock := MeshInstance3D.new()
	rock.name = "SolRoche"
	rock.mesh = st.commit()
	rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rock)
	var label := Label3D.new()
	label.text = "CARRIÈRE — ENTRÉE INTERDITE"
	label.font_size = 56
	label.pixel_size = 0.012
	label.modulate = Color(1.0, 0.85, 0.2)
	label.outline_size = 8
	label.position = Vector3(0, 10.0, R * 0.9)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(label)


## Point du mur (contour `ring`) le plus proche de `at`, décalé de 7 cm vers l'extérieur, et cap de l'enseigne (+Z vers la rue) ; {} s'il n'y a pas de contour
## ou si le mur est à plus de `max_dist` m. Fonction pure (testée).
static func snap_to_wall(at: Vector2, ring: PackedVector2Array, max_dist: float) -> Dictionary:
	if ring.size() < 3:
		return {}
	var best := INF
	var bc := at
	var bn := Vector2.ZERO
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		if a.distance_to(b) < 0.5:
			continue
		var c := Geometry2D.get_closest_point_to_segment(at, a, b)
		var d := c.distance_to(at)
		if d < best:
			best = d
			bc = c
			var t := (b - a).normalized()
			bn = Vector2(-t.y, t.x)
			if Geometry2D.is_point_in_polygon(c + bn * 0.3, ring):
				bn = -bn
	if best > max_dist:
		return {}
	return {"pos": bc + bn * 0.07, "yaw": atan2(bn.x, bn.y), "dist": best}


## Lieux qui portent une enseigne : les commerces et le comité des fêtes (lieu associatif ouvert au public).
## Les lieux privés (maison, garage ou cave d'un personnage, cour, grange) n'en ont pas : on ne visse pas
## « Garage de Kévin » sur la porte de Kévin. Les objectifs de mission restent signalés par leur balise.
const SIGN_KINDS := ["shop", "mission_start"]


static func wants_sign(p: Dictionary) -> bool:
	return p.has("building") and p.has("facing") and not p.has("facility") and str(p.get("kind", "")) in SIGN_KINDS


## Enseignes des lieux fictifs (POI v2 portant `building` et `facing`) : enseigne de la famille du métier (ShopFronts, POI v19 `trade`),
## posée sur la façade côté rue, et objets du métier devant la porte. Seulement pour les lieux ouverts au public (`wants_sign`).
## `rings` / `roads` (facultatifs) : contours de bâtiments et chaussées [points, demi-largeur] : rien ne se pose sur la route ni dans un mur.
func build_signs(pois: Array, rings_by_id: Dictionary = {}, rings: Array = [], roads: Array = []) -> Node3D:
	var root := Node3D.new()
	root.name = "Enseignes"
	var ring_boxes: Array[Rect2] = []
	for ring: PackedVector2Array in rings:
		ring_boxes.append(StreetFurniture._box_of(ring, 0.0))
	var road_boxes: Array[Rect2] = []
	for r in roads:
		road_boxes.append(StreetFurniture._box_of(r[0], float(r[1])))
	for p in pois:
		if not wants_sign(p):
			continue
		# Un décor déplacé hors du mur (cuisine du méchoui, scène…) n'a plus de façade où accrocher son enseigne.
		if p.has("prop") and rings_by_id.has(str(p.building)):
			var ring: PackedVector2Array = rings_by_id[str(p.building)]
			var at := Vector2(float(p.position[0]), float(p.position[1]))
			var dmin := INF
			for i in ring.size():
				dmin = minf(dmin, Geometry2D.get_closest_point_to_segment(at, ring[i], ring[(i + 1) % ring.size()]).distance_to(at))
			if dmin > 0.8:
				continue
		var x := float(p.position[0])
		var z := float(p.position[1])
		var yaw := float(p.facing)
		# L'enseigne se colle au mur du bâtiment le plus proche : le point du POI n'est pas toujours sur la façade, le panneau flottait alors dans le vide.
		var snap := snap_to_wall(Vector2(x, z), rings_by_id.get(str(p.building), PackedVector2Array()), 30.0)
		if not snap.is_empty():
			x = (snap.pos as Vector2).x
			z = (snap.pos as Vector2).y
			yaw = float(snap.yaw)
		var fwd := Vector2(sin(yaw), cos(yaw))
		var side := Vector2(fwd.y, -fwd.x)
		# Profondeur de trottoir libre devant la façade : terrasse (1 m), objets plaqués (0,5 m) ou rien.
		var depth := 0.0
		if not snap.is_empty() and not p.has("prop"):
			var near := Rect2(x - 6.0, z - 6.0, 12.0, 12.0)
			var rn := []
			for i in ring_boxes.size():
				if ring_boxes[i].intersects(near):
					rn.append(rings[i])
			var dn := []
			for i in road_boxes.size():
				if road_boxes[i].intersects(near):
					dn.append(roads[i])
			for d in [1.0, 0.5]:
				var q: Vector2 = Vector2(x, z) + fwd * float(d)
				if not StreetFurniture.blocked(q, side, 1.2, rn, dn) and not StreetFurniture.blocked(Vector2(x, z) + fwd * 0.35, side, 1.2, rn, dn):
					depth = d
					break
		var ground := height_at(x + fwd.x * 0.5, z + fwd.y * 0.5)
		if not snap.is_empty():
			ground = maxf(ground, height_at(x, z))
		var sign := ShopFronts.build(p, _hash_int(str(p.id)), depth)
		sign.position = Vector3(x, ground, z)
		sign.rotation.y = yaw
		root.add_child(sign)
	return root


static func _hash_int(s: String) -> int:
	return absi(hash(s))


## Blockout des lieux de mission (POI v3 portant `step`) : balise lumineuse, libellé,
## et accessoire simple (`prop`). Aplats toon, aucun asset externe.
const STEP_COLOR := {"crates": Color(0.95, 0.75, 0.2), "vehicle": Color(0.3, 0.6, 0.9), "checkpoint": Color(0.85, 0.25, 0.2), "fair": Color(0.4, 0.75, 0.35),
	"parts": Color(0.95, 0.75, 0.2), "assembly": Color(0.7, 0.5, 0.9), "test_drive": Color(0.3, 0.6, 0.9), "meet": Color(0.95, 0.5, 0.7), "drag": Color(0.85, 0.25, 0.2),
	"stage": Color(0.3, 0.8, 0.95), "rival": Color(0.9, 0.3, 0.6), "setup": Color(0.95, 0.75, 0.2),
	"fire": Color(0.95, 0.5, 0.15), "gather": Color(0.95, 0.75, 0.2), "bonfire": Color(0.9, 0.25, 0.2),
	"pen": Color(0.45, 0.8, 0.4), "herd": Color(0.95, 0.95, 0.9), "shop": Color(0.95, 0.35, 0.3),
	"start": Color(0.85, 0.7, 0.2), "home": Color(0.3, 0.7, 0.9), "wc": Color(0.3, 0.75, 0.45)}


func _toon(color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/toon.gdshader")
	m.set_shader_parameter("couleur", color)
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot_y: float = 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _toon(color)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation.y = rot_y
	parent.add_child(mi)
	return mi


## Collision pleine (boîte) posée sur un décor : couche 1, comme les murs (les piétons et les véhicules la heurtent).
func _solid_box(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "Solide"
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.position = pos
	body.add_child(cs)
	parent.add_child(body)


func _add_prop(root: Node3D, prop: String) -> void:
	match prop:
		"van":
			_box(root, Vector3(2.0, 1.5, 4.6), Vector3(0, 1.0, 0), Color(0.93, 0.9, 0.82))
			_box(root, Vector3(1.9, 0.9, 1.5), Vector3(0, 1.0, -1.7), Color(0.55, 0.7, 0.85))
			for sx in [-1.0, 1.0]:
				for sz in [-1.4, 1.5]:
					var w := CylinderMesh.new()
					w.top_radius = 0.38; w.bottom_radius = 0.38; w.height = 0.3
					w.material = _toon(Color(0.15, 0.13, 0.12))
					var wi := MeshInstance3D.new()
					wi.mesh = w
					wi.rotation.z = PI / 2.0
					wi.position = Vector3(sx * 1.0, 0.38, sz)
					root.add_child(wi)
		"barrier":
			# Barrage de gendarmerie : deux plots rayés et une barre en travers de la route.
			for sx in [-3.0, 3.0]:
				_box(root, Vector3(0.3, 1.1, 0.3), Vector3(sx, 0.55, 0), Color(0.95, 0.95, 0.95))
				_box(root, Vector3(0.32, 0.3, 0.32), Vector3(sx, 0.9, 0), Color(0.85, 0.2, 0.18))
			# Une seule lisse rouge et blanche, articulée sur le plot de gauche : elle se lève en basculant de ce côté (comme une vraie barrière),
			# tous les tronçons restent solidaires (avant, la barre rouge montait et les morceaux blancs restaient en bas).
			var arm := Node3D.new()
			arm.name = "Barre"
			arm.position = Vector3(-2.85, 1.0, 0)
			for i in 6:
				_box(arm, Vector3(0.95, 0.25, 0.12), Vector3(0.475 + float(i) * 0.95, 0, 0), Color(0.85, 0.2, 0.18) if i % 2 == 0 else Color(0.97, 0.97, 0.97))
			root.add_child(arm)
			# Collision réelle : la camionnette doit s'arrêter (ou casser des bouteilles).
			var body := StaticBody3D.new()
			body.name = "Collision"
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(6.4, 1.4, 0.5)
			shape.shape = box
			shape.position.y = 0.7
			body.add_child(shape)
			root.add_child(body)
		"stand":
			# Stand de foire : comptoir, quatre poteaux, toit rayé.
			_box(root, Vector3(3.6, 1.0, 1.2), Vector3(0, 0.5, 0), Color(0.62, 0.42, 0.28))
			_solid_box(root, Vector3(3.6, 1.0, 1.2), Vector3(0, 0.5, 0))      # le comptoir se contourne, il ne se traverse pas
			for sx in [-1.7, 1.7]:
				_box(root, Vector3(0.12, 2.6, 0.12), Vector3(sx, 1.3, -0.5), Color(0.38, 0.26, 0.18))
				_box(root, Vector3(0.12, 2.6, 0.12), Vector3(sx, 1.3, 0.5), Color(0.38, 0.26, 0.18))
			for i in 6:
				_box(root, Vector3(0.62, 0.1, 1.5), Vector3(-1.55 + i * 0.62, 2.65, 0), Color(0.85, 0.22, 0.2) if i % 2 == 0 else Color(0.97, 0.95, 0.88))
		"fete":
			# Cuisine du méchoui : brasero, deux mâts à guirlande de fanions, tonneaux et bottes de paille.
			root.add_child(PropKit.brazier().build())
			for sx in [-4.0, 4.0]:
				_box(root, Vector3(0.14, 3.4, 0.14), Vector3(sx, 1.7, 0), Color(0.4, 0.28, 0.2))
			var flags := PropKit.bunting(8.0).build()
			flags.position = Vector3(-4.0, 3.2, 0)
			root.add_child(flags)
			for spec in [[PropKit.barrel(), Vector3(-3.2, 0, -1.4), 0.0], [PropKit.barrel(), Vector3(-2.4, 0, -1.9), 0.6], [PropKit.hay_bale(), Vector3(3.4, 0, -1.6), 0.4], [PropKit.hay_bale(), Vector3(4.6, 0, -1.2), -0.3]]:
				var n: Node3D = spec[0].build()
				n.position = spec[1]
				n.rotation.y = spec[2]
				root.add_child(n)
		"pyre":
			root.add_child(PropKit.pyre().build())
		"pen":
			# La clôture épouse la pente : hauteur du sol relevée à chaque poteau (repère local du prop), collisions par tronçon inclinés.
			var pen_xf := Transform3D(Basis(Vector3.UP, root.rotation.y), root.position)
			var pen_y0 := root.position.y
			var pen_ground := func(lx: float, lz: float) -> float:
				var wp := pen_xf * Vector3(lx, 0, lz)
				return height_at(wp.x, wp.z) - pen_y0
			root.add_child(PropKit.pen(6.0, pen_ground).build())
			var fb := StaticBody3D.new()        # la clôture arrête aussi le joueur (l'entrée de 4,4 m reste libre)
			fb.name = "Collision"
			for rl in PropKit.pen_rails(6.0):
				var seg: Array = PropKit.pen_rail(rl[0], rl[1], pen_ground, 0.0)[0]
				var fs := CollisionShape3D.new()
				var fx := BoxShape3D.new()
				fx.size = Vector3(seg[0].x + 0.3, 1.2, 0.3)
				fs.shape = fx
				fs.position = seg[1] + Vector3(0, 0.6, 0)
				fs.basis = Basis.from_euler(seg[2])
				fb.add_child(fs)
			root.add_child(fb)
		"pressoir":
			root.add_child(PropKit.cider_press().build())
			var flags2 := PropKit.bunting(5.0).build()
			flags2.position = Vector3(-0.9, 3.0, -0.5)
			root.add_child(flags2)
		"wc":
			root.add_child(PropKit.wc_cabin().build())
		"supermarket":
			root.add_child(Supermarket.build(true, Supermarket.lift_for(height_at, root.position, root.rotation.y)))
		"strip":
			_add_strip(root)
		"stage":
			# Scène de sono : estrade, deux enceintes (HP_G, HP_D, qui pulsent au rythme), table de mixage, guirlande.
			_box(root, Vector3(7.0, 0.4, 3.6), Vector3(0, 0.2, 0), Color(0.5, 0.36, 0.26))
			for sx in [-1, 1]:
				var hp := _box(root, Vector3(1.2, 2.0, 1.1), Vector3(sx * 2.7, 1.4, -0.4), Color(0.14, 0.13, 0.16))
				hp.name = "HP_G" if sx < 0 else "HP_D"
				_box(hp, Vector3(0.7, 0.7, 0.05), Vector3(0, 0.35, 0.56), Color(0.9, 0.85, 0.7))
				_box(hp, Vector3(0.4, 0.4, 0.05), Vector3(0, -0.45, 0.56), Color(0.9, 0.85, 0.7))
			_box(root, Vector3(1.8, 0.9, 0.8), Vector3(0, 0.85, 0.4), Color(0.85, 0.25, 0.3))
			_box(root, Vector3(1.4, 0.06, 0.5), Vector3(0, 1.33, 0.4), Color(0.2, 0.9, 0.9)).name = "Pupitre"
			# Une marche devant l'estrade et de vraies collisions : on monte sur la scène (marches ≤ 35 cm), on ne la traverse plus.
			_box(root, Vector3(3.2, 0.2, 0.6), Vector3(0, 0.1, 2.1), Color(0.45, 0.32, 0.23))
			var sbody := StaticBody3D.new()
			sbody.name = "Collision"
			for cs in [[Vector3(7.0, 0.4, 3.6), Vector3(0, 0.2, 0)], [Vector3(3.2, 0.2, 0.6), Vector3(0, 0.1, 2.1)],
					[Vector3(1.2, 2.0, 1.1), Vector3(-2.7, 1.4, -0.4)], [Vector3(1.2, 2.0, 1.1), Vector3(2.7, 1.4, -0.4)], [Vector3(1.8, 0.9, 0.8), Vector3(0, 0.85, 0.4)]]:
				var shp := CollisionShape3D.new()
				var bx := BoxShape3D.new()
				bx.size = cs[0]
				shp.shape = bx
				shp.position = cs[1]
				sbody.add_child(shp)
			root.add_child(sbody)
			for i in 7:
				_box(root, Vector3(0.3, 0.3, 0.3), Vector3(-3.0 + i, 3.2, -0.6), [Color(0.95, 0.75, 0.2), Color(0.85, 0.25, 0.2), Color(0.3, 0.7, 0.9)][i % 3])
		"junkyard":
			# Casse automobile : piles de carcasses empilées (rouille, vitres crevées), un cube de ferraille, tours de pneus, bidons, une grue à aimant,
			# un portail de tôle et l'enseigne. Les piles sont pleines (on se cache derrière : le gardien ne voit pas à travers).
			var rust: Array = [Color(0.5, 0.28, 0.18), Color(0.42, 0.44, 0.47), Color(0.52, 0.46, 0.3), Color(0.38, 0.2, 0.16), Color(0.55, 0.55, 0.52)]
			var stacks: Array = [[Vector3(-3.6, 0, 0.8), 0.35, 3], [Vector3(3.0, 0, 1.6), -0.6, 2], [Vector3(-1.0, 0, -3.8), 1.2, 3], [Vector3(4.4, 0, -2.8), 2.0, 2]]
			for si in stacks.size():
				var spec: Array = stacks[si]
				var base: Vector3 = spec[0]
				for lv in int(spec[2]):
					var car := PropKit.traffic_car(rust[(si + lv) % rust.size()], (si + lv) % 3).build()
					car.position = base + Vector3(0.15 * float(lv), 0.02 + 1.12 * float(lv), 0.0)
					car.rotation = Vector3(0.04 * float(lv), float(spec[1]) + 0.35 * float(lv), 0.06 * float(lv % 2) - 0.03)
					root.add_child(car)
				_solid_box(root, Vector3(2.4, 1.1 * float(spec[2]) + 0.4, 4.6), base + Vector3(0, 0.55 * float(spec[2]), 0))
			_box(root, Vector3(1.5, 1.2, 1.7), Vector3(0.8, 0.6, 0.2), Color(0.4, 0.4, 0.42), 0.4)           # cube de ferraille (voiture compactée)
			_solid_box(root, Vector3(1.6, 1.3, 1.8), Vector3(0.8, 0.65, 0.2))
			for tw in [[Vector3(5.6, 0, 0.6), 5], [Vector3(6.4, 0, 0.2), 4], [Vector3(-5.8, 0, -1.4), 6]]:
				for k in int(tw[1]):
					var tire := CylinderMesh.new()
					tire.top_radius = 0.46
					tire.bottom_radius = 0.46
					tire.height = 0.3
					tire.material = _toon(Color(0.12, 0.11, 0.1))
					var ti := MeshInstance3D.new()
					ti.mesh = tire
					ti.position = (tw[0] as Vector3) + Vector3(0.04 * float(k % 2), 0.16 + 0.31 * float(k), 0.03 * float(k % 3))
					root.add_child(ti)
				_solid_box(root, Vector3(1.0, 0.31 * float(tw[1]), 1.0), (tw[0] as Vector3) + Vector3(0, 0.155 * float(tw[1]), 0))
			for dr in [Vector3(-2.0, 0, 3.6), Vector3(-1.2, 0, 3.9), Vector3(2.4, 0, -1.2)]:        # bidons d'huile
				var drum := CylinderMesh.new()
				drum.top_radius = 0.3
				drum.bottom_radius = 0.3
				drum.height = 0.9
				drum.material = _toon(Color(0.2, 0.35, 0.6) if dr.x < 0.0 else Color(0.7, 0.25, 0.15))
				var di := MeshInstance3D.new()
				di.mesh = drum
				di.position = dr + Vector3(0, 0.45, 0)
				root.add_child(di)
			# Grue à aimant : mât, flèche, câble et disque.
			_box(root, Vector3(0.35, 6.2, 0.35), Vector3(6.4, 3.1, -4.6), Color(0.8, 0.6, 0.15))
			_box(root, Vector3(7.0, 0.35, 0.35), Vector3(3.4, 6.1, -4.6), Color(0.8, 0.6, 0.15))
			_box(root, Vector3(0.05, 3.6, 0.05), Vector3(1.0, 4.3, -4.6), Color(0.15, 0.15, 0.15))
			var mag := CylinderMesh.new()
			mag.top_radius = 0.7
			mag.bottom_radius = 0.7
			mag.height = 0.3
			mag.material = _toon(Color(0.25, 0.25, 0.28))
			var mgi := MeshInstance3D.new()
			mgi.mesh = mag
			mgi.position = Vector3(1.0, 2.4, -4.6)
			root.add_child(mgi)
			_solid_box(root, Vector3(0.5, 6.2, 0.5), Vector3(6.4, 3.1, -4.6))
			# Portail de tôle ondulée et enseigne à l'entrée.
			for sx in [-3.2, -1.6, 1.6, 3.2]:
				_box(root, Vector3(1.5, 2.0, 0.12), Vector3(sx, 1.0, 4.6), Color(0.55, 0.42, 0.3) if int(sx * 10.0) % 2 == 0 else Color(0.45, 0.4, 0.38))
			_box(root, Vector3(3.0, 0.6, 0.12), Vector3(0, 2.7, 4.6), Color(0.75, 0.7, 0.55))
			var sign_l := Label3D.new()
			sign_l.text = "CASSE AUTO DUGENOU"
			sign_l.font_size = 40
			sign_l.pixel_size = 0.0055
			sign_l.outline_size = 0
			sign_l.modulate = Color(0.15, 0.12, 0.1)
			sign_l.position = Vector3(0, 2.7, 4.68)
			sign_l.double_sided = true
			root.add_child(sign_l)
		"garage":
			# Pile de pneus et caisse à outils devant le garage de Kévin.
			for k in 3:
				var tire := CylinderMesh.new()
				tire.top_radius = 0.42
				tire.bottom_radius = 0.42
				tire.height = 0.28
				tire.material = _toon(Color(0.12, 0.11, 0.1))
				var ti := MeshInstance3D.new()
				ti.mesh = tire
				ti.position = Vector3(2.4, 0.14 + k * 0.3, 1.0)
				root.add_child(ti)
			_box(root, Vector3(0.9, 0.6, 0.5), Vector3(3.5, 0.3, 1.4), Color(0.75, 0.2, 0.18))
		"catapult":
			# Catapulte de la Saint-Camembert : châssis fixe + bras mobile (« Bras », piloté par la mission 9) ; collision pleine.
			root.add_child(PropKit.catapult().build())
			var arm := PropKit.catapult_arm().build()
			arm.name = "Bras"
			arm.position = PropKit.CATAPULT_PIVOT
			arm.rotation.x = deg_to_rad(-30.0)
			root.add_child(arm)
			var kbody := StaticBody3D.new()
			kbody.name = "Collision"
			var kshape := CollisionShape3D.new()
			var kbox := BoxShape3D.new()
			kbox.size = Vector3(2.8, 1.4, 4.6)
			kshape.shape = kbox
			kshape.position.y = 0.7
			kbody.add_child(kshape)
			root.add_child(kbody)
		"coop":
			var coop := PropKit.coop().build()
			coop.position = Vector3(2.8, 0, 0.3)   # sur le côté de la façade : le point d'enlèvement des caisses reste dégagé
			root.add_child(coop)
			var cbody := StaticBody3D.new()
			cbody.name = "Collision"
			var cshape := CollisionShape3D.new()
			var cbox := BoxShape3D.new()
			cbox.size = Vector3(1.7, 1.9, 1.4)
			cshape.shape = cbox
			cshape.position = Vector3(2.8, 0.95, 1.2)
			cbody.add_child(cshape)
			root.add_child(cbody)
		"rail":
			_add_rail(root)
		"pond":
			var pond := PropKit.goose_pond().build()
			root.add_child(pond)
			var pond_water := water_disc(7.5)
			pond_water.position.y = 0.08
			root.add_child(pond_water)
			root.position.y += WATER_DEPTH - 0.05          # le lit de l'étang est creusé de WATER_DEPTH : le disque d'eau affleure au niveau voulu
		"gare":
			_add_gare(root)
		"fumier":
			var heap := SphereMesh.new()
			heap.radius = 1.6; heap.height = 1.8; heap.radial_segments = 8; heap.rings = 4
			heap.material = _toon(Color(0.4, 0.3, 0.18))
			var hi := MeshInstance3D.new()
			hi.mesh = heap
			hi.position.y = 0.2
			root.add_child(hi)


## Tracé de la voie ferrée d'un POI `rail` (points x, z de la queue à la tête), vide s'il n'y en a pas (voie droite d'après `length` et `facing`).
static func rail_track(poi: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poi.get("track", []):
		out.append(Vector2(float(p[0]), float(p[1])))
	return out


## Voie ferrée de la mission 08 : traverses, rails et ballast tous les mètres sur toute la longueur du POI (cap de la voie = +Z local),
## posés sur le relief ; croix de Saint-André au passage à niveau et maisonnette du garde-barrière.
func _add_rail(root: Node3D) -> void:
	var poi: Dictionary = root.get_meta("poi", {})
	var length := float(poi.get("length", 360.0))
	var basis := Basis(Vector3.UP, root.rotation.y)
	var xfs := []
	var track := rail_track(poi)
	if track.size() >= 2:
		# Voie courbe : une traverse par mètre le long du tracé, posée sur le relief et tournée dans le sens de la voie (repère local du POI).
		var inv := Transform3D(basis, root.position).affine_inverse()
		var total := 0.0
		for i in range(track.size() - 1):
			total += track[i].distance_to(track[i + 1])
		var s := 0.0
		while s <= total:
			var sm := AmbientLife.sample(track, s)
			var p: Vector2 = sm[0]
			var dir: Vector2 = sm[1]
			var y0 := height_at(p.x - dir.x, p.y - dir.y)
			var y1 := height_at(p.x + dir.x, p.y + dir.y)
			var ym := height_at(p.x, p.y)
			var world := Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)) * Basis.from_euler(Vector3(-atan2(y1 - y0, 2.0), 0, 0)), Vector3(p.x, ym + 0.02, p.y))
			xfs.append(inv * world)
			s += 1.0
	else:
		var z := -length / 2.0
		while z <= length / 2.0:
			var w0 := root.position + basis * Vector3(0, 0, z - 1.0)
			var w1 := root.position + basis * Vector3(0, 0, z + 1.0)
			var wm := root.position + basis * Vector3(0, 0, z)
			var y0 := height_at(w0.x, w0.z)
			var y1 := height_at(w1.x, w1.z)
			var ym := height_at(wm.x, wm.z)
			var pitch := -atan2(y1 - y0, 2.0)
			xfs.append(Transform3D(Basis.from_euler(Vector3(pitch, 0, 0)), Vector3(0, ym - root.position.y + 0.02, z)))
			z += 1.0
	StreetFurniture._multimesh(root, "Voie", StreetFurniture.kit("rail_tie"), xfs)
	root.add_child(PropKit.crossing_signs().build())
	var hut := PropKit.gate_hut().build()
	hut.position = Vector3(16.0, 0.0, -3.0)
	hut.rotation.y = -PI / 2.0
	root.add_child(hut)


## Gare du Pays de Frouch (POI `gare_pays_frouch`, prop `gare`) : quai, auvent, bâtiment des voyageurs avec horloge et enseigne, mobilier du quai
## (bancs, lampadaires, panneaux), chemin de gravier jusqu'à la route. Repère du POI : +Z le long de la voie ; `side` (+1 / -1) donne le côté.
func _add_gare(root: Node3D) -> void:
	var poi: Dictionary = root.get_meta("poi", {})
	var side := float(poi.get("side", 1))
	var gare := Node3D.new()
	gare.name = "Gare"
	if side < 0.0:
		gare.rotation.y = PI                    # le bâtiment passe de l'autre côté de la voie
	root.add_child(gare)
	var gy := height_at(root.position.x, root.position.z)
	gare.position.y = 0.0
	gare.add_child(PropKit.station_platform().build())
	gare.add_child(PropKit.station_canopy().build())
	gare.add_child(PropKit.station_building().build())
	# Enseignes (face quai et face parvis) et numéro de quai.
	for spec in [[Vector3(10.0, 5.6, 0.0), -PI / 2.0, "GARE DU PAYS DE FROUCH"], [Vector3(19.1, 5.6, 0.0), PI / 2.0, "GARE DU PAYS DE FROUCH"]]:
		var board := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.9, 7.0)
		bm.material = _toon(Color(0.16, 0.3, 0.45))
		board.mesh = bm
		board.position = spec[0] - Vector3(0.0 if spec[1] < 0.0 else 0.0, 0, 0)
		gare.add_child(board)
		var label := Label3D.new()
		label.text = spec[2]
		label.font_size = 64
		label.pixel_size = 0.0095
		label.modulate = Color(0.98, 0.96, 0.88)
		label.outline_size = 0
		label.double_sided = false
		label.position = spec[0] + Vector3(-0.08 if spec[1] < 0.0 else 0.08, 0.0, 0.0)
		label.rotation.y = spec[1]
		gare.add_child(label)
	var quai := Label3D.new()
	quai.text = "QUAI 1"
	quai.font_size = 56
	quai.pixel_size = 0.008
	quai.modulate = Color(1.0, 0.95, 0.6)
	quai.position = Vector3(6.0, 3.0, -24.0)
	quai.rotation.y = -PI / 2.0
	gare.add_child(quai)
	# Mobilier de quai : bancs contre la façade, lampadaires au bord de l'auvent.
	for z in [-14.0, 0.0, 14.0]:
		var bench := PropKit.bench().build()
		bench.position = Vector3(9.4, QUAI_H_VISUAL, z)
		bench.rotation.y = -PI / 2.0 + PI
		gare.add_child(bench)
	for z in [-30.0, -10.0, 10.0, 30.0]:
		var lamp := PropKit.lamp().build()
		lamp.position = Vector3(3.2, QUAI_H_VISUAL, z)
		lamp.rotation.y = -PI / 2.0
		gare.add_child(lamp)
	# Collisions : quai (marchable par les rampes), bâtiment.
	var body := StaticBody3D.new()
	body.name = "Collision"
	var shapes := [
		[Vector3(4.2, 0.8, 80.0), Vector3(4.3, 0.4, 0.0), 0.0],
		[Vector3(4.2, 0.15, 4.2), Vector3(4.3, 0.4, 42.0), -0.2],
		[Vector3(4.2, 0.15, 4.2), Vector3(4.3, 0.4, -42.0), 0.2],
		[Vector3(9.0, 6.5, 24.0), Vector3(14.5, 3.25, 0.0), 0.0],
	]
	for sp in shapes:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sp[0]
		cs.shape = bs
		cs.position = sp[1]
		cs.rotation.x = sp[2]
		body.add_child(cs)
	gare.add_child(body)
	# Chemin d'accès : dalles de gravier posées sur le relief du parvis à la route (points du POI en coordonnées monde).
	var path: Array = poi.get("path", [])
	if path.size() >= 2:
		var xfs := []
		for i in path.size() - 1:
			var a := Vector2(float(path[i][0]), float(path[i][1]))
			var b := Vector2(float(path[i + 1][0]), float(path[i + 1][1]))
			var n := maxi(int(ceil(a.distance_to(b) / 3.0)), 1)
			var yaw := atan2(b.x - a.x, b.y - a.y)
			for k in n:
				var q := a.lerp(b, (float(k) + 0.5) / float(n))
				var q0 := a.lerp(b, float(k) / float(n))
				var q1 := a.lerp(b, float(k + 1) / float(n))
				var pitch := -atan2(height_at(q1.x, q1.y) - height_at(q0.x, q0.y), q0.distance_to(q1))
				var local := Vector3(q.x - root.position.x, height_at(q.x, q.y) - root.position.y, q.y - root.position.z)
				local = Basis(Vector3.UP, -root.rotation.y) * local
				xfs.append(Transform3D(Basis(Vector3.UP, yaw - root.rotation.y) * Basis.from_euler(Vector3(pitch, 0, 0)), local))
		StreetFurniture._multimesh(root, "CheminGare", StreetFurniture.kit("path_tile"), xfs)


const QUAI_H_VISUAL := 0.8


## Piste de drag : bitume de 14 m de large sur 400 m (axe +Z local), bandes latérales, lignes de
## départ et d'arrivée en damier. Le dessus s'aligne sur le point le plus haut du terrain (≤ 0,5 m d'écart).
func _add_strip(root: Node3D) -> void:
	var length := 400.0
	var width := 14.0
	var h0 := root.position.y
	var top := h0
	var f := root.rotation.y
	for k in range(0, 21):
		var d := length * k / 20.0
		var x := root.position.x + sin(f) * d
		var z := root.position.z + cos(f) * d
		top = maxf(top, height_at(x, z))
	var thick := 1.0
	var cy := (top - h0) + 0.08 - thick * 0.5
	var asphalt := _box(root, Vector3(width, thick, length), Vector3(0, cy, length * 0.5), Color(0.3, 0.3, 0.34))
	asphalt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	body.name = "Collision"
	var shape := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(width, thick, length)
	shape.shape = bx
	shape.position = Vector3(0, cy, length * 0.5)
	body.add_child(shape)
	root.add_child(body)
	var y := cy + thick * 0.5 + 0.02
	for sx in [-width * 0.5 + 0.3, width * 0.5 - 0.3]:
		_box(root, Vector3(0.25, 0.04, length), Vector3(sx, y, length * 0.5), Color(0.95, 0.95, 0.92))
	for z in [0.0, length]:
		for i in 7:
			for j in 2:
				var c := Color(0.97, 0.97, 0.95) if (i + j) % 2 == 0 else Color(0.1, 0.1, 0.1)
				_box(root, Vector3(width / 7.0, 0.05, 0.8), Vector3(-width * 0.5 + (i + 0.5) * width / 7.0, y + 0.01, z + (j - 0.5) * 0.8), c)


## Décors posés au sol d'un seul point : rayon de leur emprise (m). Sur une pente l'amont serait enterré : on les soulève (voir `_seat_on_slope`).
const LIFT_PROPS := {"fete": 13.0, "stage": 4.5, "catapult": 4.0, "pyre": 3.0, "pressoir": 2.5, "wc": 1.8, "stand": 3.0}


## Soulève `n` à la plus haute altitude du terrain sous son emprise (rayon `radius`) et lui donne un socle de terre pour combler le vide en aval.
func _seat_on_slope(n: Node3D, radius: float, color := Color(0.55, 0.47, 0.34)) -> void:
	var hc := height_at(n.position.x, n.position.z)
	var hmax := hc
	var hmin := hc
	for i in 12:
		var a := TAU * float(i) / 12.0
		for r in [0.5, 1.0]:
			var h := height_at(n.position.x + cos(a) * radius * r, n.position.z + sin(a) * radius * r)
			hmax = maxf(hmax, h)
			hmin = minf(hmin, h)
	var lift := hmax - hc
	if lift < 0.03:
		return
	# Les flancs (20°) débordent bien au-delà du rayon échantillonné : leur pied doit descendre sous le terrain partout sur l'emprise,
	# sinon le bord aval du socle flotte au-dessus de la pente. On reprend le point le plus bas sur toute l'emprise, jusqu'à stabilité.
	var depth := (hmax - hmin) + 0.5
	var bas := Basis(Vector3.UP, n.rotation.y)
	for it in 4:
		var hb := radius * 0.9 + depth / tan(deg_to_rad(20.0))
		for gx in range(-4, 5):
			for gz in range(-4, 5):
				var w: Vector3 = bas * Vector3(hb * gx / 4.0, 0.0, hb * gz / 4.0)
				hmin = minf(hmin, height_at(n.position.x + w.x, n.position.z + w.z))
		var nd := (hmax - hmin) + 0.5
		if nd <= depth + 0.05:
			break
		depth = nd
	n.position.y += lift
	n.set_meta("lift", lift)
	n.set_meta("plinth", Vector2(radius * 0.9, depth))       # demi-côté du sommet, profondeur : pour poser les PNJ dessus
	n.add_child(make_plinth(radius * 0.9, depth, _toon(color)))


## Hauteur du dessus d'un socle de lieu de mission en (x, z), ou -INF hors des socles (sommet plat, flancs à 20°).
static func plinth_surface(places: Node, x: float, z: float) -> float:
	var best := -INF
	if places == null:
		return best
	for n in places.get_children():
		if not (n is Node3D) or not n.has_meta("plinth"):
			continue
		var pl: Vector2 = n.get_meta("plinth")
		var loc: Vector3 = (n as Node3D).transform.affine_inverse() * Vector3(x, (n as Node3D).position.y, z)
		var d := maxf(absf(loc.x), absf(loc.z))
		var hb := pl.x + pl.y / tan(deg_to_rad(20.0))
		if d >= hb:
			continue
		var top: float = (n as Node3D).position.y + 0.02
		best = maxf(best, top if d <= pl.x else top - (d - pl.x) * tan(deg_to_rad(20.0)))
	return best


## Socle de terre solide en tronc de pyramide (pentes à ~20° : on y monte à pied, et les compagnons IA ne s'y coincent plus ; à 30° ils se calaient contre le flanc). Sommet à y = 0.02, il plonge de `depth` m.
## (ni cylindre ni boîte : les faisceaux de lieux sont des cylindres que le système de focus masque)
static func make_plinth(half_top: float, depth: float, mat: Material) -> Node3D:
	var hb := half_top + depth / tan(deg_to_rad(20.0))
	var top := 0.02
	var bot := top - depth
	var c := [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var q := func(a: Vector3, b: Vector3, cc: Vector3, d: Vector3):
		for v in [a, b, cc, a, cc, d]:
			st.add_vertex(v)
	var t: Array = c.map(func(v): return Vector3(v.x * half_top, top, v.z * half_top))
	var u: Array = c.map(func(v): return Vector3(v.x * hb, bot, v.z * hb))
	q.call(t[0], t[1], t[2], t[3])
	for i in 4:
		var j := (i + 1) % 4
		q.call(t[i], u[i], u[j], t[j])
	st.generate_normals()
	st.set_material(mat)
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "Socle"
	mi.mesh = mesh
	var body := StaticBody3D.new()
	body.name = "Collision"
	var cs := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = PackedVector3Array(t + u)
	cs.shape = shape
	body.add_child(cs)
	mi.add_child(body)
	return mi


## Identifiants des POI cités par les données de la mission (`{"poi": id, …}` à n'importe quelle profondeur de missions/<id>.json).
static func mission_pois(mission_id: String) -> Dictionary:
	var out := {}
	if mission_id == "":
		return out
	var path := "res://assets/missions/%s.json" % mission_id
	if not FileAccess.file_exists(path):
		return out
	var stack: Array = [JSON.parse_string(FileAccess.get_file_as_string(path))]
	while not stack.is_empty():
		var v = stack.pop_back()
		if v is Dictionary:
			if v.has("poi") and v.poi is String:
				out[v.poi] = true
			stack.append_array(v.values())
		elif v is Array:
			stack.append_array(v)
	return out


func build_mission_markers(pois: Array, mission_id := "") -> Node3D:
	var root := Node3D.new()
	root.name = "LieuxDeMission"
	var used := mission_pois(mission_id)
	for p in pois:
		if not p.has("step"):
			continue
		# Seuls les lieux de la mission active sont affichés (les lieux de l'autre n'ont pas de sens ici) : ceux que le POI attribue à la mission,
		# et ceux où se passent ses étapes (les missions bonus reprennent le supermarché, le garage, la mare… : sans cela elles se jouaient dans un pré vide).
		if mission_id != "" and not (mission_id in p.get("missions", [])) and not used.has(str(p.id)):
			continue
		var x := float(p.position[0])
		var z := float(p.position[1])
		var n := Node3D.new()
		n.name = "Lieu_" + str(p.id)
		n.position = Vector3(x, height_at(x, z), z)
		n.rotation.y = float(p.get("facing", 0.0))
		if p.has("prop") and p.prop != "van" and p.prop != "car":
			n.set_meta("poi", p)
			_add_prop(n, p.prop)   # camionnette et voiture sont de vrais véhicules, pas des accessoires
			if LIFT_PROPS.has(str(p.prop)):
				_seat_on_slope(n, float(LIFT_PROPS[str(p.prop)]))
		var color: Color = STEP_COLOR.get(p.step, Color.WHITE)
		# Balise : cylindre translucide visible de loin.
		var beam := CylinderMesh.new()
		beam.top_radius = 0.8; beam.bottom_radius = 0.8; beam.height = 80.0; beam.radial_segments = 12
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.albedo_color = Color(color, PoiBeacon.BAND_ALPHA)
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.material = bm
		var bi := MeshInstance3D.new()
		bi.mesh = beam
		bi.position.y = 40.0
		bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		PoiBeacon.style(bi)          # bande translucide, visible à 100 m seulement, jamais en cinématique
		n.add_child(bi)
		var label := Label3D.new()
		label.text = str(p.label)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.add_to_group("etiquettes")
		label.set_meta("prio", 1)       # un lieu de mission passe avant les noms de passants
		label.fixed_size = true                 # taille constante à l'écran : lisible de loin
		label.font_size = 48
		label.pixel_size = 0.0007
		label.outline_size = 16
		label.modulate = color.lightened(0.5)
		label.outline_modulate = Color(0.12, 0.09, 0.08)
		label.no_depth_test = true
		label.position.y = 8.0
		label.visible = false          # pas de libellé en l'air : seule la bande se voit (le nom est sur la boussole et la carte)
		n.add_child(label)
		root.add_child(n)
	return root


## Construit toute la ville listée dans le manifeste. Renvoie le nœud racine.
## Profilage du chargement : `FROUCH_PROFIL=1` imprime la durée de chaque phase (aucun effet sinon).
static var _prof_t := 0


static func prof(label: String) -> void:
	if not OS.has_environment("FROUCH_PROFIL"):
		return
	var now := Time.get_ticks_msec()
	if _prof_t != 0:
		print("[profil] %6d ms  %s" % [now - _prof_t, label])
	_prof_t = now


# --- Abords des équipements publics : terre-plein aplani, parking goudronné, route d'accès raccordée au réseau ------------------------------------

var site_plans: Array = []             # {id, c, yaw, platform?, lots: [...]} : voir make_site_plans
var site_levels := {}                  # id du POI -> altitude du terre-plein aplani (l'édifice y est posé)
const LANE_HALF := 3.6                 # m : demi-largeur de l'allée centrale d'un parking
const BAY_W := 2.8                     # m : largeur d'une place
const ACCESS_WIDTH := 5.0


## Repère d'un site : origine au centre du POI, +Z devant, tourné de `yaw` (comme les édifices).
static func site_to_world(c: Vector2, yaw: float, l: Vector2) -> Vector2:
	var b := Basis(Vector3.UP, yaw) * Vector3(l.x, 0.0, l.y)
	return c + Vector2(b.x, b.z)


static func world_to_site(c: Vector2, yaw: float, w: Vector2) -> Vector2:
	var b := Basis(Vector3.UP, yaw).inverse() * Vector3(w.x - c.x, 0.0, w.y - c.y)
	return Vector2(b.x, b.z)


## Plans des abords : l'hôpital (terre-plein, aire des urgences, parking en épi) et le stade communal (parking le long de la route qui s'arrêtait en rase campagne).
## Chaque parking (`lots`) : centre `c` dans le repère du site, `yaw_add` (l'allée suit le Z du parking), `half` = (demi-largeur travers, demi-longueur de l'allée), `bays` (places marquées).
func make_site_plans(pois: Array) -> Array:
	var out := []
	for p in pois:
		var c := Vector2(float(p.position[0]), float(p.position[1]))
		var f := float(p.get("facing", 0.0))
		if str(p.get("facility", "")) == "hopital" and p.has("rect"):
			var sz := Landmarks.hopital_size(float(p.rect[0]), float(p.rect[1]))
			var w := sz.x
			var d := sz.y
			var lots := [
				{"c": Vector2(-1.5, d / 2.0 + 14.0), "yaw_add": PI / 2.0, "half": Vector2(8.8, 9.6), "bays": true},
				{"c": Vector2(-w / 2.0 - 3.0, d / 2.0 - 0.25), "yaw_add": 0.0, "half": Vector2(3.0, 5.25), "bays": false},          # aire des urgences (ambulances)
			]
			out.append({"id": str(p.id), "c": c, "yaw": f, "lots": _finish_lots(c, f, lots),
				"platform": Rect2(Vector2(-w / 2.0 - 9.0, -d / 2.0 - 3.0), Vector2(w + 13.0, d + 30.0)), "access_lot": 0})
		elif str(p.get("prop", "")) == "stade":
			var lots := [{"c": Vector2(97.0, -17.0), "yaw_add": 0.0, "half": Vector2(9.0, 35.0), "bays": true}]
			out.append({"id": str(p.id), "c": c, "yaw": f, "lots": _finish_lots(c, f, lots), "access_lot": 0})
	return out


func _finish_lots(c: Vector2, yaw: float, lots: Array) -> Array:
	for l in lots:
		l["world"] = site_to_world(c, yaw, l.c)
		l["yaw"] = yaw + float(l.yaw_add)
	return lots


## Aplanit le relief sous le rectangle `r` (repère du site) : niveau moyen au centre, raccord en pente douce sur 8 m. Renvoie le niveau. À appeler avant la construction des tuiles.
func flatten_platform(c: Vector2, yaw: float, r: Rect2, blend := 8.0) -> float:
	var sum := 0.0
	var n := 0
	for i in 9:
		for j in 13:
			var wp := site_to_world(c, yaw, r.position + Vector2(r.size.x * float(i) / 8.0, r.size.y * float(j) / 12.0))
			sum += height_at(wp.x, wp.y)
			n += 1
	var level := sum / float(n)
	var reach := (r.size / 2.0).length() + blend + 6.0
	var rc := site_to_world(c, yaw, r.get_center())
	for key in grids:
		var g: Dictionary = grids[key]
		var res: int = g.res
		var step: float = float(g.size) / float(res - 1)
		var o: Vector2 = g.origin
		if o.x > rc.x + reach or o.y > rc.y + reach or o.x + float(g.size) < rc.x - reach or o.y + float(g.size) < rc.y - reach:
			continue
		var hs: Array = g.heights
		for j in res:
			for i in res:
				var q := Vector2(o.x + float(i) * step, o.y + float(j) * step)
				if q.distance_to(rc) > reach:
					continue
				var l := world_to_site(c, yaw, q)
				var dx := maxf(maxf(r.position.x - l.x, l.x - r.end.x), 0.0)
				var dz := maxf(maxf(r.position.y - l.y, l.y - r.end.y), 0.0)
				var dist := Vector2(dx, dz).length()
				if dist >= blend:
					continue
				var t := dist / blend
				t = t * t * (3.0 - 2.0 * t)
				hs[j * res + i] = lerpf(level, float(hs[j * res + i]), t)
	return level


## Point du réseau routier (hors sentiers et routes d'accès déjà ajoutées) le plus proche de `p` : {"pt": Vector2, "d": m} ; d = INF s'il n'y en a pas.
func nearest_road_point(p: Vector2) -> Dictionary:
	var best := {"pt": p, "d": INF}
	for r in road_lines:
		if str(r.kind) in ["footway", "track", "pedestrian", "steps", "path"] or r.get("access", false):
			continue
		var pts: PackedVector2Array = r.pts
		for i in range(pts.size() - 1):
			var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
			if q.distance_to(p) < float(best.d):
				best = {"pt": q, "d": q.distance_to(p)}
	return best


func _lot_height(x: float, z: float) -> float:
	return maxf(height_at(x, z), mesh_height_at(x, z)) + 0.06


## Parkings et routes d'accès : chaussée à la hauteur du terrain (drapée), places marquées en blanc, lampadaires, et un ruban raccordé au réseau.
func build_accesses(plans: Array, rings: Array) -> Node3D:
	var root := Node3D.new()
	root.name = "Acces"
	_tools.clear()
	var white_st := SurfaceTool.new()
	white_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lamps: Array = []
	var any := false
	for sp in plans:
		# Route d'accès : du réseau jusqu'à l'allée du parking principal.
		var lot0: Dictionary = sp.lots[int(sp.get("access_lot", 0))]
		var rp := nearest_road_point(lot0.world)
		var road_pts := PackedVector2Array()
		if float(rp.d) < 160.0:
			var loc := world_to_site(lot0.world, lot0.yaw, rp.pt)
			var hw: float = lot0.half.x
			var hl: float = lot0.half.y
			var entry := Vector2(clampf(loc.x, -hw, hw), clampf(loc.y, -hl, hl))
			var inner := Vector2.ZERO
			if absf(entry.y) >= hl - 0.01:                              # on entre par un bout de l'allée
				entry.x = clampf(loc.x, -hw * 0.3, hw * 0.3)
				inner = Vector2(0.0, entry.y - signf(entry.y) * 6.0)
			else:                                                        # on entre par le travers : on rejoint l'axe de l'allée
				inner = Vector2(0.0, entry.y)
			road_pts.append(rp.pt)
			road_pts.append(site_to_world(lot0.world, lot0.yaw, entry))
			road_pts.append(site_to_world(lot0.world, lot0.yaw, inner))
			var ln := 0.0
			for k in range(road_pts.size() - 1):
				ln += road_pts[k].distance_to(road_pts[k + 1])
			_bank_self = ""
			add_ribbon(road_pts, ACCESS_WIDTH, Y_ROUTE + 0.01, "route")
			road_lines.append({"pts": road_pts, "width": ACCESS_WIDTH, "kind": "residential", "len": ln, "sw": 0.0, "access": true})
			for k in range(road_pts.size() - 1):
				clear_lanes.append([road_pts[k], road_pts[k + 1]])
			sp["road"] = road_pts
			any = true
		for lot in sp.lots:
			_add_lot(lot, white_st, lamps, road_pts)
			any = true
	if not any:
		return root
	var mesh := _commit()
	if mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.name = "Chaussee"
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	white_st.generate_normals()
	var wm := white_st.commit()
	if wm.get_surface_count() > 0:
		var wi := MeshInstance3D.new()
		wi.name = "Marquages"
		wi.mesh = wm
		wi.material_override = _toon(Color(0.93, 0.93, 0.9))
		wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(wi)
	var lamp_xfs: Array = []
	for l in lamps:
		var lp := PropKit.lamp().build()
		lp.position = Vector3(l.x, height_at(l.x, l.y), l.y)
		lp.rotation.y = float(l.z)
		root.add_child(lp)
		lamp_xfs.append(Transform3D(Basis(Vector3.UP, float(l.z)), lp.position))
		StreetFurniture.lamp_heads.append(lamp_xfs[-1] * Vector3(0, 3.7, 0.82))           # la lumière de nuit y accroche une ampoule
	StreetFurniture._collisions(root, lamp_xfs, Vector3(0, 1.6, 0), null, Vector2(0.2, 3.2))          # mâts solides pour les piétons, comme les autres lampadaires
	return root


## Un parking : enrobé drapé sur le relief (grille de 2,5 m), places en épi des deux côtés d'une allée de 7,2 m (traits blancs tous les 2,8 m, sauf près de la route d'accès).
func _add_lot(lot: Dictionary, white: SurfaceTool, lamps: Array, road: PackedVector2Array) -> void:
	var c: Vector2 = lot.world
	var yaw: float = lot.yaw
	var hw: float = lot.half.x
	var hl: float = lot.half.y
	var basis := Basis(Vector3.UP, yaw)
	var tw := func(lx: float, lz: float) -> Vector2:
		var b: Vector3 = basis * Vector3(lx, 0.0, lz)
		return c + Vector2(b.x, b.z)
	var nx := maxi(int(ceil(hw * 2.0 / 2.5)), 1)
	var nz := maxi(int(ceil(hl * 2.0 / 2.5)), 1)
	var st := _tool("route")
	_cur_color = Color(0.0, 0.0, 0.0, 1.0)             # largeur 0 : aucun marquage de chaussée (les places sont tracées à part)
	for i in nx:
		for j in nz:
			var p00: Vector2 = tw.call(-hw + 2.0 * hw * float(i) / float(nx), -hl + 2.0 * hl * float(j) / float(nz))
			var p10: Vector2 = tw.call(-hw + 2.0 * hw * float(i + 1) / float(nx), -hl + 2.0 * hl * float(j) / float(nz))
			var p11: Vector2 = tw.call(-hw + 2.0 * hw * float(i + 1) / float(nx), -hl + 2.0 * hl * float(j + 1) / float(nz))
			var p01: Vector2 = tw.call(-hw + 2.0 * hw * float(i) / float(nx), -hl + 2.0 * hl * float(j + 1) / float(nz))
			_quad(st, Vector3(p00.x, _lot_height(p00.x, p00.y), p00.y), Vector3(p10.x, _lot_height(p10.x, p10.y), p10.y),
				Vector3(p11.x, _lot_height(p11.x, p11.y), p11.y), Vector3(p01.x, _lot_height(p01.x, p01.y), p01.y), Vector3.UP, p00, p10, p11, p01)
	_cur_color = Color.WHITE
	if not lot.bays:
		return
	var depth := hw - LANE_HALF
	var nb := int(floor(hl * 2.0 / BAY_W))
	var z0 := -float(nb) * BAY_W / 2.0
	for side in [-1.0, 1.0]:
		for k in nb + 1:
			var lz := z0 + float(k) * BAY_W
			var mid: Vector2 = tw.call(side * (LANE_HALF + depth / 2.0), lz)
			var near_road := false
			for r in range(road.size() - 1):
				if Geometry2D.get_closest_point_to_segment(mid, road[r], road[r + 1]).distance_to(mid) < ACCESS_WIDTH / 2.0 + 1.5:
					near_road = true
			if near_road:
				continue
			_lot_line(white, tw.call(side * LANE_HALF, lz), tw.call(side * (LANE_HALF + depth - 0.2), lz), 0.12)
	# Trait de bordure le long de l'allée et lampadaires aux angles.
	for side in [-1.0, 1.0]:
		_lot_line(white, tw.call(side * LANE_HALF, z0), tw.call(side * LANE_HALF, -z0), 0.1)
		for end in [-1.0, 1.0]:
			var lp: Vector2 = tw.call(side * (hw + 0.8), end * (hl - 1.0))
			var to_c: Vector2 = (c - lp).normalized()
			lamps.append(Vector3(lp.x, lp.y, atan2(to_c.x, to_c.y)))


func _lot_line(st: SurfaceTool, a: Vector2, b: Vector2, width: float) -> void:
	var dir := (b - a)
	var len := dir.length()
	var perp := Vector2(-dir.y, dir.x).normalized() * width * 0.5
	var steps := maxi(int(ceil(len / 2.5)), 1)
	for i in steps:
		var u0 := a + dir * float(i) / float(steps)
		var u1 := a + dir * float(i + 1) / float(steps)
		var v := [u0 + perp, u0 - perp, u1 - perp, u1 + perp]
		var pts: Array = v.map(func(q: Vector2) -> Vector3: return Vector3(q.x, _lot_height(q.x, q.y) + 0.035, q.y))
		for idx in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(pts[idx])


## Rampe de béton devant la porte d'un local à dalle surélevée : du seuil jusqu'au trottoir (pente < 15°), pleine (on la monte à pied et en voiture).
func _threshold_ramp(n: Node3D, half_depth: float, width: float) -> Node3D:
	var floor_y := 0.05
	var run := 1.8
	var toe_w: Vector3 = n.transform * Vector3(0.0, 0.0, half_depth + run)
	var toe_y := height_at(toe_w.x, toe_w.z) + Y_TROTTOIR - n.position.y
	toe_y = minf(toe_y, floor_y)
	var hw := width / 2.0
	var pts := PackedVector3Array([
		Vector3(-hw, floor_y, half_depth), Vector3(hw, floor_y, half_depth), Vector3(hw, toe_y, half_depth + run), Vector3(-hw, toe_y, half_depth + run),
		Vector3(-hw, toe_y - 0.4, half_depth), Vector3(hw, toe_y - 0.4, half_depth), Vector3(hw, toe_y - 0.4, half_depth + run), Vector3(-hw, toe_y - 0.4, half_depth + run)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for quad in [[0, 3, 2, 1], [0, 1, 5, 4], [1, 2, 6, 5], [3, 0, 4, 7]]:
		for idx in [quad[0], quad[1], quad[2], quad[0], quad[2], quad[3]]:
			st.add_vertex(pts[idx])
	st.generate_normals()
	st.set_material(_toon(Color(0.62, 0.62, 0.6)))
	var mi := MeshInstance3D.new()
	mi.name = "Rampe"
	mi.mesh = st.commit()
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	cs.shape = shape
	body.add_child(cs)
	mi.add_child(body)
	return mi


func build_city(dir: String = CITY_DIR, mission_id := "") -> Node3D:
	prof("(départ)")
	var root := Node3D.new()
	root.name = "Ville"
	var manifest := load_manifest(dir)
	var poi0 = read_json(dir.path_join("poi.json"))
	sign_spots = []
	landmark_buildings = {}
	parking_spots = []
	clear_lanes = []
	clear_circles = []
	clear_paths = _mission_circuits(mission_id)
	if poi0 is Dictionary:
		for p in poi0.get("pois", []):
			if str(p.get("prop", "")) == "stade":
				clear_circles.append(Vector3(float(p.position[0]), float(p.position[1]), 100.0))
			if str(p.get("facility", "")) == "hopital":          # parking et aire des urgences : pas d'arbre ni de décor de bourg
				clear_circles.append(Vector3(float(p.position[0]), float(p.position[1]), 50.0))
			if str(p.get("prop", "")) == "colline":          # sommet de colline (belvédère de m13) : pas d'arbre qui bouche la vue
				clear_circles.append(Vector3(float(p.position[0]), float(p.position[1]), float(p.get("radius", 40.0)) * 0.6))
		var lane := {}
		for p in poi0.get("pois", []):
			if p.id in ["drag_depart", "drag_arrivee"]:
				lane[p.id] = Vector2(float(p.position[0]), float(p.position[1]))
		if lane.size() == 2:
			clear_lanes.append([lane.drag_depart, lane.drag_arrivee])
		for p in poi0.get("pois", []):                 # voie ferrée : pas d'arbre sur le tracé
			var trk := rail_track(p)
			for i in range(trk.size() - 1):
				clear_lanes.append([trk[i], trk[i + 1]])
		for p in poi0.get("pois", []):
			if (p.has("facility") or p.has("detail")) and p.has("building"):
				landmark_buildings[str(p.building)] = p
			if p.has("trade") and p.has("building"):
				shop_trades[str(p.building)] = str(p.trade)
			if (p.has("building") and p.has("facing")) or p.has("prop"):
				sign_spots.append(Vector2(float(p.position[0]), float(p.position[1])))
	var tiles: Array[Dictionary] = []
	for key in manifest.get("tiles", []):
		var data = read_json(dir.path_join("tiles/%s.json" % key))
		if data is Dictionary:
			register_tile(data)
			tiles.append(data)
	var basins: Array = []
	for data in tiles:
		for v in data.vegetation:
			if str(v.kind) == "water":
				basins.append(to_ring(v.polygon))
	if poi0 is Dictionary:
		for p in poi0.get("pois", []):
			if str(p.get("prop", "")) == "pond":                  # l'étang des oies : un disque de 12 m : la grille de relief fait 5 m, il faut un lit nettement plus large que le disque d eau (7,5 m)
				var ring := PackedVector2Array()
				for k in 24:
					ring.append(Vector2(float(p.position[0]), float(p.position[1])) + Vector2.from_angle(TAU * float(k) / 24.0) * 12.0)
				basins.append(ring)
	prof("lecture des tuiles")
	flatten_basins(basins)
	if poi0 is Dictionary:
		var hills: Array = []
		for p in poi0.get("pois", []):
			if str(p.get("prop", "")) == "colline":
				hills.append({"c": Vector2(float(p.position[0]), float(p.position[1])), "r": float(p.get("radius", 40.0)), "h": float(p.get("height", 12.0))})
		raise_hills(hills)
		site_plans = make_site_plans(poi0.get("pois", []))
		for sp in site_plans:
			if sp.has("platform"):
				site_levels[str(sp.id)] = flatten_platform(sp.c, sp.yaw, sp.platform)
			for lot in sp.lots:
				clear_circles.append(Vector3(lot.world.x, lot.world.y, maxf(lot.half.x, lot.half.y) + 8.0))
	prof("aplanissement des plans d'eau")
	_index_rings(tiles)
	_index_bank_roads(tiles)
	prof("index des contours")
	for data in tiles:
		root.add_child(build_tile(data))
		prof("tuile %s" % str(data.tile.x) + "_" + str(data.tile.y))
	if not tiles.is_empty():
		root.add_child(build_apron())
	prof("tablier (fond lointain)")
	var poi = read_json(dir.path_join("poi.json"))
	if poi is Dictionary:
		# Contours de bâtiments et chaussées : le mobilier de commerce ne se pose ni dans un mur ni sur la route.
		var all_rings: Array = []
		var all_roads: Array = []
		var ring_by_id := {}
		for data in tiles:
			for bd in data.buildings:
				var rg := PackedVector2Array()
				for v in bd.footprint:
					rg.append(Vector2(float(v[0]), float(v[1])))
				all_rings.append(rg)
				building_rings.append(rg)
				building_ring_ids.append(str(bd.id))
				ring_by_id[str(bd.id)] = rg
			for rd in data.roads:
				if str(rd.kind) in ["footway", "track"]:
					continue
				var pl := PackedVector2Array()
				for v in rd.points:
					pl.append(Vector2(float(v[0]), float(v[1])))
				all_roads.append([pl, float(rd.get("width", 5.0)) / 2.0])
				var ln := 0.0
				for k in range(pl.size() - 1):
					ln += pl[k].distance_to(pl[k + 1])
				road_lines.append({"pts": pl, "width": float(rd.get("width", 5.0)), "kind": str(rd.kind), "len": ln, "sw": float(rd.get("sidewalk", 0.0))})
		root.add_child(_build_road_barriers())
		prof("barrières de route")
		root.add_child(build_signs(poi.get("pois", []), ring_by_id, all_rings, all_roads))
		prof("enseignes")
		root.add_child(build_stadium(poi.get("pois", [])))
		prof("stade")
		root.add_child(build_landmarks(poi.get("pois", [])))
		prof("monuments")
		root.add_child(build_accesses(site_plans, all_rings))
		prof("routes d'accès et parkings")
		root.add_child(StreetFurniture.build_shops(poi.get("pois", []), height_at, all_rings, all_roads))
		prof("mobilier des commerces")
		if not HomeDressing.disabled():
			var decor := HomeDressing.build(tiles, poi.get("pois", []), self)
			root.add_child(decor)
			prof("décor de bourg (jardins, boîtes aux lettres, places) %s" % str(decor.get_meta("stats", {})))
		root.add_child(build_mission_markers(poi.get("pois", []), mission_id))
		prof("marqueurs de mission")
	return root
