class_name MissionScripted
extends MissionBase
## Base des missions « bonus » (m10 et suivantes) : une mission = un fichier court qui ne décrit que son gameplay.
## Tout l'état de la mission vit dans le dictionnaire `data` (autorité serveur) ; la base le réplique aux clients (`state()` / `_sync`), gère l'horloge, la progression,
## les médailles, le journal, l'interaction (touche E), les étapes et les scènes (cinématiques par issue). Une sous-classe surcharge seulement les crochets `_` ci-dessous.
##
## Crochets : `_build_world(pois)` (décors, appelé sur tous les pairs), `_server_tick(delta)` (serveur, 60/s), `_on_step(step)` (changement d'étape, serveur),
## `_interact_target(peer, pos)` (que ferait « E » ici ? {kind, label}), `_on_interact(peer)` (serveur), `_objective_text()`, `_gauges()`, `_markers()`,
## `_after_sync()` (client, après réception de l'état : rafraîchir les visuels), `_scene_done(scene)` (une scène vient de finir).

const SYNC_PERIOD := 0.25

var mission_id := ""
var steps_order: Array = []           ## étapes jouables dans l'ordre (la dernière avant « done »)
var result := ""                      ## "win" | "lose" | ""
var medal := ""
var time_limit := 0.0                 ## 0 = pas de limite
var data := {}                        ## état propre à la mission, répliqué tel quel (valeurs sérialisables)
var scene_id := ""                    ## scène en cours (étape « scene ») : cinématique m<NN>_scene_<scene_id>
var rewards := {}
var _ground: Callable
var _pois: Array = []
var _dirty := true
var _sync_t := 0.0
var _scene_left := 0.0


var _jingle_step := ""


## Jingle de fin joué sur chaque pair quand la mission passe à « réussie » ou « ratée » (missions bonus, m17, m21 : les missions 1 à 9 ont le leur).
func _watch_end() -> void:
	if step == _jingle_step:
		return
	_jingle_step = step
	if step == "done":
		Sfx.play("jingle_win")
	elif step == "failed":
		Sfx.play("jingle_fail")


func _ready() -> void:
	changed.connect(_watch_end)
	var path := "res://assets/missions/%s.json" % mission_id
	if mission_id != "" and FileAccess.file_exists(path):
		var m = JSON.parse_string(FileAccess.get_file_as_string(path))
		if m is Dictionary:
			title = str(m.get("title", title))
			rewards = m.get("rewards", {})


func setup(pois: Array, ground: Callable, vehicle: Vehicle, players_root: Node3D) -> void:
	_ground = ground
	_pois = pois
	van = vehicle
	_players_root = players_root
	_build_world(pois)


func poi(id: String) -> Dictionary:
	for p in _pois:
		if str(p.id) == id:
			return p
	return {}


func ground_y(p: Vector3) -> float:
	return float(_ground.call(p.x, p.z)) if _ground.is_valid() else p.y


# --- Crochets à surcharger ---------------------------------------------------------------------------------------------------------------------

func _build_world(_p: Array) -> void:
	pass


func _server_tick(_delta: float) -> void:
	pass


func _on_step(_s: String) -> void:
	pass


func _interact_target(_peer: int, _pos: Vector3) -> Dictionary:
	return {}


func _on_interact(_peer: int) -> void:
	pass


func _objective_text() -> String:
	return ""


func _gauges() -> Array:
	return []


func _markers() -> Array:
	return []


func _after_sync() -> void:
	pass


func _scene_done(_scene: String) -> void:
	pass


# --- Étapes, scènes, fin ----------------------------------------------------------------------------------------------------------------------

func set_step(s: String) -> void:
	if step == s:
		return
	step = s
	_on_step(s)
	_mark()
	_push_state()


## Joue une scène (cinématique `<mNN>_scene_<id>`) : l'étape devient « scene » ; elle finit à la fin de la cinématique, ou après `duration` s sans rendu (tests, serveur).
func begin_scene(id: String, duration: float) -> void:
	scene_id = id
	_scene_left = 0.3 if DisplayServer.get_name() == "headless" else duration
	set_step("scene")


func cinematic_finished(cid: String) -> void:
	if is_server() and step == "scene" and cid.begins_with("%s_scene" % dialogue_prefix()):
		_scene_left = minf(_scene_left, 0.6)


## Fin de mission (serveur). `medal_name` vide = pas de médaille (échec ou victoire simple : bronze).
func finish(win: bool, medal_name := "") -> void:
	if step in ["done", "failed"]:
		return
	result = "win" if win else "lose"
	medal = medal_name if win else ""
	step = "done" if win else "failed"
	if win:
		get_node("/root/Progress").complete(mission_id, medal if medal != "" else "bronze", rewards.get("reputation", {}), rewards.get("unlocks", []), [])
	_on_step(step)
	_react_faces(win)
	_mark()
	_push_state()


## Fin de mission : visages des joueurs et compagnons (joie si gagné, grincheux si raté).
func _react_faces(win: bool) -> void:
	if _players_root == null:
		return
	for p in _players_root.get_children():
		var m = p.get("model")
		if m is CharacterModel:
			(m as CharacterModel).expression_manual = "joie" if win else "grincheux"
	var root := _players_root
	get_tree().create_timer(7.0).timeout.connect(func() -> void:          # le sourire retombe
		if is_instance_valid(root):
			for p in root.get_children():
				var m = p.get("model")
				if m is CharacterModel:
					(m as CharacterModel).expression_manual = "")


func _log(text: String) -> void:
	messages.append(text)
	if messages.size() > 6:
		messages.pop_front()
	_dirty = true


func _mark() -> void:
	_dirty = true
	changed.emit()


func time_left() -> float:
	return maxf(time_limit - elapsed, 0.0) if time_limit > 0.0 else 0.0


func medal_text(m: String) -> String:
	return {"gold": "médaille d'or", "silver": "médaille d'argent", "bronze": "médaille de bronze", "": "sans médaille"}.get(m, "")


# --- Boucle serveur ---------------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not is_server():
		return
	if not started:
		if _players_root and _players_root.get_child_count() > 0 and not steps_order.is_empty():
			started = true
			get_node("/root/Progress").start(mission_id)
			set_step(str(steps_order[0]))
		return
	if step in ["done", "failed"]:
		return
	if step == "scene":
		_scene_left -= delta
		if _scene_left <= 0.0:
			var finished := scene_id
			scene_id = ""
			_scene_done(finished)
		return
	elapsed += delta
	if time_limit > 0.0 and elapsed >= time_limit and result == "":
		_on_time_out()
	_server_tick(delta)
	_sync_t += delta
	if _sync_t >= SYNC_PERIOD and _dirty:
		_sync_t = 0.0
		_push_state()


## Le temps est écoulé : par défaut, échec. Une mission peut surcharger.
func _on_time_out() -> void:
	finish(false)


func _process(delta: float) -> void:
	if not is_server() and started and step not in ["done", "failed", "scene"] and time_limit > 0.0:
		elapsed += delta                      # les clients prolongent l'horloge entre deux synchronisations


# --- Réplication ------------------------------------------------------------------------------------------------------------------------------

func state() -> Dictionary:
	return {"step": step, "started": started, "elapsed": elapsed, "result": result, "medal": medal, "messages": messages, "data": data, "scene": scene_id}


func _push_state() -> void:
	_dirty = false
	if not is_server():
		return
	var s := state()
	for id in Net.ready_peers():
		_sync.rpc_id(id, s)


func send_full_state(peer: int) -> void:
	if is_server():
		_sync.rpc_id(peer, state())


@rpc("authority", "call_remote", "reliable")
func _sync(s: Dictionary) -> void:
	step = s.step
	started = s.started
	elapsed = s.elapsed
	result = s.result
	medal = s.medal
	messages = s.messages
	data = s.data
	scene_id = s.scene
	_after_sync()
	changed.emit()


# --- Interaction et HUD ---------------------------------------------------------------------------------------------------------------------

func resolve(peer: int, pos: Vector3) -> Dictionary:
	if step in ["done", "failed", "scene"]:
		return {}
	return _interact_target(peer, pos)


func interact(peer: int, _allowed: Array = []) -> void:
	if is_server() and step not in ["done", "failed", "scene"]:
		_on_interact(peer)


func request_interact() -> void:
	if is_server():
		interact(multiplayer.get_unique_id())
	else:
		_request_interact.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _request_interact() -> void:
	if is_server():
		interact(multiplayer.get_remote_sender_id())


func objective() -> String:
	return _objective_text()


func hud_lines() -> PackedStringArray:
	var out := PackedStringArray([title, objective()])
	for m in messages.slice(maxi(messages.size() - 2, 0)):
		out.append("• " + str(m))
	return out


func hud_gauges() -> Array:
	return _gauges() if step not in ["done", "failed"] else []


func hud_markers() -> Array:
	return _markers() if step not in ["done", "failed", "scene"] else []


func result_text() -> String:
	if step == "done":
		return "Mission accomplie — %s" % medal_text(medal if medal != "" else "bronze")
	if step == "failed":
		return "Mission ratée"
	return ""
