extends SceneTree
## Film des cinématiques d'une mission, avec le son (voix doublées, bruitages) : les scènes sont jouées en vrai, l'une après l'autre,
## par le lecteur du jeu. À lancer avec le Movie Maker de Godot, qui enregistre l'image et le son :
##   godot --path game --fixed-fps 30 --write-movie ../film.avi -s ../qa/screenshots/film_cinematiques.gd -- --ids=m01_intro,m01_done
## (Vulkan conseillé ; en conteneur : xvfb-run + lavapipe, voir docs/reprise). Sans --ids : les scènes principales de la mission 1.
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
const DEFAULT := ["m01_intro", "m01_barrage_bluff_ok", "m01_done", "m01_label", "m01_radio", "m01_bridge"]


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(3600.0).timeout.connect(func(): quit(2))
	var args: Dictionary = load("res://scripts/net/network_manager.gd").parse_args(OS.get_cmdline_user_args())
	var ids: Array = str(args.ids).split(",") if args.has("ids") else DEFAULT
	var mission: String = str(ids[0]).substr(0, 3)
	root.get_node("Net").mission_id = mission
	root.get_node("Settings").cinematics = false        # le metteur en scène du jeu ne joue rien : c'est ce script qui enchaîne les scènes
	var world = load(WORLD).instantiate()
	root.add_child(world)
	await frames(60)
	world.day_night.running = false
	world.day_night.hour = 15.0
	world.day_night.apply()
	for c in world.players_root.get_children():
		if c.peer_id < 0:
			c.set_physics_process(false)
			c.global_position = Vector3(0, -200, 0)
	var poi: Dictionary = CityBuilder.read_json("res://assets/city/poi.json")
	var anchors := CinematicPlayer.anchors_from_pois(poi.pois, world.builder.height_at)
	for id in ids:
		var d := CinematicPlayer.load_def(str(id))
		if d.is_empty():
			printerr("[film] scène inconnue : ", id)
			continue
		var p := CinematicPlayer.new()
		world.add_child(p)
		var done := [false]
		p.finished.connect(func(_i): done[0] = true)
		p.start(d, anchors)
		print("[film] ", id)
		while not done[0]:
			await process_frame
		paused = false
		await frames(15)
	quit()
