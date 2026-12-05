class_name MissionM02
extends MissionBase
## Mission 02 « Tuning du samedi soir » (agent 05), état à autorité serveur.
##
## Étapes (missions/m02_tuning_samedi.json) : parts (4 sources) → assembly (mini-jeux) →
## test_drive (course chronométrée + radar) → meet (jury) → drag (400 m contre Dylan, turbo unique).
## Ce qui n'est pas encore là : cinématique d'intro, répartition des rôles entre joueurs humains
## (pilote / chineur / mécano / ambianceur), mini-jeux de montage variés (un seul : le timing).
## Les paramètres viennent du JSON (copié dans res://assets/missions/).

const MISSION_FILE := "res://assets/missions/m02_tuning_samedi.json"
const SYNC_PERIOD := 0.25
const PARTS := ["jantes", "pot", "neons", "caisson", "aileron"]
const PART_NAMES := {"jantes": "Jantes", "pot": "Pot d'échappement", "neons": "Néons", "caisson": "Caisson de basses", "aileron": "Aileron"}
const PART_PRICE := {"jantes": 90, "pot": 120, "neons": 70, "caisson": 100, "aileron": 80}
const NEAR := {"casse": 7.0, "annonce": 4.5, "shop": 4.5, "dylan": 6.0, "garage": 6.0, "car": 4.5, "meet": 9.0, "start": 40.0}
const HAGGLE := [0.4, 0.5, 0.6, 0.7, 0.8]                    # parts du prix qu'on peut proposer
const RESERVES := [0.5, 0.6, 0.7]                            # prix plancher caché du père Bernard (part du prix), tiré une fois par partie : une offre ≥ plancher est acceptée DU PREMIER COUP
const GINETTE_BONUS := 0.3                                   # Ginette négocie mieux que quiconque
const SEARCH_TIME := 6.0
const SEARCH_COOLDOWN := 8.0
const HAGGLE_COOLDOWN := 6.0
const MINI_TIMEOUT := 7.0
const MINI_SPEED := 2.4
const MINI_ZONE := Vector2(0.38, 0.62)
const MECANO_SUCCESS := 0.7
const FLASH_FINE := 30
const RADAR_KMH := 30
const FLASH_SPEED := RADAR_KMH / 3.6                         # 30 km/h, en m/s
const TD_PAR_SPEED := 9.0                                    # m/s moyens attendus à l'essai
const COUNTDOWN := 3.0
const BOOST_TIME := 3.0
const BOOST_MIN_RATIO := 0.55                                # turbo avant 55 % de la vitesse max : moteur cassé
const RACE_TIMEOUT := 60.0
const START_HOUR := 18.5            # le samedi soir commence au coucher du soleil : la nuit tombe pendant la mission
const DRAG_HOUR := 21.9               # heure du drag : en pleine nuit, phares et piste éclairés (échéance : 22 h)
const ID_GEGE := -1
const ID_GINETTE := -2
const ID_KEVIN := -4
const WANTED_TIME := 90.0

# Paramètres du JSON.
var mission_id := "m02_tuning_samedi"
var budget_base := 400
var required_parts := 3
var jury_max := 10
var penalty_per_fail := 1
var drag_length := 400.0
var deadline_hour := 22.0
var rewards := {}

# État répliqué.
var budget := 0
var parts: Array = []
var sources: Dictionary = {"casse": false, "annonce": false, "auto_bling_27": false, "cour_dylan": false}
var wanted := 0
var wanted_left := 0.0
var flags: Array = []
var menu := ""                          # "" | "haggle" | "shop"
var menu_options: Array = []
var menu_peer := 0
var search_progress := -1.0             # -1 : pas de fouille ; 0..1 sinon
var assembly_idx := 0
var assembly_total := 0
var mini_t := 0.0
var mini_fails := 0
var cp_index := 0
var cp_total := 0
var flashed := false
var td_time := 0.0
var _strip_lights: Array = []
var _strip_t := 0.0
var jury := {}                          # {look, son, presence, total}
var race_state := "idle"                # idle | countdown | go | finished
var race_count := 0.0
var race_sp := 0.0                      # progression du joueur sur la piste (m)
var race_sd := 0.0                      # progression de Dylan (m)
var race_time := 0.0
var boosts_left := 1
var times := {"player": 0.0, "dylan": 0.0}
var result := ""                        # "" | "win" | "lose"
var medal := ""
var test_roll := -1.0                   # tirage imposé (tests)
var rng := RandomNumberGenerator.new()

var zones := {}                         # name -> Vector3
var strip_dir := Vector2(0, 1)
var car: Car                            # = van (la Fusée)
var dylan: Car
var guard: Guard
var day_night: DayNight
var td_route := PackedVector2Array()
var td_points: Array = []               # points de contrôle (Vector2)
var td_radar := Vector2.ZERO
var td_par := 0.0
var _search_peer := 0
var _search_cd := 0.0
var _haggle_cd := 0.0
var _reserve := -1.0              # plancher du père Bernard (voir RESERVES) ; tiré à la première offre
var _annonce_pot: Node3D          # le pot d'échappement posé sur l'étal du père Bernard (disparaît une fois acheté)
var _boost_left := 0.0
var _last_count := 0
var _spots := {}
var _td_nodes: Array = []
var _td_payload := {}
var _td_cp_nodes: Array = []            # balises des contrôles, dans l'ordre (le dernier : le rendez-vous)
var _radar_flash: OmniLight3D           # flash du radar (éteint hors déclenchement)
var _radar_lens: StandardMaterial3D     # vitre du flash, qui s'illumine avec lui
var _flash_t := -1.0                    # temps depuis le dernier flash (s), < 0 : rien en cours
var _sync_t := 0.0
var _dirty := true
var _snd := {}
var _ground: Callable


func _ready() -> void:
	title = "Tuning du samedi soir"
	step = "parts"
	rng.seed = 20260102
	var m = CityBuilder.read_json(MISSION_FILE)
	if m is Dictionary:
		mission_id = m.id
		title = m.title
		budget_base = int(m.budget.solo)
		jury_max = int(m.steps[5].max) if m.steps.size() > 5 and m.steps[5].has("max") else 10
		for st in m.steps:
			if st.id == "assembly":
				penalty_per_fail = -int(st.penaltyPerFail)
			if st.id == "drag":
				drag_length = float(st.distanceM)
		var dl: PackedStringArray = str(m.deadline).split(":")
		deadline_hour = float(dl[0]) + float(dl[1]) / 60.0
		rewards = m.rewards


# --- Mise en place -----------------------------------------------------------------------------------------

func setup(pois: Array, ground: Callable, vehicle: Vehicle, players_root: Node3D) -> void:
	_ground = ground
	van = vehicle
	car = vehicle as Car
	_players_root = players_root
	var w := get_parent()
	day_night = w.get("day_night")
	var info := {}
	for p in pois:
		info[p.id] = p
	var map := {"garage_kevin": "garage", "voiture_kevin": "car_spawn", "casse_dugenou": "casse", "annonce_vendeur": "annonce",
		"auto_bling_27": "shop", "cour_dylan": "dylan", "parc_rdv": "meet", "drag_depart": "start", "drag_arrivee": "finish"}
	for id in map:
		if info.has(id):
			var x := float(info[id].position[0])
			var z := float(info[id].position[1])
			zones[map[id]] = Vector3(x, ground.call(x, z), z)
	if info.has("drag_depart"):
		var a := float(info.drag_depart.get("facing", 0.0))
		strip_dir = Vector2(sin(a), cos(a))
	# Adversaire et gardien : présents sur tous les pairs (mêmes noms).
	dylan = Car.new()
	dylan.name = "Dylan"
	dylan.body_color = Color(0.2, 0.35, 0.8)
	dylan.max_speed = 28.9
	dylan.accel = 9.15
	dylan.vehicle_name = "La Sapristi GT de Dylan"
	dylan.ai_script = Callable(self, "_dylan_ai")
	if zones.has("start"):
		var lane := _lane(1)
		dylan.position = Vector3(lane.x, ground.call(lane.x, lane.y) + 0.5, lane.y)
		dylan.rotation.y = atan2(-strip_dir.x, -strip_dir.y)
	w.add_child.call_deferred(dylan)
	guard = Guard.new()
	guard.name = "Gardien"
	if zones.has("casse"):
		var c := Vector2(zones.casse.x, zones.casse.z)
		var perp := Vector2(-strip_dir.y, strip_dir.x)
		guard.a = c + perp * 9.0
		guard.b = c - perp * 9.0 + strip_dir * 4.0
		# Ronde fermée autour et à travers la casse : il repasse près du tas toutes les ~20 s, et jamais deux fois par le même côté.
		var up := strip_dir
		guard.route = [c + perp * 8.0 + up * 5.0, c - perp * 8.0 + up * 5.0, c - perp * 6.0 - up * 6.0, c + perp * 6.0 - up * 6.0]
		guard.position = Vector3(guard.a.x, ground.call(guard.a.x, guard.a.y) + 0.3, guard.a.y)
	w.add_child.call_deferred(guard)
	if zones.has("start"):
		_build_strip_lights(w)
	if zones.has("annonce"):
		_build_annonce(w, float(info.annonce_vendeur.get("facing", 0.0)))
	_activate_deferred.call_deferred()
	var humans := 1
	required_parts = 3
	budget = budget_base


func _activate_deferred() -> void:
	if guard:
		guard.set_active(true)


## L'étal du père Bernard : un tréteau, le pot d'échappement chromé qu'on marchande, et le panneau de l'annonce (prix demandé).
## Sans ça, le menu de marchandage proposait des pourcentages sans qu'on voie de quoi il s'agissait.
func _build_annonce(w: Node, facing: float) -> void:
	var root := Node3D.new()
	root.name = "EtalAnnonce"
	var k := PropKit.new()
	k.add_box(Vector3(1.8, 0.1, 0.8), Vector3(0, 0.85, 0), PropKit.WOOD)
	for sx in [-0.75, 0.75]:
		k.add_box(Vector3(0.1, 0.85, 0.7), Vector3(sx, 0.42, 0), PropKit.WOOD_DARK)
	k.add_cyl(0.05, 0.05, 1.7, Vector3(-1.3, 0.85, 0), PropKit.WOOD_DARK, Vector3.ZERO, 6)      # montant du panneau, bas : la maison a déjà son enseigne plus haut
	k.add_box(Vector3(1.9, 0.75, 0.06), Vector3(-1.3, 1.75, 0), PropKit.CREAM)
	k.add_box(Vector3(1.96, 0.06, 0.07), Vector3(-1.3, 2.15, 0), PropKit.RED)
	root.add_child(k.build())
	var pot := PropKit.new()      # silencieux chromé posé à plat : corps, cône, embout
	var chrome := Color(0.78, 0.8, 0.84)
	pot.add_cyl(0.2, 0.2, 0.9, Vector3(0, 0, 0), chrome, Vector3(0, 0, PI / 2.0), 12)
	pot.add_cyl(0.07, 0.2, 0.3, Vector3(0.55, 0, 0), chrome.darkened(0.12), Vector3(0, 0, -PI / 2.0), 12)
	pot.add_cyl(0.09, 0.09, 0.45, Vector3(-0.65, 0, 0), chrome.darkened(0.25), Vector3(0, 0, PI / 2.0), 10)
	_annonce_pot = pot.build()
	_annonce_pot.position = Vector3(0.1, 1.17, 0)
	root.add_child(_annonce_pot)
	var lab := Label3D.new()
	lab.text = "POT D'ÉCHAPPEMENT\n%d €\nPère Bernard" % int(PART_PRICE.pot)
	lab.font_size = 48
	lab.pixel_size = 0.0034
	lab.outline_size = 0
	lab.modulate = Color(0.15, 0.12, 0.1)
	lab.position = Vector3(-1.3, 1.75, 0.05)
	lab.double_sided = true
	root.add_child(lab)
	var z: Vector3 = zones.annonce
	var side := Basis(Vector3.UP, facing) * Vector3(0, 0, 1.2)      # un peu devant la maison, face à la rue
	root.position = Vector3(z.x + side.x, _ground.call(z.x + side.x, z.z + side.z), z.z + side.z)
	root.rotation.y = facing
	w.add_child.call_deferred(root)


## Piste du drag éclairée (la mission se joue à la nuit tombée) : un lampadaire tous les 50 m en quinconce, portiques de départ et d'arrivée.
## Les lampes brillent toujours ; les projecteurs ne s'allument que la nuit (voir _process).
func _build_strip_lights(w: Node) -> void:
	var root := Node3D.new()
	root.name = "PisteEclairee"
	var perp := Vector2(-strip_dir.y, strip_dir.x)
	var s := Vector2(zones.start.x, zones.start.z)
	var dir := strip_dir
	if zones.has("finish"):
		var f := Vector2(zones.finish.x, zones.finish.z) - s
		if f.length() > 50.0:
			dir = f.normalized()
	var lamp := Color(1.0, 0.92, 0.7)
	for i in range(0, int(drag_length / 50.0) + 1):
		var side := 1.0 if i % 2 == 0 else -1.0
		var p := _roadside(s + dir * 50.0 * float(i), side, perp)
		var out := (p - (s + dir * 50.0 * float(i))).normalized()      # du bord de route vers l'extérieur
		var k := PropKit.new()
		k.add_cyl(0.1, 0.12, 7.0, Vector3(0, 3.5, 0), Color(0.25, 0.26, 0.3), Vector3.ZERO, 8)
		k.add_box(Vector3(0.9, 0.1, 0.16), Vector3(-0.4, 7.0, 0), Color(0.25, 0.26, 0.3))
		k.add_box(Vector3(0.8, 0.14, 0.45), Vector3(-0.85, 6.92, 0), lamp, Vector3.ZERO, true)
		var n := k.build()
		n.position = Vector3(p.x, _ground.call(p.x, p.y), p.y)
		n.rotation.y = atan2(-out.y, out.x)       # le bras part vers la piste
		root.add_child(n)
		var sl := SpotLight3D.new()
		sl.position = n.position + Vector3(-out.x * 0.85, 6.8, -out.y * 0.85)
		sl.rotation.x = -PI / 2.0
		sl.spot_range = 16.0
		sl.spot_angle = 62.0
		sl.light_energy = 2.4
		sl.light_color = lamp
		sl.shadow_enabled = false
		sl.visible = false
		root.add_child(sl)
		_strip_lights.append(sl)
	# Portiques : départ et arrivée, bandeau damier lumineux.
	for e in [0.0, drag_length]:
		var c: Vector2 = s + strip_dir * float(e)
		var g := PropKit.new()
		var half := 6.0
		for sd in [-1.0, 1.0]:
			g.add_cyl(0.14, 0.14, 6.0, Vector3(perp.x * half * sd, 3.0, perp.y * half * sd), Color(0.2, 0.2, 0.24), Vector3.ZERO, 8)
		var gn := g.build()
		gn.position = Vector3(c.x, _ground.call(c.x, c.y), c.y)
		gn.rotation.y = atan2(strip_dir.x, strip_dir.y)
		var beam := PropKit.new()
		beam.add_box(Vector3(half * 2.0, 0.5, 0.25), Vector3(0, 6.0, 0), Color(0.95, 0.95, 0.95), Vector3.ZERO, true)
		for q in 12:
			if q % 2 == 0:
				beam.add_box(Vector3(half * 2.0 / 12.0, 0.5, 0.27), Vector3(-half + half * 2.0 / 12.0 * (float(q) + 0.5), 6.0, 0), Color(0.08, 0.08, 0.1))
		gn.add_child(beam.build())
		root.add_child(gn)
	w.add_child.call_deferred(root)


## Point en bordure de chaussée (côté `side`) à hauteur de `at` : jamais sur la route, quelle que soit sa largeur ni sa courbure.
func _roadside(at: Vector2, side: float, fallback_perp: Vector2) -> Vector2:
	var b = _world_builder()
	var best := 25.0
	var res := at + fallback_perp * 9.0 * side
	if b != null:
		for r in b.road_lines:
			var pts: PackedVector2Array = r.pts
			for k in range(pts.size() - 1):
				var c := Geometry2D.get_closest_point_to_segment(at, pts[k], pts[k + 1])
				var d := c.distance_to(at)
				if d < best and pts[k].distance_to(pts[k + 1]) > 0.01:
					best = d
					var t := (pts[k + 1] - pts[k]).normalized()
					var nrm := Vector2(-t.y, t.x) * side
					res = c + nrm * (float(r.width) * 0.5 + float(r.sw) + 1.6)
	return res


func _world_builder():
	var w := get_parent()
	return w.get("builder") if w else null


## Voie de la grille : -1 = joueur, +1 = Dylan (perpendiculaire à la piste, 2,5 m du centre).
func _lane(side: int) -> Vector2:
	var perp := Vector2(-strip_dir.y, strip_dir.x)
	var s := Vector2(zones.start.x, zones.start.z)
	return s + perp * 2.5 * side


func companion_roles() -> Dictionary:
	return {ID_GEGE: "ambianceur", ID_GINETTE: "chineuse", ID_KEVIN: "mecano"}


func look_target() -> Vector3:
	return zones.get("car_spawn", Vector3.ZERO)


## Emplacement d'attente d'un compagnon (calculé à la demande, physique prête).
func spot(name: String) -> Vector3:
	if _spots.has(name):
		return _spots[name]
	var base := Vector3.ZERO
	match name:
		"garage_kevin":
			base = _near_zone("garage", 2.5)
		"meet_gege":
			base = _near_zone("meet", 3.0)
		"annonce":
			base = _near_zone("annonce", 1.5)
		_:
			return Vector3.ZERO
	var w := get_parent()
	if w and w.has_method("find_free_spawn"):
		base = w.find_free_spawn(base)
	_spots[name] = base
	return base


func _near_zone(zone: String, side: float) -> Vector3:
	if not zones.has(zone):
		return Vector3.ZERO
	return zones[zone] + Vector3(side, 0.0, side * 0.6)


# --- Interaction ---------------------------------------------------------------------------------------------

func _dist(pos: Vector3, zone: String) -> float:
	if not zones.has(zone):
		return INF
	return Vector2(pos.x - zones[zone].x, pos.z - zones[zone].z).length()


func _near(pos: Vector3, zone: String) -> bool:
	return _dist(pos, zone) < float(NEAR[zone])


func resolve(peer: int, pos: Vector3) -> Dictionary:
	if step in ["done", "failed"]:
		return {}
	if menu != "" and menu_peer == peer:
		return {"kind": "none", "label": ("Tapez 1 à 5 : votre offre pour le pot" if menu == "haggle" else "Tapez le numéro de la pièce à acheter (1 à %d)" % menu_options.size())}
	if van and van.driver == peer:
		if step == "drag" and race_state == "idle" and _dist(van.global_position, "start") < float(NEAR.start):
			return {"kind": "start_race", "label": "Se placer sur la grille et lancer le départ"}
		return {"kind": "exit", "label": "Descendre de la Fusée"}
	match step:
		"parts":
			if _search_peer == peer and search_progress >= 0.0:
				return {"kind": "none", "label": "Fouille en cours (%d %%) : ne bougez pas, évitez le gardien" % int(search_progress * 100.0)}
			if _near(pos, "casse") and not sources.casse and _search_cd <= 0.0 and _search_peer == 0:
				return {"kind": "search", "label": "Fouiller la casse (restez immobile, le gardien rôde)"}
			if _near(pos, "annonce") and not sources.annonce and _haggle_cd <= 0.0:
				return {"kind": "haggle", "label": "Marchander le pot d'échappement du père Bernard (%d €)" % int(PART_PRICE.pot)}
			if _near(pos, "shop"):
				return {"kind": "shop", "label": "Acheter des pièces chez Auto Bling 27 (prix +50 %)"}
			if _near(pos, "dylan") and not sources.cour_dylan:
				return {"kind": "steal", "label": "Piquer les néons dans la cour de Dylan (il vous reconnaîtra)"}
			if _near(pos, "garage") and parts.size() >= required_parts:
				return {"kind": "assemble", "label": "Monter les %d pièces avec Kévin" % parts.size()}
			if _near(pos, "garage"):
				return {"kind": "none", "label": "Il faut %d pièces avant de monter (vous en avez %d)" % [required_parts, parts.size()]}
		"assembly":
			if _near(pos, "garage"):
				return {"kind": "press", "label": "Appuyez quand le curseur est dans la zone verte !"}
		"test_drive", "meet", "drag":
			if van and van.driver == 0 and van.global_position.distance_to(pos) < float(NEAR.car):
				return {"kind": "enter", "label": "Monter dans la Fusée"}
	return {}


func interact(peer: int, allowed: Array = []) -> void:
	if not is_server():
		return
	var player := actor(peer) as Player
	if player == null:
		return
	var r := resolve(peer, player.global_position)
	var kind: String = r.get("kind", "")
	if kind == "" or kind == "none" or (not allowed.is_empty() and not (kind in allowed)):
		return
	match kind:
		"search":
			_search_peer = peer
			search_progress = 0.0
			_log("%s fouille la casse en silence…" % player.display_name)
		"haggle":
			_open_menu("haggle", peer)
		"shop":
			_open_menu("shop", peer)
		"steal":
			_steal(peer, player)
		"assemble":
			_start_assembly()
		"press":
			_mini_press(peer)
		"enter":
			van.driver = peer
			van.controller = peer
		"exit":
			_exit_car(player)
		"start_race":
			_start_race()
	_mark()


func _exit_car(player: Player) -> void:
	var left := -van.global_transform.basis.x
	var spot2 := van.global_position + left * 2.4
	var w := get_parent()
	if w.has_method("find_free_spawn"):
		spot2 = w.find_free_spawn(spot2)
	van.driver = 0
	van.controller = 0
	player.global_position = spot2
	player.velocity = Vector3.ZERO


func request_interact() -> void:
	if is_server():
		interact(multiplayer.get_unique_id())
	else:
		_request_interact.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _request_interact() -> void:
	if is_server():
		interact(multiplayer.get_remote_sender_id())


func request_choice(option: String) -> void:
	if is_server():
		choose_for(multiplayer.get_unique_id(), option)
	else:
		_request_choice.rpc_id(1, option)


@rpc("any_peer", "call_remote", "reliable")
func _request_choice(option: String) -> void:
	if is_server():
		choose_for(multiplayer.get_remote_sender_id(), option)


func request_boost() -> void:
	if is_server():
		boost(multiplayer.get_unique_id())
	else:
		_request_boost.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _request_boost() -> void:
	if is_server():
		boost(multiplayer.get_remote_sender_id())


# --- Menus : marchandage et boutique ---------------------------------------------------------------------------

func price_of(part: String, shop := false) -> int:
	var p: int = PART_PRICE[part]
	return int(ceil(p * 1.5)) if shop else p


func _open_menu(kind: String, peer: int) -> void:
	menu = kind
	menu_peer = peer
	menu_options = []
	if kind == "haggle":
		for h in HAGGLE:
			menu_options.append("Offrir %d € pour le pot (%d %% de %d €)" % [int(PART_PRICE.pot * h), int(h * 100), int(PART_PRICE.pot)])
	else:
		for part in PARTS:
			var owned: bool = part in parts
			menu_options.append("%s — %d €%s" % [PART_NAMES[part], price_of(part, true), " (déjà acheté)" if owned else ""])


## Choix dans le menu ouvert par `peer` (touches 1 à 5, ou IA).
func choose_for(peer: int, option: String) -> void:
	if not is_server() or menu == "" or menu_peer != peer or not option.is_valid_int():
		return
	var idx := int(option) - 1
	if idx < 0 or idx >= menu_options.size():
		return
	var who := actor(peer) as Player
	var name := who.display_name if who else "Quelqu'un"
	if menu == "haggle":
		var share: float = HAGGLE[idx]
		if _reserve < 0.0:
			_reserve = (0.3 + 0.5 * test_roll) if test_roll >= 0.0 else float(RESERVES[rng.randi() % RESERVES.size()])
		var floor_share := _reserve - (GINETTE_BONUS if peer == ID_GINETTE else 0.0)          # Ginette sait le prendre : il descend un peu plus bas avec elle
		var offer := int(PART_PRICE.pot * share)
		if offer > budget:
			_log("%s n'a pas de quoi offrir %d €." % [name, offer])
		elif share >= floor_share - 0.0001:
			budget -= offer
			_add_part("pot", "annonce")
			_log("%s : « Tope là ! » Pot d'échappement acheté %d €." % [name, offer])
			bark("m02_haggle_ok", 10.0)
		else:
			_haggle_cd = HAGGLE_COOLDOWN
			if share >= floor_share - 0.15:
				_log("Le père Bernard hésite : « Tu t'approches… mais pas assez. » (réessayez dans %d s : proposez un peu plus)" % int(HAGGLE_COOLDOWN))
			else:
				_log("Le père Bernard refuse : « Pour ce prix-là, je le garde ! » (réessayez dans %d s : bien plus haut)" % int(HAGGLE_COOLDOWN))
			bark("m02_haggle_no", 10.0)
	elif menu == "shop":
		var part: String = PARTS[idx]
		var price := price_of(part, true)
		if part in parts:
			_log("Vous avez déjà : %s." % PART_NAMES[part])
		elif price > budget:
			_log("Trop cher : %s coûte %d €, il vous reste %d €." % [PART_NAMES[part], price, budget])
		else:
			budget -= price
			_add_part(part, "auto_bling_27")
			_log("Achat chez Auto Bling 27 : %s pour %d €." % [PART_NAMES[part], price])
	menu = ""
	menu_peer = 0
	menu_options = []
	_mark()


func _add_part(part: String, source: String) -> void:
	if not (part in parts):
		parts.append(part)
	if source == "annonce" or source == "casse" or source == "cour_dylan":
		sources[source] = true


func _steal(peer: int, player: Player) -> void:
	sources.cour_dylan = true
	_add_part("neons", "cour_dylan")
	wanted = 1
	wanted_left = WANTED_TIME
	if not ("dylan_recognizes_parts" in flags):
		flags.append("dylan_recognizes_parts")
	_log("%s embarque les néons de Dylan ! Recherché niveau 1 : la gendarmerie rôde. Dylan reconnaîtra ses pièces." % player.display_name)
	bark("m02_steal", 30.0)


# --- Casse : fouille furtive -----------------------------------------------------------------------------------------

func _tick_search(delta: float) -> void:
	_search_cd = maxf(_search_cd - delta, 0.0)
	_haggle_cd = maxf(_haggle_cd - delta, 0.0)
	if search_progress < 0.0:
		return
	var p := actor(_search_peer) as Player
	if p == null or not _near(p.global_position, "casse"):
		_cancel_search("Vous vous éloignez de la casse : fouille abandonnée.")
		return
	if Vector2(p.velocity.x, p.velocity.z).length() > 0.8:
		_cancel_search("Vous avez bougé : le tas s'effondre, la fouille est à refaire.")
		return
	if guard and guard.active and guard.can_see(p.global_position):
		guard.alert_left = 4.0
		_cancel_search("Le gardien vous a repéré ! « Eh, vous là-bas ! » Attendez qu'il s'éloigne.")
		_search_cd = SEARCH_COOLDOWN
		return
	search_progress += delta / SEARCH_TIME
	if search_progress >= 1.0:
		search_progress = -1.0
		_search_peer = 0
		if "jantes" in parts:
			sources.casse = true
			_log("La casse ne contient rien d'autre d'intéressant : vous avez déjà des jantes.")
		else:
			_add_part("jantes", "casse")
			sources.casse = true
			_log("Bingo : un jeu de jantes presque neuves dans la casse ! Personne ne vous a vu.")
			bark("m02_casse_bingo", 30.0)
		_mark()


func _cancel_search(text: String) -> void:
	search_progress = -1.0
	_search_peer = 0
	_log(text)
	_mark()


# --- Montage : mini-jeux de timing ------------------------------------------------------------------------------------

func mini_pos() -> float:
	return 0.5 + 0.5 * sin(mini_t * MINI_SPEED)


func _start_assembly() -> void:
	step = "assembly"
	assembly_total = parts.size()
	assembly_idx = 0
	mini_t = 0.0
	mini_fails = 0
	_log("Kévin déroule le cric : %d pièces à monter. Appuyez quand le curseur est dans la zone verte !" % assembly_total)


func _mini_press(_peer: int) -> void:
	var pos := mini_pos()
	_mini_result(pos >= MINI_ZONE.x and pos <= MINI_ZONE.y, false)


func _mini_result(ok: bool, by_kevin: bool) -> void:
	var part: String = parts[assembly_idx] if assembly_idx < parts.size() else ""
	if ok:
		_log("%s monté%s : %s." % [PART_NAMES.get(part, part), " par Kévin" if by_kevin else "", "nickel"])
	else:
		mini_fails += 1
		_log("Raté ! %s monté de travers (−%d point au jury)." % [PART_NAMES.get(part, part), penalty_per_fail])
		bark("m02_assembly_fail", 10.0)
	assembly_idx += 1
	mini_t = 0.0
	if assembly_idx >= assembly_total:
		_finish_assembly()


func _tick_assembly(delta: float) -> void:
	mini_t += delta
	if mini_t >= MINI_TIMEOUT:
		# Personne n'a appuyé : le mécano s'en charge (70 % de réussite), sinon c'est raté.
		var kevin_here := actor(ID_KEVIN) != null
		var roll := test_roll if test_roll >= 0.0 else rng.randf()
		_mini_result(kevin_here and roll < MECANO_SUCCESS, kevin_here)
		_mark()


func _finish_assembly() -> void:
	step = "test_drive"
	if car:
		car.set_parts(parts)
	_build_test_drive()
	_log("La Fusée est prête ! Essai routier : passez tous les points de contrôle, et levez le pied devant le radar.")


# --- Essai routier ------------------------------------------------------------------------------------------------------

func _build_test_drive() -> void:
	if not zones.has("car_spawn") or not zones.has("meet"):
		return
	var nav := RoadNav.load_default(true)
	td_route = nav.find_path(Vector2(zones.car_spawn.x, zones.car_spawn.z), Vector2(zones.meet.x, zones.meet.z))
	var total := RoadNav.length_of(td_route)
	var pts := []
	for f in [0.25, 0.5, 0.75]:
		pts.append(_route_point(total * f))
	pts.append(Vector2(zones.meet.x, zones.meet.z))
	td_points = pts
	td_radar = _route_point(total * 0.4)
	var rd := (_route_point(total * 0.4 + 4.0) - _route_point(maxf(total * 0.4 - 4.0, 0.0))).normalized()
	if rd == Vector2.ZERO:
		rd = Vector2(0, -1)
	var rpos := _radar_roadside(td_radar, Vector2(-rd.y, rd.x))
	td_par = total / TD_PAR_SPEED + 20.0
	cp_index = 0
	cp_total = pts.size()
	td_time = 0.0
	flashed = false
	_td_payload = {"points": pts.map(func(p): return [p.x, p.y]), "radar": [td_radar.x, td_radar.y], "rpos": [rpos.x, rpos.y], "rdir": [rd.x, rd.y]}
	_make_td_nodes(_td_payload)
	for id in Net.ready_peers():
		_set_td.rpc_id(id, _td_payload)


## Bord droit de la chaussée la plus proche de `p` (côté `right`) : là où se plante le radar, sur le trottoir et pas sur la voie.
func _radar_roadside(p: Vector2, right: Vector2) -> Vector2:
	var best := 8.0
	var res := p + right * 4.5
	for r in get_parent().builder.road_lines:
		if str(r.kind) in ["footway", "track", "pedestrian", "steps"]:
			continue
		var pts: PackedVector2Array = r.pts
		for i in range(pts.size() - 1):
			var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
			var d := q.distance_to(p)
			if d < best:
				best = d
				var seg := (pts[i + 1] - pts[i]).normalized()
				var nrm := Vector2(-seg.y, seg.x)
				if nrm.dot(right) < 0.0:
					nrm = -nrm
				res = q + nrm * (float(r.width) * 0.5 + float(r.get("sw", 0.0)) * 0.5 + 0.7)
	return res


func _route_point(dist: float) -> Vector2:
	var acc := 0.0
	for i in range(td_route.size() - 1):
		var seg := td_route[i].distance_to(td_route[i + 1])
		if acc + seg >= dist:
			return td_route[i].lerp(td_route[i + 1], clampf((dist - acc) / maxf(seg, 0.001), 0.0, 1.0))
		acc += seg
	return td_route[td_route.size() - 1]


@rpc("authority", "call_remote", "reliable")
func _set_td(h: Dictionary) -> void:
	_td_payload = h
	td_points = h.points.map(func(p): return Vector2(p[0], p[1]))
	td_radar = Vector2(h.radar[0], h.radar[1])
	cp_total = td_points.size()
	_make_td_nodes(h)


## Balises des points de contrôle (traversables : aucune collision) et un vrai radar de bord de route, identiques sur tous les pairs.
func _make_td_nodes(h: Dictionary) -> void:
	for n in _td_nodes:
		n.queue_free()
	_td_nodes.clear()
	_td_cp_nodes.clear()
	var w := get_parent()
	var last: int = h.points.size() - 1
	for i in h.points.size():
		var p: Array = h.points[i]
		var n := _beacon(w, Vector2(p[0], p[1]), Color(0.3, 0.8, 0.95) if i < last else Color(0.95, 0.75, 0.2), "Contrôle %d" % (i + 1) if i < last else "Rendez-vous")
		n.name = "Controle_%d" % (i + 1)
		_td_nodes.append(n)
		_td_cp_nodes.append(n)
	var r: Array = h.radar
	var rp: Array = h.get("rpos", r)
	var rd: Array = h.get("rdir", [0.0, -1.0])
	_td_nodes.append(_make_radar(w, Vector2(rp[0], rp[1]), Vector2(rd[0], rd[1])))
	_update_td_nodes()


## Balise de contrôle : faisceau translucide, anneau au sol et libellé. Rien de solide : on roule à travers.
func _beacon(w: Node, p: Vector2, color: Color, text: String) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(p.x, w.builder.road_surface_y(p, w.builder.height_at(p.x, p.y)), p.y)
	var beam := CylinderMesh.new()
	beam.top_radius = 1.2
	beam.bottom_radius = 1.2
	beam.height = 24.0
	beam.radial_segments = 14
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.albedo_color = Color(color, PoiBeacon.BAND_ALPHA)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material = bm
	var mi := MeshInstance3D.new()
	mi.mesh = beam
	mi.position.y = 12.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PoiBeacon.style(mi)
	n.add_child(mi)
	var ring := TorusMesh.new()           # anneau couché au sol, qui pulse sur le contrôle en cours
	ring.inner_radius = 3.3
	ring.outer_radius = 3.8
	ring.rings = 32
	ring.ring_segments = 6
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(color, 0.75)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material = rm
	var ri := MeshInstance3D.new()
	ri.mesh = ring
	ri.scale = Vector3(1.0, 0.15, 1.0)
	ri.position.y = 0.15
	ri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PoiBeacon.style(ri)
	n.add_child(ri)
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 48
	label.pixel_size = 0.01
	label.outline_size = 12
	label.modulate = color.lightened(0.5)
	label.no_depth_test = true
	label.position.y = 6.0
	label.visible = false          # seule la bande se voit
	n.add_child(label)
	n.set_meta("beam", bm)
	n.set_meta("ring", ri)
	n.set_meta("label", label)
	n.set_meta("color", color)
	w.add_child(n)
	return n


## Comme dans les jeux de course : seul le contrôle en cours est en pleine lumière, le suivant est esquissé, ceux qu'on a passés disparaissent.
## Hors de l'essai routier, aucune balise n'est affichée. Appelé à chaque image sur tous les pairs (cp_index vient de l'état synchronisé).
func _update_td_nodes() -> void:
	var on := step == "test_drive"
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
	for i in _td_cp_nodes.size():
		var n: Node3D = _td_cp_nodes[i]
		if not is_instance_valid(n):
			continue
		var current := i == cp_index
		n.visible = on and (current or i == cp_index + 1) and not CinematicPlayer.active
		if not n.visible:
			continue
		var c: Color = n.get_meta("color")
		(n.get_meta("beam") as StandardMaterial3D).albedo_color = Color(c, 0.28 + 0.14 * pulse if current else 0.1)
		var ri: Node3D = n.get_meta("ring")
		ri.visible = current
		var sc := 1.0 + 0.08 * pulse
		ri.scale = Vector3(sc, 0.15, sc)


## Radar fixe de bord de route : socle béton, poteau, boîtier gris rayé de jaune, objectif et flash tournés vers les voitures qui arrivent,
## et un panneau 30 sur le poteau. Seuls le socle, le poteau et le boîtier sont solides. `d` : sens de circulation surveillé.
func _make_radar(w: Node, p: Vector2, d: Vector2) -> Node3D:
	var n := Node3D.new()
	n.name = "Radar"
	n.position = Vector3(p.x, w.builder.height_at(p.x, p.y), p.y)
	n.rotation.y = atan2(d.x, d.y)          # l'avant du boîtier (-Z local) regarde les voitures qui arrivent
	var k := PropKit.new()
	var grey := Color(0.5, 0.53, 0.56)
	var dark := Color(0.14, 0.15, 0.17)
	k.add_box(Vector3(0.7, 0.3, 0.7), Vector3(0, 0.15, 0), Color(0.7, 0.68, 0.64))                 # socle béton
	k.add_cyl(0.1, 0.12, 3.1, Vector3(0, 1.85, 0), grey, Vector3.ZERO, 10)                           # poteau
	k.add_box(Vector3(0.7, 0.9, 0.75), Vector3(0, 3.75, 0), grey)                                     # boîtier
	k.add_box(Vector3(0.74, 0.12, 0.79), Vector3(0, 3.42, 0), Color(0.98, 0.78, 0.1))               # bande jaune
	k.add_box(Vector3(0.74, 0.12, 0.79), Vector3(0, 4.08, 0), Color(0.98, 0.78, 0.1))
	k.add_box(Vector3(0.8, 0.06, 0.95), Vector3(0, 4.23, -0.08), dark)                              # visière
	k.add_box(Vector3(0.58, 0.52, 0.04), Vector3(0, 3.75, -0.385), dark)                            # face avant
	k.add_cyl(0.11, 0.11, 0.08, Vector3(-0.13, 3.8, -0.41), Color(0.05, 0.06, 0.09), Vector3(PI / 2.0, 0, 0), 12)   # objectif
	k.add_cyl(0.05, 0.05, 0.1, Vector3(-0.13, 3.8, -0.42), Color(0.25, 0.35, 0.5), Vector3(PI / 2.0, 0, 0), 10)
	# Panneau rond « 30 » sous le boîtier, face aux voitures.
	k.add_cyl(0.36, 0.36, 0.04, Vector3(0, 2.55, -0.14), Color(0.85, 0.12, 0.1), Vector3(PI / 2.0, 0, 0), 20)
	k.add_cyl(0.28, 0.28, 0.05, Vector3(0, 2.55, -0.145), Color(0.97, 0.97, 0.95), Vector3(PI / 2.0, 0, 0), 20)
	n.add_child(k.build())
	var sign := Label3D.new()
	sign.text = str(RADAR_KMH)
	sign.font_size = 96
	sign.pixel_size = 0.0035
	sign.modulate = Color(0.08, 0.08, 0.08)
	sign.outline_size = 0
	sign.position = Vector3(0, 2.55, -0.18)
	sign.rotation.y = PI
	sign.double_sided = false
	n.add_child(sign)
	# Vitre du flash : blanche, elle s'illumine au déclenchement.
	var lens := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.2, 0.2, 0.03)
	_radar_lens = StandardMaterial3D.new()
	_radar_lens.albedo_color = Color(0.85, 0.88, 0.92)
	_radar_lens.emission_enabled = true
	_radar_lens.emission = Color(1.0, 0.98, 0.9)
	_radar_lens.emission_energy_multiplier = 0.0
	lm.material = _radar_lens
	lens.mesh = lm
	lens.position = Vector3(0.15, 3.8, -0.41)
	n.add_child(lens)
	_radar_flash = OmniLight3D.new()
	_radar_flash.position = Vector3(0.15, 3.8, -1.0)
	_radar_flash.light_color = Color(0.92, 0.95, 1.0)
	_radar_flash.omni_range = 16.0
	_radar_flash.light_energy = 0.0
	_radar_flash.shadow_enabled = false
	n.add_child(_radar_flash)
	var body := StaticBody3D.new()
	for sh in [[Vector3(0.7, 0.3, 0.7), Vector3(0, 0.15, 0)], [Vector3(0.24, 3.1, 0.24), Vector3(0, 1.85, 0)], [Vector3(0.7, 0.9, 0.75), Vector3(0, 3.75, 0)]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = sh[0]
		cs.shape = bx
		cs.position = sh[1]
		body.add_child(cs)
	n.add_child(body)
	w.add_child(n)
	return n


## Double éclair blanc du radar (sur tous les pairs, quand l'état passe à « flashé »).
func _animate_flash(delta: float) -> void:
	if _flash_t < 0.0 or _radar_flash == null or not is_instance_valid(_radar_flash):
		return
	_flash_t += delta
	var lit := (_flash_t < 0.09) or (_flash_t > 0.2 and _flash_t < 0.29)
	_radar_flash.light_energy = 14.0 if lit else 0.0
	_radar_lens.emission_energy_multiplier = 8.0 if lit else 0.0
	if _flash_t > 0.35:
		_flash_t = -1.0


func _tick_test_drive(delta: float) -> void:
	if car == null or td_points.is_empty():
		return
	td_time += delta
	var cp := Vector2(car.global_position.x, car.global_position.z)
	if cp_index < cp_total - 1 and cp.distance_to(td_points[cp_index]) < 12.0:
		cp_index += 1
		_log("Point de contrôle %d/%d franchi." % [cp_index, cp_total - 1])
		_mark()
	if not flashed and cp.distance_to(td_radar) < 10.0 and absf(car.speed) > FLASH_SPEED:
		flashed = true
		budget = maxi(budget - FLASH_FINE, 0)
		_log("FLASH ! %d km/h au radar : amende de %d €." % [int(absf(car.speed) * 3.6), FLASH_FINE])
		bark("m02_flash", 20.0)
		_mark()
	if cp_index >= cp_total - 1 and cp.distance_to(td_points[cp_total - 1]) < float(NEAR.meet) and absf(car.speed) < 3.0:
		_do_jury()


# --- Rendez-vous : le jury ---------------------------------------------------------------------------------------------------

## Notes du jury (0 à `jury_max`), fonction pure : testée.
static func jury_scores(installed: Array, gege_present: bool, flashed_radar: bool, on_time: bool, fails: int, dylan_flag: bool, penalty: int, maxi_score := 10) -> Dictionary:
	var look := clampi(2 + (3 if "jantes" in installed else 0) + (3 if "neons" in installed else 0) + (2 if "aileron" in installed else 0), 0, maxi_score)
	var son := clampi(2 + (4 if "pot" in installed else 0) + (4 if "caisson" in installed else 0), 0, maxi_score)
	var presence := clampi(3 + (4 if gege_present else 0) + (0 if flashed_radar else 1) + (2 if on_time else 0), 0, maxi_score)
	var avg := int(round((look + son + presence) / 3.0))
	var total := clampi(avg - fails * penalty - (1 if dylan_flag else 0), 0, maxi_score)
	return {"look": look, "son": son, "presence": presence, "total": total}


func _do_jury() -> void:
	var gege_here := actor(ID_GEGE) != null and Vector2(actor(ID_GEGE).global_position.x - zones.meet.x, actor(ID_GEGE).global_position.z - zones.meet.z).length() < 25.0
	jury = jury_scores(parts, gege_here, flashed, td_time <= td_par, mini_fails, "dylan_recognizes_parts" in flags, penalty_per_fail, jury_max)
	step = "drag"
	if day_night and day_night.hour < DRAG_HOUR:
		day_night.hour = DRAG_HOUR          # le drag se court à la nuit tombée : phares et piste éclairés
	_log("Le jury délibère : look %d, son %d, présence %d. Note finale : %d/%d%s" % [jury.look, jury.son, jury.presence, jury.total, jury_max,
		"  (Dylan a reconnu ses néons : −1)" if "dylan_recognizes_parts" in flags else ""])
	bark("m02_jury", 30.0)
	_log("Place au drag : rendez-vous sur la ligne de départ, 400 m contre Dylan. Un seul turbo, à lancer quand le moteur est lancé !")
	_mark()


# --- Drag : 400 m contre Dylan ----------------------------------------------------------------------------------------------

func progress_on_strip(pos: Vector3) -> float:
	return (Vector2(pos.x, pos.z) - Vector2(zones.start.x, zones.start.z)).dot(strip_dir)


func _dylan_ai(c: Car, _delta: float) -> Dictionary:
	if race_state != "go":
		return {"move": Vector2.ZERO, "jump": false}
	var target := atan2(-strip_dir.x, -strip_dir.y)
	var diff := wrapf(target - c.rotation.y, -PI, PI)
	return {"move": Vector2(-clampf(diff * 2.0, -1.0, 1.0), -1.0), "jump": false}


func _start_race() -> void:
	race_state = "countdown"
	race_count = COUNTDOWN
	_last_count = int(ceil(COUNTDOWN))
	race_sp = 0.0
	race_sd = 0.0
	race_time = 0.0
	boosts_left = 1
	_boost_left = 0.0
	result = ""
	car.boosting = false
	car.engine_broken = false
	var yaw := atan2(-strip_dir.x, -strip_dir.y)
	var lp := _lane(-1)
	var ld := _lane(1)
	var w := get_parent()
	car.global_position = Vector3(lp.x, w.builder.height_at(lp.x, lp.y) + 0.5, lp.y)
	car.rotation.y = yaw
	car.velocity = Vector3.ZERO
	car.speed = 0.0
	dylan.global_position = Vector3(ld.x, w.builder.height_at(ld.x, ld.y) + 0.5, ld.y)
	dylan.rotation.y = yaw
	dylan.velocity = Vector3.ZERO
	dylan.speed = 0.0
	car.hold = true
	dylan.hold = true
	dylan.engine_on = true
	_log("Les moteurs rugissent ! Départ dans 3…")
	_push_state()


func boost(peer: int) -> void:
	if not is_server() or race_state != "go" or boosts_left <= 0 or van == null or van.driver != peer:
		return
	boosts_left -= 1
	if absf(car.speed) < BOOST_MIN_RATIO * car.max_speed:
		car.engine_broken = true
		_log("TURBO TROP TÔT ! Le moteur a surchauffé : plus que %d km/h." % int(Car.BROKEN_SPEED * 3.6))
		bark("m02_turbo_early", 30.0)
	else:
		car.boosting = true
		_boost_left = BOOST_TIME
		_log("TURBO ! Accrochez-vous !")
	_mark()
	_push_state()


func _tick_race(delta: float) -> void:
	match race_state:
		"countdown":
			race_count -= delta
			var c := int(ceil(race_count))
			if c != _last_count and c > 0:
				_last_count = c
				_log("%d…" % c)
				_mark()
			if race_count <= 0.0:
				race_state = "go"
				car.hold = false
				dylan.hold = false
				_log("PARTEZ !")
				_mark()
				_push_state()
		"go":
			race_time += delta
			race_sp = progress_on_strip(car.global_position)
			race_sd = progress_on_strip(dylan.global_position)
			if _boost_left > 0.0:
				_boost_left -= delta
				if _boost_left <= 0.0:
					car.boosting = false
					_mark()
			if race_sp >= drag_length or race_sd >= drag_length or race_time >= RACE_TIMEOUT:
				_finish_race()


func _finish_race() -> void:
	race_state = "finished"
	var player_first := race_sp >= race_sd
	times.player = race_time
	times.dylan = race_time
	result = "win" if player_first and race_sp >= drag_length else "lose"
	if race_time >= RACE_TIMEOUT:
		result = "lose"
	car.hold = true
	dylan.hold = true
	dylan.engine_on = false
	if result == "win":
		medal = "gold" if int(jury.get("total", 0)) >= 8 else "silver"
		_log("VICTOIRE ! Vous passez la ligne en %.1f s, Dylan est derrière." % race_time)
	else:
		medal = "bronze"          # « presented » : la voiture a été présentée au jury
		_log("Perdu : Dylan passe en premier. Mais la Fusée a été présentée !")
	step = "done"
	if is_server():
		var prog := get_node("/root/Progress")
		prog.data.money = maxi(budget, 0)           # ce qui reste du budget est conservé
		prog.complete(mission_id, medal, rewards.get("reputation", {}), rewards.get("unlocks", []), rewards.get("vehicle", "") if rewards.get("vehicle", "") is Array else [rewards.get("vehicle", "")])
	_mark()
	_push_state()


# --- Boucle serveur ----------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not is_server():
		return
	if not started:
		if _players_root and _players_root.get_child_count() > 0:
			started = true
			get_node("/root/Progress").start(mission_id)
			budget = budget_base + get_node("/root/Progress").money()
			if day_night:
				day_night.hour = START_HOUR
				day_night.minutes_per_second = (deadline_hour - START_HOUR) * 60.0 / 720.0      # le temps de jeu reste d'environ douze minutes
			_log("Samedi, 18 h 30. Budget : %d € (400 € + vos gains précédents). Trouvez %d pièces avant 22 h !" % [budget, required_parts])
			_mark()
		return
	if step in ["done", "failed"]:
		return
	elapsed += delta
	wanted_left = maxf(wanted_left - delta, 0.0)
	if wanted > 0 and wanted_left <= 0.0:
		wanted = 0
		_log("La gendarmerie vous a oublié (recherché : 0).")
		_mark()
	_tick_search(delta)
	if step == "assembly":
		_tick_assembly(delta)
	elif step == "test_drive":
		_tick_test_drive(delta)
	elif step == "drag":
		_tick_race(delta)
	if day_night and day_night.hour >= deadline_hour and step in ["parts", "assembly", "test_drive"]:
		step = "failed"
		_log("Il est 22 h : le samedi soir est fini, la Fusée reste au garage.")
		_mark()
	_sync_t += delta
	if _sync_t >= SYNC_PERIOD and (_dirty or step == "drag" or step == "assembly"):
		_sync_t = 0.0
		_push_state()


func on_player_left(peer: int) -> void:
	if not is_server():
		return
	if _search_peer == peer:
		search_progress = -1.0
		_search_peer = 0
	if menu_peer == peer:
		menu = ""
		menu_peer = 0
	if van and van.driver == peer:
		van.driver = 0
		van.controller = 0
	_mark()


func _log(text: String) -> void:
	messages.append(text)
	if messages.size() > 6:
		messages.pop_front()


func _mark() -> void:
	_dirty = true
	changed.emit()


# --- Réplication -------------------------------------------------------------------------------------------------------------------------

func state() -> Dictionary:
	return {"step": step, "started": started, "elapsed": elapsed, "budget": budget, "parts": parts, "sources": sources,
		"wanted": wanted, "flags": flags, "menu": menu, "menu_options": menu_options, "menu_peer": menu_peer,
		"search": search_progress, "ai": assembly_idx, "at": assembly_total, "mt": mini_t, "mf": mini_fails,
		"cp": cp_index, "cpt": cp_total, "fl": flashed, "tdt": td_time, "jury": jury,
		"rs": race_state, "rc": race_count, "rsp": race_sp, "rsd": race_sd, "rt": race_time, "bl": boosts_left,
		"boost": car.boosting if car else false, "broken": car.engine_broken if car else false,
		"result": result, "medal": medal, "messages": messages, "driver": van.driver if van else 0, "par": td_par}


func _push_state() -> void:
	_dirty = false
	var s := state()
	for id in Net.ready_peers():
		_sync.rpc_id(id, s)


func send_full_state(peer: int) -> void:
	if is_server():
		if not _td_payload.is_empty():
			_set_td.rpc_id(peer, _td_payload)
		_sync.rpc_id(peer, state())


@rpc("authority", "call_remote", "reliable")
func _sync(s: Dictionary) -> void:
	step = s.step
	started = s.started
	elapsed = s.elapsed
	budget = s.budget
	var old_parts := parts.size()
	parts = s.parts
	sources = s.sources
	wanted = s.wanted
	flags = s.flags
	menu = s.menu
	menu_options = s.menu_options
	menu_peer = s.menu_peer
	search_progress = s.search
	assembly_idx = s.ai
	assembly_total = s.at
	mini_t = s.mt
	mini_fails = s.mf
	cp_index = s.cp
	cp_total = s.cpt
	flashed = s.fl
	td_time = s.tdt
	jury = s.jury
	race_state = s.rs
	race_count = s.rc
	race_sp = s.rsp
	race_sd = s.rsd
	race_time = s.rt
	boosts_left = s.bl
	result = s.result
	medal = s.medal
	messages = s.messages
	td_par = s.par
	if car:
		if parts.size() != car.installed.size() and step in ["test_drive", "drag", "done"]:
			car.set_parts(parts)
		car.boosting = s.boost
		car.engine_broken = s.broken
		car.driver = s.driver
		car.controller = s.driver
		car.hold = race_state == "countdown" or race_state == "finished"
	if dylan:
		dylan.hold = race_state == "countdown" or race_state == "finished"
		dylan.engine_on = race_state in ["countdown", "go"]
	changed.emit()


# --- Sons (mêmes déclencheurs sur tous les pairs) --------------------------------------------------------------------------------------------

func _audio_events() -> void:
	var now := {"parts": parts.size(), "fails": mini_fails, "flash": flashed, "rs": race_state, "step": step, "cp": cp_index,
		"assembly": assembly_idx, "count": int(ceil(race_count)) if race_state == "countdown" else 0}
	if _snd.is_empty():
		_snd = now
		return
	if now.parts > _snd.parts:
		Sfx.play("chime")
	if now.assembly > _snd.assembly and now.fails == _snd.fails:
		Sfx.play("crate")
	if now.fails > _snd.fails:
		Sfx.play("thud")
	if now.flash and not _snd.flash:
		Sfx.play("radio_blip")
		_flash_t = 0.0
	if now.cp > _snd.cp:
		Sfx.play("chime")
	if now.count != _snd.count and now.count > 0:
		Sfx.play("radio_blip")
	if now.rs == "go" and _snd.rs != "go":
		Sfx.play("klaxon")
	if now.step != _snd.step:
		if now.step == "done":
			Sfx.play("jingle_win" if result == "win" else "chime")
		elif now.step == "failed":
			Sfx.play("jingle_fail")
	_snd = now


func _process(delta: float) -> void:
	if _annonce_pot != null:
		_annonce_pot.visible = not sources.annonce
	_strip_t -= delta
	if _strip_t <= 0.0 and not _strip_lights.is_empty():
		_strip_t = 0.5
		var on := Vehicle.night_level() > 0.05
		for l in _strip_lights:
			if is_instance_valid(l):
				(l as Node3D).visible = on
	_audio_events()
	_update_td_nodes()
	_animate_flash(delta)
	if not is_server():
		if started and step == "assembly":
			mini_t += delta
		if started and step in ["test_drive"]:
			td_time += delta
		if race_state == "countdown":
			race_count = maxf(race_count - delta, 0.0)
		elif race_state == "go":
			race_time += delta
	for c in companions():
		(c as Player).carrying = false


# --- HUD ----------------------------------------------------------------------------------------------------------------------------------------

func hour_text() -> String:
	var h := day_night.hour if day_night else START_HOUR
	return "%d h %02d" % [int(h), int(fmod(h, 1.0) * 60.0)]


func objective() -> String:
	match step:
		"parts":
			return "Trouvez %d pièces avant 22 h : la casse (furtif, gratuit), l'annonce (marchandage), Auto Bling 27 (cher) ou la cour de Dylan (volé). Puis direction le garage de Kévin." % required_parts
		"assembly":
			return "Montage : appuyez sur E quand le curseur est dans la zone verte (pièce %d/%d)." % [mini(assembly_idx + 1, assembly_total), assembly_total]
		"test_drive":
			return "Essai routier : montez dans la Fusée, passez les %d contrôles jusqu'au parking du rendez-vous. Radar : 30 km/h !" % maxi(cp_total - 1, 0)
		"drag":
			match race_state:
				"idle":
					return "Jury passé (%d/%d). Rendez-vous sur la ligne de départ du drag : E pour lancer. Turbo : Maj (une seule fois, moteur lancé !)." % [int(jury.get("total", 0)), jury_max]
				"countdown":
					return "Prêt ? %d…" % int(ceil(race_count))
				"go":
					return "400 m ! Turbo [Maj] quand le moteur est lancé (%s)." % ("disponible" if boosts_left > 0 else "utilisé")
		"done":
			return "Samedi soir terminé."
		"failed":
			return "Samedi soir raté."
	return ""


func mini_bar() -> String:
	var n := 24
	var pos := int(round(mini_pos() * (n - 1)))
	var z0 := int(round(MINI_ZONE.x * (n - 1)))
	var z1 := int(round(MINI_ZONE.y * (n - 1)))
	var s := ""
	for i in n:
		if i == pos:
			s += "█"
		elif i >= z0 and i <= z1:
			s += "▒"
		else:
			s += "·"
	return "[" + s + "]"


func hud_lines() -> PackedStringArray:
	var lines: PackedStringArray = [title, objective()]
	var owned: PackedStringArray = []
	for p in parts:
		owned.append(PART_NAMES[p])
	lines.append("Heure : %s (avant 22 h)   ·   Budget : %d €   ·   Pièces : %d/%d%s   ·   Recherché : %d" % [hour_text(), budget, parts.size(), required_parts, (" (" + ", ".join(owned) + ")") if not owned.is_empty() else "", wanted])
	if menu != "":
		lines.append("Menu : le père Bernard vend un pot d'échappement chromé (%d € affichés). Il a un prix plancher : bien proposé, il accepte du premier coup. Votre offre ? Tapez 1 à 5 :" % int(PART_PRICE.pot) if menu == "haggle" else "Menu : Auto Bling 27, tapez le numéro de la pièce à acheter (budget %d €) :" % budget)
		for i in menu_options.size():
			lines.append("  [%d] %s" % [i + 1, menu_options[i]])
	if search_progress >= 0.0:
		lines.append("Fouille : %d %%" % int(search_progress * 100.0))
	if step == "assembly":
		lines.append("Montage %d/%d   %s   Ratés : %d" % [mini(assembly_idx + 1, assembly_total), assembly_total, mini_bar(), mini_fails])
	if step == "test_drive":
		lines.append("Contrôles : %d/%d   ·   Temps : %s (objectif %s)" % [cp_index, maxi(cp_total - 1, 0), MissionBase.format_time(td_time), MissionBase.format_time(td_par)])
	if step == "drag" and race_state in ["go", "finished"]:
		lines.append("Course : vous %d m   ·   Dylan %d m   ·   %.1f s" % [int(race_sp), int(race_sd), race_time])
	for c in companions():
		lines.append("• %s : %s" % [c.display_name, companion_line(c)])
	for msg in messages.slice(maxi(messages.size() - 3, 0)):
		lines.append("• " + msg)
	return lines


func companion_status(c: Player) -> String:
	var role: String = companion_roles().get(c.peer_id, "")
	match role:
		"mecano":
			return "monte les pièces avec vous" if step == "assembly" else "prépare le garage"
		"ambianceur":
			return "installe la sono au rendez-vous"
		"chineuse":
			return "marchande avec le père Bernard" if not sources.annonce else "a fini ses courses"
	return "attend"


func result_text() -> String:
	if step == "done":
		return "%s — médaille : %s" % ["Victoire" if result == "win" else "Défaite", {"gold": "OR", "silver": "ARGENT", "bronze": "BRONZE"}.get(medal, "aucune")]
	if step == "failed":
		return "Samedi soir raté"
	if step == "drag" and race_state == "countdown":
		return str(int(ceil(race_count)))
	return ""


func hud_gauges() -> Array:
	var out := []
	var h := day_night.hour if day_night else START_HOUR
	if step in ["parts", "assembly", "test_drive"]:
		out.append(gauge("heure", "Avant 22 h", (deadline_hour - h) / (deadline_hour - START_HOUR), C_GOAL, hour_text(), {"low_is_bad": true}))
	if step == "parts":
		out.append(gauge("pieces", "Pièces", float(parts.size()) / float(maxi(required_parts, 1)), C_OK, "%d / %d  ·  %d €" % [parts.size(), required_parts, budget]))
	if step == "assembly":
		out.append(gauge("montage", "Montage %d/%d" % [mini(assembly_idx + 1, assembly_total), assembly_total], mini_pos(), C_ITEM, "", {"cursor": true, "zone": MINI_ZONE}))
	if step == "test_drive":
		out.append(gauge("controles", "Contrôles", float(cp_index) / float(maxi(cp_total - 1, 1)), C_OK, "%d / %d" % [cp_index, maxi(cp_total - 1, 0)]))
	if step == "drag" and race_state in ["go", "finished"]:
		out.append(gauge("course", "Vous", race_sp / drag_length, C_OK, "%d m" % int(race_sp)))
		out.append(gauge("dylan", "Dylan", race_sd / drag_length, C_DANGER, "%d m" % int(race_sd)))
	return out


func hud_markers() -> Array:
	var out := []
	match step:
		"parts":
			# Dans l'ordre : le garage une fois les pièces réunies, sinon la casse, l'annonce, puis le magasin.
			if parts.size() >= required_parts and zones.has("garage"):
				out.append(marker(zones.garage, "Garage de Kévin", C_GOAL))
			elif zones.has("casse") and not sources.casse:
				out.append(marker(zones.casse, "Casse Dugenou", C_ITEM))
			elif zones.has("annonce") and not sources.annonce:
				out.append(marker(zones.annonce, "Annonce du père Bernard", C_ITEM))
			elif zones.has("shop"):
				out.append(marker(zones.shop, "Auto Bling 27", C_PLACE))
		"assembly":
			if zones.has("garage"):
				out.append(marker(zones.garage, "Garage de Kévin", C_GOAL))
		"test_drive":
			if cp_index < td_points.size():
				var p: Vector2 = td_points[cp_index]
				var gy: float = _ground.call(p.x, p.y) if _ground.is_valid() else 0.0
				out.append(marker(Vector3(p.x, gy, p.y), "Contrôle %d" % (cp_index + 1), C_GOAL))
		"drag":
			if zones.has("start"):
				out.append(marker(zones.start, "Ligne de départ", C_GOAL))
	return out