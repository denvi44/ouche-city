class_name CinematicDirector
extends Node
## Metteur en scène (agent 08) : joue l'introduction de la mission au démarrage et la scène de fin (réussite ou échec) quand
## l'étape passe à « done » / « failed » ; après une réussite des missions 1 à 8, le passage de l'inspectrice du Label (mNN_label) et son coup de tampon
## sur le carnet d'épreuves, puis le flash radio de Paulo (radio), puis la scène de liaison vers la mission suivante (bridge) ou l'épilogue. Chaque joueur voit ses propres scènes, une seule fois par partie. Inactif en headless
## (tests, serveur dédié) et si le joueur a désactivé les cinématiques.

var world: Node3D
var _played := {}
var _last_step := ""
var _busy := false
var _queue: Array = []

const CARNET := "carnet:"      ## entrée de la file : écran du carnet d'épreuves du Label (game/ui/label_carnet.gd), pas une cinématique


func _ready() -> void:
	CinematicPlayer.chain = false
	world = get_parent() as Node3D
	if DisplayServer.get_name() == "headless" or not Settings.cinematics or world == null:
		Sfx.release_mission_music()          # pas d'introduction : la musique de la mission démarre tout de suite
		return
	var mission = world.get("mission")
	if mission == null:
		Sfx.release_mission_music()
		return
	_last_step = str(mission.step)
	mission.changed.connect(_on_changed)
	CinematicPlayer.chain = true          # dès le chargement : les répliques du jeu (introduction comprise) attendent le titre et la scène d'ouverture
	_intro.call_deferred()


func _anchors() -> Dictionary:
	var poi: Variant = CityBuilder.read_json("res://assets/city/poi.json")
	return CinematicPlayer.anchors_from_pois((poi as Dictionary).get("pois", []) if poi is Dictionary else [], CinematicPlayer.world_ground(world))


func _intro() -> void:
	# On attend que le joueur local soit là, puis un instant pour que la ville soit affichée.
	for i in 900:
		if Net.has_local_player() and world.players_root.get_node_or_null(str(multiplayer.get_unique_id())) != null:
			break
		await get_tree().physics_frame
	await get_tree().create_timer(0.8).timeout
	var mission = world.get("mission")
	if mission != null and float(mission.get("elapsed") if mission.get("elapsed") != null else 0.0) > 45.0:
		Sfx.release_mission_music()
		CinematicPlayer.chain = false
		return        # partie en cours rejointe plus tard : pas d'introduction
	await play(str(world.mission_key) + "_intro")
	Sfx.release_mission_music()               # la musique de la mission ne démarre qu'une fois l'introduction finie (ou passée)


func _on_changed() -> void:
	var mission = world.get("mission")
	var s := str(mission.step)
	if s == _last_step:
		return
	_last_step = s
	if s == "opening":
		play("%s_barrage_%s" % [world.mission_key, str(mission.get("outcome"))])      # mission 1 : le barrage s'ouvre, une scène par issue
	if s == "scene":
		play("%s_scene_%s" % [world.mission_key, str(mission.get("scene_id"))])      # missions bonus : scène jouée pendant la mission (mission 17 : seconde mi-temps)
	if s == "launch":
		play("%s_launch" % world.mission_key)         # mission 9 : le tir, les dégâts, la fuite des Bretons
	if s == "done" or s == "failed":
		CinematicPlayer.chain = true
		await get_tree().create_timer(0.9).timeout
		play("%s_%s" % [world.mission_key, s])
		if s == "done":
			# Fil rouge du Label (missions 1 à 8) : l'inspectrice passe, puis le carnet d'épreuves s'ouvre et reçoit son tampon.
			play("%s_label" % world.mission_key)
			if LabelCarnet.key_of(str(world.mission_key)) != "":
				play(CARNET + str(world.mission_key))
			# L'histoire continue : « à suivre » vers la mission suivante (missions 1 à 7) ou épilogue (mission 8).
			play("%s_radio" % world.mission_key)          # Paulo, au studio de Radio Pommiers, raconte ce qui vient de se passer et annonce la suite
			play("%s_bridge" % world.mission_key)
			play("%s_epilogue" % world.mission_key)
		if not _busy:
			CinematicPlayer.chain = false          # rien à jouer (scènes déjà vues ou absentes) : les répliques reprennent


func play(id: String) -> void:
	if _played.has(id):
		return
	_played[id] = true
	_queue.append(id)
	if _busy:
		return
	_busy = true
	CinematicPlayer.chain = true
	while not _queue.is_empty():
		var cid: String = _queue.pop_front()
		if cid.begins_with(CARNET):
			var c := LabelCarnet.new()
			world.add_child(c)
			c.open(cid.substr(CARNET.length()), get_node("/root/Progress").data.get("missions", {}))
			await c.finished
			continue
		var d := CinematicPlayer.load_def(cid)
		if d.is_empty():
			continue
		var p := CinematicPlayer.new()
		world.add_child(p)
		var mission = world.get("mission")
		if mission != null and mission.has_method("cinematic_anchors"):
			p.live_anchors = Callable(mission, "cinematic_anchors")
		p.start(d, _anchors())
		await p.finished
		if mission != null and mission.has_method("cinematic_finished"):
			mission.cinematic_finished(cid)
	_busy = false
	CinematicPlayer.chain = false
