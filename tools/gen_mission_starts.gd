extends SceneTree
## Génère `game/scripts/world/mission_starts.gd` : le point de départ réel (apparition du joueur) de chaque mission,
## pour poser le point de rendez-vous de la mission suivante sans charger son monde.
## Usage : godot --headless --fixed-fps 60 --path game -s ../tools/gen_mission_starts.gd
const WORLD := "res://scenes/temoin_rue_sainte_foy.tscn"
const OUT := "res://scripts/world/mission_starts.gd"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var net = root.get_node("Net")
	var keys: Array = []
	for i in range(1, 10):
		keys.append("m%02d" % i)
	keys.append_array(MissionRegistry.keys())
	var lines := PackedStringArray()
	for key in keys:
		net.leave()
		net.mission_id = key
		net.host_solo()
		var world = load(WORLD).instantiate()
		root.add_child(world)
		for f in 5:
			await physics_frame
		var p: Vector3 = world.spawn_point
		lines.append("\t\"%s\": Vector3(%.2f, %.2f, %.2f)," % [key, p.x, p.y, p.z])
		print("%s %s" % [key, p])
		world.queue_free()
		for f in 3:
			await physics_frame
	var src := "class_name MissionStarts\nextends RefCounted\n## FICHIER GÉNÉRÉ par tools/gen_mission_starts.gd : ne pas éditer à la main.\n## Point de départ de chaque mission (là où le joueur apparaît) : sert de point de rendez-vous après la mission précédente.\n\nconst POS := {\n" + "\n".join(lines) + "\n}\n\n\nstatic func of(key: String) -> Vector3:\n\treturn POS.get(key, Vector3.ZERO)\n\n\nstatic func has(key: String) -> bool:\n\treturn POS.has(key)\n"
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(src)
	f.close()
	net.leave()
	quit(0)
