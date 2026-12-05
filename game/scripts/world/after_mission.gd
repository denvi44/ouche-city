class_name AfterMission
extends Node3D
## Après la mission (solo) : plus de touche Entrée. Le joueur reste libre dans le monde et rejoint la mission suivante
## (ou rejoue celle qu'il a ratée) en allant à son point de rendez-vous : faisceau dans le monde, balise sur la minicarte,
## la grande carte et le bord de l'écran, distance dans le bandeau.
## - Humain : à pied ou en voiture (on garde le véhicule de la mission ; s'il n'y en a pas, une voiture est garée tout près).
## - Oie : E pour s'envoler / se poser ; il faut arriver EN VOL au point de rendez-vous.
## Serveur local uniquement (le solo est un serveur local, même code) ; en ligne, rien ne change.

const RADIUS := 7.0                 # rayon du point de rendez-vous (m), à pied, en voiture ou en vol
const DELAY := 3.0                  # le bandeau « Mission terminée » se lit avant que la balade commence (s)
const TAKEOFF_ALT := 8.0            # hauteur atteinte au décollage (m) ; ensuite saut = monter, course = descendre
const CAR_NAME := "VoitureLibre"
const Bindings := preload("res://scripts/core/input_bindings.gd")

var world: Node3D
var active := false
var next_key := ""
var rdv := Vector3.ZERO
var car: Vehicle
var _wait := 0.0
var _leaving := false
## Faux tant que le joueur n'est pas sorti une fois du cercle : s'il finit la mission déjà dessus, rien ne se lance tout seul (il appuie sur E).
var _armed := true
var _beam: Node3D
## Véhicule laissé au rendez-vous, rendu à la mission suivante (chaque mission est une scène neuve : sans ça, la voiture disparaissait
## dès qu'on lançait la mission d'après). Statique : survit au changement de scène. Vide = rien à rendre.
static var carried := {}
const CARRY_MAX := 150.0            # m : plus loin du rendez-vous, on l'a laissée trop loin pour la retrouver là


## Clé de la mission qui suit (pure, testée) : victoire → la suivante dans la même saison (m01 → … → m09, m10 → … → m19,
## m20 → … → m30), rien après la dernière d'une saison ; échec → la même ; "" sinon.
static func next_key_for(key: String, step: String) -> String:
	if step == "failed":
		return key
	if step != "done" or key.length() < 2 or Seasons.is_last(key):
		return ""
	var n := int(key.substr(1)) + 1
	var nxt := "m%02d" % n
	if Seasons.of(nxt) != Seasons.of(key):
		return ""
	return nxt if (n <= 9 or MissionRegistry.has(nxt)) else ""


func _mission() -> MissionBase:
	return world.get("mission") as MissionBase if world else null


func _process(delta: float) -> void:
	var m := _mission()
	if m == null or Net.mode != Net.Mode.SOLO:
		return
	var over := str(m.step) in ["done", "failed"]
	if not active:
		_wait = _wait + delta if over and not CinematicPlayer.active else 0.0
		if _wait >= DELAY:
			start()
		return
	if _beam:
		_beam.rotate_y(delta * 0.6)


## Ouvre la balade (appelé seul après la fin de mission ; public pour les tests).
func start() -> void:
	var m := _mission()
	if active or m == null:
		return
	active = true
	next_key = next_key_for(str(world.get("mission_key")), str(m.step))
	if next_key != "" and MissionStarts.has(next_key):
		var p := MissionStarts.of(next_key)
		rdv = Vector3(p.x, _ground(p.x, p.z), p.z)
		_build_beam()
	else:
		next_key = ""
	var me := local_player()
	if me and me.avatar == "humain" and _vehicle() == null:
		_park_car(me)
	_armed = me == null or next_key == "" or distance(me) >= RADIUS
	if me and me.avatar == "oie" and me.flying:          # mission finie en plein vol (m30) : on garde la main sur l'altitude
		me.free_flight = true
		me.fly_alt = clampf(me.global_position.y - _ground(me.global_position.x, me.global_position.z), 2.0, Player.FLY_ALT_MAX)
	print("[apres] balade : rendez-vous %s en %s" % [next_key if next_key != "" else "aucun", rdv])


func local_player() -> Player:
	var root := world.get("players_root") as Node3D if world else null
	return root.get_node_or_null("1") as Player if root else null


func _vehicle() -> Vehicle:
	if car:
		return car
	return world.get("van") as Vehicle


func _ground(x: float, z: float) -> float:
	var b = world.get("builder")
	return b.height_at(x, z) if b else 0.0


## Libellé de la mission au rendez-vous : « Mission 2 · Tuning du samedi soir ».
func next_title() -> String:
	if next_key == "":
		return ""
	var t := MissionRegistry.title(next_key)
	if t == "":
		var full: String = world.MISSION_IDS.get(next_key, "")
		var json = CityBuilder.read_json("res://assets/missions/%s.json" % full)
		t = str(json.get("title", "")) if json is Dictionary else ""
	var head := "Rejouer la mission %d" % int(next_key.substr(1)) if next_key == str(world.get("mission_key")) else "Mission %d" % int(next_key.substr(1))
	return head + (" · " + t if t != "" else "")


## Ce que l'interaction E ferait (même forme que `MissionBase.resolve`).
func resolve(peer: int, pos: Vector3) -> Dictionary:
	if not active or _leaving:
		return {}
	var p := _player(peer)
	if p == null:
		return {}
	var v := _vehicle() if p.avatar == "humain" else null
	if v and v.driver == peer:
		return {"kind": "exit", "label": "Descendre de %s" % _vehicle_name(v)}
	if v and v.driver == 0 and v.global_position.distance_to(pos) < 4.5:
		return {"kind": "enter", "label": "Monter dans %s" % _vehicle_name(v)}
	if not _armed and next_key != "" and distance(p) < RADIUS:
		return {"kind": "start", "label": "Commencer : %s" % next_title()}
	if p.avatar == "oie":
		return {"kind": "land", "label": "Se poser"} if p.flying else {"kind": "fly", "label": "S'envoler"}
	return {}


func _vehicle_name(v: Vehicle) -> String:
	if v == car:
		return "la voiture"
	return "la Fusée" if v is Car else "la camionnette"


func interact(peer: int) -> void:
	var p := _player(peer)
	if p == null:
		return
	var v := _vehicle()
	match str(resolve(peer, p.global_position).get("kind", "")):
		"start":
			_go()
		"enter":
			p.vehicle = v
			v.driver = peer
			v.controller = peer
			v.hold = false
			v.forced_input = {}
			_mission_driver(v, peer)
		"exit":
			var spot := v.global_position - v.global_transform.basis.x * 2.4
			if world.has_method("find_free_spawn"):
				spot = world.find_free_spawn(spot)
			v.driver = 0
			v.controller = 0
			_mission_driver(v, 0)
			p.global_position = spot
			p.velocity = Vector3.ZERO
		"fly":
			take_off(p)
		"land":
			land(p)


func take_off(p: Player) -> void:
	p.free_flight = true
	p.fly_alt = TAKEOFF_ALT
	p.fly_y = _ground(p.global_position.x, p.global_position.z) + TAKEOFF_ALT
	p.flying = true


func land(p: Player) -> void:
	p.flying = false
	p.free_flight = false
	p.fly_climb = 0.0


## Oie au sol : sauter, puis saut de nouveau en l'air = décoller (comme E).
func _unhandled_input(event: InputEvent) -> void:
	if not active or _leaving or not event.is_action_pressed("jump"):
		return
	var me := local_player()
	if me and me.avatar == "oie" and not me.flying and not me.is_on_floor():
		take_off(me)


## La mission garde parfois son propre « conducteur » (m01 : `driver`, missions bonus : `data.driver`) : on le tient à jour.
func _mission_driver(v: Vehicle, peer: int) -> void:
	var m := _mission()
	if m == null or v != world.get("van"):
		return
	if m.get("driver") != null:
		m.set("driver", peer)
	var d = m.get("data")
	if d is Dictionary and d.has("driver"):
		d.driver = peer


func _go() -> void:
	if _leaving or next_key == "":
		return
	_leaving = true
	print("[apres] rendez-vous atteint : %s" % next_key)
	carried = snapshot_vehicle()
	Net.go_to_mission(next_key)


## Où est la voiture (ou la camionnette) au moment de partir : {pos, yaw, color}, ou {} si trop loin du rendez-vous / aucune.
func snapshot_vehicle() -> Dictionary:
	var v := _vehicle()
	if v == null or not is_instance_valid(v) or Vector2(v.global_position.x - rdv.x, v.global_position.z - rdv.z).length() > CARRY_MAX:
		return {}
	return {"pos": v.global_position, "yaw": v.rotation.y, "color": (v as Car).body_color if v is Car else Color(0.35, 0.55, 0.75)}


## Au chargement d'une mission : rend la voiture laissée au rendez-vous, si la mission n'a pas de véhicule à elle (appelé par World).
func restore_vehicle() -> void:
	var c := carried
	carried = {}
	if c.is_empty() or Net.mode != Net.Mode.SOLO or world == null or world.get("van") != null:
		return
	var me := local_player()
	var pos: Vector3 = c.pos
	if me and Vector2(me.global_position.x - pos.x, me.global_position.z - pos.z).length() < 4.0:
		pos += Vector3.RIGHT.rotated(Vector3.UP, float(c.yaw)) * 4.5          # pas pile sur le joueur qui apparaît
	car = Car.new()
	car.name = CAR_NAME
	car.vehicle_name = "Voiture"
	car.body_color = c.color
	car.position = Vector3(pos.x, _ground(pos.x, pos.z) + 0.4, pos.z)
	car.rotation.y = float(c.yaw)
	world.add_child(car)


func _player(peer: int) -> Player:
	var root := world.get("players_root") as Node3D if world else null
	return root.get_node_or_null(str(peer)) as Player if root else null


func _physics_process(_delta: float) -> void:
	if not active or _leaving:
		return
	var me := local_player()
	if me == null:
		return
	if me.flying and me.free_flight:          # en vol, l'altitude choisie suit le relief (collines, vallées)
		var g := _ground(me.global_position.x, me.global_position.z)
		me.fly_y = g + me.fly_alt
		if me.fly_alt <= 0.3 and me.global_position.y - g < 1.0:          # descendue jusqu'au sol : elle se pose
			land(me)
	if next_key == "":
		return
	if not _armed:
		_armed = distance(me) >= RADIUS + 1.0
	elif arrived(me):
		_go()


## Au point de rendez-vous ? Humain à pied ou en voiture ; l'oie doit arriver en vol.
func arrived(p: Player) -> bool:
	if p.avatar == "oie" and not p.flying:
		return false
	var pos := p.vehicle.global_position if p.is_driving() else p.global_position
	return Vector2(pos.x - rdv.x, pos.z - rdv.z).length() < RADIUS


func distance(p: Player) -> float:
	var pos := p.vehicle.global_position if p.is_driving() else p.global_position
	return Vector2(pos.x - rdv.x, pos.z - rdv.z).length()


## Balise du rendez-vous pour le HUD (même forme que `MissionBase.marker`), vide si aucun.
func markers() -> Array:
	if not active or next_key == "":
		return []
	var m := MissionBase.marker(rdv + Vector3(0, 1.5, 0), "Rendez-vous", MissionBase.C_GOAL, true)
	m["big"] = true
	m["map_label"] = "Rendez-vous : " + next_title()
	return [m]


## Bandeau quand il n'y a plus de rendez-vous (pure, testée) : fin de saison après sa dernière mission.
static func end_text(key: String) -> String:
	var s := Seasons.of(key)
	if Seasons.is_last(key):
		var sub := str(Seasons.ALL[s].subtitle)
		var nxt := "La saison %d est ouverte : choisissez-la à l'écran titre." % (s + 1) if Seasons.is_valid(s + 1) else "Merci d'avoir joué !"
		return "Fin de la saison %d%s. %s En attendant, baladez-vous dans Frouch." % [s, " : " + sub if sub != "" else "", nxt]
	return "Toutes les missions sont jouées : baladez-vous dans Frouch !"


## Bandeau sous le résultat : où aller et comment.
func hint_text() -> String:
	if not active or _leaving:
		return ""
	var me := local_player()
	if next_key == "":
		return end_text(str(world.get("mission_key")) if world else "")
	var d := "%d m" % int(distance(me)) if me else ""
	var how := "à pied ou en voiture" if not (me and me.avatar == "sanglier") else "au galop"
	if me and me.avatar == "oie":
		how = "en volant"
		var k := func(a: String) -> String: return Bindings.key_text(Bindings.key_of(a))
		if me.flying:
			return "%s : rendez-vous à %s, en volant\n%s monter · %s descendre · %s/%s tourner · %s/%s vitesse · %s se poser" % [next_title(), d,
				k.call("jump"), k.call("sprint"), k.call("move_left"), k.call("move_right"), k.call("move_forward"), k.call("move_back"), k.call("interact")]
		return "%s : rendez-vous à %s, en volant\nPour décoller : %s, ou sauter (%s) puis %s en l'air" % [next_title(), d, k.call("interact"), k.call("jump"), k.call("jump")]
	return "%s : rendez-vous à %s, %s (repère jaune, carte : touche %s)" % [next_title(), d, how, Bindings.key_text(Bindings.key_of("map_toggle"))]


## Voiture garée sur la route la plus proche, nez vers le rendez-vous.
func _park_car(me: Player) -> void:
	var base := me.global_position
	var yaw := me.facing
	var nav := RoadNav.load_default()
	if nav and nav.point_count() > 0:
		var v := nav.closest_vertex(Vector2(base.x, base.z))
		if v.distance_to(Vector2(base.x, base.z)) < 60.0:
			base = Vector3(v.x, base.y, v.y)
			if next_key != "":
				var path := nav.find_path(v, Vector2(rdv.x, rdv.z))
				if path.size() > 1:
					var d := path[1] - path[0]
					yaw = atan2(-d.x, -d.y)
	car = Car.new()
	car.name = CAR_NAME
	car.vehicle_name = "Voiture"
	car.body_color = Color(0.35, 0.55, 0.75)
	var spot: Vector3 = world.find_free_spawn(base) if world.has_method("find_free_spawn") else base
	car.position = Vector3(spot.x, _ground(spot.x, spot.z) + 0.4, spot.z)
	car.rotation.y = yaw
	world.add_child(car)
	me.vehicle = car


func _build_beam() -> void:
	_beam = Node3D.new()
	_beam.name = "RendezVous"
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(MissionBase.C_GOAL, PoiBeacon.BAND_ALPHA)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var col := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.5
	cyl.bottom_radius = 2.5
	cyl.height = 80.0
	col.mesh = cyl
	col.material_override = mat
	col.position.y = 40.0
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PoiBeacon.style(col)
	_beam.add_child(col)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = RADIUS - 0.4
	tor.outer_radius = RADIUS
	ring.mesh = tor
	var rmat := mat.duplicate() as StandardMaterial3D
	rmat.albedo_color = Color(MissionBase.C_GOAL, 0.8)
	ring.material_override = rmat
	ring.position.y = 0.3
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PoiBeacon.style(ring)
	_beam.add_child(ring)
	var lbl := Label3D.new()
	lbl.text = next_title()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.02
	lbl.font_size = 64
	lbl.outline_size = 10
	lbl.modulate = Color(1, 0.97, 0.88)
	lbl.position.y = 6.0
	lbl.visible = false          # seule la bande se voit
	_beam.add_child(lbl)
	_beam.position = rdv
	add_child(_beam)
