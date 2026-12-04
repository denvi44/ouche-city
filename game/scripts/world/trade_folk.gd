class_name TradeFolk
extends Node3D
## PNJ de métier (décor, agent 07) : un commerçant sur le pas de chaque boutique, habillé selon le métier du commerce (`trade` du POI),
## et des tenues de métier pour une partie des passants de la vie ambiante (facteur, gendarme, agriculteur, agent municipal…).
## Comme la vie ambiante : tout est LOCAL à chaque joueur, rien n'est répliqué, rien n'influe sur une mission ; absent en headless.
## Les commerçants naissent à moins de SPAWN m du joueur et disparaissent au-delà de OUT m (au plus MAX à la fois) ; ils se tiennent les poings
## sur les hanches ou les bras ballants, regardent le joueur qui passe et lui font signe de la main quand il s'approche.

const MAX := 5                     # chaque personnage coûte une cinquantaine d'appels de rendu : on n'en garde que les plus proches
const SPAWN := 40.0
const OUT := 52.0
const TICK := 0.5
const KEEP_MISSION := 10.0         # m : pas de commerçant planté sur un lieu de mission
const WAVE_DIST := 7.0
const SHADOW_DIST := 20.0          # m : ombre portée seulement de près (un personnage, c'est ~75 pièces, redessinées par chaque cascade d'ombre)

## Tenues : [chemise, pantalon, couvre-chef (couleur), style]. Couleurs et coupes génériques : aucun uniforme ni logo réel.
const WHITE := Color(0.94, 0.94, 0.92)
const CREAM := Color(0.93, 0.9, 0.82)
const NAVY := Color(0.16, 0.2, 0.32)
const GREY := Color(0.42, 0.43, 0.45)


static func outfit(trade: String, seed: int) -> Array:
	var fem := seed % 2 == 1
	var hair: Color = [Color(0.25, 0.17, 0.1), Color(0.5, 0.35, 0.2), Color(0.75, 0.6, 0.35), Color(0.55, 0.55, 0.55), Color(0.15, 0.12, 0.1)][seed % 5]
	var st := {"hair": hair, "hair_style": ("bun" if seed % 3 == 0 else "long") if fem else ("short" if seed % 4 != 0 else "bald"), "feminine": fem, "crop": false, "headgear": "none"}
	if not fem and seed % 3 == 0:
		st["moustache"] = hair.darkened(0.1)
	var shirt := WHITE
	var trousers := NAVY
	var hat := WHITE
	match trade:
		"boulangerie":
			trousers = Color(0.8, 0.78, 0.72)
			st.apron = CREAM
			st.headgear = "toque"
		"boucherie", "charcuterie":
			st.apron = Color(0.86, 0.88, 0.94)
			st.headgear = "cap" if seed % 2 == 0 else "none"
			hat = WHITE
			trousers = GREY
		"poissonnerie":
			st.apron = Color(0.28, 0.42, 0.62)
			st.headgear = "cap"
			hat = NAVY
		"fromagerie":
			st.apron = Color(0.32, 0.48, 0.32)
			trousers = Color(0.3, 0.28, 0.25)
		"fleuriste":
			shirt = Color(0.85, 0.7, 0.75)
			st.apron = Color(0.3, 0.52, 0.32)
		"pharmacie", "opticien":
			shirt = WHITE
			trousers = GREY
			st.glasses = true
		"garage":
			shirt = Color(0.2, 0.3, 0.5)
			trousers = Color(0.2, 0.3, 0.5)
			st.headgear = "cap"
			hat = Color(0.75, 0.2, 0.15)
			st.belt = Color(0.15, 0.15, 0.15)
		"cafe", "restaurant":
			shirt = WHITE
			trousers = Color(0.12, 0.12, 0.14)
			st.vest = Color(0.14, 0.14, 0.16)
			if seed % 2 == 0:
				st.apron = Color(0.14, 0.14, 0.16)
		"creperie":
			shirt = Color(0.9, 0.9, 0.95)
			st.apron = Color(0.2, 0.32, 0.6)
			st.headgear = "beret" if not fem else "none"
			hat = NAVY
		"epicerie", "quincaillerie", "cordonnerie":
			shirt = Color(0.5, 0.5, 0.48)            # blouse grise
			trousers = Color(0.28, 0.26, 0.24)
			if trade == "cordonnerie":
				st.apron = Color(0.42, 0.3, 0.2)
			st.glasses = trade != "epicerie"
		"cave":
			shirt = Color(0.85, 0.82, 0.75)
			st.apron = Color(0.42, 0.12, 0.16)
		"coiffure":
			shirt = Color(0.12, 0.12, 0.14)
			trousers = Color(0.12, 0.12, 0.14)
		"banque", "immobilier":
			shirt = Color(0.22, 0.26, 0.36)
			trousers = Color(0.22, 0.26, 0.36)
			if not fem:
				st.scarf = Color(0.6, 0.15, 0.18)
		"presse", "librairie":
			shirt = Color(0.55, 0.42, 0.3)           # gilet de laine
			trousers = Color(0.3, 0.3, 0.32)
			st.glasses = true
		"brocante":
			shirt = Color(0.45, 0.35, 0.25)
			trousers = Color(0.35, 0.3, 0.25)
			st.headgear = "beret"
			hat = Color(0.15, 0.15, 0.18)
		"vetements":
			shirt = [Color(0.75, 0.25, 0.35), Color(0.25, 0.5, 0.55), Color(0.85, 0.75, 0.4)][seed % 3]
			trousers = Color(0.15, 0.15, 0.2)
		# Passants : métiers de la rue
		"facteur":
			shirt = Color(0.28, 0.42, 0.7)
			trousers = NAVY
			st.headgear = "cap"
			hat = Color(0.95, 0.78, 0.2)
			st.vest = Color(0.95, 0.78, 0.2)
		"gendarme":
			shirt = Color(0.58, 0.7, 0.86)
			trousers = NAVY
			st.headgear = "kepi"
			hat = NAVY
			st.belt = Color(0.1, 0.1, 0.12)
		"agriculteur":
			shirt = Color(0.22, 0.36, 0.6)
			trousers = Color(0.22, 0.36, 0.6)
			st.headgear = "cap"
			hat = Color(0.3, 0.45, 0.25)
			st.shoes = Color(0.2, 0.3, 0.2)
		"municipal":
			shirt = Color(0.25, 0.3, 0.3)
			trousers = Color(0.25, 0.3, 0.3)
			st.vest = Color(0.95, 0.5, 0.12)
			st.headgear = "cap_back" if seed % 2 == 0 else "none"
			hat = Color(0.95, 0.5, 0.12)
		"infirmiere":
			shirt = WHITE
			trousers = WHITE
			st.feminine = true
			st.hair_style = "bun"
		"cure":
			shirt = Color(0.1, 0.1, 0.12)
			trousers = Color(0.1, 0.1, 0.12)
			st.feminine = false
			st.hair_style = "bald"
			st.glasses = true
			st.erase("moustache")
		"chantier":
			shirt = Color(0.35, 0.35, 0.38)
			trousers = Color(0.3, 0.32, 0.4)
			st.vest = Color(0.85, 0.95, 0.25)
			st.headgear = "cap"
			hat = Color(0.95, 0.85, 0.2)
	return [shirt, trousers, hat, st]


## Métiers de la rue tirés pour les passants (pondérés : beaucoup de civils, quelques uniformes).
const STREET_TRADES := ["facteur", "gendarme", "agriculteur", "agriculteur", "municipal", "infirmiere", "cure", "chantier", "boulangerie", "garage"]


## Tenue d'un passant : un sur trois porte une tenue de métier ; [] = tenue civile habituelle (pure, testée).
static func street_outfit(serial: int, roll: float) -> Array:
	if roll > 0.36 or HomeDressing.disabled():
		return []
	return outfit(STREET_TRADES[serial % STREET_TRADES.size()], serial)


const ROAD_MARGIN := 0.4           # m : distance mini entre ses pieds et le bord de la chaussée
const WALKWAYS := ["path", "footway", "track", "pedestrian", "steps", "cycleway"]


## Distance (m) du point au bord de la chaussée carrossable la plus proche ; négative = sur la route (pure, testée).
static func road_gap(road_lines: Array, p: Vector2) -> float:
	var best := 1e9
	for r in road_lines:
		if str(r.kind) in WALKWAYS:
			continue
		var pts: PackedVector2Array = r.pts
		for i in pts.size() - 1:
			best = minf(best, Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_to(p) - float(r.width) * 0.5)
	return best


var world: Node
var builder: CityBuilder
var spots: Array = []              # {pos: Vector3, yaw, trade, seed, node, mood}
var live: Array = []
var _tick := 0.0
var enabled := true


func setup(p_world: Node, p_builder: CityBuilder, pois: Array) -> void:
	name = "Commercants"
	world = p_world
	builder = p_builder
	var keep: Array = []
	for p in pois:
		if p.has("prop") or p.has("missions") or str(p.get("kind", "")) in ["mission_target", "mission_start", "spawn", "hideout"]:
			keep.append(Vector2(float(p.position[0]), float(p.position[1])))
	var ax = p_world.get("annexes")          # personnages des missions annexes (la fromagère du calva) : pas de commerçant par-dessus
	if ax and ax.has_method("reserved_spots"):
		keep.append_array(ax.reserved_spots())
	for p in pois:
		if str(p.get("kind", "")) != "shop" or not p.has("trade") or not p.has("facing") or p.has("prop"):
			continue
		var c := Vector2(float(p.position[0]), float(p.position[1]))
		var f := float(p.facing)
		var fwd := Vector2(sin(f), cos(f))
		var side := Vector2(fwd.y, -fwd.x)
		var seed := absi(str(p.id).hash())
		# Sur le trottoir, un pas devant la vitrine, à côté de la porte (jamais pile devant : on entre et on sort).
		var q := Vector2.INF
		for step in [1.15, 0.8, 0.5, 0.2]:          # si la vitrine donne droit sur la chaussée, il se serre contre la façade
			var cand: Vector2 = c + fwd * step + side * (0.9 if seed % 2 == 0 else -0.9)
			if road_gap(p_builder.road_lines, cand) >= ROAD_MARGIN:
				q = cand
				break
		if q == Vector2.INF:
			continue          # pas de trottoir devant cette boutique : pas de commerçant planté sur la route
		var near := false
		for k in keep:
			if q.distance_to(k) < KEEP_MISSION:
				near = true
				break
		if near:
			continue
		spots.append({"pos": Vector3(q.x, builder.height_at(q.x, q.y), q.y), "yaw": f + PI, "trade": str(p.trade), "seed": seed, "node": null,
			"mood": "akimbo" if seed % 3 != 2 else "normal"})
	enabled = bool(get_node("/root/Settings").ambient_life)


func set_enabled(on: bool) -> void:
	enabled = on
	if not on:
		for s in live:
			if is_instance_valid(s.node):
				s.node.queue_free()
			s.node = null
		live.clear()


func _focus() -> Vector3:
	var pr = world.get("players_root")
	if pr:
		var me = pr.get_node_or_null(str(multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1))
		if me:
			return (me as Node3D).global_position
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam.global_position if cam else Vector3.ZERO


func _process(delta: float) -> void:
	if not enabled:
		return
	var f := _focus()
	_tick += delta
	if _tick >= TICK:
		_tick = 0.0
		_maintain(f)
	for s in live:
		var m: CharacterModel = s.node
		var to := Vector2(f.x - s.pos.x, f.z - s.pos.z)
		var d := to.length()
		var yaw := float(s.yaw)
		if d < 14.0:
			# Il suit des yeux (et du buste) le joueur qui passe, sans lui tourner le dos à la boutique.
			var want := atan2(-to.x, -to.y)
			yaw = float(s.yaw) + clampf(wrapf(want - float(s.yaw), -PI, PI), -1.2, 1.2)
		m.rotation.y = lerp_angle(m.rotation.y, yaw, clampf(3.0 * delta, 0.0, 1.0))
		m.pose_override = {"speed": 0.0, "mood": "wave" if d < WAVE_DIST else str(s.mood)}


func _maintain(f: Vector3) -> void:
	for s in live:
		var near := Vector2(f.x - s.pos.x, f.z - s.pos.z).length() < SHADOW_DIST
		if bool(s.get("shadow", true)) != near:
			s.shadow = near
			for gi in (s.node as Node).find_children("*", "GeometryInstance3D", true, false):
				var g := gi as GeometryInstance3D
				if not g.has_meta("ombre0"):
					g.set_meta("ombre0", g.cast_shadow)          # réglage d'origine (les pièces du visage n'en portent pas)
				g.cast_shadow = g.get_meta("ombre0") if near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(live.size() - 1, -1, -1):
		var s: Dictionary = live[i]
		if Vector2(f.x - s.pos.x, f.z - s.pos.z).length() > OUT:
			if is_instance_valid(s.node):
				s.node.queue_free()
			s.node = null
			live.remove_at(i)
	if live.size() >= MAX:
		return
	var born := 0
	var order := spots.filter(func(s): return s.node == null and Vector2(f.x - s.pos.x, f.z - s.pos.z).length() <= SPAWN)
	order.sort_custom(func(a, b): return Vector2(f.x - a.pos.x, f.z - a.pos.z).length() < Vector2(f.x - b.pos.x, f.z - b.pos.z).length())
	for s in order:
		if s.node != null or born >= 2 or live.size() >= MAX:
			continue
		if Vector2(f.x - s.pos.x, f.z - s.pos.z).length() > SPAWN:
			continue
		var o := outfit(str(s.trade), int(s.seed))
		var m := CharacterModel.make(o[0], o[1], o[2], o[3])
		m.name = "Commercant_%s" % s.trade
		add_child(m)
		m.global_position = s.pos
		m.rotation.y = float(s.yaw)
		m.pose_override = {"speed": 0.0, "mood": str(s.mood)}
		SoloSolids.attach_capsule(m)
		s.node = m
		live.append(s)
		born += 1
