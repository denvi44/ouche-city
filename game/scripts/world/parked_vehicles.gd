class_name ParkedVehicles
extends Node
## Véhicules garés en ville (voitures, vélos, mobylettes) qu'un joueur peut emprunter, s'il n'y a personne dedans (agent 05).
## Réseau d'abord : les mêmes véhicules naissent sur tous les pairs (places de stationnement de la ville, ordre fixe, noms fixes) ;
## le serveur seul décide qui monte et qui descend, et le fait savoir à tous (`_set_driver`, fiable) ; la conduite elle-même
## est celle de tout `NetBody` (le pilote prédit, le serveur fait autorité). Jamais de vol : un véhicule occupé reste interdit.

const MAX_RIDES := 18
const REACH := 3.2                      # m : distance pour monter
const KEEP_CLEAR := 30.0                # m : rien de garé près d'un lieu de mission (on ne barre pas un décor ni un départ)
const COLORS := [Color(0.62, 0.2, 0.18), Color(0.25, 0.4, 0.62), Color(0.82, 0.78, 0.66), Color(0.3, 0.45, 0.35), Color(0.75, 0.75, 0.78), Color(0.9, 0.7, 0.2)]

var world: Node
var rides: Array[ParkedRide] = []
var _sync_t := 0.0


## Genre de la n-ième place retenue (pure, testée) : surtout des voitures, un vélo sur trois places, une mobylette sur cinq.
static func kind_for(i: int) -> String:
	if i % 5 == 4:
		return "moto"
	if i % 3 == 1:
		return "velo"
	return "voiture"


## Places retenues parmi les places de stationnement (pure, testée) : loin des lieux de mission, espacées d'au moins 40 m, au plus MAX_RIDES.
static func pick_spots(spots: Array, avoid: Array) -> Array:
	var out := []
	for t in spots:
		var p := Vector2((t as Transform3D).origin.x, (t as Transform3D).origin.z)
		var ok := true
		for a in avoid:
			if p.distance_to(a) < KEEP_CLEAR:
				ok = false
				break
		for o in out:
			if p.distance_to(Vector2((o as Transform3D).origin.x, (o as Transform3D).origin.z)) < 40.0:
				ok = false
				break
		if ok:
			out.append(t)
			if out.size() >= MAX_RIDES:
				break
	return out


func setup(p_world: Node, spots: Array, pois: Array) -> void:
	world = p_world
	var avoid := []
	for p in pois:
		if p.has("missions") or p.has("prop") or str(p.get("kind", "")) == "mission_target":
			avoid.append(Vector2(float(p.position[0]), float(p.position[1])))
	var chosen := pick_spots(spots, avoid)
	for i in chosen.size():
		var t: Transform3D = chosen[i]
		var kind := kind_for(i)
		var v := ParkedRide.make(kind, COLORS[i % COLORS.size()])
		v.name = "Garee_%d" % i
		# La place regarde la chaussée (+Z) : on se gare le long du trottoir, parallèle à la route.
		var to_road := t.basis.z
		v.rotation.y = atan2(to_road.x, to_road.z) + PI / 2.0
		v.position = t.origin + Vector3(0, 0.4, 0)
		world.add_child(v)
		rides.append(v)


func _player(peer: int) -> Player:
	var root = world.get("players_root") if world else null
	return (root as Node).get_node_or_null(str(peer)) as Player if root else null


func _ride_of(peer: int) -> ParkedRide:
	for v in rides:
		if v.driver == peer:
			return v
	return null


## Ce que ferait E pour ce joueur ({} = rien ici) : descendre du véhicule emprunté, ou monter dans un véhicule garé vide à portée.
func resolve(peer: int, pos: Vector3) -> Dictionary:
	var mine := _ride_of(peer)
	if mine:
		return {"kind": "ride_exit", "label": "Descendre de %s" % mine.vehicle_name, "i": rides.find(mine)}
	var p := _player(peer)
	if p == null or p.is_driving() or p.carrying or p.avatar == "oie":
		return {}
	var best := -1
	var bd := REACH
	for i in rides.size():
		var v := rides[i]
		var d := Vector2(v.global_position.x - pos.x, v.global_position.z - pos.z).length()
		if d < bd:
			best = i
			bd = d
	if best < 0:
		return {}
	if rides[best].driver != 0:
		return {"kind": "none", "label": "Occupé : quelqu'un est déjà dedans"}
	return {"kind": "ride_enter", "label": "Monter sur %s" % rides[best].vehicle_name if rides[best].kind != "voiture" else "Monter dans %s" % rides[best].vehicle_name, "i": best}


## Touche E du joueur local : demande au serveur (le solo est un serveur local, même code).
func request_interact() -> void:
	if multiplayer.is_server():
		_interact(multiplayer.get_unique_id())
	else:
		_request.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _request() -> void:
	if multiplayer.is_server():
		_interact(multiplayer.get_remote_sender_id())


## Klaxon (touche H) d'un véhicule emprunté : le serveur le fait entendre à tous. Voiture = klaxon, vélo et mobylette = timbre.
var _horn_t := -100.0


func horn_sound_for(kind: String) -> String:
	return "klaxon" if kind == "voiture" else "beep"


func request_horn() -> void:
	if multiplayer.is_server():
		_horn_from(multiplayer.get_unique_id())
	else:
		_request_horn.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _request_horn() -> void:
	if multiplayer.is_server():
		_horn_from(multiplayer.get_remote_sender_id())


func _horn_from(peer: int) -> void:
	var v := _ride_of(peer)
	if v == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _horn_t < 0.6:
		return
	_horn_t = now
	_play_horn(horn_sound_for(v.kind), v.global_position)
	for id in Net.ready_peers():
		if id != multiplayer.get_unique_id():
			_play_horn.rpc_id(id, horn_sound_for(v.kind), v.global_position)


@rpc("authority", "call_remote", "unreliable")
func _play_horn(sound: String, at: Vector3) -> void:
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play_at(sound, at)


## Serveur : vérifie de nouveau (personne dedans, à portée) puis applique chez tous.
func _interact(peer: int) -> void:
	var p := _player(peer)
	if p == null:
		return
	var r := resolve(peer, p.global_position)
	match str(r.get("kind", "")):
		"ride_enter":
			var v := rides[int(r.i)]
			if v.driver != 0:
				return          # jamais de vol
			_set_driver.rpc(int(r.i), peer)
		"ride_exit":
			var v := rides[int(r.i)]
			var spot := v.global_position - v.global_transform.basis.x * (2.4 if v.kind == "voiture" else 1.2)
			if world.has_method("find_free_spawn"):
				spot = world.find_free_spawn(spot)
			_set_driver.rpc(int(r.i), 0)
			p.global_position = spot
			p.velocity = Vector3.ZERO


@rpc("authority", "call_local", "reliable")
func _set_driver(i: int, peer: int) -> void:
	if i < 0 or i >= rides.size():
		return
	var v := rides[i]
	var before := v.driver
	v.driver = peer
	v.controller = peer
	v.hold = false
	v.forced_input = {}
	if peer != 0:
		var p := _player(peer)
		if p:
			p.vehicle = v
	elif before != 0:
		var p := _player(before)
		if p and p.vehicle == v:
			p.vehicle = world.get("van") as Vehicle          # retour au véhicule de la mission (s'il y en a un)


## Les retardataires (pair arrivé en cours de partie) reçoivent l'état des conducteurs toutes les 2 s.
func _process(delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	_sync_t -= delta
	if _sync_t > 0.0:
		return
	_sync_t = 2.0
	var drivers := PackedInt32Array()
	for v in rides:
		drivers.append(v.driver)
	_sync.rpc(drivers)


@rpc("authority", "call_remote", "reliable")
func _sync(drivers: PackedInt32Array) -> void:
	for i in mini(drivers.size(), rides.size()):
		if rides[i].driver != drivers[i]:
			_set_driver(i, drivers[i])
