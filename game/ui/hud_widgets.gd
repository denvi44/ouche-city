class_name HudWidgets
extends RefCounted
## Éléments graphiques du HUD (agent 03 / 05) : jauge, minicarte, balises d'objectif en bord d'écran.
## Les calculs (couleurs, projections, bords) sont des fonctions statiques pures, testées sans scène.

const INK := Color(0.12, 0.09, 0.08)
const BAR_FONT_PATH := "res://assets/fonts/LilitaOne-Regular.ttf"      # même police que les menus (Lilita One)
const TRACK_COLOR := Color(0.05, 0.045, 0.055, 0.78)                     # même noir translucide que les barres du menu
const CREAM := Color(0.97, 0.93, 0.82)
const OK := Color(0.4, 0.75, 0.4)
const WARN := Color(0.95, 0.75, 0.2)
const BAD := Color(0.85, 0.25, 0.2)


## Couleur de remplissage d'une jauge : la couleur de la mission, ou vert → jaune → rouge si « danger » (haut = mauvais),
## rouge quand « low_is_bad » et que la valeur tombe sous 25 %.
static func fill_color(spec: Dictionary) -> Color:
	var v: float = spec.value
	if spec.get("danger", false):
		return OK.lerp(WARN, clampf(v / 0.6, 0.0, 1.0)).lerp(BAD, clampf((v - 0.6) / 0.4, 0.0, 1.0))
	if spec.get("low_is_bad", false) and v < 0.25:
		return BAD.lerp(WARN, v / 0.25)
	return spec.color


## Rectangle (x, largeur) d'une plage [a, b] dans une barre de largeur `w`.
static func zone_span(zone: Vector2, w: float) -> Vector2:
	var a := clampf(zone.x, 0.0, 1.0)
	var b := clampf(zone.y, 0.0, 1.0)
	return Vector2(a * w, maxf(b - a, 0.0) * w)


## Position d'un point du monde (x, z) sur une carte : centre = `center_world`, échelle en pixels par mètre. Sans `rot`, nord en
## haut ; avec `rot` = cap du joueur, la carte tourne avec lui et ce qui est devant lui est en haut (minicarte).
static func to_map(world: Vector2, center_world: Vector2, px_per_m: float, map_center: Vector2, rot := 0.0) -> Vector2:
	var d := world - center_world
	if rot != 0.0:
		d = d.rotated(rot)
	return map_center + d * px_per_m


## Cap (rad, convention du jeu : avant = (-sin, -cos) en x/z) vers lequel la minicarte s'oriente : celui du véhicule quand on est
## au volant, sinon celui du personnage (`Player.vehicle` reste renseigné quand on descend : seul `is_driving()` compte).
static func heading_of(facing: float, vehicle_yaw: Variant) -> float:
	return float(vehicle_yaw) if vehicle_yaw != null else facing


## Ramène un point de la minicarte sur le bord du disque de rayon `radius` s'il est dehors.
static func clamp_to_disc(p: Vector2, map_center: Vector2, radius: float) -> Vector2:
	var d := p - map_center
	if d.length() <= radius:
		return p
	return map_center + d.normalized() * radius


## Point du bord de l'écran (marge `margin`) dans la direction d'un objectif hors champ ; `screen` : position projetée (peut être
## négative ou derrière la caméra, auquel cas on l'inverse depuis le centre).
static func edge_point(screen: Vector2, view: Vector2, margin: float, behind := false) -> Vector2:
	var c := view * 0.5
	var d := screen - c
	if behind:
		d = -d
	if d.length() < 0.001:
		d = Vector2(0, 1)
	var k := minf((c.x - margin) / maxf(absf(d.x), 0.001), (c.y - margin) / maxf(absf(d.y), 0.001))
	return c + d * k


static func on_screen(screen: Vector2, view: Vector2, margin: float, behind: bool) -> bool:
	return not behind and screen.x > margin and screen.x < view.x - margin and screen.y > margin and screen.y < view.y - margin


# --- Jauge ----------------------------------------------------------------------------------------------------------------------------------

class GaugeBar:
	extends Control
	var spec := {}
	var scale_font := 1.0
	var _t := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(440, 42)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_spec(s: Dictionary, text_scale: float) -> void:
		spec = s
		scale_font = text_scale
		custom_minimum_size = Vector2(440, 46 * text_scale + 6)
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		if spec.get("shake", false) or (spec.get("low_is_bad", false) and float(spec.get("value", 1.0)) < 0.2):
			queue_redraw()

	func _draw() -> void:
		if spec.is_empty():
			return
		var font: Font = load(BAR_FONT_PATH) if ResourceLoader.exists(BAR_FONT_PATH) else ThemeDB.fallback_font
		var fs := int(22 * scale_font)
		var w := size.x
		var bar_h := 12.0 * scale_font
		var y0 := size.y - bar_h - 2.0
		var jitter := Vector2(sin(_t * 70.0) * 1.5, 0) if spec.get("shake", false) else Vector2.ZERO
		# Libellé et valeur.
		draw_string_outline(font, Vector2(2, y0 - 6) + jitter, str(spec.label), HORIZONTAL_ALIGNMENT_LEFT, w * 0.62, fs, 7, INK)
		draw_string(font, Vector2(2, y0 - 6) + jitter, str(spec.label), HORIZONTAL_ALIGNMENT_LEFT, w * 0.62, fs, CREAM)
		var txt := str(spec.get("text", ""))
		if txt != "":
			draw_string_outline(font, Vector2(w * 0.38, y0 - 6) + jitter, txt, HORIZONTAL_ALIGNMENT_RIGHT, w * 0.62, fs, 7, INK)
			draw_string(font, Vector2(w * 0.38, y0 - 6) + jitter, txt, HORIZONTAL_ALIGNMENT_RIGHT, w * 0.62, fs, CREAM)
		# Piste.
		var track := Rect2(Vector2(0, y0) + jitter, Vector2(w, bar_h))
		draw_rect(Rect2(track.position + Vector2(4, 4), track.size + Vector2(6, 6)), INK)          # ombre portée dure (style BD pop-art)
		draw_rect(track.grow(3.0), INK)                     # contour d'encre épais
		draw_rect(track, PopStyle.VIOLET)                   # piste sombre
		# Plage à viser (verte) ou à éviter (rouge si « danger »).
		if spec.has("zone"):
			var zs := HudWidgets.zone_span(spec.zone, w)
			var zc := Color(0.4, 0.75, 0.4, 0.55) if not spec.get("danger", false) else Color(0.85, 0.25, 0.2, 0.45)
			draw_rect(Rect2(track.position + Vector2(zs.x, 0), Vector2(zs.y, bar_h)), zc)
			if spec.has("zone2"):
				var z2 := HudWidgets.zone_span(spec.zone2, w)
				draw_rect(Rect2(track.position + Vector2(z2.x, 0), Vector2(z2.y, bar_h)), Color(1.0, 0.95, 0.5, 0.7))
		if spec.has("danger_from"):
			var df := HudWidgets.zone_span(Vector2(float(spec.danger_from), 1.0), w)
			draw_rect(Rect2(track.position + Vector2(df.x, 0), Vector2(df.y, bar_h)), Color(0.85, 0.25, 0.2, 0.45))
		var v := float(spec.value)
		if spec.get("cursor", false):
			# Curseur qui défile (rythme, jeu de timing) : trait épais.
			var cx := v * w
			draw_rect(Rect2(track.position + Vector2(cx - 3, -3), Vector2(6, bar_h + 6)), CREAM)
			draw_rect(Rect2(track.position + Vector2(cx - 2, -2), Vector2(4, bar_h + 4)), spec.color)
		else:
			var col := HudWidgets.fill_color(spec)
			if spec.get("low_is_bad", false) and v < 0.2:
				col = col.lightened(0.25 * (0.5 + 0.5 * sin(_t * 8.0)))
			draw_rect(Rect2(track.position, Vector2(w * v, bar_h)), col)
			draw_rect(Rect2(track.position, Vector2(w * v, bar_h * 0.3)), Color(1, 1, 1, 0.35))
			if v > 0.0 and v < 1.0:
				draw_rect(Rect2(track.position + Vector2(w * v - 2.0, 0), Vector2(2, bar_h)), INK)          # trait d'encre au bout du remplissage
		if spec.has("marker"):
			var mx := float(spec.marker) * w
			draw_rect(Rect2(track.position + Vector2(mx - 2, -4), Vector2(4, bar_h + 8)), BAD)


# --- Minicarte -------------------------------------------------------------------------------------------------------------------------------

class Minimap:
	extends Control
	const RADIUS_M := 130.0
	static var _roads: Array = []          # [{pts: PackedVector2Array, kind: String}]
	var player_pos := Vector2.ZERO
	var player_yaw := 0.0
	var markers: Array = []

	func _init() -> void:
		custom_minimum_size = Vector2(210, 210)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	static var _boxes := {}                # anneau (forêt, eau) -> Rect2, calculé une fois

	static func _box_of(ring: PackedVector2Array) -> Rect2:
		var key := ring.size() * 100003 + int(ring[0].x * 7.0 + ring[0].y * 13.0)
		if not _boxes.has(key):
			var b := Rect2(ring[0], Vector2.ZERO)
			for q in ring:
				b = b.expand(q)
			_boxes[key] = b
		return _boxes[key]

	## Bois, eau et bâtiments autour du joueur (comme la grande carte) : hors du bourg, là où il n'y a pas de route, la minicarte
	## n'est plus un disque vide et l'on se repère aux bois, aux mares et aux fermes.
	func _draw_land(c: Vector2, r: float, k: float) -> void:
		MapData.ensure_loaded()
		var view := Rect2(player_pos - Vector2(RADIUS_M, RADIUS_M), Vector2(RADIUS_M, RADIUS_M) * 2.0)
		var r2 := (r - 2.0) * (r - 2.0)
		for layer in [[MapData.forest, Color(0.22, 0.34, 0.27)], [MapData.water, Color(0.24, 0.45, 0.68)], [MapData.buildings, Color(0.36, 0.39, 0.5)]]:
			var col: Color = layer[1]
			for v in layer[0]:
				var ring: PackedVector2Array = v.ring
				var box: Rect2 = v.box if v.has("box") else _box_of(ring)
				if not view.intersects(box):
					continue
				var tri: PackedInt32Array = v.tri
				for i in range(0, tri.size(), 3):
					var a := HudWidgets.to_map(ring[tri[i]], player_pos, k, c, player_yaw)
					var b := HudWidgets.to_map(ring[tri[i + 1]], player_pos, k, c, player_yaw)
					var d := HudWidgets.to_map(ring[tri[i + 2]], player_pos, k, c, player_yaw)
					if a.distance_squared_to(c) > r2 and b.distance_squared_to(c) > r2 and d.distance_squared_to(c) > r2:
						continue
					var clipped := Geometry2D.intersect_polygons(PackedVector2Array([a, b, d]), _disc(c, r - 1.0))
					for poly in clipped:
						if poly.size() >= 3:
							draw_colored_polygon(poly, col)

	var _disc_cache := PackedVector2Array()
	var _disc_key := Vector3.INF

	func _disc(c: Vector2, r: float) -> PackedVector2Array:
		if _disc_key != Vector3(c.x, c.y, r):
			_disc_key = Vector3(c.x, c.y, r)
			_disc_cache.clear()
			for i in 40:
				_disc_cache.append(c + Vector2(cos(TAU * float(i) / 40.0), sin(TAU * float(i) / 40.0)) * r)
		return _disc_cache

	static func load_roads() -> void:
		if not _roads.is_empty():
			return
		var data = CityBuilder.read_json("res://assets/city/road_graph.json")
		if data is Dictionary:
			for e in data.get("edges", []):
				var pts := PackedVector2Array()
				for p in e.points:
					pts.append(Vector2(float(p[0]), float(p[1])))
				var rb := Rect2(pts[0], Vector2.ZERO) if pts.size() > 0 else Rect2()
				for q in pts:
					rb = rb.expand(q)
				_roads.append({"pts": pts, "kind": str(e.get("kind", "")), "box": rb})

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 4.0
		var k := r / RADIUS_M
		draw_circle(c + Vector2(6, 6), r + 5.0, HudWidgets.INK)          # ombre portée dure
		draw_circle(c, r + 5.0, HudWidgets.INK)
		draw_circle(c, r + 1.0, Color(1, 1, 1))                           # liseré blanc
		draw_circle(c, r - 3.0, Color(0.2, 0.24, 0.33))          # fond ardoise : jamais de vert sous les routes
		_draw_land(c, r, k)
		load_roads()
		# Disque de découpe : les routes sont coupées proprement au bord, jamais abandonnées parce qu'un sommet est loin.
		var disc := PackedVector2Array()
		for i in 40:
			disc.append(c + Vector2(cos(TAU * float(i) / 40.0), sin(TAU * float(i) / 40.0)) * (r - 1.0))
		var layers := [["residential", 5.0, Color(0.93, 0.88, 0.76)], ["major", 8.0, Color(1.0, 0.97, 0.88)], ["small", 2.5, Color(0.7, 0.68, 0.62)]]
		for layer in [0, 1]:      # 0 : liseré sombre, 1 : remplissage clair
			for road in _roads:
				var pts: PackedVector2Array = road.pts
				if not (road.box as Rect2).grow(2.0).intersects(Rect2(player_pos - Vector2(RADIUS_M, RADIUS_M), Vector2(RADIUS_M, RADIUS_M) * 2.0)):
					continue          # boîte de la route : une longue route de campagne aux sommets lointains traverse quand même le disque
				var poly := PackedVector2Array()
				for p in pts:
					poly.append(HudWidgets.to_map(p, player_pos, k, c, player_yaw))
				var kind: String = road.kind
				var spec: Array = layers[1] if kind in ["secondary", "primary", "tertiary"] else (layers[0] if kind == "residential" else layers[2])
				var wd: float = spec[1]
				var col: Color = spec[2] if layer == 1 else HudWidgets.INK
				for piece in Geometry2D.intersect_polyline_with_polygon(poly, disc):
					draw_polyline(piece, col, wd + (0.0 if layer == 1 else 2.5), true)
		# Balises : points colorés (au bord du disque quand elles sont loin).
		for m in markers:
			var wp := Vector2(m.pos.x, m.pos.z)
			var mp := HudWidgets.to_map(wp, player_pos, k, c, player_yaw)
			var inside := mp.distance_to(c) <= r
			var q := HudWidgets.clamp_to_disc(mp, c, r - 6.0)
			draw_circle(q, 7.0 if inside else 5.0, HudWidgets.INK)
			draw_circle(q, 5.0 if inside else 3.5, m.color)
		# Joueur : la carte tourne avec lui, sa flèche pointe toujours vers le haut.
		var f := Vector2(0.0, -1.0)
		var s := Vector2(1.0, 0.0)
		draw_colored_polygon(PackedVector2Array([c + f * 11.0, c - f * 7.0 + s * 7.0, c - f * 3.0, c - f * 7.0 - s * 7.0]), HudWidgets.INK)
		draw_colored_polygon(PackedVector2Array([c + f * 8.0, c - f * 5.0 + s * 5.0, c - f * 2.0, c - f * 5.0 - s * 5.0]), Color(0.3, 0.55, 0.95))
		draw_arc(c, r - 3.0, 0.0, TAU, 48, HudWidgets.INK, 3.0)
		# Nord : pastille sur le pourtour, qui tourne avec la carte ; la lettre reste droite.
		var np := north_point(c, r, player_yaw)
		draw_circle(np, 10.0, HudWidgets.INK)
		draw_circle(np, 8.0, HudWidgets.CREAM)
		var font := ThemeDB.fallback_font
		var nw := font.get_string_size("N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, np + Vector2(-nw * 0.5, 4.5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, HudWidgets.INK)

	## Position de la pastille « N » sur le pourtour de la minicarte quand elle est tournée de `rot` (cap du joueur).
	static func north_point(c: Vector2, r: float, rot: float) -> Vector2:
		return c + Vector2(0.0, -1.0).rotated(rot) * r


# --- Grande carte (touche C) -------------------------------------------------------------------------------------------------------------------

class BigMap:
	extends Control
	## Carte plein cadre (touche C par défaut) : toute l'île, avec bâtiments, eau, forêts et lieux d'intérêt en icônes (mairie, supermarché, gare, stade, garage…).
	## Comme la minicarte, elle tourne avec le joueur : sa flèche pointe toujours vers le haut ; une rose « N » indique le nord, les textes restent droits.
	## Molette ou + / − : zoom ; glisser : déplacer la carte ; au zoom, elle suit le joueur tant qu'on ne la déplace pas.
	const ZOOM_MAX := 12.0
	var player_pos := Vector2.ZERO
	var player_yaw := 0.0
	var markers: Array = []
	var island := Rect2()          # emprise terrestre (repère du jeu, x/z)
	var zoom := 1.0
	var key_label := "C"           # touche de la carte (suit le remappage et la disposition du clavier)
	var follow := true             # centrée sur le joueur (zoom > 1) tant qu'on n'a pas glissé la carte
	var mission_mode := false      # mission en cours : seuls ses lieux sont mis en évidence ; une fois terminée, la carte montre tous les lieux de la ville
	var places: Array = []         # lieux de la mission : [{label, icon, pos: Vector2}]
	var view_center := Vector2.ZERO
	var _k := 1.0                  # px par mètre au dernier dessin

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		clip_contents = true
		visible = false

	func zoom_by(factor: float) -> void:
		zoom = clampf(zoom * factor, 1.0, ZOOM_MAX)
		queue_redraw()

	func reset_view() -> void:
		zoom = 1.0
		follow = true
		queue_redraw()

	## Glissement de la carte de `delta_px` pixels (la vue cesse de suivre le joueur).
	func pan_by(delta_px: Vector2) -> void:
		if zoom <= 1.01:
			return
		view_center = _centre_world() - delta_px.rotated(-player_yaw) / maxf(_k, 0.0001)
		follow = false
		queue_redraw()

	func _centre_world() -> Vector2:
		if zoom <= 1.01:
			return island.get_center()
		return player_pos if follow else view_center

	## Échelle (px par mètre) qui fait tenir toute l'île dans le cadre à zoom 1.
	static func fit_scale(view: Vector2, extent: Vector2) -> float:
		if extent.x <= 0.0 or extent.y <= 0.0:
			return 1.0
		return minf(view.x / extent.x, view.y / extent.y)

	func _draw() -> void:
		MapData.ensure_loaded()
		if island.size == Vector2.ZERO:
			island = MapData.island
		var view := size
		draw_rect(Rect2(Vector2.ZERO, view), Color(0.05, 0.06, 0.09, 0.82))
		var pad := 48.0
		var frame := Rect2(Vector2(pad, pad), view - Vector2(pad, pad) * 2.0)
		var ext := island.size if island.size != Vector2.ZERO else Vector2(4000, 4000)
		var rot := player_yaw
		var k := fit_scale(frame.size, Vector2.ONE * ext.length()) * zoom          # diagonale : l'île tient dans le cadre sous tous les caps
		_k = k
		var centre_world := _centre_world()
		var c := frame.get_center()
		draw_rect(frame, Color(0.11, 0.2, 0.34))                 # mer : tout ce qui n'est pas l'île
		var land := island_poly(island, centre_world, k, c, rot, 0.0)
		draw_colored_polygon(island_poly(island, centre_world, k, c, rot, 6.0 / k), Color(0.93, 0.88, 0.7))        # plage
		draw_colored_polygon(land, Color(0.2, 0.24, 0.33))                  # terre : ardoise, comme la minicarte
		# Zone du monde visible (pour ne dessiner que ce qui est à l'écran).
		var half := frame.size.length() * 0.5 / k          # carte tournée : le carré qui couvre le cadre sous tous les caps
		var wview := Rect2(centre_world - Vector2(half, half), Vector2(half, half) * 2.0).grow(20.0)
		for layer in [[MapData.forest, Color(0.22, 0.34, 0.27)], [MapData.water, Color(0.24, 0.45, 0.68)]]:
			for v in layer[0]:
				var ring: PackedVector2Array = v.ring
				var tri: PackedInt32Array = v.tri
				for i in range(0, tri.size(), 3):
					draw_primitive(PackedVector2Array([HudWidgets.to_map(ring[tri[i]], centre_world, k, c, rot), HudWidgets.to_map(ring[tri[i + 1]], centre_world, k, c, rot), HudWidgets.to_map(ring[tri[i + 2]], centre_world, k, c, rot)]), PackedColorArray([layer[1], layer[1], layer[1]]), PackedVector2Array())
		var bcol := Color(0.36, 0.39, 0.5)
		for bd in MapData.buildings:
			var box: Rect2 = bd.box
			if not wview.intersects(box):
				continue
			if box.size.x * k < 3.0 and box.size.y * k < 3.0:
				var q := HudWidgets.to_map(box.get_center(), centre_world, k, c, rot)
				draw_rect(Rect2(q - Vector2(1.2, 1.2), Vector2(2.4, 2.4)), bcol)
				continue
			var ring: PackedVector2Array = bd.ring
			var tri: PackedInt32Array = bd.tri
			for i in range(0, tri.size(), 3):
				draw_primitive(PackedVector2Array([HudWidgets.to_map(ring[tri[i]], centre_world, k, c, rot), HudWidgets.to_map(ring[tri[i + 1]], centre_world, k, c, rot), HudWidgets.to_map(ring[tri[i + 2]], centre_world, k, c, rot)]), PackedColorArray([bcol, bcol, bcol]), PackedVector2Array())
		Minimap.load_roads()
		var shore := land
		var layers := [["residential", 5.0, Color(0.93, 0.88, 0.76)], ["major", 8.0, Color(1.0, 0.97, 0.88)], ["small", 2.5, Color(0.7, 0.68, 0.62)]]
		for layer in [0, 1]:
			for road in Minimap._roads:
				var pts: PackedVector2Array = road.pts
				var poly := PackedVector2Array()
				for p in pts:
					poly.append(HudWidgets.to_map(p, centre_world, k, c, rot))
				var kind: String = road.kind
				var big := kind in ["secondary", "primary", "tertiary"]
				var spec: Array = layers[1] if big else (layers[0] if kind == "residential" else layers[2])
				var wd := maxf(1.2, float(spec[1]) * 0.45 * minf(zoom, 3.0))
				var col: Color = spec[2] if layer == 1 else HudWidgets.INK
				# Hors de l'île il n'y a ni village ni route jouable : on coupe les tracés au rivage.
				for piece in Geometry2D.intersect_polyline_with_polygon(poly, shore):
					draw_polyline(piece, col, wd + (0.0 if layer == 1 else 2.0), true)
		# Lieux d'intérêt : icônes (les commerces n'apparaissent qu'en zoomant) ; les édifices majeurs d'abord, et un nom qui chevaucherait un autre n'est pas écrit.
		var font := ThemeDB.fallback_font
		var mouse := get_local_mouse_position()
		var hover := ""
		var hover_at := Vector2.ZERO
		var taken: Array[Rect2] = []
		var ordered: Array = []
		if mission_mode:
			# Mission en cours : uniquement ses lieux, tous nommés, entourés d'un halo (les lieux de la ville réapparaissent une fois la mission terminée).
			for p in places:
				ordered.append({"label": p.label, "icon": p.icon if p.icon != "" else "objectif", "pos": p.pos, "hl": true})
		else:
			for p in MapData.pois:
				if p.icon in MapData.MAJOR:
					ordered.append(p)
			for p in MapData.pois:
				if not (p.icon in MapData.MAJOR) and zoom >= 3.0:
					ordered.append(p)
		for p in ordered:
			var hl: bool = p.get("hl", false)
			var major: bool = hl or p.icon in MapData.MAJOR
			var mp := HudWidgets.to_map(p.pos, centre_world, k, c, rot)
			if not frame.grow(-8.0).has_point(mp) or not Geometry2D.is_point_in_polygon(mp, land):
				continue
			var rad := 14.0 if hl else (12.0 if major else 9.0)
			if hl:
				var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 260.0)
				draw_arc(mp, rad + 7.0 + 3.0 * pulse, 0.0, TAU, 28, Color(1.0, 0.85, 0.2, 0.9), 3.0)
			MapIcons.draw(self, p.icon, mp, rad)
			taken.append(Rect2(mp - Vector2(rad, rad), Vector2(rad, rad) * 2.0))
			if hl or (major and zoom >= 1.8) or zoom >= 6.0:
				var name := str(p.label) if p.label != "" else str(MapData.ICON_NAME.get(p.icon, ""))
				var tw := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
				var lr := Rect2(mp + Vector2(rad + 4.0, -9.0), Vector2(tw + 4.0, 18.0))
				var free := frame.grow(-4.0).encloses(lr)
				for t in taken:
					if t.intersects(lr):
						free = false
						break
				if free:
					draw_string_outline(font, mp + Vector2(rad + 5.0, 5.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, HudWidgets.INK)
					draw_string(font, mp + Vector2(rad + 5.0, 5.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, HudWidgets.CREAM)
					taken.append(lr)
			if mouse.distance_to(mp) < rad + 4.0:
				hover = str(p.label)
				hover_at = mp
		for m in markers:
			var mp := HudWidgets.to_map(Vector2(m.pos.x, m.pos.z), centre_world, k, c, rot)
			if frame.has_point(mp):
				if bool(m.get("big", false)):          # point de rendez-vous de la mission suivante : gros repère et son nom
					draw_circle(mp, 15.0, HudWidgets.INK)
					draw_circle(mp, 11.5, m.color)
					draw_circle(mp, 4.5, HudWidgets.INK)
					draw_string_outline(font, mp + Vector2(19.0, 7.0), str(m.get("map_label", m.label)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, HudWidgets.INK)
					draw_string(font, mp + Vector2(19.0, 7.0), str(m.get("map_label", m.label)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, m.color)
				else:
					draw_circle(mp, 9.0, HudWidgets.INK)
					draw_circle(mp, 6.5, m.color)
		var pp := HudWidgets.to_map(player_pos, centre_world, k, c, rot)
		var f := Vector2(0.0, -1.0)          # la carte tourne avec le joueur : sa flèche pointe toujours vers le haut
		var sd := Vector2(1.0, 0.0)
		draw_colored_polygon(PackedVector2Array([pp + f * 15.0, pp - f * 10.0 + sd * 10.0, pp - f * 4.0, pp - f * 10.0 - sd * 10.0]), HudWidgets.INK)
		draw_colored_polygon(PackedVector2Array([pp + f * 11.0, pp - f * 7.0 + sd * 7.0, pp - f * 3.0, pp - f * 7.0 - sd * 7.0]), Color(0.3, 0.55, 0.95))
		if hover != "":
			var tw := font.get_string_size(hover, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			var box := Rect2(hover_at + Vector2(16, -34), Vector2(tw + 16, 26))
			draw_rect(box, HudWidgets.INK)
			draw_rect(box.grow(-2.0), HudWidgets.CREAM)
			draw_string(font, box.position + Vector2(8, 19), hover, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, HudWidgets.INK)
		var out_col := Color(0.07, 0.08, 0.11)
		draw_rect(Rect2(0, 0, view.x, frame.position.y), out_col)
		draw_rect(Rect2(0, frame.end.y, view.x, view.y - frame.end.y), out_col)
		draw_rect(Rect2(0, frame.position.y, frame.position.x, frame.size.y), out_col)
		draw_rect(Rect2(frame.end.x, frame.position.y, view.x - frame.end.x, frame.size.y), out_col)
		if not mission_mode:
			_draw_legend(frame, font)
		_draw_compass(frame, font, rot)
		draw_rect(frame.grow(5.0), HudWidgets.INK, false, 10.0)
		draw_rect(frame, PopStyle.YELLOW, false, 4.0)
		draw_string(font, frame.position + Vector2(14, 28), "Frouch — lieux de la mission" if mission_mode else "Frouch — la ville", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, HudWidgets.CREAM)
		draw_string(font, Vector2(frame.position.x + 14, frame.end.y - 12), "%s : fermer   ·   molette ou + / − : zoom   ·   glisser : déplacer   ·   la carte tourne avec vous" % key_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, HudWidgets.CREAM)

	## Coins de l'île (rectangle du monde, élargi de `pad_m` mètres) projetés sur la carte tournée.
	static func island_poly(isl: Rect2, centre_world: Vector2, k: float, c: Vector2, rot: float, pad_m: float) -> PackedVector2Array:
		var r := isl.grow(pad_m)
		var out := PackedVector2Array()
		for q in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			out.append(HudWidgets.to_map(q, centre_world, k, c, rot))
		return out

	## Rose des vents en haut à droite du cadre : une aiguille vers le nord (qui tourne avec la carte) et la lettre N, droite.
	func _draw_compass(frame: Rect2, font: Font, rot: float) -> void:
		var cc := Vector2(frame.end.x - 70.0, frame.position.y + 70.0)
		var nd := Vector2(0.0, -1.0).rotated(rot)
		var sd := Vector2(-nd.y, nd.x)
		draw_circle(cc, 28.0, HudWidgets.INK)
		draw_circle(cc, 25.0, Color(0.05, 0.06, 0.09, 0.9))
		draw_colored_polygon(PackedVector2Array([cc + nd * 20.0, cc + sd * 6.0, cc - sd * 6.0]), Color(0.86, 0.22, 0.2))
		draw_colored_polygon(PackedVector2Array([cc - nd * 20.0, cc + sd * 6.0, cc - sd * 6.0]), HudWidgets.CREAM)
		var lp := cc + nd * 40.0
		draw_circle(lp, 11.0, HudWidgets.INK)
		draw_circle(lp, 9.0, HudWidgets.CREAM)
		var nw := font.get_string_size("N", HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(font, lp + Vector2(-nw * 0.5, 5.5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, HudWidgets.INK)

	## Légende : une ligne par type d'icône présent sur la carte, en bas à droite du cadre.
	func _draw_legend(frame: Rect2, font: Font) -> void:
		var present := {}
		for p in MapData.pois:
			present[p.icon] = true
		var rows: Array = []
		for ic in MapData.MAJOR + ["pharmacie", "commerce", "pain", "cafe", "banque"]:
			if present.has(ic):
				rows.append(ic)
		var cols := 2
		var per := int(ceil(float(rows.size()) / float(cols)))
		var cw := 190.0
		var rh := 24.0
		var box := Rect2(Vector2(frame.end.x - cw * float(cols) - 20.0, frame.end.y - per * rh - 48.0), Vector2(cw * float(cols) + 10.0, per * rh + 14.0))
		draw_rect(box, Color(0.05, 0.06, 0.09, 0.78))
		draw_rect(box, HudWidgets.INK, false, 2.0)
		for i in rows.size():
			var cx := i / per
			var ry := i % per
			var o := box.position + Vector2(10.0 + float(cx) * cw, 8.0 + float(ry) * rh)
			MapIcons.draw(self, rows[i], o + Vector2(10, 10), 8.0)
			draw_string(font, o + Vector2(26, 15), str(MapData.ICON_NAME.get(rows[i], "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, HudWidgets.CREAM)


# --- Piste de rythme (mission 3) ------------------------------------------------------------------------------------------------------------

class RhythmTrack:
	extends Control
	## Les flèches arrivent de la droite vers la ligne de frappe ; on appuie sur la même flèche quand elle la touche.
	const COLORS := [Color(0.96, 0.42, 0.48), Color(0.35, 0.65, 0.97), Color(0.45, 0.86, 0.52), Color(1.0, 0.8, 0.3)]   # gauche, bas, haut, droite
	const PX_PER_SEC := 190.0
	var view := {}
	var text_scale := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(760, 110)
		clip_contents = true

	## Abscisse d'un temps (fonction pure, testée) : la ligne de frappe est à `hit_x`.
	static func x_of(beat_index: int, beat_len: float, t: float, hit_x: float) -> float:
		return hit_x + (float(beat_index) * beat_len - t) * PX_PER_SEC

	## Triangle pointant dans la direction `d` (0 gauche, 1 bas, 2 haut, 3 droite), centré en `c`, de rayon `r`.
	static func arrow_points(d: int, c: Vector2, r: float) -> PackedVector2Array:
		var f := [Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 0)][d] as Vector2
		var sd := Vector2(-f.y, f.x)
		return PackedVector2Array([c + f * r, c - f * r * 0.7 + sd * r * 0.85, c - f * r * 0.25, c - f * r * 0.7 - sd * r * 0.85])

	func _draw() -> void:
		if view.is_empty():
			return
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color(0.09, 0.1, 0.16, 0.82))
		draw_rect(Rect2(0, 0, w, h), HudWidgets.INK, false, 3.0)
		var hit_x := w * 0.2
		var cy := h * 0.55
		var t: float = view.t
		var bl: float = view.beat
		var arrows: Array = view.arrows
		draw_rect(Rect2(hit_x - 26.0, 8.0, 52.0, h - 16.0), Color(1, 1, 1, 0.12))
		draw_line(Vector2(hit_x, 6.0), Vector2(hit_x, h - 6.0), HudWidgets.CREAM, 3.0)
		var last: Dictionary = view.last
		for k in arrows.size():
			var x := x_of(k, bl, t, hit_x)
			if x < -30.0 or x > w + 30.0:
				continue
			var d: int = arrows[k]
			var past := x < hit_x - 30.0
			var done := int(last.get("k", -1)) == k
			var col: Color = COLORS[d]
			if past and not done:
				col.a = 0.35
			var r := 22.0 if not done else 26.0
			draw_circle(Vector2(x, cy), r + 3.0, HudWidgets.INK)
			draw_circle(Vector2(x, cy), r, col.darkened(0.15) if past else col)
			draw_colored_polygon(arrow_points(d, Vector2(x, cy), r * 0.62), HudWidgets.INK if not past else Color(0, 0, 0, 0.35))
		var q := str(last.get("q", ""))
		if q != "":
			var msg: String = {"perfect": "PARFAIT !", "good": "Bien", "miss": "Raté"}.get(q, "")
			var col2: Color = {"perfect": Color(1.0, 0.85, 0.3), "good": Color(0.6, 0.9, 0.6), "miss": Color(0.95, 0.5, 0.5)}.get(q, HudWidgets.CREAM)
			draw_string(ThemeDB.fallback_font, Vector2(hit_x - 60.0, 26.0), msg, HORIZONTAL_ALIGNMENT_CENTER, 120, int(20 * text_scale), col2)


# --- Balises à l'écran ----------------------------------------------------------------------------------------------------------------------------

class MarkerLayer:
	extends Control
	var markers: Array = []
	var text_scale := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		var view := size
		var font := ThemeDB.fallback_font
		var fs := int(15 * text_scale)
		var taken: Array = []                 # rectangles des libellés déjà posés : on décale les suivants pour ne pas les superposer
		for m in markers:
			var pos: Vector3 = m.pos + Vector3(0, 2.5, 0)
			var behind := cam.is_position_behind(pos)
			var sp := cam.unproject_position(pos)
			var dist := cam.global_position.distance_to(m.pos)
			var label := "%s  %d m" % [m.label, int(dist)]
			if HudWidgets.on_screen(sp, view, 24.0, behind):
				if dist < 6.0:
					continue
				_diamond(sp, m.color, 9.0)
				var at := _free_slot(taken, sp + Vector2(-90, -16))
				draw_string(font, at, label, HORIZONTAL_ALIGNMENT_CENTER, 180, fs, HudWidgets.CREAM)
			else:
				var e := HudWidgets.edge_point(sp, view, 34.0, behind)
				var dir := (e - view * 0.5).normalized()
				_arrow(e, dir, m.color)
				var off := Vector2(-90, -26) if e.y > 60.0 else Vector2(-90, 34)
				draw_string(font, _free_slot(taken, e + off), label, HORIZONTAL_ALIGNMENT_CENTER, 180, fs, HudWidgets.CREAM)

	## Place un libellé de 180 × 20 px au plus près de `p` sans recouvrir un libellé déjà posé (décalage vertical de 20 px).
	static func free_slot(taken: Array, p: Vector2) -> Vector2:
		var q := p
		for _i in 8:
			var r := Rect2(q + Vector2(0, -16), Vector2(180, 20))
			var hit := false
			for t in taken:
				if (t as Rect2).intersects(r):
					hit = true
					break
			if not hit:
				taken.append(r)
				return q
			q.y += 20.0
		return q

	func _free_slot(taken: Array, p: Vector2) -> Vector2:
		return free_slot(taken, p)

	func _diamond(p: Vector2, col: Color, r: float) -> void:
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 3), p + Vector2(r + 3, 0), p + Vector2(0, r + 3), p + Vector2(-r - 3, 0)]), HudWidgets.INK)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), col)

	func _arrow(p: Vector2, dir: Vector2, col: Color) -> void:
		var s := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([p + dir * 18.0, p - dir * 10.0 + s * 13.0, p - dir * 4.0, p - dir * 10.0 - s * 13.0]), HudWidgets.INK)
		draw_colored_polygon(PackedVector2Array([p + dir * 13.0, p - dir * 7.0 + s * 9.0, p - dir * 3.0, p - dir * 7.0 - s * 9.0]), col)
